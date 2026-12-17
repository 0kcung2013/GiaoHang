"""Độ nhạy: kết luận "theo đoạn so với OSRM" thay đổi thế nào khi đổi hệ số giả định
của simulator.py (bộ tạo thời gian tham chiếu). Dự đoán giữ nguyên; chỉ đổi tham chiếu.
Chạy sau controls.py. Chỉ ghi output/eta_audit_2026_12_17/reference_sensitivity.csv."""
import itertools
import math
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'output/eta_audit_2026_12_17'


def reference(f, cruise_peak=1.0, stops=1.0, weekend=.48):
    peak = max(math.exp(-.5*((f.hour-7.8)/1.05)**2), math.exp(-.5*((f.hour-17.5)/1.25)**2)) * (weekend if f.weekend else 1.0)
    m = f.minor_road_share
    cruising = f.baseline_minutes*60*(.98 + .10*m + cruise_peak*peak*(.35 + .35*m))
    extra = (f.turns_per_km*f.distance_km*(1.8+2.2*peak) + min(16, f.signal_density)*f.distance_km*(1.2+2.5*peak)
             + min(70, f.junction_density)*f.distance_km*(.07+.13*peak))
    return cruising + stops*extra


cases = pd.read_csv(OUT/'controls_cases.csv')
rows = []
for cp, st, wk in itertools.product([0, .5, 1, 1.5], [0, .5, 1, 1.5], [.48, .65, 1.0]):
    ref = cases.apply(lambda f: reference(f, cp, st, wk), axis=1)
    out = {'cruise_peak_scale': cp, 'stop_penalty_scale': st, 'weekend_factor': wk}
    for name, mask in {'all_40': cases.overlap_edges >= 0, 'v4_11': cases.overlap_edges == 0}.items():
        o = (cases.osrm[mask]-ref[mask]).abs().mean()
        s = (cases.segment_lgbm[mask]-ref[mask]).abs().mean()
        out[f'{name}_osrm_mae_s'], out[f'{name}_segment_mae_s'] = o, s
        out[f'{name}_segment_vs_osrm_pct'] = 100*(s/o-1)
    rows.append(out)
table = pd.DataFrame(rows)
table.to_csv(OUT/'reference_sensitivity.csv', index=False)
print(table.round(2).to_string())
print('range all_40 %:', table.all_40_segment_vs_osrm_pct.min().round(1), table.all_40_segment_vs_osrm_pct.max().round(1))
print('range v4_11 %:', table.v4_11_segment_vs_osrm_pct.min().round(1), table.v4_11_segment_vs_osrm_pct.max().round(1))
