// npm test: unit tests (college, rules vectors, zones), then the protocol tests against two local wrangler dev
// relays (SHARDS=one and SHARDS=zones), each with its own fresh local D1. Never touches the live relay.
import { spawn, spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { resolve } from 'node:path';
import net from 'node:net';
const freePort = () => new Promise((res) => { const s = net.createServer().listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => res(p)); }); });
const here = new URL('..', import.meta.url).pathname;
let failed = [];
function run(cmd, args, label) {
  const r = spawnSync(cmd, args, { cwd: here, stdio: 'inherit' });
  if (r.status !== 0) failed.push(label);
}
run('node', ['test/college.test.mjs'], 'college');
run('node', ['test/rules.test.mjs'], 'rules');
run('node', ['test/zones.test.mjs'], 'zones');
run('node', ['--test', 'test/weather.test.mjs'], 'weather');
run('node', ['--test', 'test/food.test.mjs'], 'food');
run('node', ['--test', '../tools/life/test_economy_transactions.mjs'], 'life');   // tickets, admissions, concessions (src/life.mjs)
async function relay(mode, port) {
  const dir = `.wrangler/test-${mode}`;
  rmSync(here + dir, { recursive: true, force: true });
  spawnSync('npx', ['-y', 'wrangler@4', 'd1', 'migrations', 'apply', 'csu-game', '--local', '--persist-to', dir], { cwd: here, stdio: 'ignore' });
  const p = spawn('npx', ['-y', 'wrangler@4', 'dev', 'test/food-worker.js', '--test-scheduled', '--port', String(port), '--var', `SHARDS:${mode}`, '--var', `PUBLIC_WS:ws://127.0.0.1:${port}`, '--persist-to', dir,
    ...(mode === 'zones' ? ['--var', 'EXAM_SECRET:protocol-test'] : [])],   // one relay with an exam secret, one without
    { cwd: here, stdio: ['ignore', 'pipe', 'pipe'], detached: true });
  let log = '';
  await new Promise((res, rej) => {
    const t = setTimeout(() => rej(new Error('wrangler dev did not start:\n' + log.slice(-2000))), 60000);
    const on = (d) => { log += d; if (/Ready on/.test(log)) { clearTimeout(t); res(); } };
    p.stdout.on('data', on); p.stderr.on('data', on);
  });
  return p;
}
for (const mode of ['one', 'zones']) {
  let p; const port = await freePort();   // other agents run their own wrangler dev on 879x
  try {
    p = await relay(mode, port);
    run('node', ['test/weather-wire.mjs', String(port), mode], `weather-wire-${mode}`);
    run('node', ['test/protocol.test.mjs', `ws://127.0.0.1:${port}`, mode], `protocol-${mode}`);
    run('node', ['test/food-socket.test.mjs', `ws://127.0.0.1:${port}`, mode], `food-socket-${mode}`);
    if (mode === 'one' && process.argv.includes('--food-client')) {
      const profile = mkdtempSync(resolve(here, '../.godot/counter-flow.'));
      const r = spawnSync('godot', ['--headless', '--path', '..', '--log-file', profile + '/game.log',
        '--script', 'res://tools/food/test_relay_counter.gd', '--', '--server=ws://127.0.0.1:' + port,
        '--notitle', '--weather=off', '--time=2026-12-04T12:15', '--inside-at=-27.85,0,52.43,0'], {
        cwd: here, stdio: 'inherit', timeout: 120000,
        env: {...process.env, HOME: profile, CFFIXED_USER_HOME: profile, XDG_DATA_HOME: profile + '/data', CSU_TEST_PROFILE: profile},
      });
      if (r.status !== 0) failed.push('godot-food-client');
    }
  } catch (e) { console.log(e.message); failed.push(`protocol-${mode}`); }
  finally { if (p) try { process.kill(-p.pid, 'SIGTERM'); } catch { } }
}
console.log(failed.length ? `npm test: FAILED (${failed.join(', ')})` : 'npm test: all passed');
process.exit(failed.length ? 1 : 0);
