#!/usr/bin/env node
// Frame rate in every interior, on the web build in a real (windowed) Chrome over the DevTools protocol.
//   godot --headless --path . --script res://tools/perf/interior_views.gd     (writes tools/perf/interior_views.json)
//   python3 tools/serve_web.py 8060 &                                         (serves build/web: tools/export_web.sh)
//   node tools/perf/interiors_fps.mjs [http://127.0.0.1:8060/] [out.json] [shots_dir]
// For each view: load the page standing there (?inside-at=x,y,z,yaw, 2 pm, no title, no relay), let it settle 6 s,
// then 8 s of requestAnimationFrame: average fps, p95 frame time, worst frame; draw calls, objects and primitives
// from the game's own stats (window.csuStats: RenderingServer monitors), the most seen in that time. One Chrome
// window 1280x720, background throttling off; the page's cache stays on between views (as a player's would).
// ONLY=name,name runs those views. CPU4=1 adds a sample at 4x CPU throttle. Exit 1 if any view averages under 58 fps
// (or under 30 at 4x).
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const BASE = process.argv[2] || 'http://127.0.0.1:8060/';
const OUTF = process.argv[3] || '';
const SHOTS = process.argv[4] || '';
const W = 1280, H = 720, PORT = 9336;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let views = JSON.parse(readFileSync(new URL('./interior_views.json', import.meta.url)));
if (process.env.ONLY) views = views.filter((v) => process.env.ONLY.split(',').includes(v.name));
if (SHOTS) mkdirSync(SHOTS, { recursive: true });

const profile = join(tmpdir(), 'csu-interiors-fps');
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
await send('Page.enable'); await send('Runtime.enable');

const rows = [];
let bad = 0;
for (const v of views) {
  const q = `notitle&server=off&time=2026-12-03T14:00&inside-at=${v.at.join(',')}`;
  await send('Page.navigate', { url: BASE + '?' + q });
  await sleep(500);
  let playable = null;
  for (let i = 0; i < 240 && playable == null; i++) { await sleep(250); playable = await js('window.csuPlayableAt ?? null'); }
  await sleep(6000);
  const sample = () => js(`new Promise((res) => {
    const d = []; let last = performance.now(); const t0 = last; let dc = 0, ob = 0, pr = 0, inside = null;
    const f = (t) => { d.push(t - last); last = t;
      const s = window.csuStats; if (s) { dc = Math.max(dc, s.draw_calls || 0); ob = Math.max(ob, s.objects || 0); pr = Math.max(pr, s.primitives || 0); }
      if (t - t0 < 8000) requestAnimationFrame(f); else {
        d.shift(); const s2 = [...d].sort((a, b) => a - b); const sum = d.reduce((a, b) => a + b, 0);
        res({ fps: +(1000 * d.length / sum).toFixed(1), avg_ms: +(sum / d.length).toFixed(2), p95_ms: +s2[Math.floor(s2.length * 0.95)].toFixed(1),
          worst_ms: +s2[s2.length - 1].toFixed(1), draw_calls: dc, objects: ob, primitives: pr }); } };
    requestAnimationFrame(f); })`);
  const r = await sample();
  let r4 = null;
  if (process.env.CPU4) {              // CPU4=1: a second sample with DevTools' 4x CPU throttle (pass mark 30 fps)
    await send('Emulation.setCPUThrottlingRate', { rate: 4 });
    await sleep(3000);
    r4 = await sample();
    await send('Emulation.setCPUThrottlingRate', { rate: 1 });
  }
  const row = { name: v.name, id: v.id, playable_s: playable == null ? null : +(playable / 1000).toFixed(1), ...r,
    ...(r4 ? { fps4: r4.fps, p95_ms4: r4.p95_ms } : {}) };
  rows.push(row);
  if (!r || r.fps < 58 || (process.env.CPU4 && (!r4 || r4.fps < 30))) bad++;
  console.log(JSON.stringify(row));
  if (SHOTS) {
    const shot = await send('Page.captureScreenshot', { format: 'jpeg', quality: 70 });
    writeFileSync(join(SHOTS, v.name + '.jpg'), Buffer.from(shot.data, 'base64'));
  }
}
if (OUTF) writeFileSync(OUTF, JSON.stringify(rows, null, 1));
console.log(`INTERIORS FPS: ${rows.length} views, ${bad} under 58 fps${process.env.CPU4 ? ' or 30 at 4x' : ''}`);
chrome.kill();
process.exit(bad ? 1 : 0);
