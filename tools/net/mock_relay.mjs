#!/usr/bin/env node
// TEST MOCK of the overnight relay protocol (net agent, 4 Dec 2026) for the Godot client's tests, used when the real
// relay (relay/, `npx wrangler@4 dev --local`) is not available. Never deployed. No dependencies.
// Old messages exactly as tools/net/relay.mjs (hello/look/s/chat up; welcome/count/join/leave/look/snap/chat down),
// plus the contract's additions (docs/overnight/contract.md):
//   {t:'acct'} / {t:'acct', id, key} -> {t:'acct', id, key?, code?, st, profile}   (guest create / resume)
//   {t:'acct', google_token} -> {t:'err', e:'not yet'}
//   {t:'recover', code} -> {t:'acct', id, key, st, profile} | {t:'err', e:'bad code'}
//   {t:'profile', name, look}    saved (in memory)
//   {t:'act', rid, a, p} -> {t:'res', rid, ok, err, st}   rules: relay/src/gen/domains.js when generated, else core
//   {t:'emote', e} -> {t:'emote', id, e} to everyone else       {t:'ping'} -> {t:'pong'}
//   join carries aid (the account id), so a client can match people across a zone hand-off.
// Options: node tools/net/mock_relay.mjs [port] [--hop-after=S]  (send {t:'hop', url: ws://host:port/zone2} to each
//   account S seconds after it joins, once). Prints "MOCK ..." lines: accounts, acts, emotes, chats, and every 5 s
//   the 's' count of each player (last 5 s, most in one second) (to check the client's 5 a second and silence when still).
import http from 'node:http';
import crypto from 'node:crypto';

const args = process.argv.slice(2);
const PORT = Number(args.find((a) => /^\d+$/.test(a)) || 8150);
const HOP_AFTER = Number((args.find((a) => a.startsWith('--hop-after=')) || '=0').split('=')[1]);
const HOST = '127.0.0.1';
const MAX_FRAME = 4096, CHAT_LEN = 140;

let rules = null, data = {};
try {
  rules = (await import('../../relay/src/gen/domains.js')).domains;
  data = (await import('../../relay/src/gen/data.js')).default;
  console.log('MOCK rules from relay/src/gen (', Object.keys(rules).join(', '), ')');
} catch (e) {
  console.log('MOCK no relay/src/gen yet: core.state only');
}

const clients = new Map();
const accounts = new Map();     // id -> {id, key, code, name, look}
const byCode = new Map();
const rates = new Map();        // player name -> {sec, n, max, total}: 's' messages per whole second, across hand-offs
const rate = (name) => { if (!rates.has(name)) rates.set(name, { sec: 0, n: 0, max: 0, total: 0, last: 0 }); return rates.get(name); };
const world = { players: {}, units: {}, groups: {} };
let nextId = 1;

function frame(text) {
  const body = Buffer.from(text);
  const head = body.length < 126 ? Buffer.from([0x81, body.length])
    : body.length < 65536 ? Buffer.from([0x81, 126, body.length >> 8, body.length & 255]) : null;
  return head ? Buffer.concat([head, body]) : null;
}
const send = (c, msg) => { const f = frame(JSON.stringify(msg)); if (f && !c.socket.destroyed) c.socket.write(f); };
const broadcast = (msg, except) => { const f = frame(JSON.stringify(msg)); if (f) for (const c of clients.values()) if (c !== except && !c.socket.destroyed) c.socket.write(f); };
const count = () => broadcast({ t: 'count', n: clients.size });
const num = (v, lo, hi) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : 0);
function cleanLook(raw) {
  const o = raw && typeof raw === 'object' ? raw : {}, out = {};
  for (const k of ['body', 'top', 'hair', 'bottom', 'hat', 'shoes', 'bag', 'glasses', 'height', 'face', 'facialHair', 'lanyard']) if (typeof o[k] === 'string' && /^[a-z]{1,10}$/.test(o[k])) out[k] = o[k];
  for (const k of ['hairColor', 'skin', 'topColor', 'pants', 'hatColor', 'shoeColor']) if (Number.isInteger(o[k]) && o[k] >= 0 && o[k] <= 0xffffff) out[k] = o[k];
  if (typeof o.name === 'string') out.name = o.name.replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, 16);
  return out;
}
function applyLook(c, raw) { c.look = cleanLook(raw); c.name = c.look.name || 'Viking ' + c.id; }
const ALPHA = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const code12 = () => Array.from(crypto.randomBytes(12), (b) => ALPHA[b % ALPHA.length]).join('');

function state(pid) {
  const p = world.players[pid];
  if (!p) return {};
  const st = structuredClone(p); st.units = {}; st.groups = {};
  if (p.lease && world.units[p.lease]) st.units[p.lease] = world.units[p.lease];
  return st;
}
function newPlayer(id) {
  world.players[id] = { id, name: '', origin: '', money: data.college?.start_money_cents ?? 200000, created: Math.floor(Date.now() / 1000), lease: '', housing: {}, jobs: {}, school: {}, ledger: [] };
}
function acctReply(c, a, extra) {
  c.acct = a;
  send(c, { t: 'acct', id: a.id, ...extra, st: state(a.id), profile: { name: a.name, look: a.look } });
  if (HOP_AFTER > 0 && !a.hopped) {
    a.hopped = true;
    setTimeout(() => { if (!c.socket.destroyed) { console.log('MOCK hop', a.id); send(c, { t: 'hop', url: `ws://${HOST}:${PORT}/zone2` }); } }, HOP_AFTER * 1000);
  }
}

function drop(c) {
  if (!clients.delete(c.id)) return;
  c.socket.destroy();
  if (c.joined) broadcast({ t: 'leave', id: c.id });
  count();
}

function onMessage(c, text) {
  let m;
  try { m = JSON.parse(text); } catch { return drop(c); }
  const now = Date.now();
  if (m.t === 'acct') {
    if (m.google_token) return send(c, { t: 'err', e: 'not yet' });
    if (m.id || m.key) {
      const a = accounts.get(m.id);
      if (!a || a.key !== m.key) return send(c, { t: 'err', e: 'bad account' });
      console.log('MOCK acct resume', a.id, 'conn', c.id, c.path);
      return acctReply(c, a, {});
    }
    const a = { id: 'g' + crypto.randomBytes(5).toString('hex'), key: crypto.randomBytes(16).toString('hex'), code: code12(), name: '', look: {} };
    accounts.set(a.id, a); byCode.set(a.code, a); newPlayer(a.id);
    console.log('MOCK acct create', a.id, 'conn', c.id, 'code', a.code);   // a test mock: codes are printed
    return acctReply(c, a, { key: a.key, code: a.code });
  }
  if (m.t === 'recover') {
    const a = byCode.get(String(m.code || '').toUpperCase().replace(/[^A-Z0-9]/g, ''));
    if (!a) { console.log('MOCK recover bad code'); return send(c, { t: 'err', e: 'bad code' }); }
    console.log('MOCK recover', a.id, 'conn', c.id);
    return acctReply(c, a, { key: a.key });
  }
  if (m.t === 'ping') return send(c, { t: 'pong' });
  if (m.t === 'profile' && c.acct) {
    c.acct.name = cleanLook({ name: m.name }).name || ''; c.acct.look = cleanLook(m.look);
    if (world.players[c.acct.id]) world.players[c.acct.id].name = c.acct.name;
    console.log('MOCK profile', c.acct.id, JSON.stringify(c.acct.name));
    return;
  }
  if (m.t === 'act') {
    if (!c.acct) return send(c, { t: 'res', rid: m.rid, ok: false, err: 'no account', st: {} });
    const a = String(m.a || ''), dom = a.split('.')[0];
    let r = { ok: false, error: 'unknown action', world };
    if (rules && rules[dom]) r = rules[dom].apply(world, c.acct.id, a, m.p || {}, Math.floor(now / 1000), data);
    else if (a === 'core.state') r = { ok: true, error: '', world };
    if (r.ok && r.world) Object.assign(world, r.world);
    console.log('MOCK act', c.acct.id, a, r.ok ? 'ok' : 'FAILED ' + r.error);
    send(c, { t: 'res', rid: m.rid, ok: !!r.ok, err: r.ok ? '' : String(r.error || ''), st: state(c.acct.id) });
    for (const e of r.events || []) for (const o of clients.values()) if (o.acct && o.acct.id === e.to) send(o, { t: 'ev', kind: e.kind, text: e.text });
    return;
  }
  if (m.t === 'emote' && c.joined) {
    const e = typeof m.e === 'string' ? m.e.toLowerCase().replace(/[^a-z0-9_]/g, '').slice(0, 16) : '';
    if (!e || now - c.lastEmote < 1000) return;
    c.lastEmote = now;
    console.log('MOCK emote', c.name, e);
    return broadcast({ t: 'emote', id: c.id, e }, c);
  }
  if (m.t === 'hello' && !c.joined) {
    c.joined = true;
    applyLook(c, m.look);
    send(c, { t: 'welcome', id: c.id, name: c.name });
    for (const o of clients.values()) if (o.joined && o !== c) send(c, { t: 'join', id: o.id, name: o.name, look: o.look, aid: o.acct?.id || '' });
    broadcast({ t: 'join', id: c.id, name: c.name, look: c.look, aid: c.acct?.id || '' }, c);
    console.log('MOCK hello', c.id, c.name, 'acct', c.acct?.id || '-');
  } else if (m.t === 'look' && c.joined) {
    if (now - c.lastLook < 500) return;
    c.lastLook = now;
    applyLook(c, m.look);
    broadcast({ t: 'look', id: c.id, name: c.name, look: c.look });
  } else if (m.t === 's' && c.joined) {
    const r = rate(c.name), sec = Math.floor(now / 1000);
    if (r.sec !== sec) { r.sec = sec; r.n = 0; }
    r.n++; r.total++; r.max = Math.max(r.max, r.n);
    if (now - c.lastState < 45) return;
    c.lastState = now;
    c.state = [c.id, +num(m.x, -3000, 3000).toFixed(2), +num(m.y, 0, 50).toFixed(2), +num(m.z, -3000, 3000).toFixed(2),
      +num(m.h, -10, 10).toFixed(2), m.r ? 1 : 0, +num(m.v, 0, 20).toFixed(1)];
  } else if (m.t === 'chat' && c.joined) {
    if (now - c.lastChat < 1000 || typeof m.text !== 'string') return;
    const clean = m.text.replace(/[\u0000-\u001f\u007f]/g, ' ').trim().slice(0, CHAT_LEN);
    if (!clean) return;
    c.lastChat = now;
    console.log('MOCK chat', c.name, JSON.stringify(clean));
    broadcast({ t: 'chat', id: c.id, name: c.name, text: clean });
  }
}

function onData(c, chunk) {
  c.buf = Buffer.concat([c.buf, chunk]);
  while (c.buf.length >= 2) {
    const op = c.buf[0] & 15, fin = c.buf[0] & 128, masked = c.buf[1] & 128;
    let len = c.buf[1] & 127, at = 2;
    if (len === 126) { if (c.buf.length < 4) return; len = c.buf.readUInt16BE(2); at = 4; }
    else if (len === 127) return drop(c);
    if (!masked || !fin || len > MAX_FRAME) return drop(c);
    if (c.buf.length < at + 4 + len) return;
    const mask = c.buf.subarray(at, at + 4), body = Buffer.from(c.buf.subarray(at + 4, at + 4 + len));
    for (let i = 0; i < len; i++) body[i] ^= mask[i & 3];
    c.buf = c.buf.subarray(at + 4 + len);
    if (op === 8) return drop(c);
    if (op === 9) { c.socket.write(Buffer.concat([Buffer.from([0x8a, body.length]), body])); continue; }
    if (op === 1) onMessage(c, body.toString('utf8'));
  }
}

const server = http.createServer((req, res) => { res.writeHead(200); res.end(`mock relay: ${clients.size} connected\n`); });
server.on('upgrade', (req, socket) => {
  const key = req.headers['sec-websocket-key'];
  if (!key) { socket.destroy(); return; }
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  socket.setNoDelay(true);
  const id = nextId++;
  const c = { id, path: req.url, name: 'Viking ' + id, socket, buf: Buffer.alloc(0), joined: false, state: null, look: {}, lastState: 0, lastChat: 0, lastLook: 0, lastEmote: 0, acct: null };
  clients.set(id, c);
  socket.on('data', (d) => onData(c, d));
  socket.on('close', () => drop(c));
  socket.on('error', () => drop(c));
  count();
});
setInterval(() => {
  const p = [];
  for (const c of clients.values()) if (c.joined && c.state) p.push(c.state);
  if (p.length) for (let i = 0; i < p.length; i += 40) broadcast({ t: 'snap', p: p.slice(i, i + 40) });
}, 100);
setInterval(() => {      // 's' per player: messages in the last 5 s, and the most in any one second so far
  const out = [...rates].map(([n, r]) => { const d = r.total - r.last; r.last = r.total; return `${n}: last5s=${d} max1s=${r.max}`; });
  if (out.length) console.log('MOCK s-rate', out.join(' | '));
}, 5000);
server.listen(PORT, HOST, () => console.log(`MOCK relay listening on ws://${HOST}:${PORT}` + (HOP_AFTER ? ` (hop after ${HOP_AFTER} s)` : '')));
