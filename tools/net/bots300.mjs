#!/usr/bin/env node
// LOCAL load test for the Cloudflare relay (relay/, overnight build 4 Dec 2026): N bots walking between real campus
// places (data/places.json) across all six zones, in the style of tools/net/bots.mjs. NEVER point this at the live
// relay: it refuses any URL that is not localhost / 127.0.0.1.
//
//   node tools/net/bots300.mjs [--url=ws://127.0.0.1:8787] [--n=300] [--seconds=120] [--classic=0.33] [--chat=3]
//                              [--acts=0.02] [--ramp=30] [--pid=<workerd pid for CPU sampling>] [--json=out.json]
//
// Bot kinds: "godot" bots (two thirds) create a guest account (acct), send 's' at most 5 a second and nothing while
// standing at a place, follow {t:'hop'} (reconnect + acct resume + hello); "classic" bots speak the old three.js
// protocol only and send 's' ten times a second all the time (the old net.js), like the classic game.
// Every 5 s prints LOAD {...}: open sockets, server messages in/out per second, bytes down per bot, snap sizes,
// hops, zone changes, errors, act latency, workerd CPU %. At the end prints LOAD_SUMMARY {...}.
import { readFileSync, writeFileSync } from 'node:fs';
import { execSync } from 'node:child_process';
const arg = (k, d) => { const a = process.argv.find((s) => s.startsWith(`--${k}=`)); return a ? a.slice(k.length + 3) : d; };
const URL_ = arg('url', 'ws://127.0.0.1:8787'), N = +arg('n', 300), SECONDS = +arg('seconds', 120), CLASSIC = +arg('classic', 0.33);
const CHAT_EVERY = +arg('chat', 3), ACT_P = +arg('acts', 0.02), RAMP = +arg('ramp', 30), JSON_OUT = arg('json', '');
if (!/^wss?:\/\/(127\.0\.0\.1|localhost)(:\d+)?(\/|$)/.test(URL_)) { console.error('bots300: local relays only (wrangler dev). Never load test the live relay.'); process.exit(2); }
const HTTP = URL_.replace(/^ws/, 'http');
const root = new URL('../../', import.meta.url);
const places = JSON.parse(readFileSync(new URL('data/places.json', root))).places.map((p) => ({ n: p.n, x: p.at[0], z: p.at[1] }));
// A few more outdoor spots so every zone has walkers (main lawn, Innerlink height for the interiors zone).
places.push({ n: 'Student Center', x: -13, z: 35 }, { n: 'Library', x: -30, z: -85 }, { n: 'Berkman', x: 54, z: -99 },
  { n: 'Fenn Tower', x: 257, z: 13 }, { n: 'Rec Center', x: 289, z: -114 }, { n: 'Law', x: -268, z: 33 }, { n: 'Music', x: -134, z: 26 });
let seed = 4242;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const pick = (a) => a[Math.floor(rnd() * a.length)];
const OPT = { body: ['m', 'f', 'slim', 'broad'], top: ['hoodie', 'tee', 'jacket', 'coat'], bottom: ['trousers', 'shorts', 'skirt'],
  hat: ['none', 'cap', 'beanie'], shoes: ['sneakers', 'hightops', 'boots'], bag: ['none', 'backpack'], hair: ['short', 'long', 'pony', 'buzz', 'curly'],
  hairColor: [0x241c18, 0x0e0d0f, 0x4a3324], skin: [0xc99a76, 0xf1d3b8, 0x7d5236], topColor: [0x006747, 0xf2efe7, 0x1e2024] };
const LINES = ['hi everyone', 'anyone at the library?', 'heading to class', 'cold out here', 'meet by the fountain?'];

const S = { open: 0, connects: 0, hops: 0, closes: 0, errors: 0, errMsgs: {}, down: 0, downBytes: 0, snaps: 0, snapBytes: 0, snapMax: 0,
  snapEntries: 0, joins: 0, leaves: 0, acts: 0, actOk: 0, actLat: [], sent: 0, sentBytes: 0, accts: 0 };
const bots = [];
for (let i = 0; i < N; i++) {
  const look = {}; for (const k in OPT) look[k] = pick(OPT[k]);
  look.name = `Bot ${String(i + 1).padStart(3, '0')}`;
  const p = pick(places);
  const b = { i, look, classic: rnd() < CLASSIC, x: p.x + (rnd() - 0.5) * 10, z: p.z + (rnd() - 0.5) * 10, y: 0, h: 0, target: null,
    speed: 0, waitUntil: 0, ws: null, url: URL_, acct: null, last: null, rid: 0, pending: new Map(), lastSent: 0 };
  b.kind = i % 10 === 9 ? 'ride' : i % 5 === 4 ? 'run' : 'walk';
  bots.push(b);
  setTimeout(() => connect(b), (i / N) * RAMP * 1000);
}

function connect(b) {
  const ws = new WebSocket(b.url);
  b.ws = ws; b.ready = false;
  ws.onopen = () => {
    S.open++; S.connects++;
    if (!b.classic) out(b, b.acct ? { t: 'acct', id: b.acct.id, key: b.acct.key } : { t: 'acct' });
    out(b, { t: 'hello', look: b.look });
  };
  ws.onmessage = (e) => {
    S.down++; S.downBytes += e.data.length;
    let m; try { m = JSON.parse(e.data); } catch { return; }
    if (m.t === 'snap') { S.snaps++; S.snapBytes += e.data.length; S.snapEntries += m.p.length; if (e.data.length > S.snapMax) S.snapMax = e.data.length; }
    else if (m.t === 'welcome') b.ready = true;
    else if (m.t === 'join') S.joins++;
    else if (m.t === 'leave') S.leaves++;
    else if (m.t === 'acct') { if (!b.acct) S.accts++; b.acct = { id: m.id, key: m.key || b.acct?.key }; }
    else if (m.t === 'err') S.errMsgs[m.e] = (S.errMsgs[m.e] || 0) + 1;
    else if (m.t === 'res') { const t0 = b.pending.get(m.rid); if (t0) { S.actLat.push(Date.now() - t0); b.pending.delete(m.rid); } if (m.ok) S.actOk++; }
    else if (m.t === 'hop') {                                     // follow silently: new socket, acct resume, hello
      S.hops++; b.hopping = true;
      const u = new URL(m.url), mine = new URL(URL_);
      b.url = `${mine.protocol}//${mine.host}${u.pathname}${u.search}`;
      try { b.ws.close(); } catch { }
    }
  };
  ws.onclose = () => { S.open--; if (b.hopping) { b.hopping = false; connect(b); } else if (!b.done) { S.closes++; setTimeout(() => connect(b), 2000); } };
  ws.onerror = () => { S.errors++; };
}
function out(b, m) { if (b.ws?.readyState !== 1) return; const t = JSON.stringify(m); b.ws.send(t); S.sent++; S.sentBytes += t.length; }

// Walk: pick a place, go there at the bot's speed, wait 5-40 s, go on. Godot bots send nothing while waiting.
let T = 0;
setInterval(() => {
  T++;
  const now = Date.now();
  for (const b of bots) {
    if (!b.ready || b.ws?.readyState !== 1) continue;
    if (!b.target && now > b.waitUntil) { b.target = pick(places); b.speed = { walk: 1.3 + rnd() * 0.3, run: 5.5, ride: 6.5 }[b.kind]; }
    let moving = false;
    if (b.target) {
      const dx = b.target.x - b.x, dz = b.target.z - b.z, d = Math.hypot(dx, dz);
      if (d < 2) { b.target = null; b.speed = 0; b.waitUntil = now + 5000 + rnd() * 35000; }
      else { const s = Math.min(d, b.speed * 0.1); b.x += dx / d * s; b.z += dz / d * s; b.h = Math.atan2(dx, dz); moving = true; }
    }
    const every = b.classic ? 1 : 2;                       // classic 10 a second, godot 5 a second
    if (T % every !== 0) continue;
    const st = { t: 's', x: +b.x.toFixed(2), y: 0, z: +b.z.toFixed(2), h: +b.h.toFixed(2), r: b.kind === 'ride' && moving ? 1 : 0, v: moving ? b.speed : 0 };
    if (!b.classic && b.last && b.last.x === st.x && b.last.z === st.z && b.last.v === st.v) continue;   // standing: nothing
    b.last = st; out(b, st);
  }
}, 100);
const talk = setInterval(() => { const b = pick(bots); if (b.ready) out(b, { t: 'chat', text: pick(LINES) }); }, CHAT_EVERY * 1000);
const emo = setInterval(() => { const b = pick(bots); if (b.ready && !b.classic) out(b, { t: 'emote', e: pick(['wave', 'dance']) }); }, 1000);
const acts = setInterval(() => {
  for (const b of bots) if (b.ready && b.acct && rnd() < ACT_P) {
    const rid = ++b.rid; b.pending.set(rid, Date.now()); S.acts++;
    out(b, { t: 'act', rid, a: rnd() < 0.5 ? 'core.state' : 'housing.listings', p: {} });
  }
}, 1000);

function cpuOf() {
  try {
    const port = new URL(URL_).port || '80';
    const pid = arg('pid', '') || execSync(`lsof -nP -iTCP:${port} -sTCP:LISTEN -t`).toString().trim().split('\n')[0];
    const r = execSync(`ps -o %cpu=,rss= -p ${pid}`).toString().trim().split(/\s+/);
    return { cpu: +r[0], rss_mb: Math.round(+r[1] / 1024) };
  } catch { return { cpu: null, rss_mb: null }; }
}
async function server() { try { return await (await fetch(HTTP.replace(/\/$/, '') + '/stats')).json(); } catch { return null; } }
const sum = (a, k) => (a || []).reduce((s, x) => s + (x[k] || 0), 0);
let last = { t: Date.now(), S: { ...S }, srv: null };
const rows = [];
const report = setInterval(async () => {
  const now = Date.now(), dt = (now - last.t) / 1000, srv = await server(), cpu = cpuOf();
  const d = (k) => (S[k] - last.S[k]) / dt;
  const sd = (k) => (srv && last.srv ? (sum(srv, k) - sum(last.srv, k)) / dt : null);
  const lat = S.actLat.slice(-200).sort((a, b) => a - b);
  const row = { t: Math.round((now - t0) / 1000), open: S.open, server_in_per_s: sd('msgsIn') && Math.round(sd('msgsIn')), server_out_per_s: sd('msgsOut') && Math.round(sd('msgsOut')),
    down_msgs_per_bot_s: +(d('down') / Math.max(1, S.open)).toFixed(1), down_bytes_per_bot_s: Math.round(d('downBytes') / Math.max(1, S.open)),
    up_bytes_per_bot_s: Math.round(d('sentBytes') / Math.max(1, S.open)), snap_avg_bytes: S.snaps ? Math.round(S.snapBytes / S.snaps) : 0, snap_max_bytes: S.snapMax,
    snap_entries_avg: S.snaps ? +(S.snapEntries / S.snaps).toFixed(1) : 0, hops: S.hops, zone_changes: srv ? sum(srv, 'zoneChanges') : null,
    feeds_per_s: sd('feedsSent') && +sd('feedsSent').toFixed(1), server_errors: srv ? sum(srv, 'errors') : null, dropped: srv ? sum(srv, 'dropped') : null,
    ws_errors: S.errors, closes: S.closes, err_msgs: S.errMsgs, accounts: S.accts, acts: S.acts, acts_ok: S.actOk,
    act_ms_p50: lat[Math.floor(lat.length / 2)] ?? null, act_ms_p95: lat[Math.floor(lat.length * 0.95)] ?? null, workerd_cpu: cpu.cpu, workerd_rss_mb: cpu.rss_mb,
    zones: srv ? srv.reduce((o, s) => { for (const [k, v] of Object.entries(s.zones || {})) o[k] = (o[k] || 0) + v; return o; }, {}) : null };
  rows.push(row);
  console.log('LOAD ' + JSON.stringify(row));
  last = { t: now, S: { ...S }, srv };
}, 5000);
const t0 = Date.now();
setTimeout(() => {
  clearInterval(report); clearInterval(talk); clearInterval(emo); clearInterval(acts);
  for (const b of bots) { b.done = true; try { b.ws?.close(); } catch { } }
  const steady = rows.filter((r) => r.t > RAMP + 10);
  const avg = (k) => steady.length ? +(steady.reduce((s, r) => s + (r[k] || 0), 0) / steady.length).toFixed(1) : null;
  const max = (k) => Math.max(...steady.map((r) => r[k] || 0));
  const summary = { bots: N, classic_share: CLASSIC, seconds: SECONDS, steady_rows: steady.length, open_min: Math.min(...steady.map((r) => r.open)),
    server_in_per_s: avg('server_in_per_s'), server_out_per_s: avg('server_out_per_s'), down_msgs_per_bot_s: avg('down_msgs_per_bot_s'),
    down_bytes_per_bot_s: avg('down_bytes_per_bot_s'), up_bytes_per_bot_s: avg('up_bytes_per_bot_s'), snap_avg_bytes: rows.at(-1)?.snap_avg_bytes,
    snap_max_bytes: S.snapMax, workerd_cpu_avg: avg('workerd_cpu'), workerd_cpu_max: max('workerd_cpu'), workerd_rss_mb_max: max('workerd_rss_mb'),
    hops: S.hops, zone_changes: rows.at(-1)?.zone_changes, feeds_per_s: avg('feeds_per_s'), ws_errors: S.errors, unexpected_closes: S.closes,
    server_errors: rows.at(-1)?.server_errors, err_msgs: S.errMsgs, accounts: S.accts, acts: S.acts, acts_ok: S.actOk,
    act_ms_p50: rows.at(-1)?.act_ms_p50, act_ms_p95: rows.at(-1)?.act_ms_p95, zones_last: rows.at(-1)?.zones };
  console.log('LOAD_SUMMARY ' + JSON.stringify(summary));
  if (JSON_OUT) writeFileSync(JSON_OUT, JSON.stringify({ summary, rows }, null, 1));
  setTimeout(() => process.exit(0), 500);
}, SECONDS * 1000);
