import { mkdirSync, writeFileSync } from 'node:fs';

const output = new URL('../../../output/eta_pickup/demo/', import.meta.url);
const driver = [106.655, 10.9005];
const dropoff = [106.7504, 10.84754];
const warehouses = [
  { id: 'warehouse_1', label: 'Kho 1', pickup: [106.701318121305, 10.8909426410856] },
  { id: 'warehouse_2', label: 'Kho 2', pickup: [106.70141, 10.89104] },
];

async function getRoute(first, last) {
  const coordinates = [first, last].map(point => point.join(',')).join(';');
  const url = `https://router.project-osrm.org/route/v1/driving/${coordinates}?overview=full&geometries=geojson&steps=false`;
  const response = await fetch(url, {
    headers: { 'User-Agent': 'GiaoHang thesis offline demo/1.0' },
    signal: AbortSignal.timeout(18_000),
  });
  if (!response.ok) throw new Error(`OSRM HTTP ${response.status}`);
  const body = await response.json();
  if (body.code !== 'Ok') throw new Error(`OSRM ${body.code}`);
  const route = body.routes[0];
  return { distance_meters: route.distance, osrm_seconds: route.duration, points: route.geometry.coordinates };
}

const scenarios = [];
for (const warehouse of warehouses) {
  const approach = await getRoute(driver, warehouse.pickup);
  const delivery = await getRoute(warehouse.pickup, dropoff);
  scenarios.push({ ...warehouse, driver, dropoff, routes: { approach, delivery } });
}
mkdirSync(output, { recursive: true });
writeFileSync(new URL('routes.json', output), JSON.stringify(scenarios), 'utf8');
