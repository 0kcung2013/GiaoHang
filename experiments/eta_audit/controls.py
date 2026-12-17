"""Kiểm toán ETA 17/12/2026: đối chứng trên 160 trường hợp OSRM lưu sẵn.

Chỉ đọc output/eta_simulation, chỉ ghi output/eta_audit_2026_12_17. Không huấn luyện
lại hay thay mô hình đang chạy. Chạy sau replay_segment_eta.mjs.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'experiments/eta_simulation'))
from simulator import expected_seconds  # noqa: E402

SRC = ROOT / 'output/eta_simulation'
OUT = ROOT / 'output/eta_audit_2026_12_17'
NAMES = ['road_class', 'bend', 'junction', 'signal', 'peak', 'weekend', 'road_variation', 'turn_intensity']
SEED = 20261217


def formula(x, floor=15.0):
    """Bản sao expected() của train_segment_speed.py, tham số hóa ngưỡng dưới."""
    kind, bend, junction, signal, peak, weekend, variation, turn = np.asarray(x, float).T
    base = np.select([kind == 0, kind == 1], [23., 37.5], default=48.)
    spread = np.select([kind == 0, kind == 1], [4., 5.], default=4.)
    reduction = np.select([kind == 0, kind == 1], [6., 9.], default=13.)
    cruise = np.clip(base + (variation-.5)*spread - peak*reduction - 6*bend - 1.2*junction - 2.5*signal, floor, 50)
    corner = np.select([kind == 0, kind == 1], [16.5, 18.5], default=20.5) + (variation-.5)*2 - 1.5*peak
    return np.clip(cruise - turn*(cruise-np.minimum(cruise, corner)), floor, 50)


def main():
    cases = pd.read_csv(SRC/'osrm_predictions.csv')
    replay = json.loads((OUT/'replay_profiles.json').read_text())
    assert len(cases) == len(replay) == 160
    roads = pd.read_csv(SRC/'segment_ai/training_speeds.csv')
    split = dict(zip(roads.road_id, roads.split))

    # Tham chiếu phải đúng simulator.py v1 (giá trị kỳ vọng, không nhiễu).
    for i, r in cases.iterrows():
        assert abs(expected_seconds(r) - r.simulated_travel_s) < 1e-6
        p = replay[i]
        assert (p['route_id'], p['departure_at']) == (r.route_id, r.departure_at)
        assert abs(p['osrm_s'] - r.baseline_s) < 1e-9

    # Trùng cạnh (không phân biệt chiều) với tập huấn luyện/xác thực.
    overlap = {}
    for name in cases.route_id.unique():
        nodes = json.loads((SRC/'osrm_routes'/f'{name}.json').read_text())['routes'][0]['legs'][0]['annotation']['nodes']
        keys = {f'{min(a, b)}:{max(a, b)}' for a, b in zip(nodes, nodes[1:])}
        overlap[name] = sum(split.get(k) in ('train', 'validation') for k in keys)
    cases['overlap_edges'] = cases.route_id.map(overlap)

    meters = [np.array([q[0] for q in p['parts']]) for p in replay]
    speeds = [np.array([q[1] for q in p['parts']]) for p in replay]
    feats = [np.array([q[2:] for q in p['parts']]) for p in replay]
    total = lambda v: np.array([float(np.sum(m*3.6/s)) for m, s in zip(meters, v)])

    # Đối chứng "bảng tra": trung bình nhãn huấn luyện theo nhóm đường × bậc cao điểm.
    train = roads[roads.split == 'train'].copy()
    train['peak_bin'] = (train.peak*10).round().astype(int)
    table = train.groupby(['road_class', 'peak_bin']).speed_kmh.mean()
    class_mean = train.groupby('road_class').speed_kmh.mean()
    lookup = [np.array([table.get((int(f[0]), int(round(f[4]*10))), class_mean[int(f[0])]) for f in fs]) for fs in feats]

    cases['osrm'] = cases.baseline_s
    cases['const25'] = cases.distance_km*144
    cases['segment_lgbm'] = total(speeds)
    cases['segment_formula'] = total([formula(f) for f in feats])
    cases['segment_formula_nofloor'] = total([formula(f, floor=1.0) for f in feats])
    cases['lookup_class_peak'] = total(lookup)
    cases['old_direct_v1'] = cases.predicted_travel_s
    # OSRM × hệ số theo khung giờ, hiệu chỉnh leave-one-route-out trên 39 tuyến còn lại.
    cases['slot'] = cases.departure_at.str.slice(5, 16)
    ratio = cases.simulated_travel_s/cases.baseline_s
    cases['osrm_x_slot_loro'] = [r.baseline_s*ratio[(cases.slot == r.slot) & (cases.route_id != r.route_id)].median()
                                 for _, r in cases.iterrows()]
    cases['ref_speed_kmh'] = cases.distance_km*3600/cases.simulated_travel_s
    cases['ref_over_osrm'] = ratio
    cases['lgbm_vs_formula_abs_s'] = (cases.segment_lgbm-cases.segment_formula).abs()

    methods = ['osrm', 'const25', 'segment_lgbm', 'segment_formula', 'segment_formula_nofloor',
               'lookup_class_peak', 'osrm_x_slot_loro', 'old_direct_v1']
    rng = np.random.default_rng(SEED)

    def summarize(g):
        res = {'routes': g.route_id.nunique(), 'cases': len(g), 'mean_km': g.distance_km.mean(),
               'ref_below_15kmh': int((g.ref_speed_kmh < 15).sum())}
        osrm_err = (g.osrm-g.simulated_travel_s).abs()
        for m in methods:
            e = g[m]-g.simulated_travel_s
            res[f'{m}_mae_s'] = e.abs().mean()
            res[f'{m}_bias_s'] = e.mean()
            res[f'{m}_vs_osrm_pct'] = 100*(e.abs().mean()/osrm_err.mean()-1)
        # Khoảng bootstrap theo tuyến cho chênh MAE (LightGBM theo đoạn − OSRM).
        d = ((g.segment_lgbm-g.simulated_travel_s).abs()-osrm_err).groupby(g.route_id).mean().to_numpy()
        boot = rng.choice(d, (10000, len(d))).mean(axis=1)
        res['lgbm_minus_osrm_mae_s'] = d.mean()
        res['ci95_lo'], res['ci95_hi'] = np.quantile(boot, [.025, .975])
        return res

    groups = {'all_40': cases, 'v4_11_no_overlap': cases[cases.overlap_edges == 0],
              'other_29': cases[cases.overlap_edges > 0]}
    for key, g in cases.groupby(pd.cut(cases.distance_km, [0, 1, 3, 5, 10, 100]), observed=True):
        groups[f'len_{key}'] = g
    for key, g in cases.groupby('slot'):
        groups[f'slot_{key}'] = g
    report = pd.DataFrame({k: summarize(g) for k, g in groups.items()}).T
    OUT.mkdir(parents=True, exist_ok=True)
    report.to_csv(OUT/'controls_summary.csv')
    cases.drop(columns=[c for c in cases.columns if c.startswith(('hour_', 'start_', 'end_'))]).to_csv(OUT/'controls_cases.csv', index=False)

    # Thống kê phụ trợ.
    noise_floor = .35*math.sqrt(2/math.pi)
    test = pd.read_csv(SRC/'segment_ai/test_predictions.csv')
    extra = {
        'speed_label_noise_expected_mae_kmh': noise_floor,
        'stored_test_mae_kmh': float((test.predicted_speed_kmh-test.speed_kmh).abs().mean()),
        'test_mae_vs_noise_free_formula_kmh': float((test.predicted_speed_kmh-formula(test[NAMES].to_numpy())).abs().mean()),
        'lgbm_vs_formula_route_mae_s': float(cases.lgbm_vs_formula_abs_s.mean()),
        'lgbm_vs_formula_route_max_s': float(cases.lgbm_vs_formula_abs_s.max()),
        'ref_over_osrm_min': float(ratio.min()), 'ref_over_osrm_max': float(ratio.max()),
        'osrm_underestimates_cases': int((cases.osrm < cases.simulated_travel_s).sum()),
        'segment_underestimates_cases': int((cases.segment_lgbm < cases.simulated_travel_s).sum()),
        'ref_below_15kmh_cases': int((cases.ref_speed_kmh < 15).sum()),
        'segment_pred_route_speed_min_kmh': float((cases.distance_km*3600/cases.segment_lgbm).min()),
        'routes_overlap_zero': int((pd.Series(overlap) == 0).sum()),
        'turn_intensity_train_share_zero': float((train.turn_intensity == 0).mean()),
        'turn_intensity_deploy_share_zero_by_m': float(sum(m[f[:, 7] == 0].sum() for m, f in zip(meters, feats))/sum(m.sum() for m in meters)),
        'road_class_deploy_share_by_m': {int(k): float(sum(m[f[:, 0] == k].sum() for m, f in zip(meters, feats))/sum(m.sum() for m in meters)) for k in (0, 1, 2)},
        'road_class_train_share': train.road_class.value_counts(normalize=True).sort_index().to_dict(),
    }
    (OUT/'controls_extra.json').write_text(json.dumps(extra, indent=2, default=float), encoding='utf-8')
    cols = ['routes', 'cases', 'mean_km', 'ref_below_15kmh'] + [f'{m}_mae_s' for m in methods] + ['lgbm_minus_osrm_mae_s', 'ci95_lo', 'ci95_hi']
    with pd.option_context('display.width', 250, 'display.max_columns', 40):
        print(report[cols].astype(float).round(2).to_string())
        print(report[[f'{m}_bias_s' for m in methods]].astype(float).round(1).to_string())
    print(json.dumps(extra, indent=2, default=float))


if __name__ == '__main__':
    main()
