"""Train a direct-duration LightGBM using saved OSRM routes and simulator labels."""

import csv
import json
from datetime import datetime

import lightgbm as lgb
import numpy as np

from train import LOCAL_TIME, OUT, SEED, encode_numeric_trees, metrics, write_json


VERSION = "osrm_direct_travel_minutes_synthetic_v1"
FEATURES = ["osrm_minutes", "distance_km", "minute_of_day", "weekend"]
SOURCE = OUT.parent / "eta_simulation/osrm_predictions.csv"


def features(row):
    at = datetime.fromisoformat(row["departure_at"]).astimezone(LOCAL_TIME)
    route = row["route"]
    return [
        route["duration"] / 60,
        route["distance"] / 1000,
        at.hour * 60 + at.minute,
        int(at.weekday() >= 5),
    ]


def main():
    with SOURCE.open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    if not rows:
        raise ValueError("NO_CACHED_OSRM_BENCHMARK_ROWS")
    routes = sorted({row["route_id"] for row in rows})
    cache = SOURCE.parent / "osrm_routes"
    details = {
        route_id: json.loads((cache / f"{route_id}.json").read_text(encoding="utf-8"))["routes"][0]
        for route_id in routes
    }
    for row in rows:
        row["route"] = details[row["route_id"]]
        if abs(row["route"]["duration"] - float(row["baseline_s"])) > 0.000001:
            raise ValueError(f"OSRM_BASELINE_MISMATCH: {row['route_id']}")
    np.random.default_rng(SEED).shuffle(routes)
    split = [set(routes[:28]), set(routes[28:34]), set(routes[34:])]
    train, validation, test = [
        [row for row in rows if row["route_id"] in group] for group in split
    ]
    if not all(len(group) for group in split):
        raise ValueError("EXPECTED_AT_LEAST_35_DISTINCT_CACHED_OSRM_ROUTES")

    def dataset(group, reference=None):
        return lgb.Dataset(
            np.asarray([features(row) for row in group]),
            label=[float(row["simulated_travel_s"]) / 60 for row in group],
            feature_name=FEATURES,
            reference=reference,
        )

    training = dataset(train)
    model = lgb.train(
        {"objective": "regression_l1", "metric": "l1", "learning_rate": 0.05,
         "max_depth": 4, "num_leaves": 12, "min_data_in_leaf": 8, "num_threads": 1,
         "seed": SEED, "deterministic": True, "force_col_wise": True, "verbosity": -1},
        training, num_boost_round=250, valid_sets=[dataset(validation, training)],
        callbacks=[lgb.early_stopping(25, verbose=False)],
    )
    trees = model.dump_model()["tree_info"]
    train_vectors = np.asarray([features(row) for row in train])
    bounds = [[float(column.min()), float(column.max())] for column in train_vectors[:, :2].T]
    metadata = {
        "version": VERSION, "target": "travel_minutes", "sample_source": "synthetic",
        "feature_names": FEATURES, "trees": len(trees), "payload": encode_numeric_trees(trees),
        "bounds": bounds,
    }
    test_vectors = [features(row) for row in test]
    raw = model.predict(np.asarray(test_vectors), num_threads=1)
    actual = np.asarray([float(row["simulated_travel_s"]) / 60 for row in test])
    covered = [all(low <= value <= high for value, (low, high) in zip(vector, bounds))
               and bool(predicted > 0) for vector, predicted in zip(test_vectors, raw, strict=True)]
    report = {
        "version": VERSION, "sample_source": "synthetic", "baseline_source": "cached_osrm",
        "split_routes": dict(zip(("train", "validation", "test"), map(len, split), strict=True)),
        "test": len(test), "lightgbm_covered": sum(covered), "trees": len(trees),
        "lightgbm_with_osrm_fallback": metrics(actual, [
            prediction if use_model else vector[0]
            for use_model, prediction, vector in zip(covered, raw, test_vectors, strict=True)
        ]),
        "osrm": metrics(actual, [vector[0] for vector in test_vectors]),
    }
    parity = [
        {"route_id": row["route_id"], "at": row["departure_at"], "features": vector,
         "actual_minutes": float(row["simulated_travel_s"]) / 60,
         "raw_minutes": float(predicted), "covered": use_model}
        for row, vector, predicted, use_model in zip(test, test_vectors, raw, covered, strict=True)
    ]
    OUT.mkdir(parents=True, exist_ok=True)
    model.save_model(str(OUT / "travel_model.txt"))
    write_json(OUT / "travel_model.json", metadata)
    write_json(OUT / "travel_benchmark.json", report)
    write_json(OUT / "travel_parity_vectors.json", parity)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
