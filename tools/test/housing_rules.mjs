#!/usr/bin/env node
// Runs tests/econ/housing_cases.json against relay/src/rules/housing.js (housing agent's own runner, 4 Dec 2026;
// the shared one is relay/test/rules.test.mjs). Same case format and checks as tests/test_econ_rules.gd.
//   node tools/test/housing_rules.mjs
import { readFileSync, existsSync } from 'node:fs';
import { apply } from '../../relay/src/rules/housing.js';
const root = new URL('../../', import.meta.url).pathname;
const J = (p, d) => (existsSync(root + p) ? JSON.parse(readFileSync(root + p, 'utf8')) : d);
const base = { college: J('data/college.json', {}), housing: J('data/housing.json', {}), jobs: J('data/jobs.json', {}), exams: {} };
const cases = J('tests/econ/housing_cases.json', []);
const path = (v, keys) => { for (const k of keys) { if (v == null || typeof v !== 'object' || !(k in v)) return null; v = v[k]; } return v; };
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b) || (typeof a === 'number' && typeof b === 'number' && Math.abs(a - b) < 1e-6);
let pass = 0, fail = 0;
for (const c of cases) {
  if (!c.action) continue;
  const data = c.data ? { ...base, ...c.data } : base;
  const r = apply(JSON.parse(JSON.stringify(c.world || {})), c.pid, c.action, c.params || {}, c.now | 0, data);
  const why = [], ex = c.expect || {};
  if ('ok' in ex && ex.ok !== r.ok) why.push(`ok ${r.ok}, expected ${ex.ok} (error '${r.error}')`);
  if ('error' in ex && ex.error !== r.error) why.push(`error '${r.error}', expected '${ex.error}'`);
  const w = r.ok ? r.world : c.world;
  for (const [pid, m] of Object.entries(ex.money || {})) { const g = path(w, ['players', pid, 'money']); if (!same(g, m)) why.push(`money[${pid}] ${g}, expected ${m}`); }
  for (const [p, v] of Object.entries(ex.paths || {})) { const g = path(w, p.split('.')); if (!same(g, v)) why.push(`${p} = ${JSON.stringify(g)}, expected ${JSON.stringify(v)}`); }
  if (process.argv.includes('-v')) for (const e of r.events) console.log('   ev', e.to, e.text);
  if (why.length) { fail++; console.log('FAIL ' + c.name + ': ' + why.join('; ')); } else { pass++; console.log('PASS ' + c.name); }
}
console.log(`housing rules (JS): ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
