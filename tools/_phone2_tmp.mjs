import { createRequire } from 'node:module';
const { chromium, devices } = createRequire(import.meta.url)('playwright');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const b = await chromium.launch({ channel: 'chrome', headless: false });
const ctx = await b.newContext({ ...devices['iPhone 13'] });
const p = await ctx.newPage();
const errs = []; p.on('console', (m) => { if (/SCRIPT ERROR|ERROR/.test(m.text())) errs.push(m.text()); });
await p.goto('http://127.0.0.1:8060/?notitle&server=off');
for (let i = 0; i < 60; i++) { if (await p.evaluate(() => window.csuPlayableAt)) break; await sleep(1000); }
await sleep(4000);
for (const [n, x, y] of [['housing', 254, 261], ['jobs', 308, 261], ['budget', 359, 261]]) {
  await p.touchscreen.tap(x, y); await sleep(1500);
  await p.screenshot({ path: `shots/phone/${n}.png` });
  await p.keyboard.press('Escape'); await sleep(800);
  await p.screenshot({ path: `shots/phone/${n}_closed.png` });
}
console.log('errors', errs.slice(0, 5));
await b.close();
