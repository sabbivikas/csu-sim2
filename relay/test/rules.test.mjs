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
    try { r = (m.apply || m.default?.apply)(structuredClone(c.world), c.pid, c.action, structuredClone(c.params ?? {}), c.now, DATA); }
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
console.log(`rules: ${pass} passed, ${fail} failed, ${skip} skipped (${files.length} case files)`);
console.log(fail ? 'RESULT: FAILED' : 'RESULT: OK');
process.exit(fail ? 1 : 0);
