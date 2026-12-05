// csu-relay Worker (overnight build, 4 Dec 2026): sends each WebSocket to its shard (a Durable Object) and answers
// a plain-text status page. Connect: wss://relay.csusimulator.com (any path); ?shard=<name> only after a 'hop'.
import { layout, shards } from './zones.js';
import { weatherStore } from './weather.js';
export { Shard } from './shard.js';

export default {
  async scheduled(event, env) {
    const reading = await weatherStore(env).readClevelandWeather(event.scheduledTime);
    const mode = env.SHARDS === 'zones' ? 'zones' : 'one';
    await Promise.all(shards(mode).map(name =>
      env.SHARD.get(env.SHARD.idFromName(name)).broadcastClevelandWeather(reading)));
  },
  async fetch(req, env) {
    const url = new URL(req.url);
    const mode = env.SHARDS === 'zones' ? 'zones' : 'one';
    if (req.headers.get('Upgrade') === 'websocket') {
      const origins = String(env.ALLOWED_ORIGINS || '').split(',').map((s) => s.trim()).filter(Boolean);
      const origin = req.headers.get('Origin') || '';
      if (origins.length && origin && !origins.includes(origin)) return new Response('origin not allowed', { status: 403 });
      let shard = url.searchParams.get('shard') || '';
      if (!shards(mode).includes(shard)) shard = layout(mode).lawn;          // new players start on the main lawn
      const h = new Headers(req.headers);
      h.set('x-shard', shard);
      h.set('x-public', env.PUBLIC_WS || (url.protocol === 'https:' ? 'wss://' : 'ws://') + url.host);   // dev: --var PUBLIC_WS:ws://127.0.0.1:8787
      return env.SHARD.get(env.SHARD.idFromName(shard)).fetch(new Request(req.url, { headers: h }));
    }
    if (url.pathname === '/stats' && env.STATS === 'on') {          // local load tests only (wrangler dev --var STATS:on)
      const all = await Promise.all(shards(mode).map((s) =>
        env.SHARD.get(env.SHARD.idFromName(s)).fetch(new Request(url.origin + '/stats', { headers: { 'x-shard': s } })).then((r) => r.json())));
      return Response.json(all);
    }
    return new Response('campus relay (csu-relay): connect with a WebSocket. CSU Simulator, https://csusimulator.com\n',
      { headers: { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'public, max-age=300' } });
  },
};
