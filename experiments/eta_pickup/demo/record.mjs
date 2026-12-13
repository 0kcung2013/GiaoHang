import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { chromium } from '../../../output/eta_pickup/demo_tools/node_modules/playwright-core/index.mjs';

const output = new URL('../../../output/eta_pickup/demo/', import.meta.url);
const file = name => fileURLToPath(new URL(name, output));
const executablePath = [
  process.env.BROWSER_EXECUTABLE,
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
].find(path => path && existsSync(path));
const browser = await chromium.launch({ headless: true, executablePath });
const url = new URL('GiaoHang-ETA-demo.html', output).href;
const viewport = { width: 1600, height: 900 };

try {
  const context = await browser.newContext({
    viewport, locale: 'vi-VN', recordVideo: { dir: file('recording'), size: viewport },
  });
  const page = await context.newPage();
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));
  await page.goto(url);
  const ready = page.locator('#results[data-rendered=true]');
  await ready.waitFor();
  const snapshot = async () => JSON.parse(await ready.getAttribute('data-calculation'));

  const scene = async (step, text, milliseconds) => {
    await page.evaluate(({ step, text }) => {
      document.body.dataset.recording = 'true';
      document.body.dataset.step = step;
      const caption = document.getElementById('video-caption');
      caption.textContent = text;
      caption.hidden = false;
    }, { step, text });
    await page.waitForTimeout(milliseconds);
  };

  const first = await snapshot();
  assert.equal(first.pickup_minutes, 3);
  assert.ok(first.approach.used_ai && first.delivery.used_ai);
  await page.screenshot({ path: file('preview-desktop.png') });
  await scene('osrm', 'OSRM cung cấp tuyến đường và thời gian cơ sở cho hai chặng chạy.', 5600);
  await scene('predictions', 'LightGBM dự báo ba thời lượng. Cộng thêm 5 phút bàn giao để ra ETA.', 6000);

  await page.locator('[data-select-warehouse="warehouse_2"]').click();
  await page.locator('#results[data-warehouse=warehouse_2]').waitFor();
  const second = await snapshot();
  assert.equal(second.pickup_minutes, 10);
  assert.ok(second.approach.used_ai && second.delivery.used_ai);
  await scene('warehouse', 'Đổi sang Kho 2: dự báo lấy hàng tăng từ 3 lên 10 phút.', 7000);

  const input = page.locator('#accept-time');
  await input.fill('17:55');
  await page.locator('#controls button[type=submit]').click();
  await page.waitForFunction(() => document.getElementById('accept-label').textContent === '17:55');
  const rush = await snapshot();
  assert.ok(rush.approach.used_ai && rush.delivery.used_ai);
  assert.notEqual(rush.approach.travel_minutes, second.approach.travel_minutes);
  await scene('time', 'Đổi giờ nhận đơn sang 17:55 để tính lại ETA cho cả ba phần.', 6700);
  await scene('test', 'Trên 24 trường hợp mô phỏng, MAE chạy xe là 1,04 phút với LightGBM và 4,59 phút với OSRM.', 8200);
  assert.deepEqual(pageErrors, []);

  const recording = page.video();
  await context.close();
  execFileSync('ffmpeg', [
    '-hide_banner', '-loglevel', 'error', '-y', '-ss', '0.2', '-i', await recording.path(),
    '-c:v', 'libx264', '-preset', 'fast', '-crf', '17', '-pix_fmt', 'yuv420p',
    '-movflags', '+faststart', file('GiaoHang-ETA-demo.mp4'),
  ]);

  const compact = await browser.newPage({ viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true });
  await compact.goto(url);
  await compact.locator('#results[data-rendered=true]').waitFor();
  assert.equal(await compact.evaluate(() => document.documentElement.scrollWidth), 390);
  await compact.screenshot({ path: file('preview-mobile.png'), fullPage: true });

  for (const [name, eta] of Object.entries({ first, second, rush })) {
    console.log(name, {
      approach_osrm_minutes: eta.approach.baseline_minutes,
      approach_lightgbm_minutes: eta.approach.travel_minutes,
      pickup_lightgbm_minutes: eta.pickup_minutes,
      delivery_osrm_minutes: eta.delivery.baseline_minutes,
      delivery_lightgbm_minutes: eta.delivery.travel_minutes,
      total_minutes: eta.initial_total_minutes,
    });
  }
  console.log(file('GiaoHang-ETA-demo.mp4'));
} finally {
  await browser.close();
}
