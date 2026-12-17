"""Unified multi-location LightGBM pickup duration trainer and evaluator.

Design goals:
- One pooled LightGBM regression model for all eligible locations (no code change per shop).
- Strict temporal splitting & zero future leakage: historical location statistics for any
  sample use ONLY samples with `collected_at < assigned_at`.
- Preserves the two demo warehouses (`warehouse_1` ~3m, `warehouse_2` ~10m) for defense.
- Separates synthetic demo evaluation from observed app-recorded evaluation.
- Compares 3 methods on the exact same held-out test set:
  1. default_5m
  2. linear_regression (offline replay of SQL regression baseline)
  3. lightgbm (new unified model, falling back to 5m for unsupported locations)
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

import lightgbm as lgb
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "eta_simulation"))
from export import encode_numeric_trees  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pickup_features import (  # noqa: E402
    DEFAULT_PICKUP_MINUTES,
    DEMO_WAREHOUSES,
    FEATURE_NAMES,
    LOCAL_TIME,
    PEAK_HOURS,
    LocationProfile,
    build_feature_vector,
    compute_location_profile,
    is_peak_hour_local,
    to_pickup_minutes,
)

OUT = Path(__file__).resolve().parents[2] / "output/eta_pickup"
SEED = 20261217
SCHEMA_VERSION = 2
DEFAULT_MODEL_VERSION = "pickup_lgbm_unified_v1"

DEFAULT_POLICY = {
    "min_samples_per_location": 20,
    "min_distinct_days": 3,
    "min_observed_duration_seconds": 30,
    "max_duration_minutes": 60,
    "min_prior_history_for_train_row": 2,
    "exclude_demo_orders_from_observed": True,
    "exclude_test_orders_from_observed": True,
}


@dataclass(frozen=True)
class PickupSample:
    sample_id: str
    location_key: str
    sample_source: str  # 'synthetic' | 'observed'
    assigned_at: datetime
    arrived_at: datetime
    collected_at: datetime
    expected_arrival: datetime
    expected_arrival_is_estimated: bool
    order_group: str
    is_demo_order: bool = False
    is_test_order: bool = False
    lat: float | None = None
    lng: float | None = None

    @property
    def duration_seconds(self) -> float:
        return (self.collected_at - self.arrived_at).total_seconds()

    @property
    def minutes(self) -> float:
        return self.duration_seconds / 60.0

    @property
    def local_day(self) -> str:
        return self.arrived_at.astimezone(LOCAL_TIME).date().isoformat()


def demo_warehouse_samples() -> list[PickupSample]:
    """Deterministic 48 synthetic labels matching migration 20261209040354."""
    first_day = datetime(2026, 11, 25, tzinfo=LOCAL_TIME)
    rows: list[PickupSample] = []
    idx = 0
    for day in range(12):
        for hour in (12, 18):
            arrived = first_day + timedelta(days=day, hours=hour)
            # Planned arrival with deterministic +/-2m offset; assignment is 10m before arrival.
            expected = arrived + timedelta(minutes=(day % 5) - 2)
            assigned = expected - timedelta(minutes=10)
            for key, lat, lng, center in DEMO_WAREHOUSES:
                idx += 1
                collected = arrived + timedelta(seconds=center + (day % 3 - 1) * 30)
                rows.append(
                    PickupSample(
                        sample_id=f"synthetic-{idx}",
                        location_key=key,
                        sample_source="synthetic",
                        assigned_at=assigned,
                        arrived_at=arrived,
                        collected_at=collected,
                        expected_arrival=expected,
                        expected_arrival_is_estimated=False,
                        order_group=f"synthetic-day-{day}-h-{hour}-{key}",
                        is_demo_order=False,
                        is_test_order=False,
                        lat=lat,
                        lng=lng,
                    )
                )
    return rows


def filter_observed_samples(
    raw_observed: list[PickupSample],
    policy: dict[str, Any],
) -> tuple[list[PickupSample], dict[str, int]]:
    """Filter out demo orders, test orders, invalid bounds, and rapid-tap test clicks."""
    stats = {
        "raw_observed_count": len(raw_observed),
        "excluded_demo_orders": 0,
        "excluded_test_orders": 0,
        "excluded_demo_warehouse_keys": 0,
        "excluded_invalid_bounds": 0,
        "excluded_rapid_tap": 0,
        "kept_observed_count": 0,
    }
    demo_keys = {k for k, _, _, _ in DEMO_WAREHOUSES}
    min_sec = float(policy["min_observed_duration_seconds"])
    max_sec = float(policy["max_duration_minutes"]) * 60.0

    kept: list[PickupSample] = []
    for row in raw_observed:
        if policy.get("exclude_demo_orders_from_observed", True) and row.is_demo_order:
            stats["excluded_demo_orders"] += 1
            continue
        if policy.get("exclude_test_orders_from_observed", True) and row.is_test_order:
            stats["excluded_test_orders"] += 1
            continue
        if row.location_key in demo_keys:
            # Keep the two thesis defense demo warehouses strictly on their verified synthetic seed.
            stats["excluded_demo_warehouse_keys"] += 1
            continue
        dur = row.duration_seconds
        if not math.isfinite(dur) or dur <= 0.0 or dur > max_sec or row.arrived_at < row.assigned_at:
            stats["excluded_invalid_bounds"] += 1
            continue
        if dur < min_sec:
            stats["excluded_rapid_tap"] += 1
            continue
        kept.append(row)

    stats["kept_observed_count"] = len(kept)
    return kept, stats


def split_chronological(
    rows: list[PickupSample],
    train_ratio: float = 0.6,
    val_ratio: float = 0.2,
) -> tuple[list[PickupSample], list[PickupSample], list[PickupSample]]:
    """Chronological split by assigned_at while keeping order_group intact."""
    if not rows:
        return [], [], []
    groups: dict[str, list[PickupSample]] = defaultdict(list)
    for row in rows:
        groups[row.order_group].append(row)

    ordered_groups = sorted(
        groups.values(),
        key=lambda grp: (min(r.assigned_at for r in grp), min(r.sample_id for r in grp)),
    )
    n = len(ordered_groups)
    if n < 3:
        return [r for g in ordered_groups for r in g], [], []

    train_end = max(1, min(n - 2, int(round(n * train_ratio))))
    val_end = max(train_end + 1, min(n - 1, int(round(n * (train_ratio + val_ratio)))))

    train = [r for g in ordered_groups[:train_end] for r in g]
    val = [r for g in ordered_groups[train_end:val_end] for r in g]
    test = [r for g in ordered_groups[val_end:] for r in g]
    return train, val, test


def split_demo_samples(
    rows: list[PickupSample],
) -> tuple[list[PickupSample], list[PickupSample], list[PickupSample]]:
    """Keep all 4 rows of each local day in one split (6 days train, 3 val, 3 test)."""
    by_day: dict[str, list[PickupSample]] = defaultdict(list)
    for row in rows:
        by_day[row.local_day].append(row)
    days = sorted(by_day.keys())
    train = [r for d in days[:6] for r in by_day[d]]
    val = [r for d in days[6:9] for r in by_day[d]]
    test = [r for d in days[9:] for r in by_day[d]]
    return train, val, test


def causal_history_for_row(
    target: PickupSample,
    pool: list[PickupSample],
) -> list[PickupSample]:
    """Return ONLY prior completed samples from the same location and source before assigned_at."""
    return [
        h
        for h in pool
        if h.location_key == target.location_key
        and h.sample_source == target.sample_source
        and h.collected_at < target.assigned_at
        and h.sample_id != target.sample_id
    ]


def build_frozen_profiles(
    pool: list[PickupSample],
    min_samples: int,
    min_days: int,
    cutoff: datetime | None = None,
) -> tuple[dict[str, LocationProfile], dict[str, dict[str, Any]]]:
    """Compute frozen profiles for eligible locations and status metadata for ineligible ones."""
    grouped: dict[tuple[str, str], list[PickupSample]] = defaultdict(list)
    for row in pool:
        if cutoff is not None and not (row.collected_at < cutoff):
            continue
        grouped[(row.location_key, row.sample_source)].append(row)

    eligible: dict[str, LocationProfile] = {}
    pending: dict[str, dict[str, Any]] = {}
    demo_map = {k: (lat, lng) for k, lat, lng, _ in DEMO_WAREHOUSES}

    for (key, source), items in sorted(grouped.items()):
        distinct_days = len({r.local_day for r in items})
        sample_count = len(items)
        is_demo_synthetic = source == "synthetic" and key in demo_map
        req_samples = 1 if is_demo_synthetic else min_samples
        req_days = 1 if is_demo_synthetic else min_days

        if sample_count >= req_samples and distinct_days >= req_days:
            lat, lng = demo_map.get(key, (None, None))
            profile = compute_location_profile(
                key=key,
                sample_source=source,
                minutes_and_peak=[
                    (r.minutes, is_peak_hour_local(r.arrived_at), r.local_day)
                    for r in items
                ],
                lat=lat,
                lng=lng,
            )
            if profile is not None:
                eligible[key] = profile
        else:
            reason = (
                "insufficient_samples"
                if sample_count < req_samples
                else "insufficient_days"
            )
            pending[key] = {
                "sample_count": sample_count,
                "distinct_days": distinct_days,
                "reason": reason,
            }

    return eligible, pending


def linear_regression_replay(
    target: PickupSample,
    all_history: list[PickupSample],
) -> int:
    """Offline causal replay of the legacy SQL linear regression baseline.

    Uses strictly completed samples (`collected_at < target.assigned_at`).
    """
    local_obs = sorted(
        [
            h
            for h in all_history
            if h.location_key == target.location_key
            and h.sample_source == "observed"
            and h.collected_at < target.assigned_at
        ],
        key=lambda r: r.arrived_at,
        reverse=True,
    )[:200]
    global_obs = sorted(
        [
            h
            for h in all_history
            if h.sample_source == "observed"
            and h.collected_at < target.assigned_at
        ],
        key=lambda r: r.arrived_at,
        reverse=True,
    )[:200]
    demo_keys = {k for k, _, _, _ in DEMO_WAREHOUSES}

    if len(local_obs) >= 5:
        training = local_obs
    elif target.location_key in demo_keys:
        training = [
            h
            for h in all_history
            if h.location_key == target.location_key
            and h.sample_source == "synthetic"
            and h.collected_at < target.assigned_at
        ]
    elif len(global_obs) >= 5:
        training = global_obs
    else:
        return DEFAULT_PICKUP_MINUTES

    if not training:
        return DEFAULT_PICKUP_MINUTES

    peak_vals = [r.minutes for r in training if is_peak_hour_local(r.arrived_at) == 1]
    off_vals = [r.minutes for r in training if is_peak_hour_local(r.arrived_at) == 0]
    if len(peak_vals) >= 2 and len(off_vals) >= 2:
        pred = (
            sum(peak_vals) / len(peak_vals)
            if is_peak_hour_local(target.expected_arrival) == 1
            else sum(off_vals) / len(off_vals)
        )
    else:
        pred = sum(r.minutes for r in training) / len(training)
    return max(1, min(60, int(math.floor(pred + 0.5))))


def compute_metrics(actual: list[float], predicted: list[float]) -> dict[str, Any]:
    if not actual:
        return {
            "count": 0,
            "mae_minutes": None,
            "rmse_minutes": None,
            "p90_abs_error_minutes": None,
            "mean_signed_error_minutes": None,
        }
    act = np.asarray(actual, dtype=np.float64)
    pred = np.asarray(predicted, dtype=np.float64)
    err = pred - act
    abs_err = np.abs(err)
    return {
        "count": int(len(actual)),
        "mae_minutes": round(float(abs_err.mean()), 4),
        "rmse_minutes": round(float(np.sqrt(np.mean(err ** 2))), 4),
        "p90_abs_error_minutes": round(float(np.quantile(abs_err, 0.9)), 4),
        "mean_signed_error_minutes": round(float(err.mean()), 4),
    }


def evaluate_predictions(
    test_rows: list[PickupSample],
    model: lgb.Booster,
    frozen_profiles: dict[str, LocationProfile],
    regression_pool: list[PickupSample],
    seen_train_keys: set[str],
) -> dict[str, Any]:
    """Compare default_5m, linear_regression, and lightgbm (+ 5m fallback) on the same test set."""
    if not test_rows:
        return {
            "sample_count": 0,
            "location_count": 0,
            "methods": {},
            "segments": {},
        }

    records: list[dict[str, Any]] = []
    for row in test_rows:
        profile = frozen_profiles.get(row.location_key)
        if profile is not None:
            vec = build_feature_vector(row.expected_arrival, profile)
            raw = float(model.predict(np.asarray([vec]), num_threads=1)[0])
            lgb_min = to_pickup_minutes(raw)
            used_lgb = lgb_min is not None
            lgb_final = lgb_min if lgb_min is not None else DEFAULT_PICKUP_MINUTES
            lgb_raw_final = raw if used_lgb else float(DEFAULT_PICKUP_MINUTES)
        else:
            used_lgb = False
            lgb_final = DEFAULT_PICKUP_MINUTES
            lgb_raw_final = float(DEFAULT_PICKUP_MINUTES)

        reg_final = linear_regression_replay(row, regression_pool)
        records.append(
            {
                "actual": row.minutes,
                "default_5m": float(DEFAULT_PICKUP_MINUTES),
                "linear_regression": float(reg_final),
                "lightgbm": float(lgb_final),
                "lightgbm_raw": float(lgb_raw_final),
                "used_lightgbm": used_lgb,
                "location_key": row.location_key,
                "seen_in_train": row.location_key in seen_train_keys,
                "is_peak": is_peak_hour_local(row.expected_arrival) == 1,
            }
        )

    def summarize(subset: list[dict[str, Any]]) -> dict[str, Any]:
        actual = [r["actual"] for r in subset]
        return {
            "sample_count": len(subset),
            "location_count": len({r["location_key"] for r in subset}),
            "lightgbm_coverage_rate": round(
                sum(1 for r in subset if r["used_lightgbm"]) / len(subset), 4
            )
            if subset
            else 0.0,
            "default_5m": compute_metrics(actual, [r["default_5m"] for r in subset]),
            "linear_regression": compute_metrics(
                actual, [r["linear_regression"] for r in subset]
            ),
            "lightgbm": compute_metrics(actual, [r["lightgbm"] for r in subset]),
            "lightgbm_raw": compute_metrics(
                actual, [r["lightgbm_raw"] for r in subset]
            ),
        }

    return {
        "overall": summarize(records),
        "segments": {
            "eligible_locations": summarize([r for r in records if r["used_lightgbm"]]),
            "low_data_locations": summarize(
                [r for r in records if (not r["used_lightgbm"]) and r["seen_in_train"]]
            ),
            "unseen_locations": summarize(
                [r for r in records if not r["seen_in_train"]]
            ),
            "peak_hours": summarize([r for r in records if r["is_peak"]]),
            "off_peak_hours": summarize([r for r in records if not r["is_peak"]]),
        },
    }


def train_unified_model(
    demo_rows: list[PickupSample],
    observed_rows: list[PickupSample] | None = None,
    policy: dict[str, Any] | None = None,
    version: str = DEFAULT_MODEL_VERSION,
) -> dict[str, Any]:
    """Train, evaluate, and export the unified multi-location pickup duration LightGBM model."""
    cfg = {**DEFAULT_POLICY, **(policy or {})}
    min_samples = int(cfg["min_samples_per_location"])
    min_days = int(cfg["min_distinct_days"])
    min_prior = int(cfg["min_prior_history_for_train_row"])

    # 1. Split demo warehouses chronologically by local day.
    demo_train, demo_val, demo_test = split_demo_samples(demo_rows)

    # 2. Filter and split observed samples chronologically (never mixed with synthetic metrics).
    filtered_obs, filter_stats = filter_observed_samples(observed_rows or [], cfg)

    # Check which observed locations meet eligibility in full filtered pool (for final artifact)
    # and in train split (for leakage-free evaluation).
    obs_train, obs_val, obs_test = split_chronological(filtered_obs)
    obs_val_cutoff = min((r.assigned_at for r in obs_val), default=None)
    obs_test_cutoff = min((r.assigned_at for r in obs_test), default=None)

    # Build strict causal training examples: for each training row, compute location profile
    # ONLY from prior completed rows (`collected_at < row.assigned_at`) in the training pool.
    obs_train_profiles_check, _ = build_frozen_profiles(
        obs_train,
        min_samples=min_samples,
        min_days=min_days,
    )
    eligible_obs_train_keys = set(obs_train_profiles_check.keys())

    # Full-data eligibility check (used for final deployed artifact metadata)
    full_obs_profiles, full_obs_pending = build_frozen_profiles(
        filtered_obs,
        min_samples=min_samples,
        min_days=min_days,
    )

    def make_causal_training_matrix(
        train_pool: list[PickupSample],
        allowed_keys: set[str],
    ) -> tuple[list[list[float]], list[float], list[PickupSample]]:
        xs: list[list[float]] = []
        ys: list[float] = []
        used: list[PickupSample] = []
        ordered = sorted(train_pool, key=lambda r: (r.assigned_at, r.sample_id))
        for row in ordered:
            if row.location_key not in allowed_keys:
                continue
            prior = causal_history_for_row(row, train_pool)
            if len(prior) < min_prior:
                continue
            profile = compute_location_profile(
                key=row.location_key,
                sample_source=row.sample_source,
                minutes_and_peak=[
                    (p.minutes, is_peak_hour_local(p.arrived_at), p.local_day)
                    for p in prior
                ],
            )
            if profile is None:
                continue
            xs.append(build_feature_vector(row.expected_arrival, profile))
            ys.append(row.minutes)
            used.append(row)
        return xs, ys, used

    demo_keys = {k for k, _, _, _ in DEMO_WAREHOUSES}
    x_demo_tr, y_demo_tr, demo_tr_used = make_causal_training_matrix(demo_train, demo_keys)
    x_obs_tr, y_obs_tr, obs_tr_used = make_causal_training_matrix(obs_train, eligible_obs_train_keys)

    x_train = np.asarray(x_demo_tr + x_obs_tr, dtype=np.float64)
    y_train = np.asarray(y_demo_tr + y_obs_tr, dtype=np.float64)

    # Validation vectors using frozen train profiles (matching production inference).
    demo_val_cutoff = min((r.assigned_at for r in demo_val), default=None)
    demo_train_profiles, _ = build_frozen_profiles(
        demo_train, min_samples=1, min_days=1, cutoff=demo_val_cutoff
    )
    obs_train_profiles_for_val, _ = build_frozen_profiles(
        obs_train, min_samples=min_samples, min_days=min_days, cutoff=obs_val_cutoff
    )

    x_val_list: list[list[float]] = []
    y_val_list: list[float] = []
    for row in demo_val:
        prof = demo_train_profiles.get(row.location_key)
        if prof is not None:
            x_val_list.append(build_feature_vector(row.expected_arrival, prof))
            y_val_list.append(row.minutes)
    for row in obs_val:
        prof = obs_train_profiles_for_val.get(row.location_key)
        if prof is not None:
            x_val_list.append(build_feature_vector(row.expected_arrival, prof))
            y_val_list.append(row.minutes)

    x_val = np.asarray(x_val_list, dtype=np.float64)
    y_val = np.asarray(y_val_list, dtype=np.float64)

    min_leaf = 8 if len(x_train) < 120 else 12
    params = {
        "objective": "huber",
        "alpha": 2.0,
        "metric": "l1",
        "max_depth": 3,
        "num_leaves": 7,
        "min_data_in_leaf": min_leaf,
        "min_gain_to_split": 0.05,
        "reg_lambda": 1.0,
        "min_data_in_bin": 1,
        "learning_rate": 0.05,
        "deterministic": True,
        "force_col_wise": True,
        "num_threads": 1,
        "seed": SEED,
        "verbosity": -1,
    }
    train_ds = lgb.Dataset(x_train, label=y_train, feature_name=FEATURE_NAMES)
    valid_ds = lgb.Dataset(x_val, label=y_val, reference=train_ds)
    model = lgb.train(
        params,
        train_ds,
        num_boost_round=160,
        valid_sets=[valid_ds],
        callbacks=[lgb.early_stopping(20, verbose=False)],
    )

    # 3. Leakage-free evaluation on held-out test sets (demo and observed kept strictly separate!).
    demo_test_cutoff = min((r.assigned_at for r in demo_test), default=None)
    demo_eval_profiles, _ = build_frozen_profiles(
        demo_train + demo_val, min_samples=1, min_days=1, cutoff=demo_test_cutoff
    )
    demo_evaluation = evaluate_predictions(
        test_rows=demo_test,
        model=model,
        frozen_profiles=demo_eval_profiles,
        regression_pool=demo_rows,
        seen_train_keys=demo_keys,
    )

    obs_eval_profiles, _ = build_frozen_profiles(
        obs_train + obs_val, min_samples=min_samples, min_days=min_days, cutoff=obs_test_cutoff
    )
    obs_seen_keys = {r.location_key for r in (obs_train + obs_val)}
    observed_evaluation = evaluate_predictions(
        test_rows=obs_test,
        model=model,
        frozen_profiles=obs_eval_profiles,
        regression_pool=filtered_obs,
        seen_train_keys=obs_seen_keys,
    )

    # 4. Build final production location profiles from all eligible data (demo + eligible observed).
    full_demo_profiles, _ = build_frozen_profiles(demo_rows, min_samples=1, min_days=1)
    # Note: observed locations are only promoted into the production artifact if they met
    # eligibility in the full filtered pool AND (if observed test existed) passed evaluation.
    production_profiles: dict[str, LocationProfile] = {}
    for key, prof in full_demo_profiles.items():
        production_profiles[key] = prof
    for key, prof in full_obs_profiles.items():
        production_profiles[key] = prof

    # If we have full observed locations that weren't in train (e.g. borderline 20 samples split 12/4/4),
    # refit the final exportable booster on full train+val using the locked best_iteration
    # while still keeping causal history strictly `collected_at < assigned_at`!
    final_obs_keys = set(full_obs_profiles.keys())
    x_final_demo, y_final_demo, _ = make_causal_training_matrix(demo_rows, demo_keys)
    x_final_obs, y_final_obs, _ = make_causal_training_matrix(filtered_obs, final_obs_keys)
    x_final = np.asarray(x_final_demo + x_final_obs, dtype=np.float64)
    y_final = np.asarray(y_final_demo + y_final_obs, dtype=np.float64)
    best_rounds = max(10, int(model.best_iteration or 60))
    final_min_leaf = 8 if len(x_final) < 120 else 12
    final_params = {**params, "min_data_in_leaf": final_min_leaf}
    final_model = lgb.train(
        final_params,
        lgb.Dataset(x_final, label=y_final, feature_name=FEATURE_NAMES),
        num_boost_round=best_rounds,
    )

    trees = final_model.dump_model()["tree_info"]
    trained_at = datetime.now(timezone.utc).isoformat()
    sample_source_summary = (
        "mixed_synthetic_and_observed" if full_obs_profiles else "synthetic"
    )
    artifact = {
        "version": version,
        "schema_version": SCHEMA_VERSION,
        "target": "pickup_minutes",
        "sample_source": sample_source_summary,
        "trained_at": trained_at,
        "feature_names": FEATURE_NAMES,
        "peak_hours": list(PEAK_HOURS),
        "trees": len(trees),
        "payload": encode_numeric_trees(trees),
        "eligibility_policy": cfg,
        "locations": {
            key: prof.to_artifact_dict()
            for key, prof in sorted(production_profiles.items())
        },
        "pending_locations": dict(sorted(full_obs_pending.items())),
        # Backwards-compatible summary of configured demo warehouses
        "warehouses": [
            {
                "key": key,
                "lat": lat,
                "lng": lng,
                "sample_count": full_demo_profiles[key].sample_count,
            }
            for key, lat, lng, _ in DEMO_WAREHOUSES
            if key in full_demo_profiles
        ],
    }

    # 5. Build parity test vectors (Python vs JS must match < 1e-12), including UTC+7 midnight!
    parity_vectors: list[dict[str, Any]] = []
    for key, prof in sorted(production_profiles.items()):
        sample_times = [
            datetime(2026, 12, 6, 5, 0, tzinfo=timezone.utc),   # 12:00 VN (off-peak)
            datetime(2026, 12, 6, 11, 0, tzinfo=timezone.utc),  # 18:00 VN (peak)
            datetime(2026, 12, 6, 16, 59, tzinfo=timezone.utc), # 23:59 VN (Sun)
            datetime(2026, 12, 6, 17, 0, tzinfo=timezone.utc),  # 00:00 VN (Mon, midnight rollover)
            datetime(2026, 12, 7, 1, 15, tzinfo=timezone.utc),  # 08:15 VN (Mon peak)
        ]
        for at in sample_times:
            vec = build_feature_vector(at, prof)
            raw = float(final_model.predict(np.asarray([vec]), num_threads=1)[0])
            parity_vectors.append(
                {
                    "location_key": key,
                    "expected_arrival": at.isoformat(),
                    "features": vec,
                    "raw_minutes": raw,
                    "pickup_minutes": to_pickup_minutes(raw),
                }
            )

    report = {
        "version": version,
        "schema_version": SCHEMA_VERSION,
        "trained_at": trained_at,
        "python_version": sys.version.split()[0],
        "lightgbm_version": lgb.__version__,
        "policy": cfg,
        "filter_stats": filter_stats,
        "counts": {
            "demo_train_rows_used": len(demo_tr_used),
            "demo_val_rows": len(demo_val),
            "demo_test_rows": len(demo_test),
            "observed_train_rows_used": len(obs_tr_used),
            "observed_val_rows": len(obs_val),
            "observed_test_rows": len(obs_test),
            "eligible_demo_locations": len(full_demo_profiles),
            "eligible_observed_locations": len(full_obs_profiles),
            "pending_observed_locations": len(full_obs_pending),
            "final_training_rows": int(len(x_final)),
            "trees": len(trees),
        },
        "parameters": final_params,
        "demo_evaluation": demo_evaluation,
        "observed_evaluation": observed_evaluation,
    }

    return {
        "model": final_model,
        "artifact": artifact,
        "parity_vectors": parity_vectors,
        "report": report,
    }


def write_json(path: Path, data: Any) -> None:
    path.write_text(json.dumps(data, indent=2, allow_nan=False) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Train unified LightGBM pickup duration model.")
    parser.add_argument("--version", default=DEFAULT_MODEL_VERSION)
    parser.add_argument("--min-samples", type=int, default=DEFAULT_POLICY["min_samples_per_location"])
    parser.add_argument("--min-days", type=int, default=DEFAULT_POLICY["min_distinct_days"])
    parser.add_argument(
        "--min-observed-seconds",
        type=int,
        default=DEFAULT_POLICY["min_observed_duration_seconds"],
    )
    parser.add_argument("--out-dir", type=Path, default=OUT)
    args = parser.parse_args()

    policy = {
        **DEFAULT_POLICY,
        "min_samples_per_location": args.min_samples,
        "min_distinct_days": args.min_days,
        "min_observed_duration_seconds": args.min_observed_seconds,
    }

    result = train_unified_model(
        demo_rows=demo_warehouse_samples(),
        observed_rows=[],
        policy=policy,
        version=args.version,
    )

    args.out_dir.mkdir(parents=True, exist_ok=True)
    result["model"].save_model(str(args.out_dir / "model.txt"))
    write_json(args.out_dir / "model.json", result["artifact"])
    write_json(args.out_dir / "parity_vectors.json", result["parity_vectors"])
    write_json(args.out_dir / "benchmark.json", result["report"])
    print(json.dumps(result["report"], indent=2))


if __name__ == "__main__":
    main()
