#!/usr/bin/env node
// Test bots for the campus relay (part "multiplayer", 3 Dec 2026): N clients that join with random looks in the
// old game's look format, walk / run / ride around a point, and chat now and then, exactly as a three.js or Godot
// client would (same messages: hello, s ten times a second, chat). Generic names ("Bot 07"), no real people.
//
//   node tools/net/bots.mjs [--url=ws://127.0.0.1:8140] [--n=49] [--x=-3.2] [--z=66.5] [--r=25] [--seconds=0]
//                           [--chat=8]   (one bot says something every N seconds; 0 = never)
//
// Prints a BOTS {...} line every 5 s: clients open, messages and bytes received per second by one bot (what each
// player downloads), and bytes sent per bot per second.
const arg = (k, d) => { const a = process.argv.find((s) => s.startsWith(`--${k}=`)); return a ? a.slice(k.length + 3) : d; };
const URL_ = arg('url', 'ws://127.0.0.1:8140'), N = +arg('n', 49), CX = +arg('x', -3.2), CZ = +arg('z', 66.5);
const R = +arg('r', 25), SECONDS = +arg('seconds', 0), CHAT_EVERY = +arg('chat', 8);

// The old game's look options (src/character.js OPTIONS), so every look is one both games draw.
const OPT = {
  body: ['m', 'f', 'slim', 'broad'], top: ['hoodie', 'tee', 'jacket', 'coat'], bottom: ['trousers', 'shorts', 'skirt'],
  hat: ['none', 'none', 'none', 'cap', 'beanie', 'turban', 'hijab'], shoes: ['sneakers', 'hightops', 'boots'],
  bag: ['none', 'backpack'], glasses: ['none', 'none', 'shades', 'frames'],
  hair: ['short', 'long', 'pony', 'buzz', 'wavy', 'curly', 'coily', 'fade', 'bob', 'bun', 'braids', 'locs', 'bald'],
  face: ['oval', 'round', 'angular', 'narrow'], facialHair: ['none', 'none', 'none', 'beard', 'moustache'],
  height: ['medium', 'short', 'tall'], lanyard: ['no', 'no', 'yes'],
  hairColor: [0x241c18, 0x0e0d0f, 0x4a3324, 0x7d5a3a, 0xb58a4e, 0xd8bb78, 0x8e3f26, 0xbcb7b0],
  skin: [0xc99a76, 0xf1d3b8, 0xe0b48f, 0xa9764f, 0x7d5236, 0x54372a, 0x38261f, 0x694332, 0x93684d, 0xb28362],
  topColor: [0x006747, 0xf2efe7, 0x1e2024, 0x70757d, 0x27406b, 0x9c2b2b, 0xd7a739, 0xc7673c, 0x6a4c8c, 0x7fb1cf],
  pants: [0x2c3646, 0x1c1d21, 0x6b6f76, 0x7a6a52, 0x3d4f3a], hatColor: [0x1e2024, 0x006747, 0xf2efe7, 0x9c2b2b],
  shoeColor: [0xe9e6de, 0x1c1d21, 0x7a4a2c, 0x9c2b2b],
};
const LINES = ['hi everyone', 'anyone at the library?', 'heading to class', 'the Student Center is busy today',
  'cold out here', 'meet by the fountain?', 'see you at the game', 'which way to Berkman Hall?'];
let seed = 12345;
const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const pick = (a) => a[Math.floor(rnd() * a.length)];

const bots = [];
let recvMsgs = 0, recvBytes = 0, sentBytes = 0, open = 0, chats = 0;
for (let i = 0; i < N; i++) {
  const look = {}; for (const k in OPT) look[k] = pick(OPT[k]);
  look.name = `Bot ${String(i + 1).padStart(2, '0')}`;
  const kind = i % 10 === 9 ? 'ride' : i % 5 === 4 ? 'run' : i % 7 === 6 ? 'stand' : 'walk';
  const a = rnd() * Math.PI * 2, d = 4 + rnd() * R;
  const b = { i, look, kind, x: CX + Math.cos(a) * d, z: CZ + Math.sin(a) * d, h: rnd() * Math.PI * 2,
    speed: { walk: 1.3 + rnd() * 0.3, run: 5.5, ride: 6.5, stand: 0 }[kind], ws: null };
  bots.push(b);
  setTimeout(() => connect(b), 300 + i * 40);      // a burst, like a class letting out (after the relay is up)
}

function connect(b) {
  const ws = new WebSocket(URL_);
  b.ws = ws;
  ws.onopen = () => { open++; const t = JSON.stringify({ t: 'hello', look: b.look }); ws.send(t); sentBytes += t.length; };
  ws.onmessage = (e) => { if (b.i === 0) { recvMsgs++; recvBytes += e.data.length; } };
  ws.onclose = () => { open--; };
  ws.onerror = () => {};
}

// Old heading convention (src/main.js): h = 0 faces +Z, velocity = (sin h, cos h) * speed.
let t = 0;
const tick = setInterval(() => {
  t += 0.1;
  for (const b of bots) {
    if (!b.ws || b.ws.readyState !== 1) continue;
    if (b.speed > 0) {
      const dx = CX - b.x, dz = CZ - b.z;
      if (Math.hypot(dx, dz) > R + 6) b.h = Math.atan2(dx, dz) + (rnd() - 0.5) * 0.6;
      else b.h += Math.sin(t * 0.3 + b.i) * 0.03;
      b.x += Math.sin(b.h) * b.speed * 0.1; b.z += Math.cos(b.h) * b.speed * 0.1;
    } else b.h += Math.sin(t * 0.2 + b.i) * 0.01;
    const m = JSON.stringify({ t: 's', x: +b.x.toFixed(2), y: 0, z: +b.z.toFixed(2), h: +(((b.h + Math.PI) % (2 * Math.PI) + 2 * Math.PI) % (2 * Math.PI) - Math.PI).toFixed(2),
      r: b.kind === 'ride' ? 1 : 0, v: b.speed });
    b.ws.send(m); sentBytes += m.length;
  }
}, 100);

let chatT = 0;
const talk = CHAT_EVERY > 0 ? setInterval(() => {
  const b = bots[(chatT++ * 7) % bots.length];
  if (b.ws?.readyState === 1) { const m = JSON.stringify({ t: 'chat', text: pick(LINES) }); b.ws.send(m); sentBytes += m.length; chats++; }
}, CHAT_EVERY * 1000) : null;

let last = Date.now();
const report = setInterval(() => {
  const s = (Date.now() - last) / 1000; last = Date.now();
  console.log('BOTS ' + JSON.stringify({ open, down_msgs_per_s: +(recvMsgs / s).toFixed(1), down_bytes_per_s: Math.round(recvBytes / s),
    up_bytes_per_s_per_bot: Math.round(sentBytes / s / Math.max(1, open)), chats }));
  recvMsgs = recvBytes = sentBytes = 0;
}, 5000);

if (SECONDS > 0) setTimeout(() => { clearInterval(tick); clearInterval(report); if (talk) clearInterval(talk); for (const b of bots) b.ws?.close(); setTimeout(() => process.exit(0), 300); }, SECONDS * 1000);
