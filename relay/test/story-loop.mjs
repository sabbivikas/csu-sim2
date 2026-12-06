// Pass a local story-worker URL and optionally a screenshot fixture directory.
import assert from 'node:assert/strict';
import { mkdirSync, writeFileSync } from 'node:fs';
import { Client, LOOK, sleep } from './client.mjs';
import { make } from '../src/rules/college.js';
import { makeExam, WEEK } from '../src/rules/school.js';
import LIFE from '../src/gen/life.json' with { type: 'json' };
import { FOOD_CATALOG_VERSION, FOOD_VENUES } from '../src/gen/food.js';
import DATA from '../src/gen/data.js';
const origin = new URL(process.argv[2] || 'http://127.0.0.1:8799');
assert.equal(origin.hostname, '127.0.0.1');
const college = make(DATA.college),
  clients = [],
  names = ['Mina', 'Dev', 'Jo'];
const snapshots = [];
let clock,
  rid = 0;
async function post(path, body = '') {
  const r = await fetch(new URL(path, origin), { method: 'POST', body });
  assert.equal(await r.text(), 'OK');
}
async function at(week, day, hour, sem = 1) {
  clock = Math.ceil(college.to_unix(sem, week, day, hour));
  await post('/clock', String(clock));
}
async function act(i, a, p = {}, ok = true) {
  const c = clients[i],
    n = ++rid;
  await sleep(260);
  c.send({ t: 'act', rid: n, a, p });
  const r = await c.wait((m) => m.t === 'res' && m.rid === n);
  assert.equal(r.ok, ok, a + ' ' + r.err);
  if (i === 0 && r.st) snap(a, r.st);
  return r.st;
}
function snap(label, st) {
  snapshots.push({ label, clock, st });
}
function position(x, z, y = 0) {
  for (const c of clients) c.send({ t: 's', x, y, z, h: 0, v: 0 });
}
try {
  await at(1, 0, 7);
  for (const name of names) {
    const c = await new Client(origin.href.replace('http:', 'ws:')).open();
    clients.push(c);
    c.send({ t: 'acct' });
    c.id = (await c.wait('acct')).id;
    c.send({ t: 'hello', look: { ...LOOK, name } });
    await c.wait('welcome');
    c.send({ t: 'profile', name, look: { ...LOOK, name } });
  }
  position(-190, 150);
  const ids = clients.map((c) => c.id);
  snap('arrival', await act(0, 'social.seen', { id: 'welcome' }));
  await act(0, 'social.message', { to: ids[1], text: 'hello' }, false);
  for (const [i, j] of [
    [0, 1],
    [1, 2],
    [2, 0],
  ]) {
    await act(i, 'social.request', { name: names[j] });
    await act(j, 'social.accept', { to: ids[i] });
  }
  const pulse = clients[0].wait(m => m.t === 'typing' && m.from === ids[1]);
  clients[1].send({t:'typing',to:ids[0]});
  assert.equal((await pulse).group, '');
  assert.equal(clients[2].msgs.filter(m => m.t === 'typing').length, 0);
  await act(1, 'social.message', { to: ids[0], text: 'Library?' });
  const social = await act(0, 'social.refresh');
  assert.equal(Object.keys(social.social.friends).length, 2);
  assert.equal(Object.keys(social.presence).length, 2);
  snap('friends', social);
  await act(0, 'social.group_message', { text: 'before lease' }, false);
  await act(0, 'housing.group_create');
  for (const i of [1, 2]) {
    await act(0, 'housing.group_invite', { who: ids[i] });
    const st = await act(i, 'core.state');
    await act(i, 'housing.group_join', { group: st.housing.invites[0].group });
  }
  const lease = await act(0, 'housing.sign', { building: 'lofts', type: '2br', group: true });
  await act(0, 'social.group_message', { text: 'Rent paid ✅' });
  for (const i of [1, 2]) assert.equal((await act(i, 'core.state')).social.mail.at(-1).group, lease.lease);
  assert.equal(lease.units[lease.lease].occupants.length, 3);
  assert.equal(lease.housing.next_due, DATA.college.epoch_utc + college.month_s);
  for (const i of [0, 1, 2]) {
    const st = await act(i, 'core.state');
    assert.equal(st.lease, lease.lease);
    assert.equal(st.money, DATA.college.start_money_cents - 77500);
    await act(i, 'jobs.apply', { job: 'sc_info', slots: ['mon-17'] });
    await act(i, 'school.enroll', {
      level: 'undergrad',
      subject: 'ACT',
      items: [{ code: 'ACT 221', sect: '1' }],
    });
  }
  const food = 'Café Ah-Roma',
    cafe = FOOD_VENUES[food],
    item = Object.keys(cafe.items)[0];
  await post('/venue-time', String(Date.parse('2026-12-04T12:15:00-05:00')));
  position(cafe.counter[0], cafe.counter[2], cafe.counter[1] - 1);
  for (const i of [0, 1, 2]) {
    await act(i, 'food.buy', { catalog: FOOD_CATALOG_VERSION, venue: food, item, order_id: 'lunch' });
    assert((await act(i, 'food.eat', { catalog: FOOD_CATALOG_VERSION, order_id: 'eat' })).last_meal_at > 0);
  }
  const event = Object.keys(LIFE.data.events).find((k) => LIFE.data.events[k].venue === 'browns');
  const game = LIFE.data.events[event],
    section = LIFE.data.teams.browns.sections[0].id;
  await post('/venue-time', String((game.opens + 60) * 1000));
  for (const i of [0, 1, 2])
    await act(i, 'life.ticket', {
      catalog: LIFE.version,
      venue: 'browns',
      event_id: event,
      item: section,
      channel: 'phone',
      order_id: 'football',
    });
  await act(0, 'social.visit', { event }, false);
  position(-1980, -415, 15);
  for (const i of [0, 1, 2]) await act(i, 'social.visit', { event });
  await post('/venue-time', String(Date.parse('2026-12-04T12:15:00-05:00')));
  const museum = 'rockhall-2026-12-04',
    desk = LIFE.data.venues.rockhall.kiosk;
  position(desk[0], desk[2], desk[1]);
  for (const i of [0, 1, 2])
    await act(i, 'life.ticket', {
      catalog: LIFE.version,
      venue: 'rockhall',
      event_id: museum,
      item: 'student',
      channel: i === 0 ? 'phone' : 'counter',
      order_id: 'admission',
    });
  position(-1661, -668, 124.8);
  for (const i of [0, 1, 2]) await act(i, 'social.visit', { event: museum });
  for (const i of [0, 1, 2]) assert.deepEqual((await act(i, 'core.state')).social.outings, [event, museum]);
  await at(1, 0, 550 / 60);
  for (const i of [0, 1, 2]) {
    await act(i, 'school.attend', { code: 'ACT 221' });
    await act(i, 'school.homework', { code: 'ACT 221' });
  }
  position(-12.6, 60);
  await at(1, 0, 17);
  for (const i of [0, 1, 2]) await act(i, 'jobs.shift_start', { job: 'sc_info' });
  await at(1, 0, 18);
  for (const i of [0, 1, 2]) {
    const st = await act(i, 'jobs.shift_end', { done: 10, errors: 0 });
    assert.equal(st.jobs.last.total, st.jobs.last.wage + Math.floor(st.jobs.last.wage * 0.05));
    if (i === 0) snap('payday', st);
  }
  await at(3, 0, 9);
  position(-28, -91);
  for (const i of [1, 2]) await act(0, 'social.study', { to: ids[i], code: 'ACT 221' });
  for (const [exam, week] of Object.entries(WEEK)) {
    await at(week, 0, 10);
    const key = makeExam(DATA.exams, 'ACT 221', exam, 1).key;
    const answers = [...key];
    if (exam === 'q3') answers[0] = -1;
    for (const i of [0, 1, 2]) {
      await act(i, 'school.paper', { code: 'ACT 221', exam });
      const st = await act(i, 'school.exam', { code: 'ACT 221', exam, answers });
      if (exam === 'q3')
        assert.equal(
          st.school.rec['ACT 221'].ex.q3,
          Math.min(100, Math.round((100 * (key.length - 1)) / key.length) + 3),
        );
    }
    if (week === 6) {
      const st = await act(0, 'social.refresh');
      assert(Object.values(st.rent).every((r) => r.owed === 0));
      assert(st.ledger.some((l) => JSON.stringify(l).includes('paid automatically')));
      snap('rent', st);
    }
  }
  await post('/prior-credits');
  await at(15, 5, 13);
  position(-152, 361);
  for (const i of [0, 1, 2]) await act(i, 'school.graduate');
  await at(1, 0, 9, 2);
  for (const i of [0, 1, 2]) {
    const st = await act(i, 'core.state');
    assert.equal(st.school.degrees[0].walked, 1);
    assert.equal(st.school.degrees[0].credits, 120);
    assert.equal(st.social.ceremony, 1);
  }
  const board = await act(0, 'social.board', { sem: 1 });
  assert.equal(board.board.grades.length, 3);
  assert.equal(board.board.earned.length, 3);
  snap('graduation', board);
  await act(0, 'social.ranking', { hidden: true });
  assert.equal((await act(1, 'social.board', { sem: 1 })).board.grades.length, 2);
  await act(1, 'social.message', { to: ids[0], text: 'shit' });
  await act(1, 'social.message', { to: ids[0], text: 'again' }, false);
  assert.equal((await act(0, 'core.state')).social.mail.at(-1).text, '•••');
  await act(0, 'social.report', { to: ids[1] });
  await act(0, 'social.block', { to: ids[1] });
  const pulsesBefore = clients[0].msgs.filter(m => m.t === 'typing').length;
  clients[1].send({t:'typing',to:ids[0]});
  await act(1, 'social.message', { to: ids[0], text: 'after block' }, false);
  await new Promise(resolve => setTimeout(resolve, 150));
  assert.equal(clients[0].msgs.filter(m => m.t === 'typing').length, pulsesBefore);
  if (process.argv[3]) {
    mkdirSync(process.argv[3], { recursive: true });
    writeFileSync(process.argv[3] + '/states.json', JSON.stringify(snapshots));
  }
  console.log(
    'PASS three friends, shared lease and rent, paid meals, Browns and Rock Hall outings, team wages, attendance, group study, six exams, graduation, rankings and chat safety',
  );
} finally {
  for (const c of clients) c.close();
}
