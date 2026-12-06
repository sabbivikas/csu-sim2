// One shard of the campus relay: a SQLite-backed Durable Object holding the WebSockets (Hibernation API) of the
// players in its zones (overnight build, 4 Dec 2026). See relay/PROTOCOL.md for the wire format.
//
// - Old messages byte-compatible with tools/net/relay.mjs: hello/look/s/chat up; welcome/count/join/leave/look/
//   snap/chat down. New: acct, recover, profile, act/res/st/ev, emote, hop, ping/pong.
// - Interest management: a player gets 'join' (with look) when another comes within 170 m and 'leave' past 185 m;
//   snap entries for players within 60 m whenever they move (up to 5 a second), 60-170 m about 3 a second, none
//   beyond; a player who stops is sent for 3 s more (so clients see the speed fall to 0), then nothing.
// - Zones: every player's zone is tracked (src/zones.js); with SHARDS=one (default) all zones live here and a zone
//   change is only a counter. With SHARDS=zones, a player with an account whose zone belongs to another shard gets
//   {t:'hop', url} and reconnects there; shards exchange the players within 185 m of each other's zones (RPC feed,
//   5 a second while there is someone on both sides) so people near borders still see each other.
import { DurableObject } from 'cloudflare:workers';
import { cleanLook, cleanName, cleanEmote, num, Bucket, Windows } from './util.js';
import { zoneOf, layout, shards, shardDist, SPAWN, NEAR, FAR, FAR_OUT } from './zones.js';
import { createGuest, resume, recover, saveProfile } from './accounts.js';
import { runLife } from './life.mjs';
import LIFE from './gen/life.json' with { type: 'json' };
import { runFood } from './food.js';
import { runActions, stateOf, loadState, withSecret, Loader } from './econ.js';
import { domains } from './gen/domains.js';
import { ClevelandWeather, weatherStore } from './weather.js';
import { appearance, covered } from "../../data/wardrobe/relay.mjs"; // styles
import { reportMessage } from './chat_report.js';
import { leaderboard } from './story_board.js';
import VENUES from '../../data/life/venues.json' with { type: 'json' };
import DATA from './gen/data.js';

const TICK_MS = 100, S_MIN_MS = 190, SETTLE_MS = 3000, IDLE_TICKS = 30, CHUNK = 40, MAX_FRAME = 4096;
const TICK_EVERY_S = 60, SWEEP_MS = 5 * 60 * 1000, GHOST_MS = 1200, DEPART_MS = 2500;
const ACT_RE = /^(core|housing|jobs|school|social)\.[a-z0-9_]{1,40}$/;
const send = (ws, msg) => { try { ws.send(typeof msg === 'string' ? msg : JSON.stringify(msg)); return true; } catch { return false; } };
const J = (s, d) => { try { return JSON.parse(s); } catch { return d; } };
const dist2 = (a, b) => Math.hypot(a[1] - b[1], a[3] - b[3]);

export class Shard extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.env = env;
    this.weatherSource = new ClevelandWeather(ctx.storage);
    this.foodClock = Date.now;
    this.collegeClock = Date.now;
    this.mode = env.SHARDS === 'zones' ? 'zones' : 'one';
    this.maxClients = +env.MAX_CLIENTS || 600;
    this.data = withSecret(DATA, env);  // the rules' data plus the server-only exam secret (EXAM_SECRET), if set
    this.conns = new Map();          // ws -> c
    this.byId = new Map();           // cid -> c (joined or not)
    this.ghosts = new Map();         // id -> {id, name, look, st, lastMove, chg, ts, from, departing}
    this.tickNo = 0; this.loop = null; this.idle = 0; this.q = Promise.resolve();
    this.nextCid = 1; this.lastCount = 0; this.countTimer = null;
    this.ipConns = new Map();
    this.ipCreate = new Windows(600, +env.ACCT_PER_IP || 30); this.ipFail = new Windows(3600, 30); this.shardCreate = new Windows(3600, +env.ACCT_PER_HOUR || 300);
    this.lastFeedFrom = new Map(); this.feedBusy = new Set(); this.emotesOut = [];
    this.stats = { since: Date.now(), msgsIn: 0, bytesIn: 0, msgsOut: 0, bytesOut: 0, snapMsgs: 0, snapBytes: 0, snapMax: 0,
      snapEntries: 0, joinsOut: 0, leavesOut: 0, zoneChanges: 0, hops: 0, feedsSent: 0, feedsRecv: 0, dropped: 0, errors: 0,
      acts: 0, actsOk: 0, ticksRun: 0, accounts: 0, chats: 0, emotes: 0, ticks: 0 };
    try { ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('{"t":"ping"}', '{"t":"pong"}')); } catch { }
    for (const ws of ctx.getWebSockets()) {           // waking from hibernation: rebuild from the attachments
      const a = ws.deserializeAttachment() || {};
      const c = this.mk(ws, a);
      this.name = this.name || a.sh;
      this.nextCid = Math.max(this.nextCid, (a.cid % 100000) + 1);
    }
    for (const c of this.conns.values()) for (const id of c.knownList || []) c.known.add(id);
  }

  mk(ws, a) {
    const c = {
      ws, cid: a.cid, sh: a.sh, joined: !!a.joined, name: a.name || 'Viking ' + a.cid, look: a.look || {}, st: a.st || null,
      zone: a.zone || '', pid: a.pid || '', godot: !!a.godot, num: a.num || 0, ip: a.ip || '', host: a.host || '', hopOK: !!a.pid,
      cover: a.cover || 0, coveredProfile: !!a.coveredProfile, profileWrite: Promise.resolve(), known: new Set(), knownList: a.known || [], forced: new Set(), chg: false, lastMove: 0, lastS: 0, lastTick: a.lt || 0,
      phase: (a.cid || 0) % 15, needInterest: true, hopping: false, acctTries: 0, recTries: 0, acctP: null,
      all: new Bucket(30, 60), chat: new Bucket(1, 1), typing: new Bucket(0.5, 2), look_: new Bucket(2, 2), emote: new Bucket(1, 3), act: new Bucket(4, 8), prof: new Bucket(0.5, 2), drops: 0,
    };
    this.conns.set(ws, c); this.byId.set(c.cid, c);
    return c;
  }
  persist(c) {
    try {
      c.ws.serializeAttachment({ cid: c.cid, sh: c.sh, joined: c.joined, name: c.name, look: c.look, st: c.st, zone: c.zone,
        pid: c.pid, godot: c.godot, num: c.num, ip: c.ip, host: c.host, lt: c.lastTick, cover: c.cover, coveredProfile: c.coveredProfile, known: [...c.known].slice(0, 1500) });
    } catch { this.stats.errors++; }
  }
  out(ws, msg) {
    const t = typeof msg === 'string' ? msg : JSON.stringify(msg);
    if (send(ws, t)) { this.stats.msgsOut++; this.stats.bytesOut += t.length; }
  }
  shardIndex() { return Math.max(0, shards(this.mode).indexOf(this.name)); }

  async readClevelandWeather(scheduledTime) {
    return this.weatherSource.read(scheduledTime ?? Date.now(), scheduledTime !== undefined);
  }
  broadcastClevelandWeather(reading) {
    for (const c of this.conns.values()) if (c.joined && c.godot) this.out(c.ws, reading);
  }
  async sendClevelandWeather(c) {
    const reading = await weatherStore(this.env).readClevelandWeather();
    if (reading && this.conns.has(c.ws)) this.out(c.ws, reading);
  }

  // ---- HTTP: WebSocket upgrade and stats ----------------------------------------------------------------------
  async fetch(req) {
    const url = new URL(req.url);
    this.name = this.name || req.headers.get('x-shard') || 'campus';
    if (url.pathname === '/stats') return Response.json(this.statsNow());
    if (req.headers.get('Upgrade') !== 'websocket') return new Response('expected a WebSocket', { status: 426 });
    const ip = req.headers.get('CF-Connecting-IP') || req.headers.get('x-real-ip') || 'local';
    if (this.conns.size >= this.maxClients) return new Response('campus is full', { status: 503 });
    if ((this.ipConns.get(ip) || 0) >= (+this.env.MAX_PER_IP || 12)) return new Response('too many connections', { status: 429 });
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    const cid = 1000000 + this.shardIndex() * 100000 + (this.nextCid++ % 100000);
    const host = req.headers.get('x-public') || '';
    const c = this.mk(pair[1], { cid, sh: this.name, ip, host });
    c.knownList = [];
    this.ipConns.set(ip, (this.ipConns.get(ip) || 0) + 1);
    this.persist(c);
    this.out(pair[1], { t: 'count', n: this.conns.size });
    this.countSoon();
    return new Response(null, { status: 101, webSocket: pair[0] });
  }
  statsNow() {
    let joined = 0, accts = 0; const zones = {};
    for (const c of this.conns.values()) { if (c.joined) joined++; if (c.pid) accts++; if (c.zone) zones[c.zone] = (zones[c.zone] || 0) + 1; }
    return { shard: this.name, mode: this.mode, conns: this.conns.size, joined, accounts: accts, ghosts: this.ghosts.size, zones, ...this.stats };
  }

  // ---- messages -----------------------------------------------------------------------------------------------
  async webSocketMessage(ws, raw) {
    let c = this.conns.get(ws);
    if (!c) c = this.mk(ws, ws.deserializeAttachment() || {});
    this.stats.msgsIn++;
    if (typeof raw !== 'string' || raw.length > MAX_FRAME) return this.kick(c, 1009, 'too big');
    this.stats.bytesIn += raw.length;
    let m;
    try { m = JSON.parse(raw); } catch { return this.kick(c, 1003, 'bad json'); }
    if (!m || typeof m !== 'object' || typeof m.t !== 'string') return;
    if (!c.all.take()) { this.stats.dropped++; if (++c.drops > 300) this.kick(c, 1008, 'too fast'); return; }
    const now = Date.now();
    if (m.t === 'acct' || m.t === 'emote' || m.t === 'ping' || m.t === 'recover' || m.t === 'profile' || m.t === 'act') c.godot = true;
    switch (m.t) {
      case 's': return this.onState(c, m, now);
      case 'cover': // styles: negotiate once per connection before account access or joining
        if (!c.joined && !c.pid && (m.v === 2 || m.v === 1)) {
          c.cover = m.v;
          this.persist(c);
          this.out(c.ws, {t: 'cover', v: c.cover});
        }
        return;
      case 'hello': return this.onHello(c, m);
      case 'look': return this.onLook(c, m);
      case 'chat': return this.onChat(c, m);
      case 'typing': return this.onTyping(c, m);
      case 'emote': return this.onEmote(c, m);
      case 'acct': return this.onAcct(c, m);
      case 'recover': return this.onRecover(c, m);
      case 'profile': return this.onProfile(c, m);
      case 'act': return this.onAct(c, m);
      case 'ping': return this.out(ws, '{"t":"pong"}');
      default: return;                                  // unknown types are ignored, as the old relay did
    }
  }
  async webSocketClose(ws, code, reason) { this.drop(ws); try { ws.close(code === 1005 ? 1000 : code, 'bye'); } catch { } }
  async webSocketError(ws) { this.drop(ws); }
  kick(c, code, why) { try { c.ws.close(code, why); } catch { } this.drop(c.ws); }

  drop(ws) {
    const c = this.conns.get(ws);
    if (!c) return;
    this.conns.delete(ws);
    if (this.byId.get(c.cid) === c) this.byId.delete(c.cid);
    const n = (this.ipConns.get(c.ip) || 1) - 1;
    if (n > 0) this.ipConns.set(c.ip, n); else this.ipConns.delete(c.ip);
    if (c.joined) {
      if (c.hopping && c.st) {      // hopped to another shard: keep drawing it here until that shard's feed takes over
        this.ghosts.set(c.cid, { id: c.cid, pid: c.pid, name: c.name, look: c.look, st: c.st, lastMove: c.lastMove, chg: false, ts: Date.now(), departing: true });
        this.start();
      } else this.leaveAll(c.cid);
    }
    this.countSoon();
  }
  leaveAll(id) {
    const t = JSON.stringify({ t: 'leave', id });
    for (const o of this.conns.values()) if (o.known.delete(id)) { this.out(o.ws, t); this.stats.leavesOut++; }
  }
  countSoon() {
    if (this.countTimer) return;
    const wait = Math.max(0, 2000 - (Date.now() - this.lastCount));
    this.countTimer = setTimeout(() => {
      this.countTimer = null; this.lastCount = Date.now();
      const t = JSON.stringify({ t: 'count', n: this.conns.size });
      for (const o of this.conns.values()) this.out(o.ws, t);
    }, wait);
  }

  onState(c, m, now) {
    if (!c.joined || now - c.lastS < S_MIN_MS) return;       // at most 5 a second
    c.lastS = now;
    const st = [c.cid, +num(m.x, -3000, 3000).toFixed(2), +num(m.y, -20, 200).toFixed(2), +num(m.z, -3000, 3000).toFixed(2),
      +num(m.h, -10, 10).toFixed(2), m.r ? 1 : 0, +num(m.v, 0, 20).toFixed(1)];
    // Position evidence is socket- and account-local. Spawn, restored snapshots and pings cannot
    // authorize checkout. A stationary client can refresh by sending the same valid sample.
    c.foodPosition = c.pid && [m.x, m.y, m.z].every(Number.isFinite)
      ? { x: st[1], y: st[2], z: st[3], at: this.foodClock() } : null;
    const o = c.st;
    if (o && o[1] === st[1] && o[2] === st[2] && o[3] === st[3] && o[4] === st[4] && o[5] === st[5] && o[6] === st[6]) return;
    const first = !o;
    c.st = st; c.chg = true; c.lastMove = now;
    const z = zoneOf(st[1], st[2], st[3], c.zone || null);
    if (z !== c.zone) { if (c.zone) this.stats.zoneChanges++; c.zone = z; }
    if (first) { c.needInterest = true; this.persist(c); }
    this.start();
  }

  async onHello(c, m) {
    if (c.joined) return;
    if (c.acctP) await c.acctP.catch(() => {});
    if (c.joined || !this.conns.has(c.ws)) return;
    if (covered(m.look) && c.cover !== 2) return this.kick(c, 1008, "Covered look needs a compatible client"); // styles
    c.joined = true;
    const look = cleanLook(m.look);
    if (!look.name && c.profileName) look.name = c.profileName;
    c.look = look; c.name = look.name || 'Viking ' + c.cid;
    this.out(c.ws, { t: 'welcome', id: c.cid, name: c.name });
    if (c.godot) this.ctx.waitUntil(this.sendClevelandWeather(c).catch(() => {}));
    c.needInterest = true;
    this.persist(c);
    this.start();
  }
  onLook(c, m) {
    if (!c.joined) return;
    if (covered(m.look) && c.cover !== 2) return this.kick(c, 1008, "Covered look needs a compatible client"); // styles
    if (!c.look_.take() && !(covered(m.look) && !covered(c.look))) return; // styles: always withdraw an exposed look
    c.look = cleanLook(m.look); c.name = c.look.name || 'Viking ' + c.cid;
    const t = JSON.stringify({ t: 'look', id: c.cid, name: c.name, look: c.look });
    this.out(c.ws, t);
    this.notifyAppearance(c.cid, c.name, c.look);
    this.persist(c);
  }
  // styles: remove an already visible peer before sending any more snapshots.
  notifyAppearance(id, name, look) {
    for (const r of this.conns.values()) {
      if (!r.known.has(id)) continue;
      const view = appearance(look, r.cover);
      if (view) this.out(r.ws, { t: 'look', id, name, look: view });
      else {
        r.known.delete(id);
        r.forced.delete(id);
        this.out(r.ws, { t: 'leave', id });
        this.persist(r);
      }
    }
  }
  onChat(c) {
    this.out(c.ws, {t:'ev', kind:'social', text:'Open Messages and choose a friend.'});
  }

  // Ephemeral hints carry no draft text. Derive recipients from accepted friendships
  // and the current lease, just as for messages. Never enqueue these in an inbox.
  async onTyping(c, m) {
    if (!c.joined || !c.pid || c.hopping || !c.typing.take()) return;
    const pid = c.pid;
    const group = m.group === true;
    if (!group && (typeof m.to !== 'string' || m.to.length > 64 || m.to === pid)) return;
    const loader = new Loader(this.env.DB);
    await loader.players([pid]);
    const sender = loader.world.players[pid];
    if (!sender?.social) return;
    let ids = [m.to];
    if (group) {
      if (!sender.lease) return;
      await loader.units([sender.lease]);
      ids = loader.world.units[sender.lease]?.occupants ?? [];
    }
    ids = ids.filter(id => id !== pid && Object.hasOwn(sender.social.friends, id) && !sender.social.blocked.includes(id));
    if (!ids.length) return;
    await loader.players(ids);
    ids = ids.filter(id => {
      const peer = loader.world.players[id];
      return peer?.social && Object.hasOwn(peer.social.friends, pid) && !peer.social.blocked.includes(pid) &&
        (!group || peer.lease === sender.lease);
    });
    if (!ids.length || c.pid !== pid || c.hopping || !this.conns.has(c.ws)) return;
    const event = {t:'typing', from:pid, group:group ? sender.lease : ''};
    this.deliverTyping(ids, event);
    if (this.mode === 'zones') await Promise.allSettled(shards(this.mode)
      .filter(name => name !== this.name).map(name => this.stub(name).deliverTyping(ids, event)));
  }

  deliverTyping(ids, event) {
    for (const peer of this.conns.values()) {
      if (peer.joined && !peer.hopping && ids.includes(peer.pid)) this.out(peer.ws, event);
    }
  }

  presence(ids) {
    const result = {};
    for (const c of this.conns.values()) {
      if (c.joined && !c.hopping && ids.includes(c.pid)) result[c.pid] = c.zone || 'campus';
    }
    return result;
  }

  friendLocations(ids) {
    return Object.fromEntries(Object.entries(this.positions()).filter(([id])=>ids.includes(id)).map(([id,p])=>[id,{x:Math.round(p.x),z:Math.round(p.z)}]));
  }
  positions() {
    const positions = {};
    for (const c of this.conns.values()) {
      if (!c.hopping && c.pid && c.foodPosition) positions[c.pid] = c.foodPosition;
    }
    return positions;
  }
  onEmote(c, m) {
    const e = cleanEmote(m.e);
    if (!c.joined || !e || !c.st || !c.emote.take()) return;
    this.stats.emotes++;
    this.emoteLocal(c.cid, e, c.st);
    if (this.mode === 'zones') this.emotesOut.push([c.cid, e, c.st[1], c.st[3]]);
  }
  emoteLocal(id, e, st) {
    const t = JSON.stringify({ t: 'emote', id, e });
    for (const o of this.conns.values()) if (o.cid !== id && o.joined && o.godot && dist2(o.st || [0, SPAWN.x, 0, SPAWN.z], st) <= NEAR) this.out(o.ws, t);
  }

  // ---- accounts -----------------------------------------------------------------------------------------------
  onAcct(c, m) {
    if (m.google_token !== undefined) return this.out(c.ws, { t: 'err', e: 'not yet' });
    if (c.pid) return this.out(c.ws, { t: 'err', e: 'already signed in' });
    if (c.acctP) return;
    if (++c.acctTries > 6) return this.out(c.ws, { t: 'err', e: 'slow down' });
    const now = Math.floor(this.collegeClock() / 1000);
    c.acctP = (async () => {
      try {
        if (m.id || m.key) {
          const r = await resume(this.env.DB, m.id, m.key, now);
          if (!r) return this.out(c.ws, { t: 'err', e: 'bad key' });
          return await this.signedIn(c, r, {});
        }
        if (!this.ipCreate.hit(c.ip) || !this.shardCreate.hit('all')) return this.out(c.ws, { t: 'err', e: 'slow down' });
        const r = await createGuest(this.env.DB, now, DATA.college?.start_money_cents ?? 500000);
        this.stats.accounts++;
        return await this.signedIn(c, r, { key: r.key, code: r.code });
      } catch (e) { this.stats.errors++; this.out(c.ws, { t: 'err', e: 'server busy' }); }
      finally { c.acctP = null; }
    })();
    return c.acctP;
  }
  onRecover(c, m) {
    if (c.acctP) return;
    if (++c.recTries > 5 || this.ipFail.count(c.ip) >= 30) return this.out(c.ws, { t: 'err', e: 'slow down' });
    const now = Math.floor(this.collegeClock() / 1000);
    c.acctP = (async () => {
      try {
        const r = await recover(this.env.DB, m.code, now);
        if (!r) { this.ipFail.hit(c.ip); return this.out(c.ws, { t: 'err', e: 'unknown code' }); }
        return await this.signedIn(c, r, { key: r.key });
      } catch (e) { this.stats.errors++; this.out(c.ws, { t: 'err', e: 'server busy' }); }
      finally { c.acctP = null; }
    })();
    return c.acctP;
  }
  async signedIn(c, r, extra) {
    if (!this.conns.has(c.ws)) return;
    if (c.pid !== r.pid) c.foodPosition = null;
    if (covered(J(r.row.look, {})) && c.cover !== 2) { // styles: an old editor cannot safely restore this profile
      return this.kick(c, 1008, 'Update required for this covered profile');
    }
    c.pid = r.pid; c.num = r.row.num; c.hopOK = true;
    c.coveredProfile = covered(J(r.row.look, {})); // styles
    c.profileName = r.row.name || '';
    if (!c.joined) {                                   // the account's number is this player's id everywhere
      const old = this.byId.get(r.row.num);
      if (old && old !== c) { this.out(old.ws, { t: 'err', e: 'signed in elsewhere' }); this.kick(old, 4000, 'signed in elsewhere'); }
      this.byId.delete(c.cid); c.cid = r.row.num; c.phase = c.cid % 15; this.byId.set(c.cid, c);
    }
    let st = stateOf({ players: { [r.pid]: r.player }, units: {}, groups: {} }, r.pid);
    await this.enqueue(async () => { const s = await this.runTicks(c, true); if (s) st = s; else st = (await loadState(this.env.DB, r.pid)) || st; });
    this.persist(c);
    this.out(c.ws, { t: 'acct', id: r.pid, ...extra, st, name: r.row.name || '', look: J(r.row.look, {}) });
    this.deliverInbox(c).catch(() => {});
    this.sweepSoon();
  }
  async onProfile(c, m) {
    if (!c.pid || (!c.prof.take() && !(covered(m.look) && !c.coveredProfile))) return;
    if (covered(m.look) && c.cover !== 2) return this.kick(c, 1008, "Covered look needs a compatible client"); // styles
    const name = cleanName(m.name), look = cleanLook(m.look);
    if (name) look.name = name;
    // styles: apply the live look in receive order, and serialize profile writes.
    // A slow older write must never restore an exposed look after a cover change.
    const pid = c.pid;
    c.coveredProfile = covered(look);
    c.profileName = name;
    if (c.joined) this.onLook(c, { look });
    c.profileWrite = c.profileWrite.then(() => saveProfile(this.env.DB, pid, name, look))
      .catch(() => { this.stats.errors++; });
    await c.profileWrite;
  }

  // ---- economy ------------------------------------------------------------------------------------------------
  enqueue(fn) { const p = this.q.then(fn, fn); this.q = p.catch(() => {}); return p; }
  onAct(c, m) {
    const rid = m.rid;
    if (!c.pid) return this.out(c.ws, { t: 'res', rid, ok: false, err: 'no account' });
    if (!c.act.take()) return this.out(c.ws, { t: 'res', rid, ok: false, err: 'slow down' });
    const a = m.a, p = m.p == null ? {} : m.p;
    const life = a === 'life.ticket' || a === 'life.concession';
    const food = a === 'food.buy' || a === 'food.eat';
    if (!food && !life && (typeof a !== 'string' || !ACT_RE.test(a) || a.endsWith('.tick'))) return this.out(c.ws, { t: 'res', rid, ok: false, err: 'unknown action' });
    if (typeof p !== 'object' || Array.isArray(p) || JSON.stringify(p).length > 2000) return this.out(c.ws, { t: 'res', rid, ok: false, err: 'bad params' });
    const pid = c.pid;
    this.stats.acts++;
    return this.enqueue(async () => {
      if (!this.conns.has(c.ws) || c.pid !== pid) return;
      if (Math.floor(this.collegeClock() / 1000) - c.lastTick >= TICK_EVERY_S) await this.runTicks(c, false);
      const now = Math.floor(this.collegeClock() / 1000);
      let r;
      try {
        if (a === 'social.report') {
          const result = await reportMessage(this.env.DB, pid, p.to, now);
          if (c.pid === pid) this.out(c.ws,{t:'res',rid,ok:result.ok,err:result.error ?? ''});
          return;
        }
        if (a === 'social.refresh' || a === 'social.board') {
          const st = await loadState(this.env.DB, pid);
          const ids = Object.keys(st.social?.friends ?? {});
          st.presence = this.presence(ids);
          st.locations = this.friendLocations(ids);
          if (ids.length && this.mode === 'zones') {
            for (const shard of shards(this.mode)) if (shard !== this.name) {
              Object.assign(st.presence, await this.stub(shard).presence(ids));
              Object.assign(st.locations, await this.stub(shard).friendLocations(ids));
            }
          }
          if (a === 'social.board') st.board = await leaderboard(this.env.DB, Math.max(1, Math.trunc(Number(p.sem)) || 1));
          if (c.pid === pid) this.out(c.ws, {t:'res',rid,ok:true,st});
          return;
        }
        const together = ['social.study','social.visit','social.outing','jobs.shift_start','school.graduate'].includes(a);
        const rulesData = together ? {...this.data, positions:this.positions(), venues:VENUES, life:LIFE.data, visitTime:this.foodClock()} : this.data;
        r = life ? await runLife(this.env.DB, pid, a, p, () => c.pid === pid && !c.hopping && this.conns.has(c.ws) ? c.foodPosition : null, this.foodClock, LIFE) : food
          ? await runFood(this.env.DB, pid, a, p, () => c.pid === pid && !c.hopping ? c.foodPosition : null, this.foodClock)
          : await runActions(this.env.DB, pid, [[a, p]], now, rulesData, domains);
      }
      catch (e) { this.stats.errors++; r = { ok: false, error: 'server busy', events: [], changed: [] }; }
      if (r.ok) this.stats.actsOk++;
      const st = r.world ? stateOf(r.world, pid) : await loadState(this.env.DB, pid).catch(() => null);
      // Keep the journal pending if the receipt committed but the authoritative state read failed.
      if ((food || life) && r.ok && !st) {
        if (c.pid === pid) this.out(c.ws, { t: 'res', rid, ok: false, err: 'server busy' });
        return;
      }
      if (c.pid === pid) this.out(c.ws, { t: 'res', rid, ok: !!r.ok, err: r.ok ? '' : r.error, st, receipt: r.receipt });
      await this.after(r, pid);
    });
  }
  // housing.tick, jobs.tick, school.tick for one player (soft: a refused tick changes nothing). Returns their st.
  async runTicks(c, quiet) {
    c.lastTick = Math.floor(this.collegeClock() / 1000);
    this.stats.ticksRun++;
    try {
      const r = await runActions(this.env.DB, c.pid, [['housing.tick', {}, { soft: true }], ['jobs.tick', {}, { soft: true }], ['school.tick', {}, { soft: true }]], c.lastTick, this.data, domains);
      if (!r.ok) return null;
      const st = stateOf(r.world, c.pid);
      if (!quiet && r.changed.includes(c.pid)) this.out(c.ws, { t: 'st', st });
      await this.after(r, c.pid);
      return st;
    } catch (e) { this.stats.errors++; return null; }
  }
  // After a successful action: events to whoever they are for, st to other online players whose rows changed.
  async after(r, actor) {
    if (!r.ok) return;
    const online = new Map();
    for (const o of this.conns.values()) if (o.pid) online.set(o.pid, o);
    const offline = [];
    for (const e of r.events || []) {
      const to = String(e.to || actor), msg = { t: 'ev', kind: String(e.kind || 'info').slice(0, 32), text: String(e.text || '').slice(0, 300) };
      const o = online.get(to);
      if (o) this.out(o.ws, msg); else offline.push([to, msg]);
    }
    if (offline.length) {
      const now = Math.floor(this.collegeClock() / 1000);
      try { await this.env.DB.batch(offline.slice(0, 20).map(([to, m]) => this.env.DB.prepare('INSERT INTO inbox (pid, at, kind, text) VALUES (?, ?, ?, ?)').bind(to, now, m.kind, m.text))); }
      catch { this.stats.errors++; }
    }
    const changed = (r.changed || []).filter(id => id !== actor);
    if (!changed.length) return;
    await this.refreshPlayers(changed);
    const elsewhere = changed.filter(id => !online.has(id));
    if (this.mode === 'zones' && elsewhere.length) {
      await Promise.allSettled(shards(this.mode).filter(s => s !== this.name).map(s => this.stub(s).refreshPlayers(elsewhere)));
    }
  }
  async refreshPlayers(ids) {
    for (const c of this.conns.values()) {
      const pid = c.pid;
      if (!ids.includes(pid)) continue;
      const st = await loadState(this.env.DB,pid).catch(() => null);
      if (st && c.pid === pid) this.out(c.ws,{t:'st',st});
    }
  }
  async deliverInbox(c) {
    const { results } = await this.env.DB.prepare('SELECT id, kind, text FROM inbox WHERE pid = ? ORDER BY id LIMIT 50').bind(c.pid).all();
    if (!results.length) return;
    for (const e of results) this.out(c.ws, { t: 'ev', kind: e.kind, text: e.text });
    await this.env.DB.prepare(`DELETE FROM inbox WHERE id IN (${results.map(() => '?').join(',')})`).bind(...results.map((e) => e.id)).run();
  }
  // Every 5 minutes while players with accounts are online: their ticks (rent due, missed shifts, ...).
  async sweepSoon() {
    try { if ((await this.ctx.storage.getAlarm()) == null) await this.ctx.storage.setAlarm(Date.now() + SWEEP_MS); } catch { }
  }
  async alarm() {
    const now = Math.floor(this.collegeClock() / 1000);
    let any = false;
    for (const c of this.conns.values()) {
      if (!c.pid) continue;
      any = true;
      if (now - c.lastTick >= TICK_EVERY_S) await this.enqueue(() => this.runTicks(c, false));
    }
    if (any) await this.ctx.storage.setAlarm(Date.now() + SWEEP_MS);
  }

  // ---- the snapshot loop --------------------------------------------------------------------------------------
  start() {
    this.idle = 0;
    if (!this.loop) this.loop = setInterval(() => { try { this.tick(); } catch (e) { this.stats.errors++; } }, TICK_MS);
  }
  stop() {
    clearInterval(this.loop); this.loop = null;
    for (const c of this.conns.values()) this.persist(c);   // positions and known sets survive hibernation
  }
  candidates(now) {
    const cands = new Map();
    for (const c of this.conns.values()) if (c.joined && c.st) cands.set(c.cid, c);
    for (const [id, g] of this.ghosts) {
      if (now - g.ts > (g.departing ? DEPART_MS : GHOST_MS)) { this.ghosts.delete(id); if (!cands.has(id)) this.leaveAll(id); continue; }
      if (!cands.has(id)) cands.set(id, g);
    }
    return cands;
  }
  tick() {
    const T = ++this.tickNo, now = Date.now();
    this.stats.ticks++;
    const cands = this.candidates(now);
    const grid = new Map(), CELL = FAR_OUT;
    for (const k of cands.values()) {
      const key = Math.floor(k.st[1] / CELL) * 100000 + Math.floor(k.st[3] / CELL);
      let a = grid.get(key); if (!a) grid.set(key, a = []); a.push(k);
    }
    let active = false;
    const L = this.mode === 'zones' ? layout(this.mode) : null;
    for (const r of this.conns.values()) {
      if (!r.joined) continue;
      const rp = r.st || [0, SPAWN.x, 0, SPAWN.z];
      if (r.needInterest || (T + r.phase) % 5 === 0) {
        r.needInterest = false;
        const gx = Math.floor(rp[1] / CELL), gz = Math.floor(rp[3] / CELL), next = new Set();
        for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) {
          for (const k of grid.get((gx + i) * 100000 + gz + j) || []) {
            if (k.cid === r.cid || k.id === r.cid) continue;
            const id = k.cid ?? k.id, d = dist2(rp, k.st);
            if (covered(k.look) && !r.cover) continue; // styles
            if (d <= FAR || (d <= FAR_OUT && r.known.has(id))) next.add(id);
          }
        }
        for (const id of r.known) if (!next.has(id)) { this.out(r.ws, { t: 'leave', id }); this.stats.leavesOut++; }
        for (const id of next) if (!r.known.has(id)) {
          const k = cands.get(id);
          this.out(r.ws, k.pid ? { t: 'join', id, name: k.name, look: appearance(k.look, r.cover), aid: k.pid } : { t: 'join', id, name: k.name, look: appearance(k.look, r.cover) }); this.stats.joinsOut++;
          r.forced.add(id);
        }
        r.known = next;
        if (L && r.hopOK && r.pid && !r.hopping && r.st && r.host) {          // zone hand-off to another shard
          const target = L[r.zone];
          if (target && target !== this.name) {
            r.hopping = true; this.stats.hops++;
            this.out(r.ws, { t: 'hop', url: `${r.host}/?shard=${encodeURIComponent(target)}` });
          }
        }
      }
      const ent = [];
      for (const id of r.known) {
        const k = cands.get(id);
        if (!k) continue;
        const d = dist2(rp, k.st), still = now - k.lastMove;
        const settle = still < SETTLE_MS;
        let inc = r.forced.has(id);
        if (!inc) inc = d <= NEAR ? (k.chg || (settle && still > 250 && T % 2 === 0)) : (settle && (T + r.phase) % 3 === 0);
        if (inc) ent.push(k.st);
      }
      r.forced.clear();
      for (let i = 0; i < ent.length; i += CHUNK) {
        const t = JSON.stringify({ t: 'snap', p: ent.slice(i, i + CHUNK) });
        this.out(r.ws, t);
        this.stats.snapMsgs++; this.stats.snapBytes += t.length; this.stats.snapEntries += Math.min(CHUNK, ent.length - i);
        if (t.length > this.stats.snapMax) this.stats.snapMax = t.length;
      }
    }
    for (const k of cands.values()) {
      if (now - k.lastMove < SETTLE_MS) active = true;
      if (k.chg) { k.chg = false; if (k.ws && now - k.lastMove > 1000) this.persist(k); }
    }
    if (this.ghosts.size) active = true;
    if (this.mode === 'zones' && T % 2 === 0) active = this.feeds(now) || active;
    if (active) this.idle = 0; else if (++this.idle > IDLE_TICKS) this.stop();
  }

  // ---- border feeds between shards (SHARDS=zones only) --------------------------------------------------------
  stub(name) { return this.env.SHARD.get(this.env.SHARD.idFromName(name)); }
  border(target) {
    const out = [];
    for (const c of this.conns.values()) if (c.joined && c.st && !c.hopping && shardDist(this.mode, target, c.st[1], c.st[3]) <= FAR_OUT)
      out.push({ id: c.cid, aid: c.pid, name: c.name, look: c.look, st: c.st, m: c.lastMove });
    return out;
  }
  feeds(now) {
    const me = shards(this.mode).indexOf(this.name);
    let any = false;
    const emotes = this.emotesOut; this.emotesOut = [];
    for (const [i, s] of shards(this.mode).entries()) {
      if (s === this.name || this.feedBusy.has(s)) continue;
      const ent = this.border(s);
      if (!ent.length) continue;
      any = true;
      if (i < me && now - (this.lastFeedFrom.get(s) || 0) < 500) continue;   // the lower shard is already calling us
      this.feedBusy.add(s); this.stats.feedsSent++;
      this.stub(s).feed(this.name, s, ent, emotes).then((back) => this.takeGhosts(s, back?.ent || [], back?.emotes || []))
        .catch(() => { this.stats.errors++; }).finally(() => this.feedBusy.delete(s));
    }
    return any;
  }
  takeGhosts(from, ent, emotes) {
    const now = Date.now();
    for (const e of ent) {
      if (this.byId.get(e.id)?.joined) continue;          // the real player is here now
      const g = this.ghosts.get(e.id);
      if (covered(g?.look) !== covered(e.look) || (covered(e.look) && JSON.stringify(g?.look) !== JSON.stringify(e.look)))
        this.notifyAppearance(e.id, e.name, e.look); // styles: already-visible cross-shard peer
      const chg = !g || g.st.some((v, i) => v !== e.st[i]);
      this.ghosts.set(e.id, { id: e.id, pid: typeof e.aid === 'string' ? e.aid : '', name: e.name, look: e.look, st: e.st, lastMove: e.m || (chg ? now : g.lastMove), chg: chg || g?.chg, ts: now, from });
    }
    for (const [id, e, x, z] of emotes) this.emoteLocal(id, e, [id, x, 0, z]);
    if (ent.length) this.start();
  }
  // RPC from another shard: its players near our zones; we answer with ours near any of them.
  async feed(from, me, ent, emotes) {
    this.name = this.name || me;
    this.stats.feedsRecv++;
    this.lastFeedFrom.set(from, Date.now());
    this.takeGhosts(from, ent || [], emotes || []);
    const back = [];
    for (const c of this.conns.values()) {
      if (!c.joined || !c.st || c.hopping) continue;
      if ((ent || []).some((e) => dist2(c.st, e.st) <= FAR_OUT)) back.push({ id: c.cid, aid: c.pid, name: c.name, look: c.look, st: c.st, m: c.lastMove });
    }
    const myEmotes = this.emotesOut; this.emotesOut = [];
    return { ent: back, emotes: myEmotes };
  }

}
