#!/usr/bin/env node
// Screenshots of the current three.js game (served read-only from ~/projects/csu-sim) for the parity views.
//   node tools/parity/old_shots.mjs [http://127.0.0.1:8140/] [views.json] [shots/parity]
// Drives a throwaway headless Chrome over the DevTools protocol: loads the game, fixes the date (Dec 2 2026 2 pm
// Cleveland; "night_*" views 7:30 pm; "snow_*" views with snow lying), moves the player next to each camera so
// near-only detail is built, then calls the game's own dbg.view(cx, cy, cz, tx, ty, tz) and captures the canvas.
// Nothing in the old project is changed: all of this happens in the page at run time.
import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const URL0 = process.argv[2] || 'http://127.0.0.1:8140/';
const VIEWS = JSON.parse(readFileSync(process.argv[3] || join(here, 'views.json'), 'utf8'));
const OUT = process.argv[4] || join(here, '..', '..', 'shots', 'parity');
const W = 1280, H = 720, PORT = 9333;
mkdirSync(OUT, { recursive: true });

const profile = join(tmpdir(), 'csu-parity-chrome');
rmSync(profile, { recursive: true, force: true });
const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', [
  '--headless=new', `--remote-debugging-port=${PORT}`, `--user-data-dir=${profile}`, `--window-size=${W},${H}`,
  '--no-first-run', '--hide-scrollbars', '--enable-gpu', '--ignore-gpu-blocklist', 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let ws, nextId = 1;
const pending = new Map();
function send(method, params = {}) {
  const id = nextId++;
  ws.send(JSON.stringify({ id, method, params }));
  return new Promise((res, rej) => pending.set(id, { res, rej }));
}
async function js(expr) {
  const r = await send('Runtime.evaluate', { expression: expr, awaitPromise: true, returnByValue: true });
  if (r.exceptionDetails) throw new Error(expr.slice(0, 80) + ': ' + JSON.stringify(r.exceptionDetails).slice(0, 300));
  return r.result.value;
}

try {
  let target;
  for (let i = 0; i < 50 && !target; i++) {
    try { target = await (await fetch(`http://127.0.0.1:${PORT}/json/new?${encodeURIComponent(URL0)}`, { method: 'PUT' })).json(); } catch { await sleep(200); }
  }
  ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((r) => ws.addEventListener('open', r));
  ws.addEventListener('message', (e) => {
    const m = JSON.parse(e.data);
    if (m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.rej(new Error(m.error.message)) : p.res(m.result); }
  });
  await send('Page.enable'); await send('Runtime.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
  for (let i = 0; i < 240; i++) {                 // wait for the game: dbg exists and the Play button is enabled
    if (await js(`!!(window.dbg && document.getElementById('play') && !document.getElementById('play').disabled)`)) break;
    await sleep(500);
  }
  console.log('loaded', await js(`JSON.stringify({gl: !!document.querySelector('canvas').getContext('webgl2'), trees: dbg.world.treeCount})`));
  await js(`(() => {
    for (const el of document.body.children) if (el.tagName !== 'CANVAS') el.style.display = 'none';
    dbg.char.root.visible = false; if (dbg.char.bike) dbg.char.bike.visible = false;
    dbg.TIMES.push({ name: 'parity day', date: Date.UTC(2026, 11, 2, 19, 0) }, { name: 'parity night', date: Date.UTC(2026, 11, 3, 0, 30) });
    return true; })()`);
  const n = await js('dbg.TIMES.length');
  for (const [name, v] of Object.entries(VIEWS)) {
    if (name.startsWith('_')) continue;
    const night = name.startsWith('night'), snow = name.startsWith('snow');
    await js(`(() => {
      dbg.setLive(${snow ? `{ snowCover: 1, snowfall: 0, overcast: 0.5, cover: 0.85 }` : 'null'}, ${snow});
      dbg.setTime(${night ? n - 1 : n - 2}); dbg.settle();
      dbg.pause(false); dbg.tp(${v[0]}, ${v[2]}); dbg.step(30); dbg.settle();
      dbg.char.root.visible = false; if (dbg.char.bike) dbg.char.bike.visible = false;
      dbg.view(${v.join(', ')});
      return true; })()`);
    await sleep(300);
    const shot = await send('Page.captureScreenshot', { format: 'png' });
    writeFileSync(join(OUT, `${name}_old.png`), Buffer.from(shot.data, 'base64'));
    console.log('shot', name);
  }
} finally {
  try { ws?.close(); } catch {}
  chrome.kill();
}
