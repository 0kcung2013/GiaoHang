import assert from 'node:assert/strict';
import test from 'node:test';
import worker from './worker_after.mjs';

for (const [stage, status, flag] of [
  ['pickup', 'picking_up', 'separatePickupPhoto'],
  ['delivery', 'delivering', 'separateDeliveryPhoto'],
  ['return', 'returning', 'separateReturnPhoto'],
  ['return_signature', 'returning', 'separateReturnSignature'],
]) test(`new ${stage} photos have separate keys and require the assigned stage`, async (t) => {
  let activeStage = true;
  let written = false;
  const env = {
    SUPABASE_URL: 'https://database.test', SUPABASE_ANON_KEY: 'test-key',
    SIGNING_SECRET: 'signing-secret-long-enough-for-tests', ALLOWED_ORIGINS: '',
    MEDIA_BUCKET: {
      async put(key, bytes, options) {
        assert.ok(key.startsWith(`orders/order-1/delivery-proofs/${stage}/photos/`));
        assert.equal(bytes.byteLength, 1);
        assert.equal(options.onlyIf.get('If-None-Match'), '*');
        if (written) return null;
        written = true;
        return {};
      },
    },
  };
  t.mock.method(globalThis, 'fetch', async (input) => {
    const url = new URL(input);
    if (url.pathname === '/auth/v1/user') return Response.json({ id: 'driver-1' });
    assert.equal(url.pathname, '/rest/v1/orders');
    assert.equal(url.searchParams.get('driver_id'), 'eq.driver-1');
    if (url.searchParams.get('status') == null) return Response.json([{ id: 'order-1' }]);
    assert.equal(url.searchParams.get('status'), `eq.${status}`);
    return Response.json(activeStage ? [{ id: 'order-1' }] : []);
  });
  const ticket = (patch = {}) => worker.fetch(new Request('https://gateway.test/v1/media/upload-ticket', {
    method: 'POST',
    headers: { authorization: 'Bearer session-for-test', 'content-type': 'application/json' },
    body: JSON.stringify({
      purpose: 'delivery_proof', contextId: 'order-1', stage,
      [flag]: true, contentType: 'image/png', size: 1,
      extension: 'png', ...patch,
    }),
  }), env);
  const first = await ticket();
  const second = await ticket();
  assert.equal(first.status, 200);
  assert.equal(second.status, 200);
  const firstPhoto = await first.json();
  assert.match(firstPhoto.objectUri, new RegExp(`/${stage}/photos/[^/]+\\.png$`));
  assert.notEqual(firstPhoto.objectUri, (await second.json()).objectUri);
  const upload = () => worker.fetch(new Request(firstPhoto.uploadUrl, {
    method: 'PUT', headers: { 'content-type': 'image/png' }, body: new Uint8Array([1]),
  }), env);
  assert.equal((await upload()).status, 201);
  assert.equal((await upload()).status, 409);
  assert.equal((await ticket({ stage: stage === 'return' ? 'delivery' : 'return' })).status, 400);
  activeStage = false;
  assert.equal((await ticket()).status, 403);
  const legacy = await ticket({ [flag]: undefined });
  assert.equal(legacy.status, stage === 'return_signature' ? 400 : 200);
  if (stage !== 'return_signature') assert.ok((await legacy.json()).objectUri.endsWith(`/${stage}/proof`));
});

for (const visible of [true, false]) {
  test(`risk photo download ${visible ? 'uses unified evidence' : 'respects denied evidence access'}`, async (t) => {
    const calls = [];
    const objectUri = 'r2://media/orders/order-1/risk-evidence/report-1/photo.webp';
    t.mock.method(globalThis, 'fetch', async (input, options) => {
      const url = new URL(input);
      calls.push(url);
      assert.equal(options.headers.authorization, 'Bearer session-for-test');
      if (url.pathname === '/auth/v1/user') return Response.json({ id: 'customer-1' });
      if (url.pathname === '/rest/v1/users') return Response.json([{ role: 'customer' }]);
      assert.equal(url.pathname, '/rest/v1/risk_report_evidence');
      assert.equal(url.searchParams.get('evidence_type'), 'eq.photo');
      assert.equal(url.searchParams.get('storage_path'), `eq.${objectUri}`);
      return Response.json(visible ? [{ id: 'evidence-1' }] : []);
    });
    const response = await worker.fetch(new Request('https://gateway.test/v1/media/download-ticket', {
      method: 'POST',
      headers: { authorization: 'Bearer session-for-test', 'content-type': 'application/json' },
      body: JSON.stringify({ objectUri }),
    }), {
      SUPABASE_URL: 'https://database.test', SUPABASE_ANON_KEY: 'test-key',
      SIGNING_SECRET: 'signing-secret-long-enough-for-tests', ALLOWED_ORIGINS: '',
    });
    assert.equal(response.status, visible ? 200 : 403);
    assert.equal(calls.length, 3);
    if (visible) {
      const download = new URL((await response.json()).downloadUrl);
      assert.equal(download.pathname, '/v1/ticket/download');
      assert.ok(download.searchParams.get('payload'));
      assert.ok(download.searchParams.get('signature'));
    }
  });
}
