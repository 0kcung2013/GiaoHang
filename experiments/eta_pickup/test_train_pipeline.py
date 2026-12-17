"""Focused tests for unified LightGBM pickup training, anti-leakage, filtering, and promotion gate."""

from __future__ import annotations

import unittest
from datetime import datetime, timedelta

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pickup_features import LOCAL_TIME, pickup_location_key, to_pickup_minutes  # noqa: E402
from retrain_pipeline import evaluate_promotion_gate, should_retrain  # noqa: E402
from train import (  # noqa: E402
    DEFAULT_POLICY,
    PickupSample,
    causal_history_for_row,
    demo_warehouse_samples,
    filter_observed_samples,
    train_unified_model,
)


def make_store_samples(
    key: str,
    days: int,
    per_day: int,
    off_peak_min: float,
    peak_min: float,
    start_day: datetime,
    is_demo: bool = False,
    is_test: bool = False,
) -> list[PickupSample]:
    rows: list[PickupSample] = []
    idx = 0
    for d in range(days):
        for slot in range(per_day):
            idx += 1
            hour = 18 if slot % 2 == 1 else 10
            expected = start_day + timedelta(days=d, hours=hour)
            assigned = expected - timedelta(minutes=10)
            arrived = expected + timedelta(minutes=(d % 3) - 1)
            dur_min = peak_min if hour == 18 else off_peak_min
            collected = arrived + timedelta(seconds=int(dur_min * 60))
            rows.append(
                PickupSample(
                    sample_id=f"{key}-{idx}",
                    location_key=key,
                    sample_source="observed",
                    assigned_at=assigned,
                    arrived_at=arrived,
                    collected_at=collected,
                    expected_arrival=expected,
                    expected_arrival_is_estimated=False,
                    order_group=f"ord-{key}-{idx}",
                    is_demo_order=is_demo,
                    is_test_order=is_test,
                )
            )
    return rows


class PickupTrainingPipelineTests(unittest.TestCase):
    def test_location_key_priority_and_rounding(self):
        # Demo warehouses take priority regardless of business_owner_id.
        self.assertEqual(
            pickup_location_key(10.8909426410856, 106.701318121305, "11111111-1111-1111-1111-111111111111"),
            "warehouse_1",
        )
        self.assertEqual(pickup_location_key(10.89104, 106.70141), "warehouse_2")
        # Stable business location key prevents merging neighboring shops.
        biz_key = pickup_location_key(10.78495, 106.66845, "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")
        self.assertEqual(biz_key, "biz:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee@10.7850,106.6685")
        # Non-business order uses tight 4dp grid (~11m), matching SQL round(numeric, 4).
        self.assertEqual(pickup_location_key(10.78495, 106.66845), "loc:10.7850,106.6685")
        self.assertIsNone(pickup_location_key(999.0, 106.0))
        self.assertIsNone(pickup_location_key(float("nan"), 106.0))

    def test_to_pickup_minutes_validation(self):
        self.assertEqual(to_pickup_minutes(0.4), 1)
        self.assertEqual(to_pickup_minutes(2.5), 3)
        self.assertEqual(to_pickup_minutes(60.0), 60)
        for bad in (None, float("nan"), float("inf"), float("-inf"), -1.0, 0.0, 60.1):
            self.assertIsNone(to_pickup_minutes(bad))

    def test_filter_excludes_demo_test_rapid_tap_and_demo_warehouses(self):
        base = datetime(2026, 11, 1, tzinfo=LOCAL_TIME)
        samples = [
            *make_store_samples("loc:10.7800,106.6800", 2, 2, 4.0, 10.0, base),
            *make_store_samples("loc:10.7800,106.6800", 1, 2, 4.0, 10.0, base + timedelta(days=5), is_demo=True),
            *make_store_samples("loc:10.7800,106.6800", 1, 2, 4.0, 10.0, base + timedelta(days=6), is_test=True),
            *make_store_samples("loc:10.7800,106.6800", 1, 2, 0.2, 0.3, base + timedelta(days=7)),  # <30s rapid tap
            *make_store_samples("warehouse_1", 1, 2, 1.0, 1.0, base + timedelta(days=8)),
        ]
        kept, stats = filter_observed_samples(samples, DEFAULT_POLICY)
        self.assertEqual(len(kept), 4)
        self.assertEqual(stats["excluded_demo_orders"], 2)
        self.assertEqual(stats["excluded_test_orders"], 2)
        self.assertEqual(stats["excluded_rapid_tap"], 2)
        self.assertEqual(stats["excluded_demo_warehouse_keys"], 2)

    def test_causal_history_strictly_before_assigned_at(self):
        base = datetime(2026, 11, 1, 10, 0, tzinfo=LOCAL_TIME)
        # Sample A finishes at 10:12, Sample B is assigned at 10:10 -> A MUST NOT be visible to B!
        sample_a = PickupSample(
            sample_id="a",
            location_key="loc:10.7800,106.6800",
            sample_source="observed",
            assigned_at=base,
            arrived_at=base + timedelta(minutes=5),
            collected_at=base + timedelta(minutes=12),
            expected_arrival=base + timedelta(minutes=5),
            expected_arrival_is_estimated=False,
            order_group="ord-a",
        )
        sample_b = PickupSample(
            sample_id="b",
            location_key="loc:10.7800,106.6800",
            sample_source="observed",
            assigned_at=base + timedelta(minutes=10),
            arrived_at=base + timedelta(minutes=20),
            collected_at=base + timedelta(minutes=25),
            expected_arrival=base + timedelta(minutes=20),
            expected_arrival_is_estimated=False,
            order_group="ord-b",
        )
        sample_c = PickupSample(
            sample_id="c",
            location_key="loc:10.7800,106.6800",
            sample_source="observed",
            assigned_at=base + timedelta(minutes=13),
            arrived_at=base + timedelta(minutes=23),
            collected_at=base + timedelta(minutes=28),
            expected_arrival=base + timedelta(minutes=23),
            expected_arrival_is_estimated=False,
            order_group="ord-c",
        )
        self.assertEqual(causal_history_for_row(sample_b, [sample_a, sample_b, sample_c]), [])
        self.assertEqual([r.sample_id for r in causal_history_for_row(sample_c, [sample_a, sample_b, sample_c])], ["a"])

    def test_multilocation_training_promotes_eligible_and_defers_low_data(self):
        start = datetime(2026, 10, 1, tzinfo=LOCAL_TIME)
        # Store A: 40 samples over 20 days (eligible even inside train split!)
        store_a = make_store_samples(
            "biz:11111111-1111-1111-1111-111111111111@10.7800,106.6800",
            days=20,
            per_day=2,
            off_peak_min=4.0,
            peak_min=11.0,
            start_day=start,
        )
        # Store B: only 10 samples (< 20 threshold)
        store_b = make_store_samples(
            "loc:10.7900,106.6900",
            days=5,
            per_day=2,
            off_peak_min=8.0,
            peak_min=14.0,
            start_day=start + timedelta(days=2),
        )
        # Store C: only appears at the end (unseen in train)
        store_c = make_store_samples(
            "loc:10.8000,106.7000",
            days=2,
            per_day=2,
            off_peak_min=9.0,
            peak_min=15.0,
            start_day=start + timedelta(days=19),
        )

        result = train_unified_model(
            demo_rows=demo_warehouse_samples(),
            observed_rows=store_a + store_b + store_c,
            policy=DEFAULT_POLICY,
            version="test_multi_v1",
        )
        artifact = result["artifact"]
        report = result["report"]

        # Store A promoted alongside the two demo warehouses; Store B & C stay pending!
        self.assertIn("warehouse_1", artifact["locations"])
        self.assertIn("warehouse_2", artifact["locations"])
        self.assertIn("biz:11111111-1111-1111-1111-111111111111@10.7800,106.6800", artifact["locations"])
        self.assertNotIn("loc:10.7900,106.6900", artifact["locations"])
        self.assertIn("loc:10.7900,106.6900", artifact["pending_locations"])
        self.assertEqual(artifact["pending_locations"]["loc:10.7900,106.6900"]["reason"], "insufficient_samples")
        self.assertNotIn("loc:10.8000,106.7000", artifact["locations"])

        # Observed evaluation beats default 5m and promotion gate passes!
        obs_overall = report["observed_evaluation"]["overall"]
        self.assertLess(
            obs_overall["lightgbm"]["mae_minutes"],
            obs_overall["default_5m"]["mae_minutes"],
        )
        gate_ok, reasons = evaluate_promotion_gate(result, active_summary=None)
        self.assertTrue(gate_ok, msg=f"Unexpected gate failure: {reasons}")

    def test_retrain_trigger_skips_when_no_new_data(self):
        start = datetime(2026, 10, 1, tzinfo=LOCAL_TIME)
        store_a = make_store_samples("loc:10.7800,106.6800", 12, 2, 4.0, 11.0, start)  # 24 samples
        active = {
            "version": "v1",
            "supported_observed_locations": ["loc:10.7800,106.6800"],
            "observed_sample_count": 24,
        }
        trigger, reason = should_retrain(active, store_a, DEFAULT_POLICY, min_new_samples=10, force=False)
        self.assertFalse(trigger)
        self.assertEqual(reason, "insufficient_new_data")

        # Add a second newly eligible location -> triggers retrain!
        store_b = make_store_samples("loc:10.7900,106.6900", 10, 2, 7.0, 12.0, start)
        trigger2, reason2 = should_retrain(active, store_a + store_b, DEFAULT_POLICY, min_new_samples=10, force=False)
        self.assertTrue(trigger2)
        self.assertEqual(reason2, "new_eligible_locations:1")


if __name__ == "__main__":
    unittest.main()
