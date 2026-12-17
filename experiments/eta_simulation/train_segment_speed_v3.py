"""v3: LightGBM learns effective trip speed per segment, stop time included.

Labels stay synthetic. On top of the v2 cruise speed, each segment gets the
expected (average) wait of the stop it approaches: traffic signal, junction
without signal, and the start/end of the leg. The wait is spread over an
approach zone, more of it closer to the stop, so that summing distance/speed
over the zone adds exactly that wait. Assumed parameters: docs/proposals/
eta_effective_speed_v3.md. v2 (train_segment_speed.py) stays reproducible.
"""
import base64
import json
import math
import struct
import subprocess
import sys
from pathlib import Path

import joblib
import lightgbm as lgb
import numpy as np
import pandas as pd

from export import flatten

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'output/eta_simulation/segment_v3'
NAMES = ['road_class', 'bend', 'junction', 'signal', 'peak', 'weekend', 'road_variation', 'turn_intensity',
         'signal_proximity', 'junction_proximity', 'endpoint_proximity']
VERSION = 'hcm_synthetic_segment_speed_v3'
LOW, HIGH, NOISE = 5., 50., .35
# (off-peak wait s, peak wait s, approach zone m), matching runtime/stop_features.mjs.
STOPS = {'signal': (12., 30., 60.), 'junction': (2., 5., 30.), 'endpoint': (12., 12., 80.)}
SAMPLES_PER_ROUTE, SECTIONS_PER_SAMPLE = 6, 30


def clock(hour, weekend):
    return round(max(math.exp(-.5*((hour-7.8)/1.05)**2), math.exp(-.5*((hour-17.5)/1.25)**2)) * (.65 if weekend else 1), 6)


def cruise_speed(x):
    """v2 moving speed without its fixed signal/junction deductions."""
    kind, bend, _, _, peak, _, variation, turn = np.asarray(x, dtype=float)[:, :8].T
    base = np.select([kind == 0, kind == 1], [23., 37.5], default=48.)
    spread = np.select([kind == 0, kind == 1], [4., 5.], default=4.)
    reduction = np.select([kind == 0, kind == 1], [6., 9.], default=13.)
    cruise = np.clip(base + (variation-.5)*spread - peak*reduction - 6*bend, 8, 50)
    corner = np.select([kind == 0, kind == 1], [16.5, 18.5], default=20.5) + (variation-.5)*2 - 1.5*peak
    return cruise - turn*(cruise-np.minimum(cruise, corner))


def stop_seconds_per_meter(x, stops=STOPS):
    """Expected wait spread over the zone: weight 0.5 at its edge, 1.5 at the stop."""
    x = np.asarray(x, dtype=float)
    peak, extra = x[:, 4], np.zeros(len(x))
    for column, name in zip([8, 9, 10], ['signal', 'junction', 'endpoint']):
        off, on, zone = stops[name]
        p = x[:, column]
        extra += np.where(p > 0, (.5+p)*(off+peak*(on-off))/zone, 0)
    return extra


def expected(x, stops=STOPS):
    seconds = 3.6/cruise_speed(x) + stop_seconds_per_meter(x, stops)
    return np.clip(3.6/seconds, LOW, HIGH)


def metrics(actual, predicted):
    error = np.abs(actual - predicted)
    return {'mae_kmh': float(error.mean()), 'p90_error_kmh': float(np.quantile(error, .9)),
            'max_error_kmh': float(error.max())}


def route_edges(record):
    ids = record['route']['legs'][0]['annotation']['nodes']
    return {tuple(sorted((a, b))) for a, b in zip(ids, ids[1:])}


def route_seconds(vectors, meters, speeds):
    return float(np.sum(np.asarray(meters)*3.6/np.asarray(speeds)))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    routes = json.loads((ROOT/'output/eta_simulation/routes.json').read_text())
    rng = np.random.default_rng(20261013)
    # The same 80 reserved routes as v2, so the two versions compare on equal ground.
    reserved = [routes[i] for i in rng.choice(len(routes), 80, replace=False)]
    (OUT/'reserved_ids.json').write_text(json.dumps([r['route_id'] for r in reserved]))
    subprocess.run(['node', str(Path(__file__).with_name('export_speed_route_features_v3.mjs')), str(OUT)],
                   cwd=ROOT, check=True)
    held_edges = set().union(*(route_edges(r) for r in reserved))
    shares = {r['route_id'] for r in routes if route_edges(r) & held_edges}
    rng = np.random.default_rng(20261218)
    route_sections = [r for r in json.loads((OUT/'route_sections.json').read_text()) if r['route_id'] not in shares]
    # Split by 0.01-degree start cell so neighbouring routes stay in one split.
    cells = sorted({(math.floor(r['start'][0]/.01), math.floor(r['start'][1]/.01)) for r in route_sections})
    draw = rng.random(len(cells))
    split_of = {cell: 'train' if u < .7 else 'validation' if u < .85 else 'test' for cell, u in zip(cells, draw)}
    rows = []
    for record in route_sections:
        split = split_of[(math.floor(record['start'][0]/.01), math.floor(record['start'][1]/.01))]
        sections = record['sections']
        for sample in range(SAMPLES_PER_ROUTE):
            hour = float(rng.integers(0, 96))/4
            weekend = int(rng.random() < 2/7)
            picks = rng.choice(len(sections), min(SECTIONS_PER_SAMPLE, len(sections)), replace=False)
            for i in picks:
                f = sections[i]['features']
                vector = [*f[:4], clock(hour, weekend), weekend, *f[6:]]
                rows.append({'route_id': record['route_id'], 'split': split, 'meters': sections[i]['meters'],
                             **dict(zip(NAMES, vector))})
    frame = pd.DataFrame(rows)
    clean = expected(frame[NAMES].to_numpy())
    frame['expected_speed_kmh'] = clean
    frame['speed_kmh'] = np.clip(clean + rng.normal(0, NOISE, len(frame)), LOW, HIGH)
    frame['label_source'] = 'synthetic'
    frame.to_csv(OUT/'training_speeds.csv', index=False)
    train, val, test = [frame[frame.split.eq(name)] for name in ['train', 'validation', 'test']]
    assert set(train.route_id).isdisjoint(val.route_id) and set(train.route_id).isdisjoint(test.route_id)
    candidates, winner, best = [], None, math.inf
    for leaves, depth in [(15, 5), (31, 6)]:
        model = lgb.LGBMRegressor(n_estimators=360, learning_rate=.06, num_leaves=leaves,
              max_depth=depth, min_child_samples=40, reg_lambda=1, random_state=20261013,
              n_jobs=4, deterministic=True, force_col_wise=True, verbosity=-1)
        model.fit(train[NAMES], train.speed_kmh, eval_set=[(val[NAMES], val.speed_kmh)],
                  eval_metric='l1', callbacks=[lgb.early_stopping(35, verbose=False)])
        score = metrics(val.speed_kmh.to_numpy(), np.clip(model.predict(val[NAMES]), LOW, HIGH))
        candidates.append({'leaves': leaves, 'trees': model.best_iteration_ or 360, 'validation': score})
        if score['mae_kmh'] < best:
            winner, best = model, score['mae_kmh']
        print(json.dumps(candidates[-1]), flush=True)
    joblib.dump(winner, OUT/'model.joblib')
    trees = winner.booster_.dump_model()['tree_info']
    payload = bytearray(b'ETA1') + struct.pack('<H', len(trees))
    for tree in trees:
        flat = []
        flatten(tree['tree_structure'], flat)
        payload += struct.pack('<H', len(flat))
        for node in flat:
            payload += struct.pack('<hdhhB', *node)
    metadata = {'version': VERSION, 'target': 'segment_speed_kmh', 'feature_names': NAMES,
                'payload': base64.b64encode(payload).decode(), 'trees': len(trees),
                'minimum_speed_kmh': LOW, 'maximum_speed_kmh': HIGH,
                'speed_meaning': 'effective trip speed, expected stop time included',
                'is_synthetic': True, 'uses_realtime_traffic': False,
                'dataset_label': 'AI · ETA mô phỏng TP.HCM',
                'dataset_scope': 'LightGBM dự đoán vận tốc hành trình từng đoạn (gồm thời gian dừng) từ dữ liệu giao thông mô phỏng'}
    (OUT/'model.json').write_text(json.dumps(metadata, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')

    # Test set read once, after the model was chosen on validation.
    test_prediction = np.clip(winner.predict(test[NAMES]), LOW, HIGH)
    test.assign(predicted_speed_kmh=test_prediction).to_csv(OUT/'test_predictions.csv', index=False)
    noise_floor = metrics(test.speed_kmh.to_numpy(), test.expected_speed_kmh.to_numpy())
    test_vs_clean = metrics(test.expected_speed_kmh.to_numpy(), test_prediction)

    # Complete reserved routes: predicted route time vs noise-free formula time.
    route_rows = []
    for record in json.loads((OUT/'held_out_route_features.json').read_text()):
        meters = [s['meters'] for s in record['sections']]
        vectors = np.asarray([s['features'] for s in record['sections']], dtype=float)
        predicted = np.round(np.clip(winner.predict(pd.DataFrame(vectors, columns=NAMES)), LOW, HIGH), 1)
        actual_seconds = route_seconds(vectors, meters, expected(vectors))
        moving_seconds = float(np.sum(np.asarray(meters)*3.6/np.clip(cruise_speed(vectors), LOW, HIGH)))
        total = float(np.sum(meters))
        route_rows.append({'route_id': record['route_id'], 'hour': record['hour'], 'distance_meters': total,
            'signals': int(np.sum(np.diff(np.r_[0, vectors[:, 8] > 0].astype(int)) == 1)),
            'actual_seconds': actual_seconds, 'predicted_seconds': route_seconds(vectors, meters, predicted),
            'moving_only_seconds': moving_seconds,
            'stop_share': 1-moving_seconds/actual_seconds,
            'route_avg_speed_kmh': total*3.6/actual_seconds})
    audit = pd.DataFrame(route_rows)
    audit.to_csv(OUT/'held_out_routes.csv', index=False)
    relative = np.abs(audit.predicted_seconds-audit.actual_seconds)/audit.actual_seconds

    # Sensitivity of the formula (the model reproduces it): each assumed wait +-50%.
    # Zone length only redistributes the same wait along the approach.
    held = json.loads((OUT/'held_out_route_features.json').read_text())
    def total_seconds(stops):
        return sum(route_seconds(None, [s['meters'] for s in c['sections']],
                   expected(np.asarray([s['features'] for s in c['sections']], dtype=float), stops)) for c in held)
    base_total = total_seconds(STOPS)
    sensitivity = []
    for name in STOPS:
        for factor in (.5, 1.5):
                changed = {k: list(v) for k, v in STOPS.items()}
                changed[name][0] *= factor
                changed[name][1] *= factor
                sensitivity.append({'stop': name, 'wait_factor': factor,
                    'total_time_change': total_seconds({k: tuple(v) for k, v in changed.items()})/base_total-1})
    pd.DataFrame(sensitivity).to_csv(OUT/'sensitivity.csv', index=False)

    # Plausibility tables (descriptive, never tuned toward a target).
    bucket = pd.cut(audit.distance_meters, [0, 1000, 2000, 5000, 10000, 30000],
                    labels=['<1km', '1-2km', '2-5km', '5-10km', '>=10km'])
    by_length = audit.groupby([bucket, 'hour'], observed=True).agg(
        cases=('route_id', 'size'), avg_speed_kmh=('route_avg_speed_kmh', 'mean'),
        stop_share=('stop_share', 'mean')).reset_index()
    by_length.to_csv(OUT/'plausibility_by_length.csv', index=False)
    by_class = test.assign(peak_bucket=np.where(test.peak > .5, 'peak', 'off_peak'),
                           in_stop_zone=(test[['signal_proximity', 'junction_proximity', 'endpoint_proximity']] > 0).any(axis=1)
                           ).groupby(['road_class', 'peak_bucket', 'in_stop_zone']).expected_speed_kmh.agg(['size', 'mean']).reset_index()
    by_class.to_csv(OUT/'plausibility_by_class.csv', index=False)

    route_report = {'routes': 80, 'cases': len(audit), 'routes_sharing_reserved_edges_dropped': len(shares),
        'eta_mae_seconds': float(np.abs(audit.predicted_seconds-audit.actual_seconds).mean()),
        'eta_mape': float(relative.mean()), 'eta_p90_relative_error': float(np.quantile(relative, .9)),
        'mean_stop_share': float(audit.stop_share.mean())}
    report = {'model_version': VERSION, 'label_source': 'synthetic', 'features': NAMES,
        'stop_parameters': {k: {'off_peak_seconds': v[0], 'peak_seconds': v[1], 'zone_meters': v[2]} for k, v in STOPS.items()},
        'speed_bounds_kmh': [LOW, HIGH], 'label_noise_sd_kmh': NOISE,
        'selection': 'validation MAE; split by 0.01-degree start cell; 80 reserved routes and every route sharing an edge with them excluded',
        'split': {name: {'rows': len(part), 'routes': int(part.route_id.nunique())} for name, part in zip(['train', 'validation', 'test'], [train, val, test])},
        'candidates': candidates, 'test_speed': metrics(test.speed_kmh.to_numpy(), test_prediction),
        'test_noise_floor': noise_floor, 'test_vs_noise_free': test_vs_clean,
        'held_out_routes': route_report,
        'limitations': 'Accuracy against synthetic labels with assumed stop times, not measured real traffic'}
    report['acceptance'] = {'test_mae_limit_kmh': noise_floor['mae_kmh']+.10, 'route_p90_limit': .03}
    report['accepted'] = (report['test_speed']['mae_kmh'] <= report['acceptance']['test_mae_limit_kmh']
                          and route_report['eta_p90_relative_error'] <= .03)
    (OUT/'benchmark.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    vectors = test[NAMES].sample(1000, random_state=13).to_numpy()
    (OUT/'parity_vectors.json').write_text(json.dumps([{'features': v.tolist(), 'expected_speed_kmh': float(s)}
          for v, s in zip(vectors, winner.predict(vectors))]), encoding='utf-8')
    pd.DataFrame({'feature': NAMES, 'gain': winner.booster_.feature_importance(importance_type='gain')}).to_csv(OUT/'feature_importance.csv', index=False)
    print(json.dumps(report, indent=2), flush=True)
    if not report['accepted']:
        sys.exit('SYNTHETIC_BENCHMARK_FAILED')


if __name__ == '__main__':
    main()
