#!/usr/bin/env node
// Downtown speed check: frames per second in a real, windowed Chrome on the web build, at each downtown view, at
// full speed and again with the CPU throttled 4x (DevTools Emulation.setCPUThrottlingRate).
//   python3 tools/serve_web.py 8062 &        (on build/web, after tools/downtown/export_web.sh)
//   node tools/downtown/fps.mjs http://127.0.0.1:8062/ docs/downtown/fps/stage1.json [shots dir]
// Views: tools/downtown/fps_views.json  [{name, at: [x, z], look: [x, z] or yaw, time?}]  (world metres; yaw 0 faces south).
// Each view: a fresh profile, ?notitle&server=off&time=..&at=x,z&yaw=.., wait until playable, settle 8 s, then 8 s of
// requestAnimationFrame at full speed and 8 s at 4x. Pass mark: 58 fps at full speed, 30 fps at 4x. Exit 1 if not.
// The method is tools/perf/web_bench.mjs's (same Chrome flags, same counters), with the throttled pass added.
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const BASE = process.argv[2] || 'http://127.0.0.1:8062/';
const OUTF = process.argv[3] || '';
const SHOTS = process.argv[4] || '';
const W = 1280, H = 720, PORT = 9337;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let views = JSON.parse(readFileSync(join(HERE, 'fps_views.json'), 'utf8'));
if (process.env.VIEWS) views = views.filter((v) => process.env.VIEWS.split(',').includes(v.name));
if (SHOTS) mkdirSync(SHOTS, { recursive: true });

const SAMPLE = (ms) => `new Promise((res) => { let n = 0, worst = 0, last = performance.now(); const t0 = last;
  const f = (t) => { n++; worst = Math.max(worst, t - last); last = t; if (t - t0 < ${ms}) requestAnimationFrame(f);
  else res({ fps: +(n / ((t - t0) / 1000)).toFixed(1), worst_ms: +worst.toFixed(1) }); }; requestAnimationFrame(f); })`;

async function run(v) {
  const profile = join(tmpdir(), 'csu-dt-fps-' + v.name);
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
  const out = { name: v.name, at: v.at };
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
    await send('Page.enable'); await send('Runtime.enable');
    // The game's yaw: the camera looks along (-sin yaw, -cos yaw), so 0 faces north (-z). Until 5 Dec 2026 (stage 4)
    // this line had the sign the other way round, and the stage 1 to 3 tables were measured facing away from `look`.
    const yaw = v.look ? Math.atan2(v.at[0] - v.look[0], v.at[1] - v.look[1]) : (v.yaw ?? 0);
    const q = `notitle&server=off&time=${v.time || '2026-12-04T13:00'}&at=${v.at[0]},${v.at[1]}&yaw=${yaw.toFixed(3)}` + (v.inside !== undefined ? `&inside-at=${v.at[0]},${v.inside},${v.at[1]},${yaw.toFixed(3)}` : '') + (v.q ? '&' + v.q : '') + (process.env.EXTRA_Q ? '&' + process.env.EXTRA_Q : '');
    await send('Page.navigate', { url: BASE + '?' + q });
    let playable = null;
    for (let i = 0; i < 240 && playable == null; i++) { await sleep(250); playable = await js('window.csuPlayableAt ?? null'); }
    out.playable_s = playable == null ? null : +(playable / 1000).toFixed(2);
    if (playable == null) throw new Error('not playable after 60 s (is tools/serve_web.py running on the build?)');
    await sleep(8000);
    Object.assign(out, await js(SAMPLE(8000)));
    const st = await js('window.csuStats ?? null');
    if (st) { out.draw_calls = st.draw_calls; out.primitives = st.primitives; out.chunks = st.chunks; }
    if (SHOTS) {
      const shot = await send('Page.captureScreenshot', { format: 'jpeg', quality: 82 });
      writeFileSync(join(SHOTS, v.name + '.jpg'), Buffer.from(shot.data, 'base64'));
    }
    await send('Emulation.setCPUThrottlingRate', { rate: 4 });
    await sleep(3000);
    const t = await js(SAMPLE(8000));
    out.fps_4x = t.fps; out.worst_ms_4x = t.worst_ms;
    await send('Emulation.setCPUThrottlingRate', { rate: 1 });
  } catch (e) { out.error = String(e); }
  chrome.kill();
  await sleep(1500);
  return out;
}

const results = [];
let bad = 0;
for (const v of views) {
  const r = await run(v);
  if (r.error || !(r.fps >= 58) || !(r.fps_4x >= 30)) bad++;
  console.log(JSON.stringify(r));
  results.push(r);
}
if (OUTF) {
  mkdirSync(dirname(OUTF), { recursive: true });
  writeFileSync(OUTF, JSON.stringify(results, null, 1));
  const rows = results.map((r) => `| ${r.name} | ${r.fps ?? '-'} | ${r.worst_ms ?? '-'} | ${r.fps_4x ?? '-'} | ${r.worst_ms_4x ?? '-'} | ${r.draw_calls ?? '-'} | ${r.primitives ?? '-'} | ${r.playable_s ?? '-'} |`);
  writeFileSync(OUTF.replace(/\.json$/, '.md'), ['| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |',
    '| --- | --- | --- | --- | --- | --- | --- | --- |', ...rows].join('\n') + '\n');
}
console.log(bad ? `${bad} view(s) under the mark (58 fps, 30 fps at 4x)` : 'all views at the mark');
process.exit(bad ? 1 : 0);
