// Server-authoritative economy (overnight build, 4 Dec 2026): loads the rows an action touches from D1, runs the
// pure rules function of the action's domain, validates, writes the changed rows back in one D1 batch (a
// transaction) guarded by row versions, and reports events. Clients never set money: only rules functions change it.
//
//   runActions(db, pid, steps, now, data, domains) -> {ok, error, world, events, changed: [pid...]}
//   steps: [[action, params, {soft}]...] run in order on one loaded world (soft: a failure is skipped, for ticks)
import LIFE from './gen/life.json' with { type: 'json' };
import { FOOD_CATALOG_VERSION } from './gen/food.js';
import { RULES_PID_RE } from './ids.js';

const PCOLS = ['name', 'origin', 'money', 'created', 'lease', 'housing', 'jobs', 'school', 'ledger'];
const PJSON = { housing: '{}', jobs: '{}', school: '{}', ledger: '[]' };
const UNIT_KEYS = new Set(['unit', 'unit_id', 'uid', 'lease', 'unitid', 'room', 'apartment']);
const GROUP_KEYS = new Set(['group', 'gid', 'group_id', 'groupid', 'team']);
const BUILDING_KEYS = ['building', 'listing', 'bldg', 'building_id'];
const NAME_KEYS = ['name', 'invite', 'to', 'who', 'player_name'];

const J = (s, d) => { try { return s ? JSON.parse(s) : d; } catch { return d; } };

export function rowToPlayer(r) {
  const p = { id: r.pid, name: r.name, origin: r.origin, money: r.money, created: r.created, lease: r.lease };
  for (const k of ['housing', 'jobs', 'school', 'ledger']) p[k] = J(r[k], k === 'ledger' ? [] : {});
  Object.assign(p, J(r.extra, {}));
  return p;
}
function playerCols(p) {
  const extra = {};
  for (const k in p) if (k !== 'id' && !PCOLS.includes(k)) extra[k] = p[k];
  return {
    name: String(p.name ?? ''), origin: String(p.origin ?? ''), money: p.money, created: p.created | 0, lease: String(p.lease ?? ''),
    housing: JSON.stringify(p.housing ?? {}), jobs: JSON.stringify(p.jobs ?? {}), school: JSON.stringify(p.school ?? {}),
    ledger: JSON.stringify(p.ledger ?? []), extra: JSON.stringify(extra),
  };
}
const buildingOf = (id, u) => String(u?.building ?? u?.listing ?? u?.bldg ?? String(id).split(/[:/.#]/)[0]);

// Every id an object refers to: units and groups by key name, players by id pattern.
function refs(obj, acc, depth = 0) {
  if (obj == null || depth > 6) return acc;
  if (typeof obj === 'string') { if (RULES_PID_RE.test(obj)) acc.players.add(obj); return acc; }
  if (Array.isArray(obj)) { for (const v of obj) refs(v, acc, depth + 1); return acc; }
  if (typeof obj === 'object') {
    for (const [k, v] of Object.entries(obj)) {
      const lk = k.toLowerCase();
      if (typeof v === 'string' && v) {
        if (UNIT_KEYS.has(lk)) acc.units.add(v);
        if (GROUP_KEYS.has(lk)) acc.groups.add(v);
      }
      refs(v, acc, depth + 1);
    }
  }
  return acc;
}
const newAcc = () => ({ players: new Set(), units: new Set(), groups: new Set() });
const inList = (n) => Array(n).fill('?').join(',');

export class Loader {
  constructor(db) { this.db = db; this.world = { players: {}, units: {}, groups: {} }; this.ver = { players: {}, units: {}, groups: {} }; this.nums = {}; }
  async players(pids) {
    pids = [...pids].filter((p) => !(p in this.world.players)).slice(0, 90);
    if (!pids.length) return;
    const { results } = await this.db.prepare(`SELECT * FROM players WHERE pid IN (${inList(pids.length)})`).bind(...pids).all();
    for (const r of results) { this.world.players[r.pid] = rowToPlayer(r); this.ver.players[r.pid] = r.ver; this.nums[r.pid] = r.num; }
  }
  async playersByName(names) {
    for (const n of names) {
      const { results } = await this.db.prepare('SELECT * FROM players WHERE name = ? COLLATE NOCASE LIMIT 4').bind(n).all();
      for (const r of results) if (!(r.pid in this.world.players)) { this.world.players[r.pid] = rowToPlayer(r); this.ver.players[r.pid] = r.ver; this.nums[r.pid] = r.num; }
    }
  }
  async units(ids) {
    ids = [...ids].filter((u) => !(u in this.world.units)).slice(0, 90);
    if (!ids.length) return;
    const { results } = await this.db.prepare(`SELECT * FROM units WHERE id IN (${inList(ids.length)})`).bind(...ids).all();
    for (const r of results) { this.world.units[r.id] = J(r.data, {}); this.ver.units[r.id] = r.ver; }
  }
  // Every unit row of a building (Fenn Tower, the largest, has 280 units). With LIMIT 200 a building with more rows
  // than that showed the rest as free: listings over-counted beds, and sign could pick a unit whose row exists but was
  // not loaded, whose INSERT then failed on every retry ("busy, try again") (review 4 Dec 2026).
  async unitsOf(buildings) {
    for (const b of buildings) {
      const { results } = await this.db.prepare('SELECT * FROM units WHERE building = ? LIMIT 1000').bind(b).all();
      for (const r of results) if (!(r.id in this.world.units)) { this.world.units[r.id] = J(r.data, {}); this.ver.units[r.id] = r.ver; }
    }
  }
  async groups(ids, codes = []) {
    ids = [...ids].filter((g) => !(g in this.world.groups)).slice(0, 90);
    if (ids.length) {
      const { results } = await this.db.prepare(`SELECT * FROM groups WHERE id IN (${inList(ids.length)})`).bind(...ids).all();
      for (const r of results) { this.world.groups[r.id] = J(r.data, {}); this.ver.groups[r.id] = r.ver; }
    }
    for (const c of codes) {
      const { results } = await this.db.prepare('SELECT * FROM groups WHERE code = ? LIMIT 4').bind(c).all();
      for (const r of results) if (!(r.id in this.world.groups)) { this.world.groups[r.id] = J(r.data, {}); this.ver.groups[r.id] = r.ver; }
    }
  }
  // The actor, what their row and the params refer to, and the members of those units and groups.
  async forAction(pid, steps, data, domains) {
    await this.players([pid]);
    const me = this.world.players[pid];
    if (!me) return false;
    const a = refs({lease:me.lease, housing:me.housing}, newAcc());
    if (me.lease) a.units.add(me.lease);
    const buildings = new Set(), names = new Set(), codes = new Set();
    for (const [, params] of steps) {
      refs(params, a);
      for (const k of BUILDING_KEYS) if (typeof params?.[k] === 'string' && params[k]) buildings.add(params[k].slice(0, 64));
      for (const k of NAME_KEYS) if (typeof params?.[k] === 'string' && params[k] && !RULES_PID_RE.test(params[k])) names.add(params[k].slice(0, 16));
      if (typeof params?.code === 'string' && params.code) codes.add(params.code.slice(0, 32));
      for (const k of ['unit', 'unit_id', 'uid']) if (typeof params?.[k] === 'string') buildings.add(buildingOf(params[k], null));
    }
    await this.players(a.players);
    await this.units(a.units); await this.groups(a.groups, codes); await this.unitsOf(buildings);
    if (names.size) await this.playersByName(names);
    const b = newAcc();
    for (const u of Object.values(this.world.units)) refs(u, b);
    for (const g of Object.values(this.world.groups)) refs(g, b);
    await this.players(b.players); await this.units(b.units); await this.groups(b.groups);
    for (const [action, params] of steps) {           // optional: a rules module can name more rows it needs
      const mod = domains[action.split('.')[0]];
      if (typeof mod?.needs === 'function') {
        try {
          const n = mod.needs(this.world, pid, action, params, data) || {};
          await this.players(n.players || []); await this.units(n.units || []); await this.groups(n.groups || []);
          if (n.buildings) await this.unitsOf(n.buildings);
        } catch (e) { /* needs() is advisory */ }
      }
    }
    return true;
  }
  // D1 statements that turn the loaded rows into `after`. Each UPDATE sets ver = old + 1; the schema's triggers
  // abort the whole batch if another writer got there first (we then reload and run again).
  diff(before, after, now) {
    const st = [], changed = [], touched = new Set();
    for (const [pid, p] of Object.entries(after.players || {})) {
      const old = before.players[pid];
      if (old && JSON.stringify(old) === JSON.stringify(p)) continue;
      if (!old || !(pid in this.ver.players)) continue;       // rules never create accounts
      const c = playerCols(p);
      st.push(this.db.prepare('UPDATE players SET name=?, origin=?, money=?, created=?, lease=?, housing=?, jobs=?, school=?, ledger=?, extra=?, ver=? WHERE pid=?')
        .bind(c.name, c.origin, c.money, c.created, c.lease, c.housing, c.jobs, c.school, c.ledger, c.extra, this.ver.players[pid] + 1, pid));
      changed.push(pid);
    }
    for (const kind of ['units', 'groups']) {
      const A = after[kind] || {}, B = before[kind];
      for (const [id, v] of Object.entries(A)) {
        if (id in B && JSON.stringify(B[id]) === JSON.stringify(v)) continue;
        const json = JSON.stringify(v);
        for (const q of refs(v, newAcc()).players) if (!changed.includes(q)) touched.add(q);
        if (B[id]) for (const q of refs(B[id], newAcc()).players) touched.add(q);
        if (id in this.ver[kind]) {
          st.push(kind === 'units'
            ? this.db.prepare('UPDATE units SET building=?, data=?, ver=? WHERE id=?').bind(buildingOf(id, v), json, this.ver.units[id] + 1, id)
            : this.db.prepare('UPDATE groups SET code=?, data=?, ver=? WHERE id=?').bind(String(v?.code ?? ''), json, this.ver.groups[id] + 1, id));
        } else {
          st.push(kind === 'units'
            ? this.db.prepare('INSERT INTO units (id, building, data, ver) VALUES (?, ?, ?, 1)').bind(id, buildingOf(id, v), json)
            : this.db.prepare('INSERT INTO groups (id, code, data, ver) VALUES (?, ?, ?, 1)').bind(id, String(v?.code ?? ''), json));
        }
      }
      for (const id of Object.keys(B)) if (!(id in A) && id in this.ver[kind]) st.push(this.db.prepare(`DELETE FROM ${kind} WHERE id=? AND ver=?`).bind(id, this.ver[kind][id]));
    }
    for (const p of changed) touched.delete(p);
    return { st, changed: [...changed, ...touched] };
  }
}

// The data the rules run with: the bundled static data plus the server-only exam secret (review 4 Dec 2026, finding 7).
// Set it with `wrangler secret put EXAM_SECRET`; unset (local dev, tests) the exam seed is the public one, as before.
// The secret never leaves the server: rules put only the paper without the key in a player's state.
export function withSecret(data, env) {
  const s = String(env?.EXAM_SECRET ?? '');
  return s ? { ...data, exam_secret: s } : data;
}

const clone = (o) => JSON.parse(JSON.stringify(o));
function validWorld(w) {
  if (!w || typeof w !== 'object' || typeof w.players !== 'object') return 'bad world';
  for (const p of Object.values(w.players)) if (!Number.isSafeInteger(p?.money)) return 'bad money';
  return '';
}

export async function runActions(db, pid, steps, now, data, domains) {
  for (let attempt = 0; attempt < 4; attempt++) {
    const L = new Loader(db);
    if (!(await L.forAction(pid, steps, data, domains))) return { ok: false, error: 'no such player', events: [], changed: [] };
    const before = clone(L.world);
    let world = clone(L.world), events = [], res = { ok: true, error: '' };
    for (const [action, params, o] of steps) {
      const mod = domains[action.split('.')[0]];
      const fn = mod?.apply || mod?.default?.apply || mod?.default;
      let r;
      try { r = typeof fn === 'function' ? fn(clone(world), pid, action, params ?? {}, now, data) : { ok: false, error: 'unknown action' }; }
      catch (e) { r = { ok: false, error: 'rules error: ' + String(e?.message || e).slice(0, 80) }; }
      if (r?.ok) {
        const bad = validWorld(r.world);
        if (bad) r = { ok: false, error: bad };
      }
      if (r?.ok) {
        world = r.world;
        // a rules module returns only what it was given; keep rows it may have left out
        for (const k of ['players', 'units', 'groups']) world[k] = world[k] || {};
        for (const p of Object.keys(before.players)) if (!(p in world.players)) world.players[p] = before.players[p];
        if (Array.isArray(r.events)) events.push(...r.events);
      } else if (!o?.soft) { res = { ok: false, error: String(r?.error || 'refused') }; break; }
    }
    if (!res.ok) return { ...res, world: before, events: [], changed: [], nums: L.nums };
    const { st, changed } = L.diff(before, world, now);
    if (st.length) {
      try { await db.batch(st); }
      catch (e) {
        const m = String(e?.message || e);
        if (/conflict|UNIQUE|constraint/i.test(m) && attempt < 3) continue;
        return { ok: false, error: 'busy, try again', world: before, events: [], changed: [], nums: L.nums };
      }
    }
    return { ok: true, error: '', world, events: events.filter((e) => e && typeof e === 'object').slice(0, 50), changed, nums: L.nums };
  }
  return { ok: false, error: 'busy, try again', events: [], changed: [] };
}

// A player's view: their Player row plus the units and groups they belong to.
export function stateOf(world, pid) {
  const p = world.players?.[pid];
  if (!p) return null;
  const units = {}, groups = {};
  for (const [id, u] of Object.entries(world.units || {})) if (id === p.lease || JSON.stringify(u).includes(`"${pid}"`)) units[id] = u;
  for (const [id, g] of Object.entries(world.groups || {})) if (JSON.stringify(g).includes(`"${pid}"`) || p.housing?.group === id || p.housing?.gid === id) groups[id] = g;
  const rent = {};
  for (const id of units[p.lease]?.occupants ?? []) {
    const mate = world.players[id];
    if (mate?.lease === p.lease) rent[id] = {name:mate.name, owed:mate.housing.owed, next_due:mate.housing.next_due};
  }
  return { ...p, rent, units, groups, food_catalog: FOOD_CATALOG_VERSION, life_catalog: LIFE.version };
}
export async function loadState(db, pid) {
  const L = new Loader(db);
  await L.players([pid]);
  const me = L.world.players[pid];
  if (!me) return null;
  const a = refs({lease:me.lease, housing:me.housing}, newAcc());
  if (me.lease) a.units.add(me.lease);
  await L.units(a.units); await L.groups(a.groups);
  await L.players(L.world.units[me.lease]?.occupants ?? []);
  return stateOf(L.world, pid);
}
