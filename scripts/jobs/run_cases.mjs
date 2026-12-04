// Quick runner for tests/econ/jobs_cases.json against relay/src/rules/jobs.js (jobs agent; the shared runner is
// relay/test/rules.test.mjs). Also checks every jobs.json slot lies inside its place's opening hours.
//   node scripts/jobs/run_cases.mjs
import { readFileSync } from 'node:fs';
import { apply, slotsOf } from '../../relay/src/rules/jobs.js';
const root = new URL('../../', import.meta.url);
const read = (p) => JSON.parse(readFileSync(new URL(p, root), 'utf8'));
const data = { college: read('data/college.json'), jobs: read('data/jobs.json'), housing: {}, exams: {} };
const cases = read('tests/econ/jobs_cases.json');
const eq = (a, b) => {
  if (typeof a === 'number' && typeof b === 'number') return a === b;
  if (Array.isArray(a) && Array.isArray(b)) return a.length === b.length && a.every((x, i) => eq(x, b[i]));
  if (a && b && typeof a === 'object' && typeof b === 'object') {
    const ka = Object.keys(a), kb = Object.keys(b);
    return ka.length === kb.length && ka.every((k) => eq(a[k], b[k]));
  }
  return a === b;
};
let pass = 0, fail = 0;
for (const c of cases) {
  const w = structuredClone(c.world);
  const r = apply(w, c.pid, c.action, c.params, c.now, data);
  const bad = [];
  if (r.ok !== c.expect.ok) bad.push(`ok ${r.ok} (${r.error})`);
  if ('error' in c.expect && r.error !== c.expect.error) bad.push(`error "${r.error}"`);
  for (const [pid, m] of Object.entries(c.expect.money || {})) if (r.world.players[pid].money !== m) bad.push(`money ${r.world.players[pid].money} != ${m}`);
  for (const [path, v] of Object.entries(c.expect.paths || {})) {
    let x = r.world;
    for (const k of path.split('.')) x = x == null ? undefined : x[k];
    if (!eq(x, v)) bad.push(`${path} = ${JSON.stringify(x)} != ${JSON.stringify(v)}`);
  }
  if (bad.length) { fail++; console.log('FAIL', c.name, bad.join('; ')); } else pass++;
}
// Slots inside opening hours.
const DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const daysOf = (spec) => { if (spec === 'daily') return [0, 1, 2, 3, 4, 5, 6]; const [a, b = a] = spec.split('-').map((d) => DAYS.indexOf(d)); const o = []; for (let i = a, n = 0; n < 7; n++) { o.push(i); if (i === b) break; i = (i + 1) % 7; } return o; };
const mins = (hm) => { const [h, m] = hm.split(':').map(Number); return h * 60 + m; };
let hoursBad = 0;
for (const j of data.jobs.jobs) for (const s of slotsOf(j)) {
  let ok = false;
  for (const [spec, v] of Object.entries(j.open)) if (daysOf(spec).includes(s.dow) && v !== 'closed') {
    const [a, b] = v.split('-').map(mins);
    const end = b <= a ? b + 1440 : b;
    if (s.start * 60 >= a && (s.start + s.hours) * 60 <= end) ok = true;
  }
  if (!ok) { hoursBad++; console.log('SLOT OUTSIDE HOURS', j.id, s.id); }
}
console.log(`jobs rules (JS): ${pass} passed, ${fail} failed; slots outside opening hours: ${hoursBad}`);
process.exit(fail || hoursBad ? 1 : 0);
