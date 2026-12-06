// Only the local test runner selects this entry point.
import worker, { Shard as Campus } from '../src/index.js';
import { layout } from '../src/zones.js';
export class Shard extends Campus {
  setVenueTime(ms) {
    this.foodClock = () => ms;
    return true;
  }
  setTime(seconds) {
    this.collegeClock = () => seconds * 1000;
    return true;
  }
}
export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (req.method === 'POST') {
      if (u.pathname === '/venue-time') {
        await env.SHARD.get(env.SHARD.idFromName(layout('one').lawn)).setVenueTime(Number(await req.text()));
        return new Response('OK');
      }
      if (u.pathname === '/clock') {
        await env.SHARD.get(env.SHARD.idFromName(layout('one').lawn)).setTime(Number(await req.text()));
        return new Response('OK');
      }
      if (u.pathname === '/prior-credits') {
        // Returning seniors bring 117 credits. The final course, ceremony,
        // current grades and actual conferral still run through school rules.
        await env.DB.prepare(
          "UPDATE players SET school=json_set(school,'$.credits',117,'$.att_cr',117,'$.qp10',4212),ver=ver+1",
        ).run();
        return new Response('OK');
      }
    }
    return worker.fetch(req, env);
  },
};
