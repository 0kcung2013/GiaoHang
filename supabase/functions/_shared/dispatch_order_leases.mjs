const CLAIM = `
local claimed = {}
for i, key in ipairs(KEYS) do
  if redis.call('SET', key, ARGV[1], 'NX', 'EX', 55) then
    table.insert(claimed, i)
  end
end
return claimed`;

const RELEASE = `
for _, key in ipairs(KEYS) do
  if redis.call('GET', key) == ARGV[1] then redis.call('DEL', key) end
end
return 1`;

export async function withDispatchOrderLeases(redis, jobs, action) {
  if (!jobs.length) return action([], async () => {});
  const token = crypto.randomUUID();
  const keys = jobs.map(job => 'road:dispatch:order:' + job.id);
  const claimed = await redis(['EVAL', CLAIM, keys.length, ...keys, token]);
  const owned = claimed.map(index => jobs[Number(index) - 1]);
  const ownedKeys = owned.map(job => 'road:dispatch:order:' + job.id);
  const assertOwner = async orderId => {
    if (await redis(['GET', 'road:dispatch:order:' + orderId]) !== token) {
      throw new Error('ROAD_DISPATCH_LEASE_LOST');
    }
  };
  try {
    return await action(owned, assertOwner);
  } finally {
    if (ownedKeys.length) {
      try { await redis(['EVAL', RELEASE, ownedKeys.length, ...ownedKeys, token]); }
      catch { /* TTL releases claims after a Redis outage or worker termination. */ }
    }
  }
}
