#!/usr/bin/env node
// LOCAL TEST COPY of ~/projects/csu-sim/tools/relay.mjs (3 Dec 2026, unchanged below this line). The real relay is the
// three.js repo's; this copy exists only so tools/net tests can run it. Do not deploy from here.
// Multiplayer relay: forwards player positions and campus chat between everyone connected. No dependencies.
//
//   node tools/relay.mjs [port]          (default 8138)
//
// Environment:
//   HOST              address to listen on. Default 127.0.0.1 (this machine only). Use 0.0.0.0 to accept others.
//   ALLOWED_ORIGINS   comma-separated page origins allowed to connect, e.g. https://example.edu. Default: any.
//
// Protocol (JSON text frames):
//   client -> server   {t:'hello', look}                    join the campus (sent when the player presses Play)
//                      {t:'look', look}                     changed character or name
//                      {t:'s', x, y, z, h, r, v}            position, heading, riding flag, speed; at most 20 a second
//                      {t:'chat', text}                     at most one a second, 140 characters
//   server -> client   {t:'welcome', id, name}  {t:'count', n}  {t:'join', id, name, look}  {t:'leave', id}
//                      {t:'look', id, name, look}
//                      {t:'snap', p:[[id, x, y, z, h, r, v], ...]}   ten times a second
//                      {t:'chat', id, name, text}
import http from 'node:http';
import crypto from 'node:crypto';

const PORT = Number(process.argv[2] || process.env.PORT || 8138);
const HOST = process.env.HOST || '127.0.0.1';
const ORIGINS = (process.env.ALLOWED_ORIGINS || '').split(',').map((s) => s.trim()).filter(Boolean);
const MAX_CLIENTS = 80, MAX_FRAME = 1024, CHAT_LEN = 140;

const clients = new Map();          // id -> client
let nextId = 1;

function frame(text) {              // one unmasked text frame
  const body = Buffer.from(text);
  const head = body.length < 126 ? Buffer.from([0x81, body.length])
    : body.length < 65536 ? Buffer.from([0x81, 126, body.length >> 8, body.length & 255])
      : null;
  return head ? Buffer.concat([head, body]) : null;
}
const send = (c, msg) => { const f = frame(JSON.stringify(msg)); if (f && !c.socket.destroyed) c.socket.write(f); };
const broadcast = (msg, except) => { const f = frame(JSON.stringify(msg)); if (f) for (const c of clients.values()) if (c !== except && !c.socket.destroyed) c.socket.write(f); };
const count = () => broadcast({ t: 'count', n: clients.size });
const num = (v, lo, hi) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, v)) : 0);

// A look is only ever a few short strings and colour numbers. Anything else is dropped here, and the game checks
// again against its own lists before drawing.
function cleanLook(raw) {
  const o = raw && typeof raw === 'object' ? raw : {}, out = {};
  for (const k of ['body', 'top', 'hair', 'bottom', 'hat', 'shoes', 'bag', 'glasses', 'height', 'face', 'facialHair', 'lanyard']) if (typeof o[k] === 'string' && /^[a-z]{1,10}$/.test(o[k])) out[k] = o[k];
  for (const k of ['hairColor', 'skin', 'topColor', 'pants', 'hatColor', 'shoeColor']) if (Number.isInteger(o[k]) && o[k] >= 0 && o[k] <= 0xffffff) out[k] = o[k];
  if (typeof o.name === 'string') out.name = o.name.replace(/[^\p{L}\p{N} _.-]/gu, '').trim().slice(0, 16);
  return out;
}
function applyLook(c, raw) { c.look = cleanLook(raw); c.name = c.look.name || 'Viking ' + c.id; }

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
  if (m.t === 'hello' && !c.joined) {
    c.joined = true;
    applyLook(c, m.look);
    send(c, { t: 'welcome', id: c.id, name: c.name });
    for (const o of clients.values()) if (o.joined && o !== c) send(c, { t: 'join', id: o.id, name: o.name, look: o.look });
    broadcast({ t: 'join', id: c.id, name: c.name, look: c.look }, c);
  } else if (m.t === 'look' && c.joined) {
    if (now - c.lastLook < 500) return;
    c.lastLook = now;
    applyLook(c, m.look);
    broadcast({ t: 'look', id: c.id, name: c.name, look: c.look });
  } else if (m.t === 's' && c.joined) {
    if (now - c.lastState < 45) return;                       // at most ~20 a second
    c.lastState = now;
    c.state = [c.id, +num(m.x, -3000, 3000).toFixed(2), +num(m.y, 0, 50).toFixed(2), +num(m.z, -3000, 3000).toFixed(2),
      +num(m.h, -10, 10).toFixed(2), m.r ? 1 : 0, +num(m.v, 0, 20).toFixed(1)];
  } else if (m.t === 'chat' && c.joined) {
    if (now - c.lastChat < 1000 || typeof m.text !== 'string') return;
    const clean = m.text.replace(/[\u0000-\u001f\u007f]/g, ' ').trim().slice(0, CHAT_LEN);
    if (!clean) return;
    c.lastChat = now;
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
    if (!masked || !fin || len > MAX_FRAME) return drop(c);   // browsers always mask; nothing here needs big or split frames
    if (c.buf.length < at + 4 + len) return;
    const mask = c.buf.subarray(at, at + 4), body = Buffer.from(c.buf.subarray(at + 4, at + 4 + len));
    for (let i = 0; i < len; i++) body[i] ^= mask[i & 3];
    c.buf = c.buf.subarray(at + 4 + len);
    if (op === 8) return drop(c);
    if (op === 9) { c.socket.write(Buffer.concat([Buffer.from([0x8a, body.length]), body])); continue; }
    if (op === 1) onMessage(c, body.toString('utf8'));
  }
}

const server = http.createServer((req, res) => {
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  res.end(`campus relay: ${clients.size} connected\n`);
});

server.on('upgrade', (req, socket) => {
  const key = req.headers['sec-websocket-key'], origin = req.headers.origin || '';
  if (!key || (ORIGINS.length && !ORIGINS.includes(origin)) || clients.size >= MAX_CLIENTS) { socket.destroy(); return; }
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  socket.setNoDelay(true);
  const id = nextId++;
  const c = { id, name: 'Viking ' + id, socket, buf: Buffer.alloc(0), joined: false, state: null, look: {}, lastState: 0, lastChat: 0, lastLook: 0 };
  clients.set(id, c);
  socket.on('data', (d) => onData(c, d));
  socket.on('close', () => drop(c));
  socket.on('error', () => drop(c));
  count();
});

setInterval(() => {                 // ten snapshots a second of everyone who has moved
  const p = [];
  for (const c of clients.values()) if (c.joined && c.state) p.push(c.state);
  if (p.length) for (let i = 0; i < p.length; i += 40) broadcast({ t: 'snap', p: p.slice(i, i + 40) });
}, 100);

server.listen(PORT, HOST, () => console.log(`campus relay listening on ws://${HOST}:${PORT}`));
