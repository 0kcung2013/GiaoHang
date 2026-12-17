"""Daily scheduled retraining pipeline for the unified LightGBM pickup duration model.

Workflow:
1. Connects to Supabase PostgreSQL using least-privilege credentials (`pickup_model_trainer`).
2. Calls `private.export_pickup_training_samples()` (non-PII sanitized rows only) and
   `private.get_active_pickup_duration_model_summary()`.
3. Checks if retraining is warranted (no active model yet, new eligible location, or >= N
   new valid samples since last active model). Exits early with no-op if nothing changed.
4. Trains and evaluates candidate LightGBM model (chronological split, zero leakage).
5. Runs Python <-> JavaScript parity verification via Node.
6. Applies Promotion Gate (demo warehouses intact; observed test beats default 5m and
   does not degrade active observed MAE).
7. Publishes via `private.publish_pickup_duration_model(...)` (either active or rejected).
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pickup_features import DEMO_WAREHOUSES, DEFAULT_PICKUP_MINUTES, LOCAL_TIME, build_feature_vector, LocationProfile, to_pickup_minutes  # noqa: E402
from train import (  # noqa: E402
    DEFAULT_POLICY,
    PickupSample,
    demo_warehouse_samples,
    filter_observed_samples,
    train_unified_model,
)

REPO_ROOT = Path(__file__).resolve().parents[2]


def parse_iso(value: Any) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value if value.tzinfo else value.replace(tzinfo=timezone.utc)
    if isinstance(value, str) and value.strip():
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    return None


def rows_from_db(db_rows: list[dict[str, Any]]) -> tuple[list[PickupSample], list[PickupSample]]:
    """Convert non-PII rows from private.export_pickup_training_samples() into PickupSample lists."""
    demo_rows: list[PickupSample] = []
    observed_rows: list[PickupSample] = []
    demo_coords = {k: (lat, lng) for k, lat, lng, _ in DEMO_WAREHOUSES}

    for r in db_rows:
        source = r["sample_source"]
        arrived = parse_iso(r["arrived_at"])
        collected = parse_iso(r["collected_at"])
        if arrived is None or collected is None:
            continue

        expected = parse_iso(r.get("expected_arrival_at"))
        expected_is_est = expected is None
        if expected is None:
            # Fallback when historical/synthetic row lacks an ETA snapshot.
            expected = arrived

        assigned = parse_iso(r.get("assigned_at"))
        if assigned is None:
            # Synthetic seed rows have no order assignment; anchor strictly before expected arrival.
            assigned = expected - timedelta(minutes=10)

        key = r["warehouse_key"]
        lat, lng = demo_coords.get(key, (r.get("pickup_lat_4dp"), r.get("pickup_lng_4dp")))
        sample = PickupSample(
            sample_id=str(r["sample_id"]),
            location_key=key,
            sample_source=source,
            assigned_at=assigned,
            arrived_at=arrived,
            collected_at=collected,
            expected_arrival=expected,
            expected_arrival_is_estimated=expected_is_est,
            order_group=str(r.get("order_group_hash") or f"row-{r['sample_id']}"),
            is_demo_order=bool(r.get("is_demo_order", False)),
            is_test_order=bool(r.get("is_test_order", False)),
            lat=float(lat) if lat is not None else None,
            lng=float(lng) if lng is not None else None,
        )
        if source == "synthetic":
            demo_rows.append(sample)
        elif source == "observed":
            observed_rows.append(sample)

    if not demo_rows:
        demo_rows = demo_warehouse_samples()
    return demo_rows, observed_rows


def should_retrain(
    active_summary: dict[str, Any] | None,
    observed_rows: list[PickupSample],
    policy: dict[str, Any],
    min_new_samples: int,
    force: bool,
) -> tuple[bool, str]:
    if force:
        return True, "forced_run"
    if not active_summary:
        return True, "no_active_model"

    filtered, _ = filter_observed_samples(observed_rows, policy)
    prev_locations = set(active_summary.get("supported_observed_locations") or [])
    prev_obs_count = int(active_summary.get("observed_sample_count") or 0)

    by_loc: dict[str, list[PickupSample]] = {}
    for row in filtered:
        by_loc.setdefault(row.location_key, []).append(row)

    min_samples = int(policy["min_samples_per_location"])
    min_days = int(policy["min_distinct_days"])
    now_eligible = {
        key
        for key, items in by_loc.items()
        if len(items) >= min_samples and len({i.local_day for i in items}) >= min_days
    }
    newly_eligible = now_eligible - prev_locations
    if newly_eligible:
        return True, f"new_eligible_locations:{len(newly_eligible)}"

    eligible_sample_count = sum(len(by_loc[k]) for k in now_eligible)
    if eligible_sample_count - prev_obs_count >= min_new_samples:
        return True, f"new_samples:{eligible_sample_count - prev_obs_count}"

    return False, "insufficient_new_data"


def verify_js_parity(artifact: dict[str, Any], parity_vectors: list[dict[str, Any]]) -> tuple[bool, str]:
    """Run Node.js against delivery_eta_pickup_model.mjs to confirm bit-level parity."""
    with tempfile.TemporaryDirectory() as tmp:
        art_path = Path(tmp) / "artifact.json"
        vec_path = Path(tmp) / "vectors.json"
        art_path.write_text(json.dumps(artifact), encoding="utf-8")
        vec_path.write_text(json.dumps(parity_vectors), encoding="utf-8")

        model_url = (REPO_ROOT / "supabase/functions/_shared/delivery_eta_pickup_model.mjs").resolve().as_uri()
        script = f"""
import {{ readFileSync }} from 'node:fs';
import {{ WarehousePickupModel }} from {json.dumps(model_url)};

const artifact = JSON.parse(readFileSync({json.dumps(str(art_path))}, 'utf8'));
const vectors = JSON.parse(readFileSync({json.dumps(str(vec_path))}, 'utf8'));
const model = new WarehousePickupModel(artifact);
for (const v of vectors) {{
  const prof = artifact.locations[v.location_key];
  const order = prof.lat != null && prof.lng != null
    ? {{ pickup_lat: prof.lat, pickup_lng: prof.lng }}
    : (() => {{
        const parts = v.location_key.startsWith('biz:')
          ? v.location_key.split('@')
          : [null, v.location_key.slice(4)];
        const [lat, lng] = parts[1].split(',').map(Number);
        return {{
          pickup_lat: lat,
          pickup_lng: lng,
          business_owner_id: parts[0] ? parts[0].slice(4) : null,
        }};
      }})();
  const prepared = model.prepare(order, v.expected_arrival);
  if (!prepared || prepared.locationKey !== v.location_key) {{
    throw new Error(`Key mismatch for ${{v.location_key}}`);
  }}
  for (let i = 0; i < v.features.length; i++) {{
    if (Math.abs(prepared.features[i] - v.features[i]) > 1e-9) {{
      throw new Error(`Feature mismatch at index ${{i}} for ${{v.location_key}}`);
    }}
  }}
  const raw = model.model.predict(prepared.features);
  if (Math.abs(raw - v.raw_minutes) > 1e-9) {{
    throw new Error(`Raw prediction mismatch: js=${{raw}} py=${{v.raw_minutes}}`);
  }}
  const res = model.predict(order, v.expected_arrival);
  if (!res || res.pickup_minutes !== v.pickup_minutes) {{
    throw new Error(`Rounded prediction mismatch for ${{v.location_key}}`);
  }}
}}
console.log(JSON.stringify({{ verified: vectors.length }}));
"""
        proc = subprocess.run(
            ["node", "--input-type=module", "-e", script],
            capture_output=True,
            text=True,
            check=False,
        )
        if proc.returncode != 0:
            return False, f"js_parity_failed: {proc.stderr.strip() or proc.stdout.strip()}"
        return True, proc.stdout.strip()


def evaluate_promotion_gate(
    result: dict[str, Any],
    active_summary: dict[str, Any] | None,
) -> tuple[bool, list[str]]:
    """Verify demo warehouse stability and observed test quality before promoting."""
    reasons: list[str] = []
    report = result["report"]
    artifact = result["artifact"]

    # 1. Demo warehouse safety check (must preserve Kho 1 ~3m, Kho 2 ~10m).
    demo_overall = report["demo_evaluation"].get("overall") or {}
    demo_lgb_mae = (demo_overall.get("lightgbm") or {}).get("mae_minutes")
    if demo_lgb_mae is None or demo_lgb_mae > 1.0:
        reasons.append(f"demo_mae_exceeded:{demo_lgb_mae}")

    for key, expected_min in (("warehouse_1", 3), ("warehouse_2", 10)):
        prof_dict = artifact["locations"].get(key)
        if not prof_dict:
            reasons.append(f"missing_demo_warehouse:{key}")
            continue
        prof = LocationProfile(
            key=key,
            sample_source=prof_dict["sample_source"],
            sample_count=prof_dict["sample_count"],
            distinct_days=prof_dict["distinct_days"],
            mean_minutes=prof_dict["mean_minutes"],
            median_minutes=prof_dict["median_minutes"],
            std_minutes=prof_dict["std_minutes"],
            peak_mean_minutes=prof_dict["peak_mean_minutes"],
            off_peak_mean_minutes=prof_dict["off_peak_mean_minutes"],
        )
        ref_time = datetime(2026, 12, 6, 12, 0, tzinfo=LOCAL_TIME)
        pred = to_pickup_minutes(
            float(result["model"].predict([build_feature_vector(ref_time, prof)], num_threads=1)[0])
        )
        if pred is None or abs(pred - expected_min) > 1:
            reasons.append(f"demo_anchor_drift:{key}:got={pred}:expected={expected_min}")

    # 2. Observed evaluation gate (only when eligible observed locations exist).
    eligible_obs = int(report["counts"]["eligible_observed_locations"])
    if eligible_obs > 0:
        obs_overall = report["observed_evaluation"].get("overall") or {}
        obs_lgb_mae = (obs_overall.get("lightgbm") or {}).get("mae_minutes")
        obs_def_mae = (obs_overall.get("default_5m") or {}).get("mae_minutes")
        if obs_lgb_mae is None or obs_def_mae is None:
            reasons.append("observed_test_metrics_missing")
        elif obs_lgb_mae >= obs_def_mae:
            reasons.append(f"observed_mae_not_better_than_5m:lgb={obs_lgb_mae}:5m={obs_def_mae}")

        prev_obs_mae = (
            ((active_summary or {}).get("metrics") or {})
            .get("observed_evaluation", {})
            .get("overall", {})
            .get("lightgbm", {})
            .get("mae_minutes")
        )
        if prev_obs_mae is not None and obs_lgb_mae is not None and obs_lgb_mae > float(prev_obs_mae) + 0.1:
            reasons.append(f"observed_mae_regressed:new={obs_lgb_mae}:prev={prev_obs_mae}")

    return len(reasons) == 0, reasons


def connect_postgres():
    import psycopg  # Lazy import so offline unit tests work without psycopg

    host = os.environ.get("PGHOST")
    user = os.environ.get("PGUSER")
    password = os.environ.get("PGPASSWORD")
    port = int(os.environ.get("PGPORT", "5432"))
    dbname = os.environ.get("PGDATABASE", "postgres")
    if not host or not user or not password:
        raise RuntimeError("Missing required Postgres connection env vars (PGHOST, PGUSER, PGPASSWORD).")
    return psycopg.connect(
        host=host,
        port=port,
        dbname=dbname,
        user=user,
        password=password,
        sslmode="require",
        connect_timeout=15,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description="Daily pickup LightGBM retrain pipeline.")
    parser.add_argument("--dry-run", action="store_true", help="Evaluate without writing to DB.")
    parser.add_argument("--force", action="store_true", help="Retrain even if new sample count is below trigger.")
    parser.add_argument("--min-samples", type=int, default=DEFAULT_POLICY["min_samples_per_location"])
    parser.add_argument("--min-days", type=int, default=DEFAULT_POLICY["min_distinct_days"])
    parser.add_argument("--min-observed-seconds", type=int, default=DEFAULT_POLICY["min_observed_duration_seconds"])
    parser.add_argument("--min-new-samples", type=int, default=10)
    args = parser.parse_args()

    policy = {
        **DEFAULT_POLICY,
        "min_samples_per_location": args.min_samples,
        "min_distinct_days": args.min_days,
        "min_observed_duration_seconds": args.min_observed_seconds,
    }

    with connect_postgres() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT private.get_active_pickup_duration_model_summary()")
            active_summary = cur.fetchone()[0]

            cur.execute("SELECT * FROM private.export_pickup_training_samples()")
            cols = [desc.name for desc in cur.description]
            db_rows = [dict(zip(cols, row, strict=True)) for row in cur.fetchall()]

        demo_rows, observed_rows = rows_from_db(db_rows)
        trigger, trigger_reason = should_retrain(
            active_summary=active_summary,
            observed_rows=observed_rows,
            policy=policy,
            min_new_samples=args.min_new_samples,
            force=args.force,
        )
        if not trigger:
            print(json.dumps({"action": "skipped", "reason": trigger_reason}, indent=2))
            return

        stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        version = f"pickup_lgbm_{stamp}"
        result = train_unified_model(
            demo_rows=demo_rows,
            observed_rows=observed_rows,
            policy=policy,
            version=version,
        )

        parity_ok, parity_msg = verify_js_parity(result["artifact"], result["parity_vectors"])
        gate_ok, gate_reasons = evaluate_promotion_gate(result, active_summary)
        if not parity_ok:
            gate_ok = False
            gate_reasons.append(parity_msg)

        status = "active" if gate_ok else "rejected"
        summary = {
            "action": "dry_run" if args.dry_run else ("promoted" if gate_ok else "rejected"),
            "version": version,
            "trigger_reason": trigger_reason,
            "parity_ok": parity_ok,
            "gate_ok": gate_ok,
            "gate_reasons": gate_reasons,
            "counts": result["report"]["counts"],
            "demo_mae": (result["report"]["demo_evaluation"].get("overall") or {})
            .get("lightgbm", {})
            .get("mae_minutes"),
            "observed_mae": (result["report"]["observed_evaluation"].get("overall") or {})
            .get("lightgbm", {})
            .get("mae_minutes"),
        }

        if not args.dry_run:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    SELECT private.publish_pickup_duration_model(
                      p_version => %s,
                      p_status => %s,
                      p_activate => %s,
                      p_artifact => %s::jsonb,
                      p_metrics => %s::jsonb,
                      p_training_summary => %s::jsonb,
                      p_rejection_reason => %s
                    )
                    """,
                    (
                        version,
                        status,
                        gate_ok,
                        json.dumps(result["artifact"], allow_nan=False),
                        json.dumps(
                            {
                                "demo_evaluation": result["report"]["demo_evaluation"],
                                "observed_evaluation": result["report"]["observed_evaluation"],
                            },
                            allow_nan=False,
                        ),
                        json.dumps(
                            {
                                "trigger_reason": trigger_reason,
                                "filter_stats": result["report"]["filter_stats"],
                                "counts": result["report"]["counts"],
                                "policy": result["report"]["policy"],
                            },
                            allow_nan=False,
                        ),
                        None if gate_ok else "; ".join(gate_reasons),
                    ),
                )
            conn.commit()

        print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
