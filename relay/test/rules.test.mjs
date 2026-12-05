// Runs every shared economy test vector (tests/econ/<domain>_cases.json, format in docs/overnight/contract.md)
// against the server's JS rules (relay/src/rules/<domain>.js). The GDScript runner (tests/test_econ_rules.gd)
// runs the same files against scripts/econ/<domain>_rules.gd; both must pass every case.
import { readFileSync, readdirSync, existsSync } from 'node:fs';
const root = new URL('../../', import.meta.url), here = new URL('../', import.meta.url);
const readJson = (p, d) => { try { return JSON.parse(readFileSync(new URL(p, root))); } catch { return d; } };
const DATA = (await import(new URL('src/gen/data.js', here))).default;   // same bundle the Worker uses (tools/gen.mjs)
const mods = {};
async function mod(domain) {
  if (domain in mods) return mods[domain];
  const f = new URL(`src/rules/${domain}.js`, here);
  return (mods[domain] = existsSync(f) ? await import(f) : null);
}
const get = (o, path) => path.split('.').reduce((v, k) => (v == null ? undefined : v[k]), o);
const same = (a, b) => (a == null && b == null) || (typeof a === 'number' && typeof b === 'number' ? Math.abs(a - b) < 1e-6 : JSON.stringify(a) === JSON.stringify(b));
let pass = 0, fail = 0, skip = 0;
const files = readdirSync(new URL('tests/econ/', root)).filter((f) => f.endsWith('_cases.json') && f !== 'college_cases.json').sort();
for (const f of files) {
  const cases = readJson('tests/econ/' + f, []);
  for (const c of cases) {
    const domain = String(c.action || '').split('.')[0], m = await mod(domain);
    if (!m) { skip++; console.log(`SKIP ${f} ${c.name}: no relay/src/rules/${domain}.js`); continue; }
    let r, why = [];
    // a case's own "data" keys laid over the real data, as tests/test_econ_rules.gd does (review 4 Dec 2026, finding 11)
    const data = c.data && typeof c.data === 'object' && !Array.isArray(c.data) ? { ...DATA, ...structuredClone(c.data) } : DATA;
    try { r = (m.apply || m.default?.apply)(structuredClone(c.world), c.pid, c.action, structuredClone(c.params ?? {}), c.now, data); }
    catch (e) { r = null; why.push('threw ' + e.message); }
    const ex = c.expect || {};
    if (r) {
      if ('ok' in ex && !!r.ok !== !!ex.ok) why.push(`ok ${r.ok} (error '${r.error}') != ${ex.ok}`);
      if ('error' in ex && String(r.error ?? '') !== String(ex.error)) why.push(`error '${r.error}' != '${ex.error}'`);
      for (const [pid, cents] of Object.entries(ex.money || {})) { const v = r.world?.players?.[pid]?.money; if (v !== cents) why.push(`money ${pid} ${v} != ${cents}`); }
      for (const [p, v] of Object.entries(ex.paths || {})) { const g = get(r.world, p); if (!same(g, v)) why.push(`${p} = ${JSON.stringify(g)} != ${JSON.stringify(v)}`); }
      if (r.ok) for (const [pid, p] of Object.entries(r.world?.players || {})) if (!Number.isSafeInteger(p.money)) why.push(`money of ${pid} not integer cents: ${p.money}`);
    }
    if (why.length) { fail++; console.log(`FAIL ${f} ${c.name}: ${why.join('; ')}`); } else { pass++; console.log(`PASS ${f} ${c.name}`); }
  }
}
// The relay's exam secret (review 4 Dec 2026, finding 7): env.EXAM_SECRET goes into the rules' data, never elsewhere;
// unset, the data is the bundle itself (public seed). school.paper gives a paper without the key.
{
  const { withSecret } = await import(new URL('src/econ.js', here));
  const school = await mod('school');
  const check = (name, cond, why = '') => { if (cond) { pass++; console.log(`PASS secret ${name}`); } else { fail++; console.log(`FAIL secret ${name} ${why}`); } };
  check('unset: the bundle as it is', withSecret(DATA, {}) === DATA && withSecret(DATA, { EXAM_SECRET: '' }) === DATA);
  const sd = withSecret(DATA, { EXAM_SECRET: 's3' });
  check('set: data.exam_secret, the bundle untouched', sd.exam_secret === 's3' && !('exam_secret' in DATA) && sd.exams === DATA.exams);
  const pub = school.makeExam(DATA.exams, 'ACT 221', 'q3', 1), sal = school.makeExam(DATA.exams, 'ACT 221', 'q3', 1, 's3');
  check('the secret changes the paper', JSON.stringify(pub.q) !== JSON.stringify(sal.q) && pub.id === sal.id);
  const E = DATA.college.epoch_utc, w3 = E + 2 * 86400 + 2 * 86400 / 7 + 11 * 86400 / 168;
  const it = { code: 'ACT 221', title: 'x', sect: '1', days: [1, 3, 5], start: 550 / 60, end: 10, room: 'BU 202', credits: 3 };
  const w = { players: { p1: { id: 'p1', name: 'A', origin: 'domestic', money: 1, created: E, lease: 'u1', housing: {}, jobs: {}, ledger: [],
    school: { level: 'undergrad', subject: 'ACT', need: 120, min10: 20, sem: 1, items: [it], rec: {}, done: {}, open: {}, hist: [] } } }, units: {}, groups: {} };
  const r = school.apply(w, 'p1', 'school.paper', { code: 'ACT 221', exam: 'q3' }, Math.floor(w3), sd);
  const txt = JSON.stringify(r.world.players.p1);
  check('school.paper: the salted paper, no key, no secret in the player', r.ok && JSON.stringify(r.world.players.p1.school.open.paper.q) === JSON.stringify(sal.q)
    && !/"key"/.test(txt) && !txt.includes('s3"'), r.error);
  const h = school.apply(r.world, 'p1', 'school.exam', { code: 'ACT 221', exam: 'q3', answers: sal.key }, Math.floor(w3) + 60, sd);
  check('handed in: scored with the secret', h.ok && h.world.players.p1.school.rec['ACT 221'].ex.q3 === 100, h.error);
}
console.log(`rules: ${pass} passed, ${fail} failed, ${skip} skipped (${files.length} case files)`);
console.log(fail ? 'RESULT: FAILED' : 'RESULT: OK');
process.exit(fail ? 1 : 0);
