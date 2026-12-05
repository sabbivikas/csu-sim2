import assert from 'node:assert/strict';
import { test } from 'node:test';
import { ClevelandWeather, weatherStore } from '../src/weather.js';

const start = Date.UTC(2026, 11, 4, 16, 14, 59);
const quarter = 900_000;
function station(at, overrides = {}) {
  return { icaoId: 'KBKL', obsTime: at / 1000, cover: 'BKN', temp: 10, wdir: 270, wspd: 10, ...overrides };
}
function fixture() {
  const rows = new Map();
  const storage = { get: async k => structuredClone(rows.get(k)), put: async (k, v) => rows.set(k, structuredClone(v)) };
  let calls = 0;
  const f = {
    reply: () => Response.json([station(start, { wxString: '-RA' })]),
    room: () => new ClevelandWeather(storage, async (url) => {
      assert.equal(new URL(url).searchParams.get('ids'), 'KBKL');
      calls++;
      return f.reply();
    }),
    count: () => calls,
  };
  return f;
}

test('all rooms and cron share the durable attempt, including across a quarter-hour boundary and eviction', async () => {
  const f = fixture(), cache = f.room();
  const env = { SHARD: { idFromName: name => name, get: name => { assert.equal(name, 'cleveland-weather'); return cache; } } };
  const packets = await Promise.all(Array.from({ length: 32 }, (_, i) => weatherStore(env).read(start, i % 2 === 0)));
  assert.equal(f.count(), 1);
  packets.forEach(p => assert.deepEqual(p, packets[0]));
  const p = packets[0];
  assert.equal(p.current.weather_code, 63);
  assert.equal(p.current.temperature_2m, 50);
  assert.equal(p.current.wind_direction_10m, 270);
  assert.ok(Math.abs(p.current.wind_speed_10m - 11.508) < .001);
  assert.deepEqual(await f.room().read(start + 1000, true), p);
  assert.deepEqual(await f.room().read(start + quarter), p); // A late join cannot privately advance its room.
  f.reply = () => Response.json([station(start + quarter, { wxString: '+SN' })]);
  const next = await f.room().read(start + quarter, true);
  assert.ok(next.interval > p.interval);
  assert.equal(next.current.weather_code, 75);
  assert.deepEqual(await f.room().read(start + quarter + 1), next);
  assert.equal(f.count(), 2);
});

test('outages retain the original expiry and then yield fair weather for old and new clients', async () => {
  const f = fixture();
  const original = await f.room().read(start);
  f.reply = () => { throw Error('offline'); };
  const stale = await f.room().read(start + quarter, true);
  assert.deepEqual(stale.current, original.current);
  assert.equal(stale.expires, original.expires);
  assert.deepEqual(await f.room().read(start + quarter + 1, true), stale);
  assert.equal(f.count(), 2);
  const expired = await f.room().read(original.expires * 1000);
  assert.equal(expired.current, null);
  f.reply = () => Response.json([station(start + 8 * quarter, { wxString: 'TSRA' })]);
  assert.equal((await f.room().read(start + 8 * quarter, true)).current.weather_code, 95);
});

test('wrong station, malformed, missing, future and stale observations use the same cold fallback', async () => {
  for (const body of ['bad JSON', [], [station(start, { icaoId: 'KLAX' })], [station(start, { temp: null })],
    [station(start + 3600_000)], [station(start - 7200_000)]]) {
    const f = fixture();
    f.reply = () => typeof body === 'string' ? new Response(body) : Response.json(body);
    const p = await f.room().read(start);
    assert.equal(p.current, null);
    assert.deepEqual(await f.room().read(start + 1), p);
    assert.equal(f.count(), 1);
  }
});
