"""Shared feature engineering and location identity rules for pickup duration LightGBM.

Must stay 100% consistent with:
- SQL: private.warehouse_pickup_key(lat, lng, business_owner_id)
- JS: supabase/functions/_shared/delivery_eta_pickup_model.mjs
"""

from __future__ import annotations

import math
import re
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from decimal import Decimal, ROUND_HALF_UP
from typing import Iterable

LOCAL_TIME = timezone(timedelta(hours=7))
PEAK_HOURS = (7, 8, 17, 18)
DEFAULT_PICKUP_MINUTES = 5
WAREHOUSE_TOLERANCE = 0.000001
UUID_RE = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", re.IGNORECASE)

DEMO_WAREHOUSES = (
    ("warehouse_1", 10.8909426410856, 106.701318121305, 180),
    ("warehouse_2", 10.89104, 106.70141, 600),
)

FEATURE_NAMES = [
    "minute_of_day",
    "day_of_week",
    "is_weekend",
    "is_peak_hour",
    "loc_mean_minutes",
    "loc_median_minutes",
    "loc_std_minutes",
    "loc_slot_mean_minutes",
    "loc_sample_count_log",
]


def round_coord_4dp(value: float) -> str:
    """Round half away from zero to 4 decimals, matching PostgreSQL round(numeric, 4)."""
    quantized = Decimal(str(value)).quantize(Decimal("0.0001"), rounding=ROUND_HALF_UP)
    if quantized == Decimal("-0.0000"):
        quantized = Decimal("0.0000")
    return f"{quantized:.4f}"


def pickup_location_key(
    lat: float | None,
    lng: float | None,
    business_owner_id: str | None = None,
) -> str | None:
    """Compute a deterministic, non-fuzzy pickup location key.

    Priority:
    1. Configured demo warehouses (exact +/- 0.000001 deg).
    2. Business owner + 4dp grid (~11m) when business_owner_id is present.
    3. Coordinate 4dp grid (~11m) for non-business orders.
    """
    if lat is None or lng is None:
        return None
    if not (math.isfinite(lat) and math.isfinite(lng)):
        return None
    if not (-90.0 <= lat <= 90.0 and -180.0 <= lng <= 180.0):
        return None

    for key, w_lat, w_lng, _ in DEMO_WAREHOUSES:
        if abs(lat - w_lat) <= WAREHOUSE_TOLERANCE and abs(lng - w_lng) <= WAREHOUSE_TOLERANCE:
            return key

    coord = f"{round_coord_4dp(lat)},{round_coord_4dp(lng)}"
    if isinstance(business_owner_id, str):
        owner = business_owner_id.strip().lower()
        if UUID_RE.match(owner):
            return f"biz:{owner}@{coord}"

    return f"loc:{coord}"


def is_peak_hour_local(at: datetime) -> int:
    local = at.astimezone(LOCAL_TIME)
    return int(local.hour in PEAK_HOURS)


def to_pickup_minutes(raw: float | None) -> int | None:
    """Validate and quantize model output to an integer in [1, 60]."""
    if raw is None or not math.isfinite(raw) or raw <= 0.0 or raw > 60.0:
        return None
    return max(1, min(60, math.floor(raw + 0.5)))


@dataclass(frozen=True)
class LocationProfile:
    key: str
    sample_source: str
    sample_count: int
    distinct_days: int
    mean_minutes: float
    median_minutes: float
    std_minutes: float
    peak_mean_minutes: float
    off_peak_mean_minutes: float
    lat: float | None = None
    lng: float | None = None

    def to_artifact_dict(self) -> dict:
        data = {
            "key": self.key,
            "sample_source": self.sample_source,
            "sample_count": int(self.sample_count),
            "distinct_days": int(self.distinct_days),
            "mean_minutes": float(self.mean_minutes),
            "median_minutes": float(self.median_minutes),
            "std_minutes": float(self.std_minutes),
            "peak_mean_minutes": float(self.peak_mean_minutes),
            "off_peak_mean_minutes": float(self.off_peak_mean_minutes),
        }
        if self.lat is not None and self.lng is not None:
            data["lat"] = float(self.lat)
            data["lng"] = float(self.lng)
        return data


def compute_location_profile(
    key: str,
    sample_source: str,
    minutes_and_peak: Iterable[tuple[float, int, str]],
    lat: float | None = None,
    lng: float | None = None,
) -> LocationProfile | None:
    """Build leakage-free historical summary stats for a location."""
    rows = list(minutes_and_peak)
    if not rows:
        return None

    values = sorted(float(m) for m, _, _ in rows)
    count = len(values)
    mean_val = sum(values) / count
    mid = count // 2
    if count % 2 == 1:
        median_val = values[mid]
    else:
        median_val = (values[mid - 1] + values[mid]) / 2.0

    if count >= 2:
        variance = sum((v - mean_val) ** 2 for v in values) / count
        std_val = math.sqrt(variance)
    else:
        std_val = 0.0

    peak_vals = [float(m) for m, p, _ in rows if p == 1]
    off_peak_vals = [float(m) for m, p, _ in rows if p == 0]
    peak_mean = sum(peak_vals) / len(peak_vals) if len(peak_vals) >= 2 else mean_val
    off_peak_mean = sum(off_peak_vals) / len(off_peak_vals) if len(off_peak_vals) >= 2 else mean_val
    distinct_days = len({day_iso for _, _, day_iso in rows})

    return LocationProfile(
        key=key,
        sample_source=sample_source,
        sample_count=count,
        distinct_days=distinct_days,
        mean_minutes=mean_val,
        median_minutes=median_val,
        std_minutes=std_val,
        peak_mean_minutes=peak_mean,
        off_peak_mean_minutes=off_peak_mean,
        lat=lat,
        lng=lng,
    )


def build_feature_vector(expected_arrival: datetime, profile: LocationProfile) -> list[float]:
    """Build the 9-element numeric feature vector matching JS inference bit-for-bit."""
    local = expected_arrival.astimezone(LOCAL_TIME)
    minute_of_day = float(local.hour * 60 + local.minute)
    day_of_week = float(local.weekday())  # 0=Monday .. 6=Sunday
    is_weekend = float(1 if local.weekday() >= 5 else 0)
    peak = 1 if local.hour in PEAK_HOURS else 0
    slot_mean = profile.peak_mean_minutes if peak == 1 else profile.off_peak_mean_minutes

    return [
        minute_of_day,
        day_of_week,
        is_weekend,
        float(peak),
        float(profile.mean_minutes),
        float(profile.median_minutes),
        float(profile.std_minutes),
        float(slot_mean),
        float(math.log1p(profile.sample_count)),
    ]
