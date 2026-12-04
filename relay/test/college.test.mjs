import { readFileSync } from 'node:fs';
import { make } from '../src/rules/college.js';
const root = new URL('../../', import.meta.url);
const C = make(JSON.parse(readFileSync(new URL('data/college.json', root))));
let fails = 0;
for (const c of JSON.parse(readFileSync(new URL('tests/econ/college_cases.json', root)))) {
  const r = C.at(c.unix);
  const ok = r.semester === c.semester && r.week === c.week && r.dow === c.dow && Math.abs(r.hour - c.hour) < 0.01;
  if (!ok) fails++; console.log(ok ? 'PASS' : 'FAIL', c.unix, r);
}
console.log(fails ? `${fails} FAILED` : 'RESULT: OK'); process.exit(fails ? 1 : 0);
