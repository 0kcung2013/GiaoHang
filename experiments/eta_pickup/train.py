"""Train the local pickup-duration model on the two warehouse SQL fixtures."""

import json
import math
import sys
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path

import lightgbm as lgb
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "eta_simulation"))
from export import encode_numeric_trees


OUT = Path(__file__).resolve().parents[2] / "output/eta_pickup"
LOCAL_TIME = timezone(timedelta(hours=7))
SEED = 20261213
MODEL_VERSION = "warehouse_pickup_lightgbm_synthetic_v1"
FEATURES = ["warehouse_1", "warehouse_2", "minute_of_day", *[f"weekday_{day}" for day in range(7)]]
WAREHOUSES = (
    ("warehouse_1", 10.8909426410856, 106.701318121305, 180),
    ("warehouse_2", 10.89104, 106.70141, 600),
)


@dataclass(frozen=True)
class Sample:
    warehouse: str
    arrived: datetime
    collected: datetime
    expected_arrival: datetime

    @property
    def minutes(self):
        return (self.collected - self.arrived).total_seconds() / 60


def samples():
    """Match the 48 synthetic labels seeded by 20261209040354."""
    first_day = datetime(2026, 11, 25, tzinfo=LOCAL_TIME)
    for day in range(12):
        for hour in (12, 18):
            arrived = first_day + timedelta(days=day, hours=hour)
            # A separate, deterministic fixture for the planned arrival.
            expected = arrived + timedelta(minutes=(day % 5) - 2)
            for key, _, _, center in WAREHOUSES:
                collected = arrived + timedelta(seconds=center + (day % 3 - 1) * 30)
                yield Sample(key, arrived, collected, expected)


def feature_vector(warehouse, expected):
    local = expected.astimezone(LOCAL_TIME)
    return [
        int(warehouse == "warehouse_1"),
        int(warehouse == "warehouse_2"),
        local.hour * 60 + local.minute,
        *[int(local.weekday() == day) for day in range(7)],
    ]


def pickup_minutes(raw):
    if not math.isfinite(raw) or not 0 < raw <= 60:
        return 5
    return max(1, math.floor(raw + 0.5))


def regression_minutes(sample, history):
    """Replay the SQL synthetic warehouse branch with simulated availability."""
    predicted_at = sample.expected_arrival - timedelta(minutes=2)
    available = [
        row for row in history
        if row.warehouse == sample.warehouse and row.collected < predicted_at
    ]
    if not available:
        return 5

    def is_peak(at):
        return at.astimezone(LOCAL_TIME).hour in (7, 8, 17, 18)

    peak = [row.minutes for row in available if is_peak(row.arrived)]
    off_peak = [row.minutes for row in available if not is_peak(row.arrived)]
    fitted = [row.minutes for row in available]
    if len(peak) >= 2 and len(off_peak) >= 2:
        fitted = peak if is_peak(sample.expected_arrival) else off_peak
    return max(1, min(60, round(sum(fitted) / len(fitted))))


def metrics(actual, predicted):
    error = np.asarray(predicted) - actual
    return {
        "mae_minutes": float(np.abs(error).mean()),
        "p90_absolute_error_minutes": float(np.quantile(np.abs(error), 0.9)),
        "mean_signed_error_minutes": float(error.mean()),
    }


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2, allow_nan=False) + "\n", encoding="utf-8")


def export_model(model, training):
    trees = model.dump_model()["tree_info"]
    return {
        "version": MODEL_VERSION,
        "target": "pickup_minutes",
        "sample_source": "synthetic",
        "feature_names": FEATURES,
        "trees": len(trees),
        "payload": encode_numeric_trees(trees),
        "warehouses": [
            {"key": key, "lat": lat, "lng": lng,
             "sample_count": sum(row.warehouse == key for row in training)}
            for key, lat, lng, _ in WAREHOUSES
        ],
    }


def main():
    all_samples = list(samples())
    vectors = np.asarray([feature_vector(row.warehouse, row.expected_arrival) for row in all_samples])
    labels = np.asarray([row.minutes for row in all_samples])
    # Keep all four rows of a local day in one split.
    train_end, validation_end = 7 * 4, 9 * 4
    training = lgb.Dataset(vectors[:train_end], label=labels[:train_end], feature_name=FEATURES)
    validation = lgb.Dataset(
        vectors[train_end:validation_end], label=labels[train_end:validation_end], reference=training
    )
    params = {
        "objective": "regression_l1",
        "metric": "l1",
        "max_depth": 3,
        "num_leaves": 7,
        "min_data_in_leaf": 5,
        "min_data_in_bin": 1,
        "learning_rate": 0.05,
        "deterministic": True,
        "force_col_wise": True,
        "num_threads": 1,
        "seed": SEED,
        "verbosity": -1,
    }
    model = lgb.train(params, training, num_boost_round=120, valid_sets=[validation],
                      callbacks=[lgb.early_stopping(15, verbose=False)])
    raw = model.predict(vectors, num_threads=1)
    actual = labels[validation_end:]
    test = all_samples[validation_end:]
    report = {
        "version": MODEL_VERSION,
        "sample_source": "synthetic",
        "python_version": sys.version.split()[0],
        "lightgbm_version": lgb.__version__,
        "train": train_end,
        "validation": validation_end - train_end,
        "test": len(test),
        "last_train_day": all_samples[train_end - 1].arrived.date().isoformat(),
        "last_validation_day": all_samples[validation_end - 1].arrived.date().isoformat(),
        "last_test_day": test[-1].arrived.date().isoformat(),
        "parameters": params,
        "trees": model.best_iteration,
        "test_metrics": {
            "lightgbm_raw": metrics(actual, raw[validation_end:]),
            "lightgbm": metrics(actual, [pickup_minutes(value) for value in raw[validation_end:]]),
            "warehouse_regression": metrics(actual, [regression_minutes(row, all_samples) for row in test]),
            "default_5m": metrics(actual, np.full(len(test), 5)),
        },
    }
    parity = [
        {"warehouse": row.warehouse, "expected_arrival": row.expected_arrival.isoformat(),
         "features": vector.tolist(), "raw_minutes": float(value), "pickup_minutes": pickup_minutes(value)}
        for row, vector, value in zip(all_samples, vectors, raw, strict=True)
    ]
    # Verify conversion across midnight local time independent of the training rows.
    for hour in (16, 17):
        at = datetime(2026, 12, 6, hour, 0, tzinfo=timezone.utc) + timedelta(minutes=59 if hour == 16 else 0)
        warehouse = WAREHOUSES[0][0]
        vector = feature_vector(warehouse, at)
        value = float(model.predict(np.asarray([vector]), num_threads=1)[0])
        parity.append({"warehouse": warehouse, "expected_arrival": at.isoformat(),
                       "features": vector, "raw_minutes": value, "pickup_minutes": pickup_minutes(value)})

    OUT.mkdir(parents=True, exist_ok=True)
    model.save_model(str(OUT / "model.txt"))
    write_json(OUT / "model.json", export_model(model, all_samples[:train_end]))
    write_json(OUT / "parity_vectors.json", parity)
    write_json(OUT / "benchmark.json", report)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
