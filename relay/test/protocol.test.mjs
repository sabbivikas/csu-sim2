// Protocol tests against a running relay (wrangler dev): node test/protocol.test.mjs ws://127.0.0.1:8787 [one|zones]
// Old-protocol clients (the classic three.js game's messages, exactly), accounts, economy, interest, emotes, limits.
// With "zones" it also walks a player with an account across a zone border and follows the hop.
// Never run this against the live relay with more than the smoke subset (--smoke).
import { Client, sleep, LOOK } from './client.mjs';
const URL_ = process.argv[2] || process.env.RELAY_URL || 'ws://127.0.0.1:8787';
const MODE = process.argv[3] || 'one';
const SMOKE = process.argv.includes('--smoke');
let pass = 0, fail = 0;
const ok = (c, what, extra = '') => { if (c) pass++; else fail++; console.log(`${c ? 'PASS' : 'FAIL'} ${what}${extra ? ' ' + extra : ''}`); };
const tag = Math.random().toString(36).slice(2, 6);
const st = (c, x, z, extra = {}) => c.send({ t: 's', x, y: 0, z, h: 0.5, r: 0, v: 1.4, ...extra });
// Spread runs out on the map so repeated runs don't see each other's leftovers.
const BX = -60 + Math.floor(Math.random() * 100), BZ = -120 + Math.floor(Math.random() * 200);

async function main() {
  // ---- old protocol, two classic clients ----
  const A = await new Client(URL_, 'A').open(), B = await new Client(URL_, 'B').open();
  ok((await A.wait('count', 3000, true)).n >= 1, 'count on connect');
  A.send({ t: 'hello', look: { ...LOOK, name: 'Test A ' + tag } });
  const wa = await A.wait('welcome');
  ok(Number.isInteger(wa.id) && wa.name === 'Test A ' + tag, 'welcome {id, name}', JSON.stringify(wa).slice(0, 80));
  B.send({ t: 'hello', look: { ...LOOK, top: 'tee', name: 'Test B ' + tag } });
  const wb = await B.wait('welcome');
  st(A, BX, BZ); st(B, BX + 10, BZ);
  const jb = await B.wait((m) => m.t === 'join' && m.id === wa.id, 3000);
  ok(jb.name === 'Test A ' + tag && jb.look.top === 'hoodie' && jb.look.hairColor === 0x241c18, 'join {id, name, look} with the old look fields');
  const sn = await B.wait((m) => m.t === 'snap' && m.p.some((e) => e[0] === wa.id), 3000, true);
  const e = sn.p.find((x) => x[0] === wa.id);
  ok(e.length === 7 && e[1] === BX && e[3] === BZ && e[4] === 0.5 && e[5] === 0 && e[6] === 1.4, 'snap [id,x,y,z,h,r,v] exactly as sent', JSON.stringify(e));
  A.send({ t: 'chat', text: 'hello campus ' + tag + '\u0007' });
  const ch = await B.wait((m) => m.t === 'chat' && m.id === wa.id);
  ok(ch.name === 'Test A ' + tag && ch.text === 'hello campus ' + tag, 'chat {id, name, text}, control chars cleaned');
  A.send({ t: 'chat', text: 'second' }); A.send({ t: 'chat', text: 'third' });
  await sleep(600);
  ok(!B.msgs.some((m) => m.t === 'chat' && (m.text === 'second' || m.text === 'third')), 'chat at most 1 a second');
  A.send({ t: 'look', look: { ...LOOK, top: 'coat', name: 'Test A2 ' + tag } });
  const lk = await B.wait((m) => m.t === 'look' && m.id === wa.id);
  ok(lk.look.top === 'coat' && lk.name === 'Test A2 ' + tag, 'look {id, name, look}');
  A.send('{"t":"ping"}');
  ok(!!(await A.wait('pong', 2000)), 'ping -> pong');

  if (!SMOKE) {
    // ---- rate of s: 20 a second sent, at most 5 a second used ----
    const t0 = Date.now();
    for (let i = 0; i < 40; i++) { st(A, BX + i * 0.1, BZ); await sleep(50); }
    await sleep(300);
    const got = new Set(B.since(t0, (m) => m.t === 'snap').flatMap((m) => m.p.filter((x) => x[0] === wa.id).map((x) => x[1])));
    ok(got.size >= 7 && got.size <= 12, "'s' accepted at most 5 a second", `${got.size} distinct positions in 2 s`);
    // ---- standing still: snaps of A stop ~3 s after A stops ----
    await sleep(3600);
    const t1 = Date.now(); await sleep(1500);
    ok(B.since(t1, (m) => m.t === 'snap' && m.p.some((x) => x[0] === wa.id)).length === 0, 'no snaps for a player standing still (after 3 s settle)');
    // ---- interest: C 400 m away is not joined; at 120 m it is, reduced rate; at 40 m full rate ----
    const C = await new Client(URL_, 'C').open();
    C.send({ t: 'hello', look: { ...LOOK, name: 'Test C ' + tag } });
    const wc = await C.wait('welcome');
    st(C, BX + 400, BZ); await sleep(1200);
    ok(!B.msgs.some((m) => m.t === 'join' && m.id === wc.id), 'no join for a player 400 m away');
    let t2 = Date.now();
    for (let i = 0; i < 15; i++) { st(C, BX + 120 + (i % 2) * 0.5, BZ); await sleep(200); }
    const far = B.since(t2, (m) => m.t === 'snap' && m.p.some((x) => x[0] === wc.id)).length;
    ok(B.msgs.some((m) => m.t === 'join' && m.id === wc.id), 'join when within 170 m');
    t2 = Date.now();
    for (let i = 0; i < 15; i++) { st(C, BX + 40 + (i % 2) * 0.5, BZ); await sleep(200); }
    const near = B.since(t2, (m) => m.t === 'snap' && m.p.some((x) => x[0] === wc.id)).length;
    ok(near > far && near >= 12 && far <= 13, 'reduced rate at 120 m, full rate at 40 m', `snaps in 3 s: far ${far}, near ${near}`);
    st(C, BX + 600, BZ);
    ok(!!(await B.wait((m) => m.t === 'leave' && m.id === wc.id, 3000)), 'leave when past 185 m');
    C.close();
  }

  // ---- accounts ----
  const G = await new Client(URL_, 'G').open();
  G.send({ t: 'acct', google_token: 'x' });
  ok((await G.wait('err')).e === 'not yet', "google_token -> err 'not yet'");
  G.send({ t: 'acct' });
  const ac = await G.wait('acct', 8000);
  ok(/^g[0-9A-Z]{12}$/.test(ac.id) && ac.key?.length >= 40 && /^[0-9A-Z]{5}(-[0-9A-Z]{5}){3}$/.test(ac.code), 'acct create: id, key, recovery code', ac.code ? 'code XXXXX-...' : '');
  ok(ac.st?.money === 500000 && ac.st?.id === ac.id, 'new player has $5,000 (500000 cents)', String(ac.st?.money));
  G.send({ t: 'profile', name: 'Tester ' + tag, look: { ...LOOK, top: 'jacket' } });
  await sleep(500);
  G.send({ t: 'hello', look: { ...LOOK } });
  const wg = await G.wait('welcome');
  ok(wg.id < 1000000, 'account players get their account number as id', String(wg.id));
  G.send({ t: 'act', rid: 1, a: 'core.state', p: { money: 99999999 } });
  const r1 = await G.wait((m) => m.t === 'res' && m.rid === 1, 8000);
  ok(r1.ok && r1.st.money === 500000, 'act core.state -> res ok with st; money in params ignored');
  G.send({ t: 'act', rid: 2, a: 'housing.tick' });
  ok((await G.wait((m) => m.t === 'res' && m.rid === 2)).err === 'unknown action', 'clients cannot run ticks');
  G.send({ t: 'act', rid: 3, a: 'bank.give', p: { cents: 100 } });
  ok((await G.wait((m) => m.t === 'res' && m.rid === 3)).ok === false, 'unknown domain refused');
  for (let i = 0; i < 14; i++) G.send({ t: 'act', rid: 100 + i, a: 'core.state' });
  await sleep(2500);
  const slow = G.msgs.filter((m) => m.t === 'res' && m.rid >= 100 && m.err === 'slow down').length;
  ok(slow >= 4, 'act rate-limited', `${slow} of 14 refused`);
  if (!SMOKE) {
    // ---- economy through the real rules (relay/src/rules/housing.js): origin, listings, sign a lease ----
    let rid = 200;
    const act = async (c, a, p) => { const id = ++rid; c.send({ t: 'act', rid: id, a, p }); return c.wait((m) => m.t === 'res' && m.rid === id, 8000); };
    await sleep(2200);                                           // let the act bucket refill
    const o1 = await act(G, 'housing.set_origin', { origin: 'domestic' });
    ok(o1.ok && o1.st.origin === 'domestic', 'housing.set_origin through the relay', o1.err);
    const o2 = await act(G, 'housing.set_origin', { origin: 'international' });
    ok(!o2.ok && o2.st.origin === 'domestic', 'rules refuse a second origin change', o2.err);
    const l1 = await act(G, 'housing.listings', {});
    ok(l1.ok && Object.keys(l1.st.housing?.vacancy || {}).length > 0, 'housing.listings fills vacancy', l1.err);
    const s1 = await act(G, 'housing.sign', { building: 'fenn', type: 'quad' });
    ok(s1.ok && s1.st.lease && s1.st.money < 500000 && s1.st.units[s1.st.lease]?.occupants?.includes(ac.id), 'housing.sign: lease, money paid, unit row', `${s1.err} money ${s1.st.money} lease ${s1.st.lease}`);
    // a second player signs into the same building and is matched into the same (fullest) unit
    const G2 = await new Client(URL_, 'G2').open();
    G2.send({ t: 'acct' }); const ac2 = await G2.wait('acct', 8000);
    await act(G2, 'housing.set_origin', { origin: 'international' });
    const s2 = await act(G2, 'housing.sign', { building: 'fenn', type: 'quad' });
    const sameUnit = s2.ok && s2.st.lease === s1.st.lease;
    ok(sameUnit && s2.st.units[s2.st.lease].occupants.length === 2, 'second player matched into the same unit (2 occupants)', `${s2.err} ${s2.st.lease}`);
    const pushed = await G.wait((m) => m.t === 'st' && m.st.units?.[s1.st.lease]?.occupants?.includes(ac2.id), 4000).catch(() => null);
    ok(!!pushed, 'the roommate gets a pushed st when the unit changes');
    const evs = G.msgs.filter((m) => m.t === 'ev').length + G2.msgs.filter((m) => m.t === 'ev').length;
    ok(evs >= 1, 'ev messages for housing events', `${evs}`);
    G2.close();
    // school.paper (review 4 Dec 2026, finding 7) reaches the rules: not enrolled yet, so the rules refuse it
    const pp = await act(G, 'school.paper', { code: 'ACT 221', exam: 'q3' });
    ok(!pp.ok && pp.err === 'not enrolled this semester' && !JSON.stringify(pp.st).includes('exam_secret'), 'act school.paper goes to the school rules', pp.err);
  }
  G.close();
  // resume on a second connection
  const H = await new Client(URL_, 'H').open();
  H.send({ t: 'acct', id: ac.id, key: ac.key });
  const ar = await H.wait('acct', 8000);
  ok(ar.id === ac.id && !ar.code && !ar.key && ar.name === 'Tester ' + tag && ar.look?.top === 'jacket', 'acct resume: same id, saved name and look, no code');
  H.close();
  const K = await new Client(URL_, 'K').open();
  K.send({ t: 'acct', id: ac.id, key: 'x'.repeat(43) });
  ok((await K.wait('err', 8000)).e === 'bad key', 'wrong key refused');
  K.send({ t: 'recover', code: ac.code.toLowerCase().replace(/-/g, ' ') });
  const rc = await K.wait('acct', 8000);
  ok(rc.id === ac.id && rc.key && rc.key !== ac.key, 'recover with the code (any case/spacing) -> same id, new device key');
  K.close();
  const K2 = await new Client(URL_, 'K2').open();
  K2.send({ t: 'acct', id: ac.id, key: ac.key });
  ok((await K2.wait('acct', 8000)).id === ac.id, 'old device key still works after recovery');
  K2.close();
  const R = await new Client(URL_, 'R').open();
  let errs = [];
  for (let i = 0; i < 7; i++) { R.send({ t: 'recover', code: 'AAAAA-BBBBB-CCCCC-' + String(10000 + i) }); errs.push((await R.wait('err', 8000)).e); }
  ok(errs.slice(0, 5).every((e) => e === 'unknown code') && errs[5] === 'slow down' && errs[6] === 'slow down', 'recover attempts limited per connection', errs.join(','));
  R.close();
  // no account -> act refused
  B.send({ t: 'act', rid: 9, a: 'core.state' });
  ok((await B.wait((m) => m.t === 'res' && m.rid === 9)).err === 'no account', 'act without an account refused');

  // ---- emote within 60 m only ----
  const E = await new Client(URL_, 'E').open();
  E.send({ t: 'acct' }); await E.wait('acct', 8000);
  E.send({ t: 'hello', look: { ...LOOK, name: 'Test E ' + tag } });
  const we = await E.wait('welcome');
  const F = await new Client(URL_, 'F').open();
  F.send({ t: 'acct' }); await F.wait('acct', 8000);
  F.send({ t: 'hello', look: { ...LOOK, name: 'Test F ' + tag } }); await F.wait('welcome');
  const F2 = await new Client(URL_, 'F2').open();
  F2.send({ t: 'acct' }); await F2.wait('acct', 8000);
  F2.send({ t: 'hello', look: { ...LOOK, name: 'Test F2 ' + tag } }); await F2.wait('welcome');
  st(E, BX + 20, BZ + 5); st(A, BX, BZ); st(F, BX + 5, BZ); st(F2, BX + 100, BZ);
  await sleep(1200);
  E.send({ t: 'emote', e: 'Dance!' });
  const em = await F.wait((m) => m.t === 'emote' && m.id === we.id, 3000);
  ok(em.e === 'dance', 'emote {id, e} reaches a (Godot) player 15 m away (cleaned)');
  const jf = F.msgs.find((m) => m.t === 'join' && m.id === we.id), ja = A.msgs.find((m) => m.t === 'join' && m.id === we.id);
  ok(jf && /^g[0-9A-Z]{12}$/.test(jf.aid) && ja?.aid === jf.aid, "join carries aid (account id) for signed-in players");
  ok(!A.msgs.some((m) => m.t === 'join' && m.id === wb.id && 'aid' in m), 'no aid for classic players (old join unchanged)');
  await sleep(500);
  ok(!F2.msgs.some((m) => m.t === 'emote' && m.id === we.id), 'emote not sent to a player 100 m away');
  ok(!A.msgs.some((m) => m.t === 'emote'), 'emote never sent to a classic (old-protocol) client');
  F.close(); F2.close();

  if (MODE === 'zones' && !SMOKE) {
    // ---- hand-off: E walks east from the lawn (x < 150) into east campus (x >= 150) ----
    const O = await new Client(URL_, 'O').open();
    O.send({ t: 'hello', look: { ...LOOK, name: 'Observer ' + tag } });
    await O.wait('welcome');
    st(O, 130, 0); st(E, 120, 0);
    await sleep(1500);
    let hop = null;
    for (let x = 120; x <= 200 && !hop; x += 1.2) {
      st(E, x, 0); await sleep(200);
      hop = E.msgs.find((m) => m.t === 'hop');
    }
    ok(!!hop && /shard=z-east/.test(hop.url), "hop {t:'hop', url} on crossing into east campus", hop?.url || JSON.stringify(E.msgs.slice(-5).map((m) => m.t + (m.e || ''))));
    if (hop) {
      E.close();
      const E2 = await new Client(hop.url.replace(/^wss?:\/\/[^/]+/, URL_), 'E2').open();
      E2.send({ t: 'acct', id: E.msgs.find((m) => m.t === 'acct').id, key: E.msgs.find((m) => m.t === 'acct').key });
      await E2.wait('acct', 8000);
      E2.send({ t: 'hello', look: { ...LOOK, name: 'Test E ' + tag } });
      const w2 = await E2.wait('welcome');
      ok(w2.id === we.id, 'same id after the hop', `${w2.id}`);
      const t3 = Date.now();
      for (let i = 0; i < 15; i++) { st(E2, 175 + i * 0.3, 0); await sleep(200); }
      const left = O.msgs.some((m) => m.t === 'leave' && m.id === we.id && m._at >= t3 - 3000);
      const seen = O.since(t3, (m) => m.t === 'snap' && m.p.some((x) => x[0] === we.id)).length;
      ok(!left && seen >= 5, 'observer on the lawn keeps seeing them across the border (no leave)', `snaps ${seen}`);
      st(O, 140, 5); await sleep(1000);
      const back = await E2.wait((m) => m.t === 'snap' && m.p.some((x) => x[0] !== we.id), 4000, true).catch(() => null);
      ok(!!back, 'the hopped player sees the lawn observer across the border');
      E2.close();
    }
    O.close();
  }
  E.close();
  A.close();
  const lv = await B.wait((m) => m.t === 'leave' && m.id === wa.id, 4000).catch(() => null);
  ok(!!lv, 'leave {id} when a player disconnects');
  B.close();
  console.log(`protocol (${MODE}${SMOKE ? ', smoke' : ''}): ${pass} passed, ${fail} failed`);
  process.exit(fail ? 1 : 0);
}
main().catch((e) => { console.log('FAIL', e.message); console.log(`protocol: ${pass} passed, ${fail + 1} failed`); process.exit(1); });
