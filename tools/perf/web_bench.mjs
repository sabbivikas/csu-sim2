#!/usr/bin/env node
// Budgets on the web build in a real (windowed) Chrome over the DevTools protocol.
//   node tools/perf/web_bench.mjs [http://127.0.0.1:8060/] [out.json]
// Needs tools/serve_web.py running on the build. Cases, each in a fresh profile (nothing cached):
//   cold20   cold load at 20 Mbit/s (Network.emulateNetworkConditions), title screen on as a visitor sees it:
//            playable time (window.csuPlayableAt, set by main.gd) and the bytes fetched before it
//   outdoors the spawn at 2 pm, no title: frames per second from requestAnimationFrame over 10 s, after a 6 s settle
//   indoors  Berkman floor 3 corridor (?inside-at), 2 pm
//   crowd    the spawn on Euclid at 12:25 pm (class change, the biggest outdoor crowd)
//   lunch    the Viking Marketplace at 12:15 pm (seated diners and queues), from the Student Center floor 2
// Chrome runs windowed at 1280x720 with background throttling off, so a covered window still draws.
// CASES=name,name runs those cases; CPU4=1 adds a 10 s sample at 4x CPU throttle to each frame-rate case.
import { spawn } from 'node:child_process';
import { rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const BASE = process.argv[2] || 'http://127.0.0.1:8060/';
const OUTF = process.argv[3] || '';
const W = 1280, H = 720, PORT = 9334;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const CASES = [
  { name: 'cold20', q: 'time=2026-12-03T14:00', net: true, fps: false },
  { name: 'cold20_notitle', q: 'notitle&time=2026-12-03T14:00', net: true, fps: false },
  { name: 'outdoors', q: 'notitle&time=2026-12-03T14:00' },
  { name: 'indoors', q: 'notitle&time=2026-12-03T14:00&inside-at=70.2,8.8,-66,3.14' },
  { name: 'crowd', q: 'notitle&time=2026-12-03T12:25' },
  { name: 'lunch', q: 'notitle&time=2026-12-02T12:15&inside-at=-35.3,4.7,37.4,0' },
  // overnight build (4 Dec 2026): 200 animated people on screen (anim part), and the real current time and weather
  { name: 'people200', q: 'notitle&time=2026-12-03T14:00&avatar-crowd=200&avatar-players=30' },
  { name: 'now', q: 'notitle' },
];
// Benchmarks never join the live relay (the page sets window.CAMPUS_RELAY): every case plays alone.
for (const c of CASES) c.q += '&server=off' + (process.env.EXTRA_Q ? '&' + process.env.EXTRA_Q : '');

async function run(c) {
  const profile = join(tmpdir(), 'csu-web-bench-' + c.name);
  rmSync(profile, { recursive: true, force: true });
  const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', [
    `--remote-debugging-port=${PORT}`, `--user-data-dir=${profile}`, `--window-size=${W},${H + 87}`, '--window-position=40,40',
    '--no-first-run', '--no-default-browser-check', '--disable-backgrounding-occluded-windows',
    '--disable-renderer-backgrounding', '--disable-background-timer-throttling', 'about:blank'], { stdio: 'ignore' });
  let ws, nextId = 1;
  const pending = new Map();
  const send = (method, params = {}) => {
    const id = nextId++;
    ws.send(JSON.stringify({ id, method, params }));
    return new Promise((res, rej) => pending.set(id, { res, rej }));
  };
  const js = async (expr) => {
    const r = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true });
    return r.exceptionDetails ? null : r.result.value;
  };
  const out = { name: c.name };
  try {
    let target;
    for (let i = 0; i < 60 && !target; i++) {
      try { target = await (await fetch(`http://127.0.0.1:${PORT}/json/new?about:blank`, { method: 'PUT' })).json(); } catch { await sleep(250); }
    }
    ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((r) => ws.addEventListener('open', r));
    ws.addEventListener('message', (e) => {
      const m = JSON.parse(e.data);
      if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(m.error.message)) : p.res(m.result); }
    });
    await send('Page.enable'); await send('Runtime.enable'); await send('Network.enable');
    await send('Network.setCacheDisabled', { cacheDisabled: true });
    if (c.net) await send('Network.emulateNetworkConditions', { offline: false, latency: 20, downloadThroughput: 20e6 / 8, uploadThroughput: 5e6 / 8 });
    let bytes = 0;
    ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.method === 'Network.loadingFinished') bytes += m.params.encodedDataLength; });
    const t0 = Date.now();
    await send('Page.navigate', { url: BASE + '?' + c.q });
    let playable = null;
    for (let i = 0; i < 240 && playable == null; i++) { await sleep(250); playable = await js('window.csuPlayableAt ?? null'); }
    out.playable_s = playable == null ? null : +(playable / 1000).toFixed(2);
    out.first_frame_s = +(((await js('window.csuFirstFrameAt ?? 0')) || 0) / 1000).toFixed(2);
    out.bytes_to_playable_mb = +(bytes / 1e6).toFixed(2);
    if (c.fps !== false) {
      await sleep(6000);
      const sample = () => js(`new Promise((res) => { let n = 0, worst = 0, last = performance.now(); const t0 = last;
        const f = (t) => { n++; worst = Math.max(worst, t - last); last = t; if (t - t0 < 10000) requestAnimationFrame(f);
          else res({ fps: +(n / ((t - t0) / 1000)).toFixed(1), worst_ms: +worst.toFixed(1) }); }; requestAnimationFrame(f); })`);
      out.fps = await sample();
      if (process.env.CPU4) {          // CPU4=1: a second 10 s sample with DevTools' 4x CPU throttle
        await send('Emulation.setCPUThrottlingRate', { rate: 4 });
        await sleep(3000);
        out.fps4 = await sample();
        await send('Emulation.setCPUThrottlingRate', { rate: 1 });
      }
      const shot = await send('Page.captureScreenshot', { format: 'jpeg', quality: 80 });
      if (OUTF) writeFileSync(OUTF.replace(/\.json$/, '') + '_' + c.name + '.jpg', Buffer.from(shot.data, 'base64'));
    }
    out.wall_s = +((Date.now() - t0) / 1000).toFixed(1);
  } catch (e) { out.error = String(e); }
  chrome.kill();
  await sleep(1500);
  return out;
}

const results = [];
for (const c of CASES) {
  if (process.env.CASES && !process.env.CASES.split(',').includes(c.name)) continue;
  const r = await run(c);
  console.log(JSON.stringify(r));
  results.push(r);
}
if (OUTF) writeFileSync(OUTF, JSON.stringify(results, null, 1));
process.exit(0);
