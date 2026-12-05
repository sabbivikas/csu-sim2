#!/usr/bin/env node
// The school rules in JS (relay/src/rules/school.js) against tests/econ/school_cases.json, the exam generator
// against tools/test/school_exam_fixture.json (written by school_exam_test.gd), and a failed action leaves the
// world untouched.   node tools/test/school_rules_test.mjs
import { readFileSync } from 'node:fs';
import { apply, makeExam, hash32, ORDER } from '../../relay/src/rules/school.js';

const root = new URL('../../', import.meta.url).pathname;
const J = (p) => JSON.parse(readFileSync(root + p, 'utf8'));
const data = { college: J('data/college.json'), exams: { bank: J('data/exams/bank.json'), courses: J('data/exams/courses.json') } };
let pass = 0, fail = 0;
const bad = (m) => { fail++; console.log('FAIL ' + m); };

function path(v, keys) {
  for (const k of keys) {
    if (Array.isArray(v) && /^\d+$/.test(k) && +k < v.length) v = v[+k];
    else if (v && typeof v === 'object' && !Array.isArray(v) && k in v) v = v[k];
    else return null;
  }
  return v;
}
function same(a, b) {
  if (typeof a === 'number' || typeof b === 'number') return typeof a === 'number' && typeof b === 'number' && Math.abs(a - b) < 1e-6;
  if (Array.isArray(a) && Array.isArray(b)) return a.length === b.length && a.every((x, i) => same(x, b[i]));
  if (a && b && typeof a === 'object' && typeof b === 'object' && !Array.isArray(a) && !Array.isArray(b)) {
    const ka = Object.keys(a), kb = Object.keys(b);
    return ka.length === kb.length && ka.every((k) => k in b && same(a[k], b[k]));
  }
  return a === b;
}

for (const c of J('tests/econ/school_cases.json')) {
  const before = JSON.stringify(c.world);
  const r = apply(c.world, c.pid, c.action, c.params || {}, c.now, c.data ? { ...data, ...c.data } : data);   // a case's data laid over
  const ex = c.expect || {}, why = [];
  if ('ok' in ex && ex.ok !== r.ok) why.push(`ok ${r.ok}, expected ${ex.ok} (error '${r.error}')`);
  if ('error' in ex && ex.error !== r.error) why.push(`error '${r.error}', expected '${ex.error}'`);
  for (const [p, want] of Object.entries(ex.paths || {})) {
    const got = path(r.world, p.split('.'));
    if (!same(got, want)) why.push(`${p} = ${JSON.stringify(got)}, expected ${JSON.stringify(want)}`);
  }
  for (const [pid, want] of Object.entries(ex.money || {})) {
    const got = path(r.world, ['players', pid, 'money']);
    if (!same(got, want)) why.push(`money[${pid}] ${got}, expected ${want}`);
  }
  if (!r.ok && JSON.stringify(c.world) !== before) why.push('a failed action changed the world');
  if (why.length) bad(`${c.name}: ${why.join('; ')}`); else pass++;
}
const nCases = pass + fail;

// Exam fixture: the GDScript generator's keys and text hashes.
const sig = (e) => hash32(e.q.flatMap((q) => [q.s, q.c.join('|')]).join('\n'));
const fx = J('tools/test/school_exam_fixture.json');
let fxOk = 0;
for (const [code, exam, sem, key, h] of fx.rows) {
  const e = makeExam(data.exams, code, exam, sem);
  if (same(e.key, key) && sig(e) === h) fxOk++; else bad(`fixture ${code} ${exam} ${sem}: key ${JSON.stringify(e.key)} vs ${JSON.stringify(key)}, sig ${sig(e)} vs ${h}`);
}
if (fxOk === fx.rows.length) pass++;
// Every course, every exam: generated without throwing.
let n = 0;
const t0 = Date.now();
for (const code of Object.keys(data.exams.courses.c)) for (const e of ORDER) { makeExam(data.exams, code, e, 1); n++; }
console.log(`JS generated ${n} exams in ${Date.now() - t0} ms`);
console.log(`school cases (JS): ${nCases - fail} of ${nCases} passed; exam fixture ${fxOk} of ${fx.rows.length}`);
console.log(`SCHOOL RULES JS ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
