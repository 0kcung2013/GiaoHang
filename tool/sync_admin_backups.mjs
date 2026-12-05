// Server-side scheduled task, Node.js 20+.
const ref = process.env.SUPABASE_PROJECT_REF;
const token = process.env.SUPABASE_ACCESS_TOKEN;
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!/^[a-z0-9]{20}$/.test(ref ?? '') || !token || !key) {
  throw new Error('Missing backup inventory configuration');
}
const response = await fetch(
  `https://api.supabase.com/v1/projects/${ref}/database/backups`,
  { headers: { Authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(30000) },
);
if (!response.ok) throw new Error(`Backup inventory HTTP ${response.status}`);
const payload = await response.json();
const backups = payload.backups === null ? [] : payload.backups;
if (!Array.isArray(backups)) throw new Error('Invalid backup inventory');
const inventory = backups.map(({ id, status, inserted_at }) => {
  if (!Number.isSafeInteger(id) || typeof status !== 'string' ||
      !Number.isFinite(Date.parse(inserted_at))) throw new Error('Invalid backup record');
  return { id, status, inserted_at: new Date(inserted_at).toISOString() };
}).sort((a,b) => b.inserted_at.localeCompare(a.inserted_at));
const sync = await fetch(`https://${ref}.supabase.co/rest/v1/rpc/sync_backup_inventory`, {
  method: 'POST',
  headers: { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
  body: JSON.stringify({ p_backups: inventory }),
  signal: AbortSignal.timeout(30000),
});
if (!sync.ok) throw new Error(`Inventory sync HTTP ${sync.status}`);
console.log(`Synchronized ${inventory.length} database backups`);
