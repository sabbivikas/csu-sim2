// Live smoke test (at most 3 sockets open at once, a few dozen messages): node test/smoke.mjs wss://relay.csusimulator.com
// hello + see each other, chat, emote, acct create / resume / recover, one economy action. No load.
import { Client, sleep, LOOK } from './client.mjs';
const URL_ = process.argv[2] || 'wss://relay.csusimulator.com';
let pass = 0, fail = 0;
const ok = (c, w, x = '') => { c ? pass++ : fail++; console.log(`${c ? 'PASS' : 'FAIL'} ${w}${x ? ' ' + x : ''}`); };
const X = 200 + Math.random() * 50, Z = 300 + Math.random() * 50;          // an empty corner of the map (east)
try {
  const A = await new Client(URL_, 'A classic').open();
  const B = await new Client(URL_, 'B godot').open();
  B.send({ t: 'acct' });
  const ac = await B.wait('acct', 10000);
  ok(/^g[0-9A-Z]{12}$/.test(ac.id) && ac.key && ac.code && ac.st?.money === 200000, 'acct create (id, key, recovery code, $2,000)');
  A.send({ t: 'hello', look: { ...LOOK, name: 'Smoke A' } });
  B.send({ t: 'hello', look: { ...LOOK, top: 'coat', name: 'Smoke B' } });
  const wa = await A.wait('welcome', 5000, true), wb = await B.wait('welcome', 5000, true);
  A.send({ t: 's', x: X, y: 0, z: Z, h: 0, r: 0, v: 1 }); B.send({ t: 's', x: X + 8, y: 0, z: Z, h: 1, r: 0, v: 1 });
  const j = await A.wait((m) => m.t === 'join' && m.id === wb.id, 5000);
  const s = await A.wait((m) => m.t === 'snap' && m.p.some((e) => e[0] === wb.id), 5000, true);
  ok(j.name === 'Smoke B' && !!s, 'classic and Godot clients see each other (join + snap)');
  await B.wait((m) => m.t === 'join' && m.id === wa.id, 5000, true);
  A.send({ t: 'chat', text: 'smoke test hello' });
  ok((await B.wait((m) => m.t === 'chat' && m.id === wa.id, 5000)).text === 'smoke test hello', 'chat');
  const C = await new Client(URL_, 'C godot').open();
  C.send({ t: 'acct' }); await C.wait('acct', 10000);
  C.send({ t: 'hello', look: { ...LOOK, name: 'Smoke C' } }); const wc = await C.wait('welcome', 5000, true);
  C.send({ t: 's', x: X + 4, y: 0, z: Z + 3, h: 0, r: 0, v: 0 });
  await sleep(1000);
  B.send({ t: 'emote', e: 'wave' });
  ok((await C.wait((m) => m.t === 'emote' && m.id === wb.id, 5000)).e === 'wave', 'emote reaches a player nearby');
  B.send({ t: 'act', rid: 1, a: 'housing.set_origin', p: { origin: 'domestic' } });
  const r = await B.wait((m) => m.t === 'res' && m.rid === 1, 10000);
  ok(r.ok && r.st.origin === 'domestic' && r.st.money === 200000, 'economy action housing.set_origin', r.err);
  C.close(); B.close();
  await A.wait((m) => m.t === 'leave' && m.id === wb.id, 5000);
  ok(true, 'leave on disconnect');
  const D = await new Client(URL_, 'D').open();
  D.send({ t: 'acct', id: ac.id, key: ac.key });
  const rs = await D.wait('acct', 10000);
  ok(rs.id === ac.id && rs.st.origin === 'domestic' && !rs.code, 'acct resume keeps server-saved progress');
  D.close();
  const E = await new Client(URL_, 'E').open();
  E.send({ t: 'recover', code: ac.code });
  const rc = await E.wait('acct', 10000);
  ok(rc.id === ac.id && rc.key && rc.key !== ac.key, 'recover with the code on "another device"');
  E.send({ t: 'acct', google_token: 'x' });
  ok((await E.wait('err', 5000)).e === 'not yet', 'google_token reserved');
  E.close(); A.close();
} catch (e) { fail++; console.log('FAIL', e.message); }
console.log(`smoke ${URL_}: ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
