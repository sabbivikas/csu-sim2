// node relay/test/run-story.mjs [snapshot-dir]. Local D1 only, isolated per run.
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { spawn, spawnSync } from 'node:child_process';
import net from 'node:net';
const cwd = new URL('..', import.meta.url).pathname;
const store = mkdtempSync(join(tmpdir(), 'csu-story-'));
const port = await new Promise((res) => {
  const s = net.createServer();
  s.listen(0, '127.0.0.1', () => {
    const p = s.address().port;
    s.close(() => res(p));
  });
});
const origin = 'http://127.0.0.1:' + port;
const dir = process.argv[2] && resolve(process.argv[2]);
let server;
try {
  const migration = spawnSync(
    'npx',
    ['-y', 'wrangler@4', 'd1', 'migrations', 'apply', 'csu-game', '--local', '--persist-to', store],
    { cwd, stdio: 'pipe' },
  );
  if (migration.status !== 0) throw Error(migration.stderr.toString());
  server = spawn(
    'npx',
    [
      '-y',
      'wrangler@4',
      'dev',
      'test/story-worker.js',
      '--ip',
      '127.0.0.1',
      '--port',
      String(port),
      '--persist-to',
      store,
    ],
    { cwd, detached: true, stdio: ['ignore', 'pipe', 'pipe'] },
  );
  await new Promise((res, rej) => {
    const timer = setTimeout(() => rej(Error('local relay startup timed out')), 60000);
    const output = (d) => {
      if (String(d).includes('Ready on')) {
        clearTimeout(timer);
        res();
      }
    };
    server.stdout.on('data', output);
    server.stderr.on('data', output);
    server.once('exit', () => {
      clearTimeout(timer);
      rej(Error('local relay exited'));
    });
  });
  const result = spawnSync(process.execPath, ['test/story-loop.mjs', origin, ...(dir ? [dir] : [])], {
    cwd,
    stdio: 'inherit',
    timeout: 180000,
  });
  process.exitCode = result.status ?? 1;
} finally {
  if (server?.pid) process.kill(-server.pid, 'SIGTERM');
  rmSync(store, { recursive: true, force: true });
}
