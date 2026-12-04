#!/usr/bin/env node
// Put each parity pair side by side (three.js left, Godot right) as shots/parity/<view>_pair.jpg, by laying the two
// PNGs out in an HTML page and screenshotting it with a throwaway headless Chrome.
//   node tools/parity/compose.mjs [view ...]
import { spawn } from 'node:child_process';
import { readFileSync, writeFileSync, existsSync, rmSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const DIR = join(here, '..', '..', 'shots', 'parity');
const VIEWS = JSON.parse(readFileSync(join(here, 'views.json'), 'utf8'));
const names = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(VIEWS).filter((k) => !k.startsWith('_'));
const PORT = 9334, W = 1920, H = 580;
const profile = join(tmpdir(), 'csu-parity-compose');
rmSync(profile, { recursive: true, force: true });
const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', ['--headless=new', `--remote-debugging-port=${PORT}`,
  `--user-data-dir=${profile}`, `--window-size=${W},${H}`, '--hide-scrollbars', 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let ws, nextId = 1;
const pending = new Map();
const send = (method, params = {}) => { const id = nextId++; ws.send(JSON.stringify({ id, method, params })); return new Promise((res) => pending.set(id, res)); };
try {
  let t;
  for (let i = 0; i < 300 && !t; i++) { try { t = await (await fetch(`http://127.0.0.1:${PORT}/json/new?about:blank`, { method: 'PUT' })).json(); } catch { await sleep(200); } }
  ws = new WebSocket(t.webSocketDebuggerUrl);
  await new Promise((r) => ws.addEventListener('open', r));
  ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m.result); pending.delete(m.id); } });
  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: 1, mobile: false });
  for (const n of names) {
    const a = join(DIR, `${n}_old.png`), b = join(DIR, `${n}_godot.png`);
    if (!existsSync(a) || !existsSync(b)) { console.log('skip', n); continue; }
    const img = (p) => 'file://' + p;     // file URLs: two PNGs as data URLs can pass Chrome's 2 MB URL limit
    const v = VIEWS[n].join(', ');
    const html = `<html><head><meta charset="utf-8"></head><body style="margin:0;background:#111;color:#ddd;font:15px -apple-system,sans-serif">
      <div style="display:flex;gap:0"><figure style="margin:0;width:960px"><img src="${img(a)}" width="960" height="540">
      <figcaption style="padding:6px 10px">three.js (current game)</figcaption></figure>
      <figure style="margin:0;width:960px"><img src="${img(b)}" width="960" height="540">
      <figcaption style="padding:6px 10px">Godot — ${n} — camera ${v}</figcaption></figure></div></body></html>`;
    const page = join(profile + '-pages', `${n}.html`);
    mkdirSync(dirname(page), { recursive: true });
    writeFileSync(page, html);
    const nav = send('Page.navigate', { url: 'file://' + page });
    await nav;
    // Wait until this view's page is the one showing, with both images decoded (a fixed sleep sometimes caught the
    // previous view's page).
    const ready = `document.body && document.body.innerText.includes(${JSON.stringify('— ' + n + ' —')}) && [...document.images].length === 2 && [...document.images].every((i) => i.complete && i.naturalWidth > 0)`;
    for (let i = 0; i < 100; i++) {
      const r = await send('Runtime.evaluate', { expression: ready, returnByValue: true });
      if (r && r.result && r.result.value) break;
      await sleep(50);
    }
    await sleep(100);
    const shot = await send('Page.captureScreenshot', { format: 'jpeg', quality: 82 });
    writeFileSync(join(DIR, `${n}_pair.jpg`), Buffer.from(shot.data, 'base64'));
    console.log('pair', n);
  }
} finally { try { ws?.close(); } catch {} chrome.kill(); }
