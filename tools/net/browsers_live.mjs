// Two real Chrome windows on the LIVE relay (wss://relay.csusimulator.com, from the page's window.CAMPUS_RELAY):
// they must see each other, chat both ways and see each other's emotes (owner's brief, Phase 1 item 6).
//   python3 tools/serve_web.py 8060 &   node tools/net/browsers_live.mjs [http://127.0.0.1:8060/] [shots/net_live]
// Uses Playwright with the installed Google Chrome (channel 'chrome'), windowed so WebGL runs on the GPU.
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
const { chromium } = createRequire(import.meta.url)('playwright');
const BASE = process.argv[2] || 'http://127.0.0.1:8060/';
const OUT = process.argv[3] || 'shots/net_live';
mkdirSync(OUT, { recursive: true });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let fails = 0;
const check = (ok, what) => { if (!ok) fails++; console.log(ok ? 'PASS' : 'FAIL', what); };

async function open(name, x) {
  const b = await chromium.launch({ channel: 'chrome', headless: false, args: [`--window-position=${x},40`, '--window-size=960,600',
    '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling'] });
  const page = await (await b.newContext({ viewport: { width: 960, height: 540 } })).newPage();
  const log = [];
  page.on('console', (m) => log.push(m.text()));
  await page.goto(BASE + '?notitle&net-log');
  return { name, b, page, log };
}
const stats = (c) => c.page.evaluate(() => window.csuStats || null);
async function until(fn, ms) { const t = Date.now(); while (Date.now() - t < ms) { if (await fn()) return true; await sleep(500); } return false; }

const A = await open('A', 20), B = await open('B', 1000);
const online = async (c) => { const s = await stats(c); return s && s.net && s.net.online && s.net.peers >= 1; };
check(await until(async () => (await online(A)) && (await online(B)), 90000), 'both browsers connected to the live relay and see at least one other player');
const sa = await stats(A), sb = await stats(B);
console.log('A net', JSON.stringify(sa && sa.net), '\nB net', JSON.stringify(sb && sb.net));
check(await until(async () => ((await stats(A)).net.shown >= 1) && ((await stats(B)).net.shown >= 1), 30000), 'each draws the other (shown >= 1)');
// chat both ways
for (const [from, to, text] of [[A, B, 'hello from A'], [B, A, 'hi back from B']]) {
  await from.page.click('canvas'); await from.page.keyboard.press('Enter'); await sleep(400);
  await from.page.keyboard.type(text); await from.page.keyboard.press('Enter');
  check(await until(async () => to.log.some((l) => l.includes('net: chat from') && l.includes(text)), 15000), `${to.name} got chat "${text}"`);
}
// emotes both ways (X waves, F dances)
for (const [from, to, key, e] of [[A, B, 'x', 'wave'], [B, A, 'f', 'dance1']]) {
  await from.page.click('canvas'); await from.page.keyboard.press(key);
  check(await until(async () => to.log.some((l) => l.includes('net: emote from') && l.includes(e)), 15000), `${to.name} saw ${from.name}'s ${e}`);
}
await sleep(1500);
await A.page.screenshot({ path: `${OUT}/browser_a.png` }); await B.page.screenshot({ path: `${OUT}/browser_b.png` });
await A.b.close(); await B.b.close();
console.log(fails ? `BROWSERS LIVE: ${fails} FAILED` : 'BROWSERS LIVE: ALL PASS');
process.exit(fails ? 1 : 0);
