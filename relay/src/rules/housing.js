// Housing rules (overnight build, 4 Dec 2026; docs/overnight/housing.md). Pure:
//   apply(world, pid, action, params, now, data) -> {ok, error, world, events}
// The same behaviour as scripts/econ/housing_rules.gd (line for line); tests/econ/housing_cases.json checks both.
// data.housing = data/housing.json, data.college = data/college.json. Money in integer cents, time in unix seconds.
//
// Actions:
//   housing.set_origin {origin: 'domestic'|'international'}   once; kept for old clients and saves: since 4 Dec 2026
//                      (owner) origin changes no rule and the game no longer asks
//   housing.listings   {building?}                 writes players[pid].housing.vacancy (free beds per listing)
//   housing.sign       {building, type, unit?, group?: true}  alone (matched into the fullest unit with a free bed)
//                      or the whole group (leader only); pays deposit + first month
//   housing.group_create {} / group_invite {name | who} / group_join {code | group} / group_leave {}
//   housing.pay {} / housing.renew {} / housing.move_out {} / housing.tick {}
// Rent falls due every college month; at the due date it is paid automatically when the player's money covers all
// they owe (else it stays owed: pay within the grace period, then a late fee, then eviction).
// Player.housing: {status, unit, building, type, signed, lease_end, next_due, owed, owed_since, late_fee, deposit,
//   reminded, end_reminded, group, invites: [{group, code, from}], vacancy, last_unit}
// Unit row (world.units[id]): {id, building, type, occupants: [pid, ...in move-in order]}
// Group row (world.groups[id]): {id, code, leader, members: [pid], invites: [pid], status: 'open'|'closed', created}

const CODE_ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const LEDGER_MAX = 50;
const INVITES_MAX = 8;

function res(ok, error, world, events) { return { ok, error, world, events }; }

function clock(data) {
  const c = data.college || {};
  const week = Math.round(Number(c.real_days_per_college_week ?? 1) * 86400);
  return { epoch: Math.trunc(Number(c.epoch_utc ?? 1796360400)), week, sem: week * Math.trunc(Number(c.weeks_per_semester ?? 15)), month: week * Math.trunc(Number(c.weeks_per_month ?? 4)) };
}
function rules(data) { return (data.housing && data.housing.rules) || {}; }
function rint(data, key, d) { const v = rules(data)[key]; return v == null ? d : Math.trunc(Number(v)); }

export function semesterEnd(data, now) {
  const k = clock(data);
  const real = Math.max(0, now - k.epoch);
  return k.epoch + (Math.floor(real / k.sem) + 1) * k.sem;
}
// A lease runs to the end of the semester it is signed in; signed with less than a rent month left, to the next one's.
export function leaseEnd(data, now) {
  const k = clock(data);
  let e = semesterEnd(data, now);
  if (e - now < k.month) e += k.sem;
  return e;
}

export function findType(data, building, type) {
  for (const t of (data.housing && data.housing.types) || []) if (t.building === building && t.id === type) return t;
  return null;
}
export function findBuilding(data, id) {
  for (const b of (data.housing && data.housing.buildings) || []) if (b.id === id) return b;
  return null;
}
// Unit numbers of a listing, in order: floor * 100 + first .. first + per_floor - 1.
export function unitNumbers(t) {
  const u = t.units || {}, out = [];
  const f0 = Math.trunc(Number((u.floors || [1, 1])[0])), f1 = Math.trunc(Number((u.floors || [1, 1])[1]));
  const first = Math.trunc(Number(u.first ?? 1)), per = Math.trunc(Number(u.per_floor ?? 1));
  for (let f = f0; f <= f1; f++) for (let i = 0; i < per; i++) out.push(f * 100 + first + i);
  return out;
}
export function unitId(t, num) { return t.building + ':' + t.id + ':' + num; }
function excluded(data, uid) {
  for (const e of (data.housing && data.housing.excluded) || []) if (e.id === uid) return true;
  return false;
}
// The listing of a unit id, or null when it is not a rentable unit.
export function typeOfUnit(data, uid) {
  const parts = String(uid).split(':');
  if (parts.length !== 3 || excluded(data, uid)) return null;
  const t = findType(data, parts[0], parts[1]);
  if (!t || !/^[0-9]+$/.test(parts[2])) return null;
  return unitNumbers(t).includes(Number(parts[2])) ? t : null;
}
function occupants(world, uid) { const u = world.units[uid]; return u && Array.isArray(u.occupants) ? u.occupants : []; }
const isObj = (v) => v != null && typeof v === 'object' && !Array.isArray(v);
// When an occupant has certainly left if they do nothing more: evicted grace + evict after unpaid rent falls due, or
// the lease's end. The unit row keeps it (until: {pid: unix}) because the relay ticks only players who are online: a
// player who never comes back would otherwise hold their bed for ever. sign and listings count only the occupants
// whose time has not passed (review 4 Dec 2026, docs/overnight/review-2026-12-04.md).
function vacateBy(h, data) {
  const grace = rint(data, 'grace_s', 172800), evict = rint(data, 'evict_after_late_s', 86400);
  const owed = Math.trunc(Number(h.owed) || 0);
  return Math.min(Math.trunc(Number(h.lease_end) || 0), Math.trunc(Number(owed > 0 ? h.owed_since : h.next_due) || 0) + grace + evict);
}
// The occupants of uid still living there at now.
export function liveOccupants(world, uid, now) {
  const u = world.units[uid];
  const until = u && isObj(u.until) ? u.until : {};
  return occupants(world, uid).filter((q) => !(q in until) || Math.trunc(Number(until[q])) > now);
}
// Every loaded player with a lease: their vacate time in their unit row (only rows that change are written).
function syncUntil(world, data) {
  for (const p of Object.values(world.players)) {
    if (!isObj(p) || !p.lease || !isObj(p.housing)) continue;
    const u = world.units[p.lease];
    if (!isObj(u) || !Array.isArray(u.occupants) || !u.occupants.includes(p.id)) continue;
    const v = vacateBy(p.housing, data);
    if (!isObj(u.until)) u.until = {};
    if (u.until[p.id] !== v) u.until[p.id] = v;
  }
}

// Monthly share of pid in unit uid (pid among occupants occ).
export function shareOf(t, occ, pid) {
  const rent = Math.trunc(Number(t.rent_cents));
  if (t.pricing !== 'unit') return rent;
  // By the bed (owner, 4 Dec 2026): rent / beds, however many have moved in; the landlord carries empty beds.
  const n = Math.max(1, Math.trunc(Number(t.beds) || 1));
  const i = occ.indexOf(pid);
  return Math.floor(rent / n) + (i >= 0 && i < rent % n ? 1 : 0);
}
export function lateFee(data, t, share) {
  const lf = rules(data).late_fee || {};
  const b = findBuilding(data, t.building);
  if (b && b.campus) return Math.trunc(Number(lf.campus_cents ?? 2500));
  return Math.max(Math.trunc(Number(lf.off_min_cents ?? 2500)), Math.floor(share * Math.trunc(Number(lf.off_pct ?? 5)) / 100));
}

export function money(c) {
  c = Math.trunc(c);
  const neg = c < 0;
  if (neg) c = -c;
  let d = String(Math.floor(c / 100));
  const cents = String(c % 100).padStart(2, '0');
  let out = '';
  while (d.length > 3) { out = ',' + d.slice(d.length - 3) + out; d = d.slice(0, d.length - 3); }
  return (neg ? '-$' : '$') + d + out + '.' + cents;
}
export function code(s) {
  let h = 0x811c9dc5;
  for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; }
  let out = '';
  for (let i = 0; i < 6; i++) { out += CODE_ABC[h % 31]; h = Math.floor(h / 31); }
  return out;
}
function unitLabel(data, uid) {
  const t = typeOfUnit(data, uid), b = t ? findBuilding(data, t.building) : null;
  return (b ? b.name : '?') + ' ' + String(uid).split(':')[2];
}

function H(p) {
  if (!p.housing || typeof p.housing !== 'object' || Array.isArray(p.housing)) p.housing = {};
  const h = p.housing;
  const defs = { status: 'none', unit: '', building: '', type: '', signed: 0, lease_end: 0, next_due: 0, owed: 0, owed_since: 0, late_fee: 0, deposit: 0, reminded: 0, end_reminded: 0, group: '', invites: [] };
  for (const k in defs) if (h[k] == null) h[k] = Array.isArray(defs[k]) ? [] : defs[k];
  for (const k of ['signed', 'lease_end', 'next_due', 'owed', 'owed_since', 'late_fee', 'deposit', 'reminded', 'end_reminded']) h[k] = Math.trunc(Number(h[k]));
  return h;
}
function charge(p, cents, reason, now) {
  p.money = Math.trunc(Number(p.money)) - cents;
  ledger(p, -cents, reason, now);
}
function ledger(p, cents, reason, now) {
  if (!Array.isArray(p.ledger)) p.ledger = [];
  p.ledger.push([now, cents, reason]);
  while (p.ledger.length > LEDGER_MAX) p.ledger.shift();
}
function ev(events, to, text) { events.push({ to, kind: 'housing', text }); }

// Leave the unit (move out, lease end, eviction): out of the occupants, lease cleared.
function leaveUnit(world, p, status, now) {
  const h = H(p);
  const u = world.units[h.unit];
  if (u && Array.isArray(u.occupants)) u.occupants = u.occupants.filter((x) => x !== p.id);
  if (u && isObj(u.until)) delete u.until[p.id];
  h.last_unit = h.unit;
  h.ended = now;
  for (const k of ['unit', 'building', 'type']) h[k] = '';
  for (const k of ['signed', 'lease_end', 'next_due', 'owed', 'owed_since', 'late_fee', 'deposit', 'reminded', 'end_reminded']) h[k] = 0;
  h.status = status;
  p.lease = '';
}
// Settle the deposit against what is owed; returns [refund, written_off].
function settle(p, now) {
  const h = H(p);
  const take = Math.min(h.deposit, h.owed);
  const refund = h.deposit - take, off = h.owed - take;
  if (refund > 0) { p.money = Math.trunc(Number(p.money)) + refund; ledger(p, refund, 'deposit returned', now); }
  if (take > 0) ledger(p, 0, 'deposit kept for unpaid rent ' + money(take), now);
  if (off > 0) ledger(p, 0, 'unpaid rent written off ' + money(off), now);
  return [refund, off];
}

// Rent due, late fees, eviction and lease end for one player up to `now`, in time order.
function catchUp(world, p, now, data, events) {
  const k = clock(data);
  const grace = rint(data, 'grace_s', 172800), evict = rint(data, 'evict_after_late_s', 86400);
  for (let guard = 0; guard < 200; guard++) {
    const h = H(p);
    if (!p.lease) return;
    const t = typeOfUnit(data, p.lease);
    if (!t) return;
    const cand = [];
    if (h.next_due < h.lease_end) cand.push([h.next_due, 0]);
    if (h.owed > 0 && h.late_fee === 0) cand.push([h.owed_since + grace, 1]);
    if (h.owed > 0 && h.late_fee > 0) cand.push([h.owed_since + grace + evict, 2]);
    cand.push([h.lease_end, 3]);
    let best = null;
    for (const c of cand) if (c[0] <= now && (best === null || c[0] < best[0] || (c[0] === best[0] && c[1] < best[1]))) best = c;
    if (best === null) break;
    const at = best[0], what = best[1];
    const name = unitLabel(data, p.lease);
    if (what === 0) {
      const share = shareOf(t, occupants(world, p.lease), p.id);
      const s = Math.max(0, share - (h.prepaid ?? 0));
      const elapsed = ((at - k.epoch) % k.month + k.month) % k.month;
      h.prepaid = monthCredit(share, elapsed, k);
      if (h.owed === 0) h.owed_since = at;
      h.owed += s;
      h.next_due += k.month - elapsed;
      h.status = h.late_fee > 0 ? 'late' : 'due';
      if (Math.trunc(Number(p.money)) >= h.owed) {   // paid automatically when the money is there (review 4 Dec 2026, finding 10)
        const paid = h.owed;
        charge(p, paid, 'rent ' + name + ' (paid automatically)' + (h.late_fee > 0 ? ' (with late fee)' : ''), at);
        h.owed = 0; h.owed_since = 0; h.late_fee = 0; h.status = 'leased';
        ev(events, p.id, `Rent for ${name} was paid automatically: ${money(paid)}.`);
      } else ev(events, p.id, `Rent for ${name} is due: ${money(s)}. You have ${money(Math.max(0, Math.trunc(Number(p.money))))}, not enough to pay it automatically. Pay within 2 days (grace period) to avoid a late fee of ${money(lateFee(data, t, s))}.`);
    } else if (what === 1) {
      const fee = lateFee(data, t, shareOf(t, occupants(world, p.lease), p.id));
      h.late_fee = fee;
      h.owed += fee;
      h.status = 'late';
      ev(events, p.id, `Rent for ${name} is late: a late fee of ${money(fee)} was added. You owe ${money(h.owed)}. Pay within a day or you will be evicted.`);
    } else if (what === 2) {
      const [refund, off] = settle(p, at);
      leaveUnit(world, p, 'evicted', at);
      ev(events, p.id, `You were evicted from ${name} for unpaid rent. The deposit covered what it could` + (refund > 0 ? ` (${money(refund)} returned)` : '') + (off > 0 ? `; ${money(off)} was written off` : '') + '. Find a new place in the listings.');
    } else {
      const [refund] = settle(p, at);
      leaveUnit(world, p, 'ended', at);
      ev(events, p.id, `Your lease at ${name} ended at the end of the semester. You moved out` + (refund > 0 ? ` and got ${money(refund)} of your deposit back.` : '.') + ' Find your next place in the listings.');
    }
  }
  // Reminders (once per due date / lease end).
  const h = H(p);
  if (!p.lease) return;
  const t = typeOfUnit(data, p.lease);
  if (!t) return;
  const name = unitLabel(data, p.lease);
  if (h.owed === 0 && h.next_due < h.lease_end && now >= h.next_due - rint(data, 'remind_before_s', 86400) && h.reminded !== h.next_due) {
    h.reminded = h.next_due;
    ev(events, p.id, `Reminder: rent for ${name} (${money(Math.max(0,shareOf(t, occupants(world, p.lease), p.id) - (h.prepaid ?? 0)))}) is due in less than a day. It is paid automatically if you have the money then.`);
  }
  if (now >= h.lease_end - rint(data, 'lease_end_remind_s', 172800) && h.end_reminded !== h.lease_end) {
    h.end_reminded = h.lease_end;
    ev(events, p.id, `Your lease at ${name} ends with the semester in less than 2 days. Renew it or move out.`);
  }
}

function groupOf(world, p) {
  const h = H(p);
  const g = h.group ? world.groups[h.group] : null;
  return g && g.status === 'open' && Array.isArray(g.members) && g.members.includes(p.id) ? g : null;
}

function sign(world, pid, params, now, data, events) {
  const me = world.players[pid];
  const k = clock(data);
  if (me.lease) return 'you already have a lease';
  const t = findType(data, String(params.building ?? ''), String(params.type ?? ''));
  if (!t) return 'no such listing';
  let members = [pid];
  let g = null;
  if (params.group) {
    g = groupOf(world, me);
    if (!g) return 'you are not in a group';
    if (g.leader !== pid) return 'only the group leader can sign for the group';
    members = g.members.slice();
    for (const m of members) {
      const q = world.players[m];
      if (!q) return 'group member not found';
      if (q.lease) return `${q.name} already has a lease`;
    }
  }
  const beds = Math.min(Math.trunc(Number(t.beds)), rint(data, 'beds_max', 4));
  if (members.length > beds) return 'the group is bigger than this unit';
  let uid = '';
  if (params.unit) {
    uid = String(params.unit);
    if (typeOfUnit(data, uid) !== t) return 'no such unit';
    if (beds - liveOccupants(world, uid, now).length < members.length) return 'not enough free beds in that unit';
  } else {
    let bestN = -1;
    for (const num of unitNumbers(t)) {
      const id = unitId(t, num);
      if (excluded(data, id)) continue;
      const n = liveOccupants(world, id, now).length;
      if (beds - n >= members.length && n > bestN) { bestN = n; uid = id; }
    }
    if (!uid) return 'no free beds in this listing';
  }
  const after = liveOccupants(world, uid, now).concat(members);
  const dep = Math.trunc(Number(t.deposit_cents));
  for (const m of members) {
    const q = world.players[m];
    const cost = dep + shareOf(t, after, m);
    if (Math.trunc(Number(q.money)) < cost) return m === pid ? `not enough money: ${money(cost)} needed (deposit ${money(dep)} + first month ${money(shareOf(t, after, m))})` : `${q.name} does not have enough money (${money(cost)} needed)`;
  }
  if (!world.units[uid]) world.units[uid] = { id: uid, building: t.building, type: t.id, occupants: [] };
  const u = world.units[uid];
  if (!Array.isArray(u.occupants)) u.occupants = [];
  // Occupants whose time has passed (never came back) give up their beds now; their own next tick ends their lease.
  const stay = liveOccupants(world, uid, now);
  if (stay.length !== u.occupants.length) {
    if (isObj(u.until)) for (const q of u.occupants) if (!stay.includes(q)) delete u.until[q];
    u.occupants = stay;
  }
  const others = u.occupants.slice();
  for (const m of members) u.occupants.push(m);
  const end = leaseEnd(data, now);
  const name = unitLabel(data, uid);
  for (const m of members) {
    const q = world.players[m];
    const s = shareOf(t, u.occupants, m);
    charge(q, dep, 'deposit ' + name, now);
    charge(q, s, 'rent ' + name, now);
    const h = H(q);
    // The first installment covers a full month. Carry the already paid days
    // past the next first into that bill. Existing leases keep their saved date.
    const elapsed = ((now-k.epoch)%k.month+k.month)%k.month;
    h.prepaid = monthCredit(s, elapsed, k);
    Object.assign(h, { status: 'leased', unit: uid, building: t.building, type: t.id, signed: now, lease_end: end, next_due: now + k.month - elapsed, owed: 0, owed_since: 0, late_fee: 0, deposit: dep, reminded: 0, end_reminded: 0, group: '' });
    h.invites = [];
    q.lease = uid;
    ev(events, m, `You signed the lease for ${name}: deposit ${money(dep)} and first month ${money(s)} paid. Here are your keys.`);
  }
  for (const o of others) ev(events, o, `New roommate${members.length > 1 ? 's' : ''} moved into ${name}.`);
  if (g) g.status = 'closed';
  return '';
}

function groupCreate(world, pid, now, events) {
  const me = world.players[pid];
  const h = H(me);
  if (me.lease) return 'you already have a lease';
  if (groupOf(world, me)) return 'you are already in a group';
  let c = code(pid + ':' + now), i = 0;
  while (world.groups['grp-' + c] && i < 50) { i++; c = code(pid + ':' + now + '#' + i); }
  const gid = 'grp-' + c;
  world.groups[gid] = { id: gid, code: c, leader: pid, members: [pid], invites: [], status: 'open', created: now };
  h.group = gid;
  ev(events, pid, `Housing group created. Code ${c}: friends join with it, or invite them by name.`);
  return '';
}

function groupInvite(world, pid, params, data, events) {
  const me = world.players[pid];
  const g = groupOf(world, me);
  if (!g) return 'you are not in a group';
  if (g.members.length >= rint(data, 'beds_max', 4)) return 'the group is full';
  let target = null;
  if (params.who && world.players[String(params.who)]) target = world.players[String(params.who)];
  else {
    const want = String(params.name ?? params.who ?? '').trim().toLowerCase();
    if (!want) return 'whom to invite?';
    const found = [];
    for (const q of Object.values(world.players)) if (q.id !== pid && String(q.name ?? '').toLowerCase() === want) found.push(q);
    if (found.length === 0) return `no player called ${params.name ?? params.who}`;
    if (found.length > 1) return `more than one player is called ${params.name ?? params.who}: share the group code instead`;
    target = found[0];
  }
  if (target.social?.blocked?.includes(pid) || me.social?.blocked?.includes(target.id)) return 'player unavailable';
  if (target.id === pid || g.members.includes(target.id)) return 'already in the group';
  if (!Array.isArray(g.invites)) g.invites = [];
  if (!g.invites.includes(target.id)) g.invites.push(target.id);
  const th = H(target);
  th.invites = th.invites.filter((x) => x.group !== g.id);
  th.invites.push({ group: g.id, code: g.code, from: String(me.name ?? '') });
  while (th.invites.length > INVITES_MAX) th.invites.shift();     // the newest few: create/invite/leave cannot grow a row
  ev(events, target.id, `${me.name} invited you to share housing. Join with code ${g.code}.`);
  return '';
}

function groupJoin(world, pid, params, data, events) {
  const me = world.players[pid];
  const h = H(me);
  if (me.lease) return 'you already have a lease';
  let g = null;
  if (params.code) {
    const c = String(params.code).trim().toUpperCase();
    for (const x of Object.values(world.groups)) if (x.code === c && x.status === 'open') g = x;
    if (!g) return 'no open group with that code';
  } else {
    g = world.groups[String(params.group ?? '')];
    if (!g || g.status !== 'open') return 'no such group';
    if (!Array.isArray(g.invites) || !g.invites.includes(pid)) return 'you were not invited';
  }
  if (g.members.includes(pid)) return 'already in the group';
  if (groupOf(world, me)) return 'leave your group first';
  if (g.members.length >= rint(data, 'beds_max', 4)) return 'the group is full';
  for (const m of g.members) ev(events, m, `${me.name} joined your housing group.`);
  g.members.push(pid);
  if (Array.isArray(g.invites)) g.invites = g.invites.filter((x) => x !== pid);
  h.group = g.id;
  h.invites = h.invites.filter((x) => x.group !== g.id);
  ev(events, pid, `You joined a housing group (code ${g.code}). The leader signs for everyone.`);
  return '';
}

function groupLeave(world, pid, events) {
  const me = world.players[pid];
  const h = H(me);
  const g = groupOf(world, me);
  if (!g) return 'you are not in a group';
  g.members = g.members.filter((x) => x !== pid);
  h.group = '';
  if (g.members.length === 0) g.status = 'closed';
  else {
    if (g.leader === pid) g.leader = g.members[0];
    for (const m of g.members) ev(events, m, `${me.name} left your housing group.`);
  }
  return '';
}

function listings(world, pid, params, now, data) {
  const me = world.players[pid];
  const h = H(me);
  const v = {};
  for (const t of (data.housing && data.housing.types) || []) {
    if (params.building && t.building !== params.building) continue;
    const beds = Math.min(Math.trunc(Number(t.beds)), rint(data, 'beds_max', 4));
    let free = 0, partial = 0, units = 0;
    for (const num of unitNumbers(t)) {
      const id = unitId(t, num);
      if (excluded(data, id)) continue;
      const n = liveOccupants(world, id, now).length;
      units++;
      free += Math.max(0, beds - n);
      if (n > 0 && n < beds) partial++;
    }
    v[t.building + ':' + t.id] = { free_beds: free, partial, units };
  }
  h.vacancy = v;
  return '';
}

export function apply(world, pid, action, params, now, data) {
  params = params || {};
  data = data || {};
  world = JSON.parse(JSON.stringify(world || {}));    // a failed action changes nothing
  for (const k of ['players', 'units', 'groups']) if (!world[k] || typeof world[k] !== 'object') world[k] = {};
  const me = world.players[pid];
  if (!me) return res(false, 'no such player', world, []);
  now = Math.trunc(Number(now));
  const events = [];
  H(me);
  let err = '';
  switch (action) {
    case 'housing.set_origin': {
      const o = String(params.origin ?? '');
      if (me.origin) err = 'origin already chosen';
      else if (o !== 'domestic' && o !== 'international') err = 'origin must be domestic or international';
      else me.origin = o;
      break;
    }
    case 'housing.listings': err = listings(world, pid, params, now, data); break;
    case 'housing.sign': catchUp(world, me, now, data, events); err = sign(world, pid, params, now, data, events); break;
    case 'housing.group_create': err = groupCreate(world, pid, now, events); break;
    case 'housing.group_invite': err = groupInvite(world, pid, params, data, events); break;
    case 'housing.group_join': err = groupJoin(world, pid, params, data, events); break;
    case 'housing.group_leave': err = groupLeave(world, pid, events); break;
    case 'housing.tick': catchUp(world, me, now, data, events); break;
    case 'housing.pay': {
      catchUp(world, me, now, data, events);
      const h = H(me);
      if (!me.lease) err = 'no lease';
      else if (h.owed <= 0) err = 'nothing to pay';
      else if (Math.trunc(Number(me.money)) < h.owed) err = `not enough money: you owe ${money(h.owed)}`;
      else {
        charge(me, h.owed, 'rent ' + unitLabel(data, me.lease) + (h.late_fee > 0 ? ' (with late fee)' : ''), now);
        events.push({ to: pid, kind: 'housing', text: `Paid ${money(h.owed)} for ${unitLabel(data, me.lease)}. Thank you!` });
        h.owed = 0; h.owed_since = 0; h.late_fee = 0; h.status = 'leased';
      }
      break;
    }
    case 'housing.renew': {
      catchUp(world, me, now, data, events);
      const h = H(me), k = clock(data);
      if (!me.lease) err = 'no lease';
      else if (h.owed > 0) err = 'pay what you owe first';
      else if (now < h.lease_end - k.month) err = 'you can renew in the last month of your lease';
      else {
        h.lease_end += k.sem;
        h.end_reminded = 0;
        events.push({ to: pid, kind: 'housing', text: `Lease at ${unitLabel(data, me.lease)} renewed for another semester.` });
      }
      break;
    }
    case 'housing.move_out': {
      catchUp(world, me, now, data, events);
      const h = H(me), k = clock(data);
      if (!me.lease) err = 'no lease';
      else {
        const name = unitLabel(data, me.lease);
        const notice = now >= h.lease_end - k.month;
        if (notice && h.owed > h.deposit) err = `pay what you owe first (${money(h.owed)})`;
        else if (!notice && h.owed > 0) err = `pay what you owe first (${money(h.owed)})`;
        else if (notice) {
          const [refund] = settle(me, now);
          leaveUnit(world, me, 'moved_out', now);
          events.push({ to: pid, kind: 'housing', text: `You moved out of ${name}` + (refund > 0 ? ` and got ${money(refund)} of your deposit back.` : '.') });
        } else {
          ledger(me, 0, 'deposit kept: lease broken early ' + money(h.deposit), now);
          leaveUnit(world, me, 'moved_out', now);
          events.push({ to: pid, kind: 'housing', text: `You broke your lease at ${name} early: the deposit was kept.` });
        }
      }
      break;
    }
    default: err = 'unknown action';
  }
  if (err) return res(false, err, world, []);
  syncUntil(world, data);
  return res(true, '', world, events);
}

// Rows the relay should load besides the obvious ones (relay/src/econ.js Loader: optional).
export function needs(world, pid, action, params, data) {
  const out = { buildings: [] };
  if (action === 'housing.listings') {
    for (const b of (data.housing && data.housing.buildings) || []) if (!params?.building || b.id === params.building) out.buildings.push(b.id);
  }
  if (action === 'housing.sign' && params?.building) out.buildings.push(String(params.building));
  return out;
}

function monthCredit(share, elapsed, k) {
  const days = Math.floor(elapsed * 7 / k.week);
  return Math.floor(share * days / (7 * k.month / k.week));
}
