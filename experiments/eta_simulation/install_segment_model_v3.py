"""Install the accepted v3 segment model; road context and OSM index are unchanged.

Copies model + parity fixture into the Flutter package, regenerates the Edge
runtime copies from experiments/eta_simulation/runtime and swaps only the
model metadata inside delivery_eta_sim_data.mjs. Deploying the two Edge
Functions is a separate, approved step.
"""
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'output/eta_simulation/segment_v3'
NAMES = {'features.mjs': 'delivery_eta_sim_features.mjs', 'model.mjs': 'delivery_eta_sim_model.mjs',
         'profile.mjs': 'delivery_eta_sim_profile.mjs', 'segment_speeds.mjs': 'delivery_eta_sim_segment_speeds.mjs',
         'speed_features.mjs': 'delivery_eta_sim_speed_features.mjs',
         'junction_speeds.mjs': 'delivery_eta_sim_junction_speeds.mjs',
         'turn_features.mjs': 'delivery_eta_sim_turn_features.mjs',
         'stop_features.mjs': 'delivery_eta_sim_stop_features.mjs'}


def main():
    report = json.loads((OUT/'benchmark.json').read_text())
    if report['accepted'] is not True:
        raise ValueError('UNVERIFIED_SEGMENT_MODEL')
    assets = ROOT/'packages/giaohang_mobile/assets/ml'
    shutil.copyfile(OUT/'model.json', assets/'eta_simulation_model.json')
    shutil.copyfile(OUT/'parity_vectors.json', ROOT/'packages/giaohang_mobile/test/fixtures/eta_simulation_vectors.json')
    shared = ROOT/'supabase/functions/_shared'
    for original, target in NAMES.items():
        source = (Path(__file__).parent/'runtime'/original).read_text(encoding='utf-8')
        for before, after in NAMES.items():
            source = source.replace(f"'./{before}'", f"'./{after}'")
        (shared/target).write_text(source, encoding='utf-8')
    data = shared/'delivery_eta_sim_data.mjs'
    lines = data.read_text(encoding='utf-8').split('\n')
    index = [i for i, line in enumerate(lines) if line.startswith('export const modelMetadata=')]
    if len(index) != 1:
        raise ValueError('MODEL_METADATA_LINE_NOT_FOUND')
    metadata = (OUT/'model.json').read_text(encoding='utf-8')
    lines[index[0]] = 'export const modelMetadata=' + json.dumps(json.loads(metadata), ensure_ascii=False, separators=(',', ':')) + ';'
    lines[0] = '// LightGBM trained on synthetic effective segment speeds (stop time included) and public OSM roads.'
    data.write_text('\n'.join(lines), encoding='utf-8')
    print(json.dumps({'model_bytes': (OUT/'model.json').stat().st_size, 'trees': json.loads(metadata)['trees'],
                      'edge_files': len(NAMES)+1}))


if __name__ == '__main__':
    main()
