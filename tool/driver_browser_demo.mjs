import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { mkdtemp, readFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';

const [address = 'http://127.0.0.1:8789', lat = '10.849230', lng = '106.747293'] =
  process.argv.slice(2);
const url = new URL(address);
const position = { latitude: Number(lat), longitude: Number(lng), accuracy: 10 };

if (url.protocol !== 'http:' || !['localhost', '127.0.0.1'].includes(url.hostname) ||
    url.username || url.password || !lat.trim() || !lng.trim() ||
    !Number.isFinite(position.latitude) || Math.abs(position.latitude) > 90 ||
    !Number.isFinite(position.longitude) || Math.abs(position.longitude) > 180) {
  throw new Error('Usage: node tool/driver_browser_demo.mjs [local driver URL] [latitude] [longitude]');
}

const app = await fetch(url, { signal: AbortSignal.timeout(5000), redirect: 'error' });
if (!app.ok || !(await app.text()).includes('<title>Giao Hàng Tài xế</title>')) {
  throw new Error('The URL must serve the local GiaoHang driver app.');
}

const browser = [
  process.env.DRIVER_DEMO_BROWSER,
  join(process.env.ProgramFiles ?? '', 'Google/Chrome/Application/chrome.exe'),
  join(process.env['ProgramFiles(x86)'] ?? '', 'Microsoft/Edge/Application/msedge.exe'),
  join(process.env.ProgramFiles ?? '', 'Microsoft/Edge/Application/msedge.exe'),
].find((path) => path && existsSync(path));
if (!browser) throw new Error('Set DRIVER_DEMO_BROWSER to the path to Chrome or Edge.');

const profile = await mkdtemp(join(tmpdir(), 'giaohang-driver-demo-'));
const processHandle = spawn(browser, [
  '--remote-debugging-address=127.0.0.1',
  '--remote-debugging-port=0',
  `--user-data-dir=${profile}`,
  '--no-first-run',
  '--no-default-browser-check',
  '--app=about:blank',
], { stdio: 'ignore' });

let socket;
let broadcast;
const requests = new Map();
let nextId = 0;
let stopped = false;

function stop(error) {
  if (stopped) return;
  stopped = true;
  clearInterval(broadcast);
  if (error) {
    console.error('Driver demo:', error.message);
    process.exitCode = 1;
  }
  if (socket?.readyState === WebSocket.OPEN) socket.close();
  for (const { reject, timer } of requests.values()) {
    clearTimeout(timer);
    reject(new Error('Demo browser closed.'));
  }
  requests.clear();
  // Only this invocation's dedicated browser is owned by the demo.
  if (processHandle.exitCode === null) processHandle.kill();
}

function send(method, params = {}) {
  return new Promise((resolve, reject) => {
    const id = ++nextId;
    const timer = setTimeout(() => {
      requests.delete(id);
      reject(new Error(`${method} did not respond.`));
    }, 15000);
    requests.set(id, { resolve, reject, timer });
    socket.send(JSON.stringify({ id, method, params }));
  });
}

processHandle.once('error', stop);
processHandle.once('exit', () => stop());
process.once('SIGINT', () => stop());
process.once('SIGTERM', () => stop());

try {
  let tab;
  for (let attempt = 0; attempt < 50 && !tab && !stopped; attempt++) {
    try {
      const [port] = (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).split(/\r?\n/);
      const response = await fetch(`http://127.0.0.1:${port}/json/list`);
      const targets = await response.json();
      tab = targets.find((target) => target.type === 'page');
    } catch {
      // The dedicated browser may still be starting.
    }
    if (!tab) await delay(200);
  }
  if (!tab) throw new Error('The demo browser did not open.');
  socket = new WebSocket(tab.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    socket.addEventListener('open', resolve, { once: true });
    socket.addEventListener('error', () => reject(new Error('Could not connect to the demo browser.')), { once: true });
  });
  socket.addEventListener('close', () => stop());
  socket.addEventListener('message', ({ data }) => {
    const message = JSON.parse(data);
    const request = requests.get(message.id);
    if (!request) return;
    clearTimeout(request.timer);
    requests.delete(message.id);
    if (message.error) request.reject(new Error(message.error.message));
    else request.resolve(message.result);
  });
  await send('Browser.setPermission', {
    permission: { name: 'geolocation' }, setting: 'granted', origin: url.origin,
  });
  const navigation = await send('Page.navigate', { url: url.href });
  if (navigation.errorText) throw new Error(navigation.errorText);
  await send('Emulation.setGeolocationOverride', position);
  broadcast = setInterval(() => {
    send('Emulation.setGeolocationOverride', position).catch(stop);
  }, 4000);
  const check = await send('Runtime.evaluate', {
    expression: `new Promise((resolve) => {
      const timestamps = new Set();
      const watch = navigator.geolocation.watchPosition((fix) => {
        if (fix.coords.latitude !== ${position.latitude} ||
            fix.coords.longitude !== ${position.longitude} ||
            fix.coords.accuracy !== ${position.accuracy}) return;
        timestamps.add(fix.timestamp);
        if (timestamps.size >= 3) finish(true);
      }, () => {}, { maximumAge: 0 });
      const timer = setTimeout(() => finish(false), 12000);
      function finish(verified) {
        clearTimeout(timer);
        navigator.geolocation.clearWatch(watch);
        resolve(verified);
      }
    })`,
    awaitPromise: true,
    returnByValue: true,
  });
  if (check.result?.value !== true) throw new Error('The demo tab did not receive three GPS samples.');
  console.log(`GPS demo: ${position.latitude}, ${position.longitude} (10 m, every 4 s). Close the browser to stop.`);
} catch (error) {
  stop(error);
}
