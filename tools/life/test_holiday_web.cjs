// Capture the same two camera views as the native renderer from an offline local export.
const assert = require('node:assert/strict');
const { mkdir, writeFile } = require('node:fs/promises');
const { chromium } = require('playwright-core');

const base = new URL(process.env.LIFE_BASE || 'http://127.0.0.1:18981/');
assert.equal(base.hostname, '127.0.0.1');
const output = 'shots/life/review';
const cameras = {
  rink: '-1502,5.2,358,-1529,3.6,326',
  tree: '-1568,2.8,276,-1551.5,6.1,297.2'
};

async function capture(browser, name, camera) {
  const context = await browser.newContext({ viewport: { width: 1100, height: 650 } });
  try {
    await context.route('**/*', route => new URL(route.request().url()).origin === base.origin ? route.continue() : route.abort());
    await context.routeWebSocket('**/*', socket => socket.close());
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => {
      if (/SCRIPT ERROR|Parse Error/.test(message.text())) errors.push(message.text());
    });
    const url = new URL('index.html', base);
    url.search = new URLSearchParams({ at: '-1547,341', cam: camera, time: '2026-12-06T18:15',
      'life-inspect': '', server: 'off', 'econ-offline': '', weather: 'off', nohud: '', notitle: '' });
    await page.goto(url.href);
    await page.waitForFunction(() => window.csuPlayableAt > 0, null, { timeout: 90000 });
    let state;
    for (let attempt = 0; attempt < 40; attempt++) {
      await page.evaluate(() => { window.csuLifeRequest = true; });
      await page.waitForFunction(() => window.csuLife && !window.csuLifeRequest);
      state = await page.evaluate(() => window.csuLife);
      const s = state.components.shops?.square;
      if (s?.tree && s.rink && s.lights && s.skaters > 0 && state.components.shops.venues.square.people === 10) break;
      await page.waitForTimeout(250);
    }
    const { shops, event_streets: streets } = state.components;
    const s = shops.square;
    assert(s.tree && s.rink && s.lights && !s.fountain && s.skaters > 0);
    assert.equal(s.game, 'cavaliers-0022601207');
    assert.equal(shops.venues.square.people, 10);
    if (name === 'rink') {
      assert.equal(streets.phase, 'in_progress');
      assert.equal(streets.event_id, s.game);
      assert(streets.attendance_inside > 0 && streets.activity_counts.rail_waiters > 0);
    }
    assert.deepEqual(errors, []);
    const prefix = output + '/holiday-web-' + name;
    await page.screenshot({ path: prefix + '.png' });
    await writeFile(prefix + '.json', JSON.stringify({ platform: browser.version(), clock: state.clock, camera, shops, streets }, null, 2) + '\n');
    console.log(name, s.game, s.skaters, 'skaters,', shops.venues.square.people, 'spectators');
  } finally {
    await context.close();
  }
}

async function run() {
  await mkdir(output, { recursive: true });
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    for (const [name, camera] of Object.entries(cameras)) await capture(browser, name, camera);
  } finally {
    await browser.close();
  }
}
run().catch(error => { console.error(error); process.exitCode = 1; });
