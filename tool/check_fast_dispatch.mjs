import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const tests = [
  'supabase/functions/dispatch-road-orders/index_test.mjs',
  'supabase/functions/_shared/dispatch_batch_test.mjs',
  'supabase/functions/_shared/dispatch_performance_test.mjs',
  'supabase/functions/_shared/road_distance_test.mjs',
  'supabase/functions/_shared/road_redis_test.mjs',
  'supabase/functions/_shared/destination_dispatch_test.mjs',
];
const result = spawnSync(process.execPath, ['--test', ...tests], {cwd: root, stdio: 'inherit'});
if (result.error) throw result.error;
process.exitCode = result.status ?? 1;
