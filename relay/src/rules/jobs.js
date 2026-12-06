// Jobs rules (overnight build, 4 Dec 2026, jobs agent). Pure: apply(world, pid, action, params, now, data) ->
// {ok, error, world, events}. The same behaviour as scripts/econ/jobs_rules.gd (see its header for the actions and the
// Player.jobs shape); tests/econ/jobs_cases.json checks both. Keep the two files line for line alike.

const DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const LEDGER_MAX = 50;
const HISTORY_MAX = 20;
const has = (o, k) => o != null && Object.prototype.hasOwnProperty.call(o, k);
const isDict = (v) => v != null && typeof v === 'object' && !Array.isArray(v);
const int = (v) => Math.trunc(Number(v) || 0);
const clampi = (v, a, b) => Math.min(Math.max(v, a), b);
const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);

export function needs(world, pid, action) {
  return {players: action === 'jobs.shift_start' ? Object.keys(world.players[pid].social?.friends ?? {}) : []};
}
export function apply(world, pid, action, params, now, data) {
  const players = world.players || {};
  if (!has(players, pid)) return fail(world, 'no such player');
  const p = players[pid];
  const t = time(data);
  const J = data.jobs || {};
  params = params || {};
  ensure(p);
  const ev = [];
  let err = '';
  switch (action) {
    case 'jobs.apply': err = applyJob(p, pid, params, now, J, t, ev); break;
    case 'jobs.shift_start':
      err = shiftStart(p, pid, params, now, J, t, ev);
      if (!err && data.positions?.[pid]) {
        const pos = data.positions[pid], at = findJob(J, p.jobs.shift.job).at;
        for (const id of Object.keys(p.social?.friends ?? {})) {
          const mate = world.players[id]?.jobs?.shift, other = data.positions[id];
          if (mate?.job === p.jobs.shift.job && other && Math.hypot(pos.x-at[0],pos.z-at[2]) < 25 &&
              Math.hypot(pos.x-other.x,pos.y-other.y,pos.z-other.z) < 10) {
            mate.team = true; p.jobs.shift.team = true;
          }
        }
      }
      break;
    case 'jobs.shift_end': err = shiftEnd(p, pid, params, now, J, t, ev); break;
    case 'jobs.quit': err = quit(p, pid, params, now, t, ev); break;
    case 'jobs.set_food': {
      const plan = String(params.plan ?? '');
      if (!has((J.costs || {}).food_plans || {}, plan)) err = 'no such food plan';
      else p.jobs.food_plan = plan;
      break;
    }
    case 'jobs.buy_food': {
      const price = int((J.costs || {}).swipe_cents ?? 1100);
      if (String(params.kind ?? 'swipe') !== 'swipe') err = 'no such food';
      else if (int(p.money) < price) err = 'not enough money';
      else {
        p.money = int(p.money) - price;
        ledger(p, now, -price, 'meal (one swipe)');
        ev.push({ to: pid, kind: 'jobs', text: `Bought a meal: $${usd(price)}` });
      }
      break;
    }
    case 'jobs.tick': tick(p, pid, now, J, t, ev); break;
    default: err = 'unknown action';
  }
  if (err !== '') return fail(world, err);
  return { ok: true, error: '', world, events: ev };
}

function fail(world, e) { return { ok: false, error: e, world, events: [] }; }

// ---- time ----
function time(data) {
  const c = data.college || {};
  const week_s = Number(c.real_days_per_college_week ?? 1.0) * 86400;
  return { epoch: Number(c.epoch_utc ?? 1796360400), week_s, day_s: week_s / 7, hour_s: week_s / 168,
    month_s: week_s * Number(c.weeks_per_month ?? 4), sem_s: week_s * Number(c.weeks_per_semester ?? 15) };
}
const wkOf = (t, unix) => Math.floor((unix - t.epoch) / t.week_s);
const semOf = (t, unix) => Math.floor((unix - t.epoch) / t.sem_s);
const occOf = (t, wk, s) => Math.floor(t.epoch + wk * t.week_s + int(s.dow) * t.day_s + Number(s.start) * t.hour_s);

export function daysOf(spec) {
  if (spec === 'daily') return [0, 1, 2, 3, 4, 5, 6];
  const parts = spec.split('-');
  const a = DAYS.indexOf(parts[0]);
  const b = parts.length > 1 ? DAYS.indexOf(parts[1]) : a;
  if (a < 0 || b < 0) return [];
  const out = [];
  let i = a;
  for (let n = 0; n < 7; n++) { out.push(i); if (i === b) break; i = (i + 1) % 7; }
  return out.sort((x, y) => x - y);
}

export function slotsOf(job) {
  const out = [];
  for (const s of job.slots || []) for (const d of daysOf(String(s.days)))
    out.push({ id: `${DAYS[d]}-${int(s.start)}`, dow: d, start: int(s.start), hours: int(s.hours) });
  return out;
}

export function findJob(J, id) {
  for (const j of J.jobs || []) if (String(j.id) === id) return j;
  return {};
}

function heldSlots(job, ids) {
  const out = [];
  for (const s of slotsOf(job)) for (const i of ids || []) if (String(i) === s.id) out.push(s);
  return out;
}

// ---- state helpers ----
function ensure(p) {
  if (!isDict(p.jobs)) p.jobs = {};
  const j = p.jobs;
  for (const k of ['list', 'shift', 'costs', 'last', 'left']) if (!isDict(j[k])) j[k] = {};
  if (!Array.isArray(j.history)) j.history = [];
  if (!has(j, 'food_plan')) j.food_plan = 'groceries';
  for (const k of ['owed', 'earned']) j[k] = int(j[k] ?? 0);
  if (!Array.isArray(p.ledger)) p.ledger = [];
  p.money = int(p.money ?? 0);
}

function ledger(p, now, cents, reason) {
  p.ledger.push([now, cents, reason]);
  while (p.ledger.length > LEDGER_MAX) p.ledger.shift();
}

function usd(c) {
  const s = c < 0 ? '-' : '';
  c = Math.abs(c);
  return `${s}${Math.floor(c / 100)}.${String(c % 100).padStart(2, '0')}`;
}

function charge(p, now, cents, reason) {
  const pay = clampi(cents, 0, Math.max(int(p.money), 0));
  p.money = int(p.money) - pay;
  p.jobs.owed = int(p.jobs.owed) + cents - pay;
  ledger(p, now, -pay, pay === cents ? reason : reason + ' (part owed)');
}

function credit(p, now, cents, reason) {
  const take = Math.min(int(p.jobs.owed), cents);
  p.jobs.owed = int(p.jobs.owed) - take;
  p.money = int(p.money) + cents - take;
  ledger(p, now, cents, reason);
  if (take > 0) ledger(p, now, -take, 'owed bills paid from wages');
}

// Hours worked in college week wk, in jobs held and jobs left this semester (so quitting does not reset the weekly
// limit); before: only shifts that began before that time (-1: all).
function weekHours(p, J, t, wk, before = -1) {
  let h = 0;
  for (const src of [p.jobs.list, p.jobs.left]) for (const id of Object.keys(src)) {
    for (const w of src[id].worked || []) if (wkOf(t, Number(w[0])) === wk && (before < 0 || int(w[0]) < before)) h += int(w[1]);
  }
  return h;
}

function schedHours(p, J) {
  let h = 0;
  for (const id of Object.keys(p.jobs.list)) {
    const job = findJob(J, String(id));
    for (const s of heldSlots(job, p.jobs.list[id].slots || [])) h += int(s.hours);
  }
  return h;
}

function worked(rec, occ) {
  for (const w of rec.worked || []) if (int(w[0]) === occ) return true;
  return false;
}

function semsDone(school) {
  if (has(school, 'semesters_done') || has(school, 'completed_semesters')) return int(school.semesters_done ?? school.completed_semesters ?? 0);
  const seen = [];
  for (const h of school.hist || []) if (Array.isArray(h) && h.length > 3 && String(h[3]) !== 'W' && !seen.includes(int(h[0]))) seen.push(int(h[0]));
  return seen.length;
}

function gpaAtLeast(school, g) {
  if (has(school, 'gpa')) return Number(school.gpa) >= g;
  const att = int(school.att_cr ?? 0);
  return att > 0 && int(school.qp10 ?? 0) >= Math.round(g * 10) * att;
}

const slotText = (s) => `${cap(DAYS[int(s.dow)])} ${int(s.start)}:00-${int(s.start) + int(s.hours)}:00`;

// ---- actions ----
function applyJob(p, pid, params, now, J, t, ev) {
  const R = J.rules || {};
  if (String(p.lease ?? '') === '') return 'Find housing first';
  const id = String(params.job ?? '');
  const job = findJob(J, id);
  if (Object.keys(job).length === 0) return 'no such job';
  if (has(p.jobs.list, id)) return 'you already work here';
  const maxJobs = int(R.max_jobs ?? 3);
  if (Object.keys(p.jobs.list).length >= maxJobs) return `you already have ${maxJobs} jobs`;
  for (const h of p.jobs.history)
    if (String(h[1]) === id && String(h[2]) === 'fired' && semOf(t, Number(h[0])) === semOf(t, now)) return 'fired from this job this semester';
  const req = job.req || {};
  const school = isDict(p.school) ? p.school : {};
  if (has(req, 'semesters') && semsDone(school) < int(req.semesters)) return `needs ${int(req.semesters)} completed semester(s)`;
  if (has(req, 'gpa') && !gpaAtLeast(school, Number(req.gpa))) return `needs a GPA of at least ${Number(req.gpa).toFixed(1)}`;
  const want = Array.isArray(params.slots) ? params.slots : [];
  // No shifts picked is fine: drop-in shifts only (nothing to miss). Picked shifts are commitments: missing one is a warning.
  const chosen = [];
  for (const w of want) {
    let found = null;
    for (const s of slotsOf(job)) if (s.id === String(w)) found = s;
    if (!found) return `no such shift: ${String(w)}`;
    for (const c of chosen) if (c.id === found.id) return 'the same shift twice';
    chosen.push(found);
  }
  const all = chosen.slice();
  for (const hid of Object.keys(p.jobs.list)) all.push(...heldSlots(findJob(J, String(hid)), p.jobs.list[hid].slots || []));
  for (let i = 0; i < all.length; i++) for (let k = i + 1; k < all.length; k++) {
    const a = all[i], b = all[k];
    if (a.dow === b.dow && a.start < b.start + b.hours && b.start < a.start + a.hours) return `shifts overlap: ${slotText(a)} and ${slotText(b)}`;
  }
  let add = 0;
  for (const c of chosen) add += c.hours;
  // One weekly limit for everyone and every job (owner, 4 Dec 2026: no F-1 or campus-job caps in the game).
  const maxh = int(R.max_week_hours ?? 40);
  if (schedHours(p, J) + add > maxh) return `at most ${maxh} hours a week`;
  const rec = { id, slots: chosen.map((c) => c.id), hired: now, checked: now, misses: 0, worked: [], shifts: 0, earned: 0 };
  // The same job again in the semester you quit it: its warnings and hours come back (review 4 Dec 2026, finding 9).
  const old = p.jobs.left[id];
  if (isDict(old) && semOf(t, Number(old.left ?? 0)) === semOf(t, now)) {
    rec.misses = int(old.misses ?? 0);
    rec.worked = Array.isArray(old.worked) ? old.worked : [];
    rec.shifts = int(old.shifts ?? 0);
    rec.earned = int(old.earned ?? 0);
  }
  delete p.jobs.left[id];
  p.jobs.list[id] = rec;
  let txt = `Hired: ${job.role} at ${job.place}. Drop in for a shift any time, up to the weekly hour limit.`;
  if (chosen.length > 0) txt += ` Shifts you committed to (college time): ${chosen.map(slotText).join(', ')}; missing one is a warning.`;
  if (rec.misses > 0) txt += ` Your ${rec.misses} warning(s) from before still count.`;
  ev.push({ to: pid, kind: 'jobs', text: txt });
  return '';
}

function current(rec, job, now, t, R) {
  const wk = wkOf(t, now);
  for (const w of [wk - 1, wk, wk + 1]) for (const s of heldSlots(job, rec.slots || [])) {
    const occ = occOf(t, w, s);
    if (occ - Number(R.early_h ?? 0.5) * t.hour_s <= now && now <= occ + Number(R.late_h ?? 1.0) * t.hour_s) return { occ, slot: s };
  }
  return null;
}

function shiftStart(p, pid, params, now, J, t, ev) {
  const R = J.rules || {};
  const id = String(params.job ?? '');
  if (!has(p.jobs.list, id)) return 'you do not work here';
  if (Object.keys(p.jobs.shift).length > 0) return 'already on a shift';
  const job = findJob(J, id);
  const rec = p.jobs.list[id];
  const cur = current(rec, job, now, t, R);
  const maxh = int(R.max_week_hours ?? 40);
  if (cur && !worked(rec, cur.occ)) {           // a shift you committed to
    const occ = cur.occ;
    const hours = int(cur.slot.hours);
    if (weekHours(p, J, t, wkOf(t, occ)) + hours > maxh) return `at most ${maxh} hours a week`;
    p.jobs.shift = { job: id, occ, started: now, hours, drop: 0 };
    ev.push({ to: pid, kind: 'jobs', text: `Clocked in at ${job.place}` });
    return '';
  }
  if (params.drop_in !== true) return cur ? 'you already worked this shift' : 'not your shift now';
  // A drop-in shift (review 4 Dec 2026, money balance): any time, drop_in_hours long or what is left of the weekly
  // limit, whichever is less. It starts now; it never counts as a miss.
  const all = weekHours(p, J, t, wkOf(t, now));
  if (all >= maxh) return `at most ${maxh} hours a week`;
  const hours = Math.min(int(R.drop_in_hours ?? 4), maxh - all);
  p.jobs.shift = { job: id, occ: now, started: now, hours, drop: 1 };
  ev.push({ to: pid, kind: 'jobs', text: `Clocked in at ${job.place} for a ${hours}-hour drop-in shift` });
  return '';
}

export function shiftPay(job, R, hours, pct, withTips) {
  const wage = hours * int(job.wage_cents ?? 0);
  let tips = 0, makeup = 0;
  if (job.tipped) {
    if (withTips) tips = Math.floor((hours * int(job.tip_max_cents_h ?? 0) * pct) / 100);
    const floorPay = hours * int(R.min_wage_cents ?? 1100);
    if (wage + tips < floorPay) makeup = floorPay - wage - tips;
  }
  return { wage, tips, makeup, total: wage + tips + makeup };
}

function close(p, J, now, pay, pct) {
  const sh = p.jobs.shift;
  const id = String(sh.job);
  const R = J.rules || {};
  const rec = p.jobs.list[id];
  if (rec) {
    if (!Array.isArray(rec.worked)) rec.worked = [];
    rec.worked.push([int(sh.occ), int(sh.hours)]);
    while (rec.worked.length > int(R.worked_keep ?? 40)) rec.worked.shift();
    rec.shifts = int(rec.shifts ?? 0) + 1;
    rec.earned = int(rec.earned ?? 0) + pay.total;
  }
  p.jobs.earned = int(p.jobs.earned) + pay.total;
  if (pay.total > 0) credit(p, now, pay.total, 'shift: ' + String(findJob(J, id).place ?? id));
  p.jobs.last = { job: id, occ: int(sh.occ), hours: int(sh.hours), score: pct, wage: pay.wage, tips: pay.tips, makeup: pay.makeup, total: pay.total, at: now };
  p.jobs.shift = {};
}

function shiftEnd(p, pid, params, now, J, t, ev) {
  const R = J.rules || {};
  const sh = p.jobs.shift;
  if (Object.keys(sh).length === 0) return 'not on a shift';
  if (now - int(sh.started) < int(R.min_real_s ?? 60)) return 'too soon: finish the task first';
  if (now > Number(sh.occ) + (Number(sh.hours) + Number(R.grace_h ?? 1.0)) * t.hour_s) return 'the shift is over';
  const job = findJob(J, String(sh.job));
  const target = int(((J.tasks || {})[String(job.task ?? '')] || {}).target ?? 10);
  const done = clampi(int(params.done ?? 0), 0, target * 2);
  const errors = clampi(int(params.errors ?? 0), 0, 1000);
  const pct = clampi(Math.floor((100 * (done - 0.5 * errors)) / Math.max(target, 1)), 0, 100);
  const pay = shiftPay(job, R, int(sh.hours), pct, true);
  if (sh.team && done > 0) pay.total += Math.floor(pay.wage * 0.05);
  close(p, J, now, pay, pct);
  let txt = `Shift done at ${job.place ?? ''}: $${usd(pay.total)}`;
  if (sh.team && done > 0) txt += ' (includes 5% team bonus)';
  if (job.tipped) txt += ` (wage $${usd(pay.wage)}, tips $${usd(pay.tips)}${pay.makeup > 0 ? `, make-up $${usd(pay.makeup)}` : ''})`;
  ev.push({ to: pid, kind: 'jobs', text: txt });
  return '';
}

function quit(p, pid, params, now, t, ev) {
  const id = String(params.job ?? '');
  if (!has(p.jobs.list, id)) return 'you do not work here';
  if (Object.keys(p.jobs.shift).length > 0 && String(p.jobs.shift.job) === id) return 'end your shift first';
  leave(p, t, now, id);
  history(p, now, id, 'quit');
  ev.push({ to: pid, kind: 'jobs', text: 'You quit.' });
  return '';
}

// A job record you leave (quit or fired) is kept for the rest of the semester: its hours still count toward the weekly
// limits and its warnings come back if you apply again (review 4 Dec 2026, finding 9). Older ones are dropped.
function leave(p, t, now, id) {
  const rec = p.jobs.list[id];
  delete p.jobs.list[id];
  for (const k of Object.keys(p.jobs.left)) if (semOf(t, Number(p.jobs.left[k].left ?? 0)) !== semOf(t, now)) delete p.jobs.left[k];
  p.jobs.left[id] = { misses: int(rec.misses ?? 0), worked: Array.isArray(rec.worked) ? rec.worked : [], shifts: int(rec.shifts ?? 0), earned: int(rec.earned ?? 0), left: now };
}

function history(p, now, id, what) {
  p.jobs.history.push([now, id, what]);
  while (p.jobs.history.length > HISTORY_MAX) p.jobs.history.shift();
}

// A shift you committed to that the weekly limit no longer allowed (the hours were already worked before it): not a miss.
function full(p, J, t, job, s, occ) {
  return weekHours(p, J, t, wkOf(t, occ), occ) + int(s.hours) > int((J.rules || {}).max_week_hours ?? 40);
}

// ---- tick ----
function tick(p, pid, now, J, t, ev) {
  const R = J.rules || {};
  const sh = p.jobs.shift;
  if (Object.keys(sh).length > 0 && now > Number(sh.occ) + (Number(sh.hours) + Number(R.grace_h ?? 1.0)) * t.hour_s) {
    const job = findJob(J, String(sh.job));
    const pay = shiftPay(job, R, int(sh.hours), 0, false);
    close(p, J, now, pay, 0);
    ev.push({ to: pid, kind: 'jobs', text: `Your shift at ${job.place ?? ''} ended without the task finished: wage only, $${usd(pay.total)}` });
  }
  const fire = int(R.fire_after_misses ?? 3);
  for (const id of Object.keys(p.jobs.list)) {
    const rec = p.jobs.list[id];
    const job = findJob(J, String(id));
    const checked = Number(rec.checked ?? now);
    const hired = Number(rec.hired ?? now);
    const w1 = wkOf(t, now);
    const w0 = Math.max(wkOf(t, checked), w1 - 30);
    let fired = false;
    for (let wk = w0; wk <= w1 && !fired; wk++) {
      for (const s of heldSlots(job, rec.slots || [])) {
        const occ = occOf(t, wk, s);
        const deadline = occ + Number(R.late_h ?? 1.0) * t.hour_s;
        const onIt = Object.keys(p.jobs.shift).length > 0 && String(p.jobs.shift.job) === String(id) && int(p.jobs.shift.occ) === occ;
        if (occ >= hired && deadline > checked && deadline <= now && !worked(rec, occ) && !onIt && !full(p, J, t, job, s, occ)) {
          rec.misses = int(rec.misses ?? 0) + 1;
          if (rec.misses >= fire) { fired = true; break; }
          ev.push({ to: pid, kind: 'jobs_warning', text: `You missed your shift at ${job.place ?? id} (${slotText(s)}). Warning ${rec.misses} of ${fire - 1}: one more and you may be let go.` });
        }
      }
    }
    rec.checked = now;
    if (fired) {
      leave(p, t, now, String(id));
      history(p, now, String(id), 'fired');
      ev.push({ to: pid, kind: 'jobs_fired', text: `You were let go from ${job.place ?? id} after ${fire} missed shifts.` });
    }
  }
  if (String(p.lease ?? '') === '') return;
  const C = J.costs || {};
  const co = p.jobs.costs;
  if (!has(co, 'since')) { co.since = now; co.phone_next = now; co.food_next = now; co.books_sem = -1; }
  const ra = has(p.jobs.list, 'ra');
  const raJob = findJob(J, 'ra');
  let n = 0;
  while (Number(co.phone_next) <= now && n < 60) {
    charge(p, now, int(C.phone_cents_month ?? 2500), 'phone bill');
    co.phone_next = Math.trunc(Number(co.phone_next) + t.month_s);
    n++;
  }
  n = 0;
  const plan = (C.food_plans || {})[String(p.jobs.food_plan)] || {};
  const freeFood = ra && !!(raJob.reward || {}).free_food;
  while (Number(co.food_next) <= now && n < 60) {
    if (!freeFood) charge(p, now, int(plan.cents_week ?? 0), 'food: ' + String(p.jobs.food_plan));
    co.food_next = Math.trunc(Number(co.food_next) + t.week_s);
    n++;
  }
  const sem = semOf(t, now);
  if (int(co.books_sem) < sem) {
    charge(p, now, int(C.books_cents_semester ?? 50000), `textbooks (semester ${sem + 1})`);
    co.books_sem = sem;
  }
  if (ra) {
    if (!has(co, 'ra_next')) co.ra_next = Math.trunc(Number(p.jobs.list.ra.hired ?? now) + t.month_s);
    n = 0;
    while (Number(co.ra_next) <= now && n < 60) {
      credit(p, now, int((raJob.reward || {}).rent_credit_cents_month ?? 0), 'RA housing credit');
      co.ra_next = Math.trunc(Number(co.ra_next) + t.month_s);
      n++;
    }
  } else if (has(co, 'ra_next')) delete co.ra_next;
}
