// Two real WebSockets and Wrangler's local scheduler. Both a live record and the cold fallback are valid.
import assert from 'node:assert/strict';
import { Client } from './client.mjs';
const [port, mode] = process.argv.slice(2);
const base = '127.0.0.1:' + Number(port);
const clients = [];
const payload = ({ _at, _len, ...message }) => message;
try {
  const initial = await Promise.all(['lawn', 'east'].map(async zone => {
    const url = 'ws://' + base + (mode === 'zones' ? '/?shard=z-' + zone : '');
    const c = await new Client(url, zone).open();
    clients.push(c);
    c.send({ t: 'acct', google_token: 'reserved' }); // Identify as a Godot client without creating an account.
    await c.wait('err', 4000, true);
    c.send({ t: 'hello', look: {} });
    return payload(await c.wait('weather', 15000, true));
  }));
  assert.deepEqual(initial[0], initial[1]);
  if (process.argv.includes('--require-reading')) assert.ok(initial[0].current, 'live KBKL observation required');
  console.log('Joined with', initial[0].current ? 'KBKL observation' : 'fair fallback');
  const delivered = clients.map(c => c.wait('weather', 15000));
  const response = await fetch('http://' + base + '/__scheduled?cron=*/15+*+*+*+*');
  assert.ok(response.ok);
  const frames = (await Promise.all(delivered)).map(payload);
  assert.deepEqual(frames[0], frames[1]);
  assert.ok(frames[0].interval >= initial[0].interval);
  console.log('Weather join and scheduled broadcast agree on both sockets (' + mode + ')');
} finally {
  for (const c of clients) c.close();
}
