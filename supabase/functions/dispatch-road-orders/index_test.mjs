import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';

const orderId = '11111111-1111-4111-8111-111111111111';

test('HTTP entry point forwards the target, authenticates work and exposes batch metrics', async () => {
  const calls = [];
  let handler;
  const originalDeno = globalThis.Deno;
  globalThis.Deno = {env: {get: () => 'fixture'}, serve: callback => {handler = callback;}};
  globalThis.__dispatchTestClient = () => ({rpc: async (name, params) => {
    calls.push({name, params});
    return {data: [], error: null};
  }});
  try {
    const url = new URL('./index.ts', import.meta.url);
    let source = stripTypeScriptTypes(await readFile(url, 'utf8'));
    source = source.replace(/import \{ createClient \} from '[^']+';/,
      'const createClient = globalThis.__dispatchTestClient;');
    source = source.replace(/from '(\.\.[^']+)'/g, (_, path) => `from '${new URL(path, url).href}'`);
    await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

    assert.equal((await handler(new Request('https://fixture/', {method: 'GET'}))).status, 405);
    assert.equal((await handler(new Request('https://fixture/', {method: 'POST', body: '{}'}))).status, 401);
    const request = body => new Request('https://fixture/', {method: 'POST',
      headers: {'x-road-dispatch-secret': 'fixture'}, body: JSON.stringify(body)});
    assert.equal((await handler(request({order_id: 'invalid'}))).status, 400);
    assert.equal(calls.length, 0);
    const response = await handler(request({order_id: orderId}));
    assert.equal(response.status, 200);
    assert.deepEqual(calls, [{name: 'road_dispatch_batch', params: {p_secret: 'fixture', p_order_id: orderId}}]);
    assert.equal((await response.json()).offered, 0);
    assert.equal((await handler(request({}))).status, 200);
    assert.equal(calls[1].params.p_order_id, null);
  } finally {
    globalThis.Deno = originalDeno;
    delete globalThis.__dispatchTestClient;
  }
});
