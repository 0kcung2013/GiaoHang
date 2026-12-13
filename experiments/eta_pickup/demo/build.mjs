import { readFileSync, writeFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const path = relative => fileURLToPath(new URL(relative, import.meta.url));
const read = relative => readFileSync(path(relative), 'utf8');
const json = relative => JSON.parse(read(relative));
const output = '../../../output/eta_pickup/demo/';
const { build } = await import('../../../output/eta_pickup/demo_tools/node_modules/esbuild/lib/main.js');

execFileSync('python', [
  path('./map_roads.py'), path(output + 'routes.json'),
  path('../../../output/eta_simulation/graph.pkl'), path(output + 'map.json'),
]);
const payload = {
  scenarios: json(output + 'routes.json'),
  map: json(output + 'map.json'),
  pickup: json('../../../output/eta_pickup/model.json'),
  travel: json('../../../output/eta_pickup/travel_model.json'),
  travelBenchmark: json('../../../output/eta_pickup/travel_benchmark.json'),
  pickupBenchmark: json('../../../output/eta_pickup/benchmark.json'),
};

const bundle = await build({
  entryPoints: [path('./screen.mjs')], bundle: true, format: 'iife', platform: 'browser',
  charset: 'utf8', minify: true, write: false,
  alias: {
    'node:zlib': path('../../../output/eta_pickup/demo_tools/node_modules/fflate/esm/browser.js'),
  },
});
const escapedScript = content => content.replace(/<\/script/gi, '<\\/script');
const html = read('./screen.html')
  .replace('<!-- DEMO_DATA -->', () => escapedScript(JSON.stringify(payload)))
  .replace('<!-- DEMO_SCRIPT -->', () => escapedScript(bundle.outputFiles[0].text));
writeFileSync(path(output + 'GiaoHang-ETA-demo.html'), html, 'utf8');
console.log(path(output + 'GiaoHang-ETA-demo.html'));
