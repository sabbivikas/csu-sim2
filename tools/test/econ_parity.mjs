#!/usr/bin/env node
// Economy parity fuzz (review 4 Dec 2026, docs/overnight/review-2026-12-04.md). Plays random but plausible action
// sequences (housing, jobs, school; several players, time moving through semesters) through the server's JS rules
// (relay/src/rules/*.js) and writes every step to a trace; tools/test/econ_parity.gd replays each step through the
// GDScript rules (scripts/econ/econ.gd) and compares ok, error, the whole world and the events.
//   node tools/test/econ_parity.mjs [scenarios=120] [steps=60] [seed=1] [out=$TMPDIR/econ_parity.json]
//   godot --headless --path . --script res://tools/test/econ_parity.gd -- --trace=<out>
// The JS side also checks its own invariants (integer money).
import { writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const root = new URL('../../', import.meta.url);
const DATA = (await import(new URL('relay/src/gen/data.js', root))).default;
const housing = await import(new URL('relay/src/rules/housing.js', root));
const jobs = await import(new URL('relay/src/rules/jobs.js', root));
const school = await import(new URL('relay/src/rules/school.js', root));
const MODS = { housing, jobs, school };

const [NS = 120, NSTEPS = 60, SEED = 1, OUT = join(tmpdir(), 'econ_parity.json')] = process.argv.slice(2);
let seed = Number(SEED) >>> 0;
const rnd = () => { seed = (seed + 0x6D2B79F5) >>> 0; let t = seed; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const ri = (n) => Math.floor(rnd() * n);
const pick = (a) => a[ri(a.length)];
const C = DATA.college, EPOCH = C.epoch_utc, WEEK = 86400 * C.real_days_per_college_week, DAY = WEEK / 7, HOUR = DAY / 24, SEM = WEEK * C.weeks_per_semester;
const NAMES = ['Ari', 'Bea', 'Cal', 'Dee', 'Eli'];
const TYPES = DATA.housing.types;
const JOBS = DATA.jobs.jobs;
const CC = DATA.exams.courses.c, SS = DATA.exams.courses.s;
const CODES = Object.keys(CC).filter((c) => (SS[c] || []).length);
const EXAMS = Object.keys(school.WEEK);

// Every other scenario runs with an exam secret, as the relay does with EXAM_SECRET set (the GDScript replay lays the
// scenario's "secret" over its data the same way).
let SECRET = '';
const dataNow = () => (SECRET ? { ...DATA, exam_secret: SECRET } : DATA);
function run(world, pid, a, p, now) {
  const m = MODS[a.split('.')[0]];
  return m.apply(structuredClone(world), pid, a, structuredClone(p), now, dataNow());
}
// The next time >= now at which college (dow 0 = Monday, hour h) happens.
function nextAt(now, dow, h) {
  const real = now - EPOCH, wk = Math.floor(real / WEEK);
  for (let w = wk; w < wk + 3; w++) { const t = Math.floor(EPOCH + w * WEEK + dow * DAY + h * HOUR); if (t >= now) return t; }
  return now;
}
function params(world, pid, now) {
  const me = world.players[pid];
  const w = rnd();
  let p = {};
  const t = now + ri(1800);
  if (!me.origin && rnd() < 0.8) return ['housing.set_origin', { origin: pick(['domestic', 'international', 'domestic', 'mars']) }, t];
  if (!me.lease && rnd() < 0.7) {
    const r = rnd();
    if (r < 0.15) return ['housing.group_create', {}, t];
    if (r < 0.3) {
      const others = Object.values(world.players).filter((q) => q.id !== pid);
      return ['housing.group_invite', rnd() < 0.5 ? { name: pick(others).name } : { who: pick(others).id }, t];
    }
    if (r < 0.45) {
      const gs = Object.values(world.groups);
      if (gs.length) { const g = pick(gs); return ['housing.group_join', rnd() < 0.7 ? { code: g.code } : { group: g.id }, t]; }
    }
    if (r < 0.5) return ['housing.group_leave', {}, t];
    if (r < 0.55) return ['housing.listings', rnd() < 0.5 ? {} : { building: pick(TYPES).building }, t];
    const ty = pick(TYPES);
    p = { building: ty.building, type: ty.id };
    if (rnd() < 0.4) p.group = true;
    if (rnd() < 0.15) { const nums = housing.unitNumbers(ty); p.unit = housing.unitId(ty, pick(nums)); }
    return ['housing.sign', p, t];
  }
  if (w < 0.1) return ['housing.pay', {}, t];
  if (w < 0.13) return ['housing.renew', {}, t + ri(3 * 86400)];
  if (w < 0.15) return ['housing.move_out', {}, t];
  if (w < 0.2) return [pick(['housing.tick', 'jobs.tick', 'school.tick']), {}, now + ri(4 * 86400)];
  if (w < 0.27) {
    const job = pick(JOBS), slots = jobs.slotsOf(job);
    const want = []; for (let i = 0, n = 1 + ri(3); i < n; i++) want.push(pick(slots).id);
    return ['jobs.apply', { job: job.id, slots: rnd() < 0.3 ? [] : [...new Set(want)] }, t];
  }
  const held = Object.keys(me.jobs?.list || {});
  const sh = me.jobs?.shift || {};
  if (Object.keys(sh).length && w < 0.45) {
    const hours = Number(sh.hours) || 1;
    return ['jobs.shift_end', { done: ri(25), errors: ri(4) }, Math.max(now, Number(sh.started) + 30 + ri(Math.round((hours + 1.6) * HOUR)))];
  }
  if (held.length && w < 0.45) {
    const id = pick(held), rec = me.jobs.list[id];
    const s = pick(jobs.slotsOf(jobs.findJob(DATA.jobs, id)).filter((x) => (rec.slots || []).includes(x.id)).concat([{ dow: 0, start: 12 }]));
    if (rnd() < 0.4) return ['jobs.shift_start', rnd() < 0.9 ? { job: id, drop_in: true } : { job: id, drop_in: 1 }, now + ri(Math.round(30 * HOUR))];
    return ['jobs.shift_start', rnd() < 0.2 ? { job: id, drop_in: true } : { job: id }, Math.max(now, nextAt(now, s.dow, s.start - 0.6) + ri(Math.round(2 * HOUR)))];
  }
  if (w < 0.5) return [pick(['jobs.quit', 'jobs.set_food', 'jobs.buy_food']), { job: pick(held.concat(['x'])), plan: pick(['groceries', 'weekly14', 'caviar']), kind: 'swipe' }, t];
  const sch = me.school || {};
  const items = (sch.items || []).filter((x) => !x.kind);
  if (w < 0.6 || !items.length) {
    const level = pick(['undergrad', 'undergrad', 'undergrad', 'masters', 'phd']);
    const rg = { undergrad: [100, 499], masters: [500, 699], phd: [600, 999] }[level];
    const pool = CODES.filter((c) => CC[c][2] >= rg[0] && CC[c][2] <= rg[1]);
    const its = [];
    if (items.length && rnd() < 0.5) for (const it of items) if (rnd() < 0.6) its.push({ code: it.code, sect: it.sect });
    for (let i = 0, n = 1 + ri(4); i < n; i++) { const c = pick(pool); const s = pick(SS[c]); its.push(rnd() < 0.8 ? { code: c, sect: s[0], start: s[2] } : { code: c, sect: s[0] }); }
    if (level === 'phd' && rnd() < 0.5) its.push({ code: pick(['TA', 'LAB', 'ADV']) });
    const q = { level, subject: pick(['CIS', 'ACT', 'BIO']), items: its };
    if (rnd() < 0.2) q.legacy = Object.fromEntries(its.map((x) => [x.code, { on: ri(60), late: ri(5), miss: ri(5), hwDone: ri(9), hwMiss: ri(3), hwDue: ri(3) }]));
    return ['school.enroll', q, t];
  }
  const it = pick(items);
  if (w < 0.78) {
    const days = (it.days || []).map(Number);
    const d = days.length ? pick(days) : 1;          // school days: 0 Sun .. 6 Sat; college dow: 0 Mon
    const missed = rnd() < 0.15;
    const tt = nextAt(now, (d + 6) % 7, missed ? it.end + 0.2 : it.start - 0.1 + rnd() * 0.5);
    return ['school.attend', missed ? { code: it.code, missed: true } : { code: it.code }, Math.max(now, tt)];
  }
  if (w < 0.84) return ['school.homework', rnd() < 0.5 ? {} : { code: it.code }, t];
  if (w < 0.97) {
    const exam = pick(EXAMS);
    const semStart = EPOCH + Math.floor((now - EPOCH) / SEM) * SEM;
    let tt = semStart + (school.WEEK[exam] - 1) * WEEK + ri(WEEK);
    if (tt < now) tt = now + ri(600);
    const op = sch.open || {};
    if (op.code === it.code && op.exam && rnd() < 0.8) {
      const e = school.makeExam(DATA.exams, it.code, op.exam, sch.sem, op.salted === 1 ? SECRET : '');
      const ans = (e.key || []).map((k) => (rnd() < 0.7 ? k : ri(4)));
      return ['school.exam', { code: it.code, exam: op.exam, answers: ans }, now + ri(rnd() < 0.9 ? 900 : 4000)];
    }
    return [rnd() < 0.5 ? 'school.paper' : 'school.exam', { code: it.code, exam }, tt];
  }
  return ['school.graduate', {}, nextAt(now, 5, 13)];
}

const scen = [];
let bad = 0;
for (let s = 0; s < Number(NS); s++) {
  SECRET = s % 2 ? `fuzz-secret-${s}` : '';
  const n = 2 + ri(3), t0 = EPOCH + ri(2 * SEM);
  const world = { players: {}, units: {}, groups: {} };
  for (let i = 0; i < n; i++) {
    const id = 'p' + (i + 1);
    world.players[id] = { id, name: NAMES[i], origin: '', money: C.start_money_cents, created: t0, lease: '', housing: {}, jobs: {}, school: {}, ledger: [] };
  }
  let w = world, now = t0;
  const steps = [];
  for (let k = 0; k < Number(NSTEPS); k++) {
    const pid = 'p' + (1 + ri(n));
    let [a, p, t] = params(w, pid, now);
    t = Math.max(now, Math.floor(t));
    if (rnd() < 0.04) t += ri(5 * 86400);
    const r = run(w, pid, a, p, t);
    steps.push({ pid, a, p, now: t, w, ok: r.ok, error: r.error, after: r.ok ? r.world : w, events: r.ok ? r.events : [] });
    if (r.ok) {
      for (const q of Object.values(r.world.players)) {
        if (!Number.isSafeInteger(q.money)) { bad++; console.log(`INVARIANT scenario ${s} step ${k} ${a}: money of ${q.id} = ${q.money}`); }
      }
      w = r.world;
    }
    now = t;
  }
  scen.push({ secret: SECRET, steps });
}
writeFileSync(OUT, JSON.stringify({ seed: Number(SEED), scenarios: scen }));
const count = {};
for (const sc of scen) for (const st of sc.steps) { const k = st.a + (st.ok ? ' ok' : ' refused'); count[k] = (count[k] || 0) + 1; }
console.log(Object.entries(count).sort().map(([k, v]) => `${k}: ${v}`).join('\n'));
console.log(`econ parity trace: ${scen.length} scenarios, ${scen.length * NSTEPS} steps, ${bad} invariant failures -> ${OUT}`);
process.exit(bad ? 1 : 0);
