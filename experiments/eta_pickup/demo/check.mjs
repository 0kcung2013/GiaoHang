import assert from 'node:assert/strict';
import {chromium} from '../../../output/eta_pickup/demo_tools/node_modules/playwright-core/index.mjs';
import {existsSync} from 'node:fs';

const executablePath = [process.env.BROWSER_EXECUTABLE,
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'
].find(p => p && existsSync(p));
const browser = await chromium.launch({headless:true,executablePath});
try {
  for (const width of [1600,390]) {
    const page = await browser.newPage({viewport:{width,height:900},offline:true});
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.goto(new URL('../../../output/eta_pickup/demo/GiaoHang-ETA-demo.html',import.meta.url).href);
    const results = page.locator('#results[data-rendered=true]');
    await results.waitFor({timeout:9000}).catch(e=>{throw Error(errors.join(', ')||e.message)});
    for (const [warehouse,minutes] of [['warehouse_1',3],['warehouse_2',10]]) {
      await page.locator('[data-select-warehouse="'+warehouse+'"]').click();
      const totals=[];
      for (const time of ['12:00','18:00','23:59','00:00','12:00']) {
        await page.locator('#accept-time').fill(time);
        await page.locator('#controls button[type=submit]').click();
        await page.waitForFunction(t=>document.querySelector('#accept-label').textContent===t,time,{timeout:5000});
        const v=JSON.parse(await results.getAttribute('data-calculation'));
        assert.equal(v.pickup_minutes, minutes);
        for (const leg of [v.approach,v.delivery]) {
          assert.equal(leg.travel_duration_source,'segment_speed_lightgbm_v1');
          assert.ok(leg.speed_profile.length);
        }
        const total=v.approach.travel_minutes+minutes+v.delivery.travel_minutes;
        assert.equal(v.initial_total_minutes,total);
        assert.equal(v.deadline_basis_minutes,total+5);
        assert.equal(v.eta_target,'delivery_arrival');
        assert.match(await page.locator('#deadline').textContent(),/^\d\d:\d\d$/);
        totals.push(total);
      }
      assert.ok(totals[1]>totals[0]);
      assert.equal(totals[0],totals[4]);
      console.log(width,warehouse,totals.map(n=>n.toFixed(2)));
    }
    assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),width);
    assert.deepEqual(errors,[]);
    await page.close();
  }
} finally {await browser.close()}
