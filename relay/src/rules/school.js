// School rules (overnight build, 4 Dec 2026). The same behaviour as scripts/econ/school_rules.gd and the exam
// generator scripts/school/exams.gd (read those for the why); tests/econ/school_cases.json and
// tests/econ/school_exam_fixture.json check both. Keep the arithmetic in the same order as the GDScript.

// ---- exams (scripts/school/exams.gd) ----
const M32 = 0xFFFFFFFF;
export const ORDER = ['q3', 'q6', 'mid', 'q10', 'q13', 'fin'];
export const WEEK = { q3: 3, q6: 6, mid: 8, q10: 10, q13: 13, fin: 15 };
export const NAME = { q3: 'Quiz 1', q6: 'Quiz 2', mid: 'Midterm', q10: 'Quiz 3', q13: 'Quiz 4', fin: 'Final exam' };
const LIMIT_S = { quiz: 600, mid: 1200, fin: 1800 };
const kindOf = (exam) => (exam.startsWith('q') ? 'quiz' : exam);
const enc = new TextEncoder();

export function hash32(s) {
  let h = 2166136261;
  for (const b of enc.encode(s)) { h = (h ^ b) >>> 0; h = Math.imul(h, 16777619) >>> 0; }
  return h;
}
function next(r) {
  let x = r[0];
  x = (x ^ (x << 13)) >>> 0;
  x = (x ^ (x >>> 17)) >>> 0;
  x = (x ^ (x << 5)) >>> 0;
  r[0] = x;
  return x;
}
const rint = (r, n) => next(r) % n;
function rng(seed) { const h = hash32(seed); return [h !== 0 ? h : 0x9E3779B9]; }
function pick(r, pool, k) {
  const a = pool.slice(), out = [];
  for (let i = 0; i < Math.min(k, a.length); i++) {
    const j = i + rint(r, a.length - i);
    const t = a[i]; a[i] = a[j]; a[j] = t;
    out.push(a[i]);
  }
  return out;
}
function shuffle(r, a) {
  for (let i = a.length - 1; i > 0; i--) { const j = rint(r, i + 1); const t = a[i]; a[i] = a[j]; a[j] = t; }
}
const idxCache = new WeakMap();
function index(ex) {
  if (idxCache.has(ex)) return idxCache.get(ex);
  const bank = ex.bank || {}, courses = ex.courses || {};
  const famOf = {};
  for (const f of Object.keys(bank.fam || {})) for (const s of String(bank.fam[f][0]).split(' ').filter(Boolean)) famOf[s] = f;
  const titles = {}, allTitles = [], seen = new Set();
  const c = courses.c || {};
  for (const code of Object.keys(c)) {
    const t = c[code][0], s = c[code][1];
    if (!titles[s]) titles[s] = [];
    if (!titles[s].includes(t)) titles[s].push(t);
    if (!seen.has(t)) { seen.add(t); allTitles.push(t); }
  }
  const subjCodes = Object.keys(courses.subj || {}).sort();
  const I = { famOf, titles, allTitles, subjCodes };
  idxCache.set(ex, I);
  return I;
}
export const levelIndex = (num) => (num < 300 ? 0 : num < 500 ? 1 : num < 700 ? 2 : 3);

// salt: the server-only secret (env.EXAM_SECRET via data.exam_secret) mixed into the seed; '' gives the public paper.
export function makeExam(ex, code, exam, sem, salt = '') {
  const bank = ex.bank || {}, courses = ex.courses || {}, c = courses.c || {};
  if (!c[code] || !(exam in WEEK)) return {};
  const I = index(ex);
  const row = c[code];
  const title = row[0], subj = row[1], num = Math.trunc(row[2]);
  const sname = (courses.subj || {})[subj] ?? subj;
  const fam = I.famOf[subj] ?? 'hum';
  const facts = bank.fam[fam][1], gen = bank.gen || [];
  const cand = [['T', 0], ['S', 0], ['L', 0]];
  for (let i = 0; i < facts.length; i++) { cand.push(['F', i]); cand.push(['D', i]); }
  for (let i = 0; i < gen.length; i++) cand.push(['G', i]);
  const r = rng(`${code}|${exam}|${sem}` + (salt !== '' ? `|${salt}` : ''));
  shuffle(r, cand);
  const n = Math.trunc(bank.n[kindOf(exam)]);
  const qs = [], key = [];
  for (let k = 0; k < Math.min(n, cand.length); k++) {
    const [t, i] = cand[k];
    let stem = '', right = '';
    const pool = [];
    if (t === 'T') {
      stem = `In CSU's Fall 2026 timetable, what is the title of ${code}?`;
      right = title;
      for (const x of I.titles[subj] || []) if (x !== right) pool.push(x);
      if (pool.length < 3) {
        for (const x of I.allTitles) {
          if (x !== right && !pool.includes(x)) pool.push(x);
          if (pool.length >= 12) break;
        }
      }
    } else if (t === 'S') {
      stem = `"${title}" (${code}) is taught in which subject?`;
      right = sname;
      for (const s of I.subjCodes) { const nm = courses.subj[s]; if (nm !== right) pool.push(nm); }
    } else if (t === 'L') {
      stem = `Going by its number, what level of course is ${code}?`;
      right = bank.levels[levelIndex(num)];
      for (const x of bank.levels) if (x !== right) pool.push(x);
    } else if (t === 'F') {
      stem = `In ${sname}, what does "${facts[i][0]}" mean?`;
      right = facts[i][1];
      for (let j = 0; j < facts.length; j++) if (j !== i) pool.push(facts[j][1]);
    } else if (t === 'D') {
      stem = `In ${sname}, which term means: ${facts[i][1]}?`;
      right = facts[i][0];
      for (let j = 0; j < facts.length; j++) if (j !== i) pool.push(facts[j][0]);
    } else {
      stem = `At a university, what is a "${gen[i][0]}"?`;
      right = gen[i][1];
      for (let j = 0; j < gen.length; j++) if (j !== i) pool.push(gen[j][1]);
    }
    const base = [right, ...pick(r, pool, 3)];
    const perm = base.map((_, j) => j);
    shuffle(r, perm);
    const choices = [];
    let at = 0;
    for (let j = 0; j < perm.length; j++) { choices.push(base[perm[j]]); if (perm[j] === 0) at = j; }
    qs.push({ s: stem, c: choices });
    key.push(at);
  }
  return { id: `${code}|${exam}|${sem}`, kind: kindOf(exam), title: `${NAME[exam]} · ${code} ${title}`, q: qs, key };
}

export function scoreExam(e, answers) {
  const key = e.key || [];
  if (!key.length) return 0;
  let right = 0;
  for (let i = 0; i < key.length; i++) {
    const a = answers[i];
    if (i < answers.length && typeof a === 'number' && Number.isInteger(a) && a === key[i]) right++;
  }
  return Math.round(100 * right / key.length);
}

// ---- rules (scripts/econ/school_rules.gd) ----
const LEVELS = { undergrad: [100, 499], masters: [500, 699], phd: [600, 999] };
const MAX_ITEMS = 6;
const NEED = { undergrad: 120, masters: 30, phd: 90 };
const NEED_SUBJ = { 'masters|CIS': 32 };
const MIN10 = { undergrad: 20, masters: 30, phd: 30 };
const BLOCKS = {
  TA: { title: 'Teach a section', days: [1, 3], start: 615, end: 665 },
  LAB: { title: 'Research block', days: [1, 2, 3, 4, 5], start: 810, end: 870 },
  ADV: { title: 'Advisor meeting', days: [5], start: 900, end: 945 },
};
const BLOCK_KIND = { TA: 'teach', LAB: 'research', ADV: 'meeting' };
const LAB_CREDITS = 9, LAB_PASS = 0.6;
const W_ATT = 15, W_HW = 10, W_QUIZ = 15, W_MID = 25, W_FIN = 35;
const UG_SCALE = [[93, 'A', 40], [90, 'A-', 37], [87, 'B+', 33], [83, 'B', 30], [80, 'B-', 27], [77, 'C+', 23], [70, 'C', 20], [60, 'D', 10], [-1, 'F', 0]];
const GR_SCALE = [[93, 'A', 40], [90, 'A-', 37], [87, 'B+', 33], [83, 'B', 30], [80, 'B-', 27], [70, 'C', 20], [-1, 'F', 0]];
const EARLY_H = 5 / 60, LATE_H = 10 / 60;
const CEREMONY = [15, 5, 12.5, 16.0];
const QUIZZES = ['q3', 'q6', 'q10', 'q13'];

const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const num = (v) => (typeof v === 'number' && Number.isFinite(v) ? Math.trunc(v) : 0);
const roundHalfAway = (x) => (x < 0 ? -Math.round(-x) : Math.round(x));   // GDScript round()

function at(unix, cfg) {
  const week_s = (cfg.real_days_per_college_week ?? 1) * 86400, day_s = week_s / 7, hour_s = day_s / 24;
  const sem_s = week_s * (cfg.weeks_per_semester ?? 15);
  const real = Math.max(0, unix - (cfg.epoch_utc ?? 1796360400));
  const sem = Math.floor(real / sem_s), inSem = real - sem * sem_s;
  const week = Math.floor(inSem / week_s), inWeek = inSem - week * week_s;
  const dow = Math.min(6, Math.max(0, Math.floor(inWeek / day_s)));
  return { semester: sem + 1, week: week + 1, dow, hour: (inWeek - dow * day_s) / hour_s };
}

const DEFAULTS = () => ({ level: '', subject: '', need: 0, min10: 0, sem: 0, items: [], rec: {}, done: {}, open: {},
  hist: [], credits: 0, att_cr: 0, qp10: 0, standing: 'good', susp_until: 0, walked: 0, degrees: [], last: {}, aid_m: 0 });
const kindOfVal = (v) => (Array.isArray(v) ? 'a' : isObj(v) ? 'o' : typeof v);
function sch_(p) {
  const s = isObj(p.school) ? p.school : {};
  const d = DEFAULTS();
  for (const k of Object.keys(d)) if (!(k in s) || kindOfVal(s[k]) !== kindOfVal(d[k])) s[k] = d[k];
  for (const k of ['need', 'min10', 'sem', 'credits', 'att_cr', 'qp10', 'susp_until', 'walked', 'aid_m']) s[k] = Math.trunc(s[k]);
  return s;
}
const recNew = () => ({ on: 0, late: 0, miss: 0, hwDue: 0, hwDone: 0, hwMiss: 0, ex: {} });
function rec_(sch, code) {
  if (!isObj(sch.rec[code])) sch.rec[code] = recNew();
  const r = sch.rec[code];
  for (const f of ['on', 'late', 'miss', 'hwDue', 'hwDone', 'hwMiss']) r[f] = num(r[f] ?? 0);
  if (!isObj(r.ex)) r.ex = {};
  return r;
}
const item_ = (sch, code) => sch.items.find((it) => isObj(it) && String(it.code ?? '') === code) ?? null;
const days_ = (it) => (it.days || []).map((d) => Math.trunc(d));
function overlap(a, b) {
  const db = days_(b);
  for (const d of days_(a)) if (db.includes(d)) return a.start < b.end && b.start < a.end;
  return false;
}

export function grade(rec, level, final) {
  const on = num(rec.on ?? 0), late = num(rec.late ?? 0);
  const held = on + late + num(rec.miss ?? 0);
  const done = num(rec.hwDone ?? 0), hmiss = num(rec.hwMiss ?? 0), due = num(rec.hwDue ?? 0);
  const ex = isObj(rec.ex) ? rec.ex : {};
  let raw = 0;
  if (final) {
    const att = held > 0 ? (on + 0.7 * late) / held : 0;
    const hwd = done + hmiss + due;
    const hw = hwd > 0 ? done / hwd : 0;
    let q = 0;
    for (const e of QUIZZES) q += num(ex[e] ?? 0);
    raw = W_ATT * att + W_HW * hw + W_QUIZ * q / 400 + W_MID * num(ex.mid ?? 0) / 100 + W_FIN * num(ex.fin ?? 0) / 100;
  } else {
    let w = 0, s = 0;
    if (held > 0) {
      w += W_ATT;
      s += W_ATT * (on + 0.7 * late) / held;
      const hwd = done + hmiss;
      w += W_HW;
      s += W_HW * (hwd > 0 ? done / hwd : 1.0);
    }
    let qn = 0, qs = 0;
    for (const e of QUIZZES) if (e in ex) { qn++; qs += num(ex[e]); }
    if (qn > 0) { w += W_QUIZ; s += W_QUIZ * qs / (100 * qn); }
    if ('mid' in ex) { w += W_MID; s += W_MID * num(ex.mid) / 100; }
    if ('fin' in ex) { w += W_FIN; s += W_FIN * num(ex.fin) / 100; }
    if (w === 0) return null;
    raw = 100 * s / w;
  }
  for (const L of level === 'undergrad' ? UG_SCALE : GR_SCALE) {
    if (raw >= L[0]) return { pct: roundHalfAway(raw), letter: L[1], p10: L[2], raw };
  }
  return null;
}
export const gpa = (sch) => (num(sch.att_cr) > 0 ? num(sch.qp10) / (10 * num(sch.att_cr)) : -1);
export const needOf = (level, subject) => NEED_SUBJ[level + '|' + subject] ?? NEED[level] ?? 0;
export function inProgress(sch) {
  let n = 0;
  for (const it of sch.items) {
    if (String(it.kind ?? '') === '') n += num(it.credits ?? 0);
    else if (String(it.code ?? '') === 'LAB') n += LAB_CREDITS;
  }
  return n;
}
const passedBefore = (sch, code) => sch.hist.some((h) => Array.isArray(h) && h.length >= 7 && String(h[1]) === code && num(h[6]) === 1);
const withdrawnIn = (sch, code, sem) => sch.hist.some((h) => Array.isArray(h) && h.length >= 4 && num(h[0]) === sem && String(h[1]) === code && String(h[3]) === 'W');
const degreeName = (level) => ({ undergrad: "Bachelor's degree", masters: "Master's degree", phd: 'PhD' })[level] ?? level;

function tick(p, sch, c, now, data, ev, pid) {
  if (sch.sem > 0 && sch.sem < c.semester) finalize(sch, ev, pid);
  if (sch.standing === 'suspended' && c.semester >= sch.susp_until) {
    sch.standing = 'probation';
    ev.push({ to: pid, kind: 'school', text: 'Your suspension is over: you may enroll again, on academic notice.' });
  }
  aid(p, sch, c, now, data, ev, pid);
}

// CSU financial aid (owner's game rule, 4 Dec 2026; approximate, not a real CSU figure): data.college.aid_cents_month
// paid once for each college month of a semester (weeks_per_month weeks from the semester's start; the last month is
// shorter) while the student is enrolled that semester in good standing (not on academic notice). sch.aid_m is the
// last month paid, semester * 100 + month (0 based). Paid by school.tick and on enrolment; a tick that comes late
// pays the months it missed, but never months of this semester from before the first payment.
function aid(p, sch, c, now, data, ev, pid) {
  const cfg = data.college || {};
  const cents = Math.trunc(Number(cfg.aid_cents_month ?? 0));
  if (!(cents > 0) || sch.sem !== c.semester || sch.items.length === 0 || sch.standing !== 'good') return;
  const m = Math.floor((c.week - 1) / Math.max(1, Math.trunc(Number(cfg.weeks_per_month ?? 4))));
  let from = Math.floor(sch.aid_m / 100) === c.semester ? sch.aid_m % 100 + 1 : m;
  for (; from <= m; from++) {
    p.money = Math.trunc(Number(p.money ?? 0)) + cents;
    if (!Array.isArray(p.ledger)) p.ledger = [];
    p.ledger.push([now, cents, 'CSU financial aid']);
    while (p.ledger.length > LEDGER_MAX) p.ledger.shift();
    ev.push({ to: pid, kind: 'school', text: `CSU financial aid: ${usd(cents)} for month ${from + 1} of semester ${c.semester}.` });
    sch.aid_m = c.semester * 100 + from;
  }
}
const LEDGER_MAX = 50;
function usd(c) {
  const d = String(Math.floor(c / 100)).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return `$${d}.${String(c % 100).padStart(2, '0')}`;
}

function finalize(sch, ev, pid) {
  const sem = sch.sem;
  let termCr = 0, termQp = 0;
  const lines = [];
  const pass10 = sch.level === 'undergrad' ? 10 : 20;
  for (const it of sch.items) {
    const code = String(it.code ?? '');
    const r = rec_(sch, code);
    if (String(it.kind ?? '') !== '') {
      if (code === 'LAB') {
        const held = r.on + r.late + r.miss;
        const ok = held > 0 && (r.on + r.late) / held >= LAB_PASS;
        sch.hist.push([sem, 'LAB', LAB_CREDITS, ok ? 'S' : 'U', -1, 0, ok ? 1 : 0]);
        if (ok) sch.credits += LAB_CREDITS;
        lines.push(`research ${ok ? 'S' : 'U'}`);
      }
      continue;
    }
    const g = grade(r, sch.level, true);
    const cr = num(it.credits ?? 3);
    const passed = g.p10 >= pass10;
    const before = passedBefore(sch, code);
    sch.hist.push([sem, code, cr, g.letter, g.p10, g.pct, passed ? 1 : 0]);
    sch.att_cr += cr;
    sch.qp10 += g.p10 * cr;
    termCr += cr;
    termQp += g.p10 * cr;
    if (passed && !before) sch.credits += cr;
    lines.push(`${code} ${g.letter}`);
  }
  const min10 = sch.min10 > 0 ? sch.min10 : (MIN10[sch.level] ?? 20);
  if (sch.att_cr > 0) {
    if (sch.qp10 < min10 * sch.att_cr) {
      if (sch.level === 'undergrad' && sch.standing === 'probation' && termCr > 0 && termQp < 20 * termCr) {
        sch.standing = 'suspended';
        sch.susp_until = sem + 3;
      } else sch.standing = 'probation';
    } else sch.standing = 'good';
  }
  sch.last = { sem, term_cr: termCr, term_qp10: termQp, credits: sch.credits };
  sch.items = []; sch.rec = {}; sch.done = {}; sch.open = {}; sch.sem = 0;
  const gp = gpa(sch);
  let text = `Semester ${sem} grades: ${lines.join(', ')}. Credits ${sch.credits} of ${sch.need}, GPA ${gp >= 0 ? gp.toFixed(2) : 'none'}.`;
  if (sch.standing === 'probation') text += ` Academic notice (probation): your GPA is below ${(min10 / 10).toFixed(1)}.`;
  else if (sch.standing === 'suspended') text += ` Academic suspension: you may enroll again in semester ${sch.susp_until}.`;
  ev.push({ to: pid, kind: 'school', text });
  if (sch.need > 0 && sch.credits >= sch.need && sch.qp10 >= min10 * sch.att_cr) {
    sch.degrees.push({ level: sch.level, subject: sch.subject, sem, gpa100: Math.floor(sch.qp10 * 10 / Math.max(1, sch.att_cr)), credits: sch.credits, walked: sch.walked === sem ? 1 : 0 });
    ev.push({ to: pid, kind: 'school', text: `Degree conferred: ${degreeName(sch.level)}, ${sch.subject}. Congratulations!` });
    for (const k of ['credits', 'att_cr', 'qp10', 'need', 'min10', 'walked']) sch[k] = 0;
    sch.level = ''; sch.subject = ''; sch.standing = 'good';
  }
}

// Meetings of a timetable item held so far this semester (ended before the college time c).
export function heldSoFar(it, c) {
  let n = 0;
  for (const d of days_(it)) {
    const cd = (d + 6) % 7;                      // timetable days 0 Sun .. 6 Sat; college dow 0 Mon
    n += c.week - 1;
    if (cd < c.dow || (cd === c.dow && c.hour >= Number(it.end))) n += 1;
  }
  return n;
}

function enroll(p, sch, c, params, now, data, ev, pid) {
  if (String(p.lease ?? '') === '') return 'find housing first';
  const cur = c.semester;
  if (sch.sem > 0 && sch.sem < cur) finalize(sch, ev, pid);
  if (sch.standing === 'suspended' && cur < sch.susp_until) return `suspended until semester ${sch.susp_until}`;
  const level = String(params.level ?? '');
  if (!(level in LEVELS)) return 'unknown level';
  if (sch.level !== '' && sch.level !== level && sch.att_cr > 0) return 'finish your current degree first';
  for (const d of sch.degrees) if (isObj(d) && String(d.level ?? '') === level) return 'you already have this degree';
  const list = params.items;
  if (!Array.isArray(list) || list.length === 0 || list.length > MAX_ITEMS) return `pick 1 to ${MAX_ITEMS} classes`;
  const courses = (data.exams || {}).courses || {};
  const cc = courses.c || {}, ss = courses.s || {};
  const items = [], seen = new Set();
  for (const x of list) {
    if (!isObj(x)) return 'bad class';
    const code = String(x.code ?? '');
    if (seen.has(code)) return `${code} twice`;
    seen.add(code);
    if (code in BLOCKS) {
      if (level !== 'phd') return `${code} is for PhD students`;
      const b = BLOCKS[code];
      const room = String(x.room ?? 'BH 201').substring(0, 12);
      items.push({ code, title: b.title, days: b.days.slice(), start: b.start / 60, end: b.end / 60, room, credits: code === 'LAB' ? LAB_CREDITS : 0, kind: BLOCK_KIND[code] });
      continue;
    }
    if (!(code in cc)) return `unknown course ${code}`;
    const row = cc[code];
    const n = num(row[2]);
    const rg = LEVELS[level];
    if (n < rg[0] || n > rg[1]) return `${code} is not a ${level} course`;
    if (passedBefore(sch, code)) return `${code} already passed`;
    // A course dropped with a W this semester stays dropped: re-adding it would start a fresh record (exams retaken).
    if (withdrawnIn(sch, code, cur)) return `${code}: you withdrew from it this semester`;
    const sect = String(x.sect ?? '');
    const want = typeof x.start === 'number' ? Math.trunc(x.start) : -1;
    const hit = (ss[code] || []).find((s) => String(s[0]) === sect && (want < 0 || num(s[2]) === want));
    if (!hit) return `${code} has no section ${sect}`;
    const days = [...String(hit[1])].map((ch) => parseInt(ch, 10));
    items.push({ code, title: String(row[0]), sect, days, start: num(hit[2]) / 60, end: num(hit[3]) / 60, room: String(hit[4]), credits: num(row[3]) });
  }
  for (let i = 0; i < items.length; i++) for (let j = i + 1; j < items.length; j++) {
    if (overlap(items[i], items[j])) return `${items[i].code} clashes with ${items[j].code}`;
  }
  const fresh = sch.sem === 0 && sch.hist.length === 0 && sch.att_cr === 0 && sch.items.length === 0;
  if (sch.sem === cur) {
    for (const it of sch.items) {
      const code = String(it.code ?? '');
      if (seen.has(code) || String(it.kind ?? '') !== '') continue;
      const r = rec_(sch, code);
      const opened = isObj(sch.open) && String(sch.open.code ?? '') === code;     // an exam seen counts as work begun
      if (r.on + r.late + r.miss + Object.keys(r.ex).length > 0 || opened) sch.hist.push([cur, code, num(it.credits ?? 0), 'W', -1, 0, 0]);
    }
  } else { sch.rec = {}; sch.done = {}; sch.open = {}; }
  const rec = {};
  for (const it of items) rec[it.code] = isObj(sch.rec[it.code]) ? sch.rec[it.code] : recNew();
  if (fresh && isObj(params.legacy)) {
    // csu.school.v2 counts, once, clamped to 45 and to the meetings held so far this semester (attendance) and the
    // meetings attended (homework): the server cannot check them (review 4 Dec 2026, finding 8).
    for (const code of Object.keys(params.legacy)) {
      if (rec[code] && isObj(params.legacy[code])) {
        const L = params.legacy[code], r = rec[code];
        const held = heldSoFar(items.find((x) => x.code === code), c);
        const cl = (v, m) => Math.min(45, Math.max(0, num(v ?? 0)), Math.max(0, m));
        r.on = cl(L.on, held);
        r.late = cl(L.late, held - r.on);
        r.miss = cl(L.miss, held - r.on - r.late);
        const att = r.on + r.late;
        r.hwDone = cl(L.hwDone, att);
        r.hwMiss = cl(L.hwMiss, att - r.hwDone);
        r.hwDue = Math.min(1, Math.max(0, num(L.hwDue ?? 0)), Math.max(0, att - r.hwDone - r.hwMiss));
      }
    }
  }
  sch.level = level;
  sch.subject = String(params.subject ?? '').substring(0, 8);
  sch.need = needOf(level, sch.subject);
  sch.min10 = MIN10[level];
  sch.sem = cur;
  sch.items = items;
  sch.rec = rec;
  if (!isObj(sch.open) || !(String(sch.open.code ?? '') in rec)) sch.open = {};
  aid(p, sch, c, now, data, ev, pid);
  return '';
}

function attend(sch, c, params) {
  if (sch.sem !== c.semester || sch.items.length === 0) return 'not enrolled this semester';
  const code = String(params.code ?? '');
  const it = item_(sch, code);
  if (!it) return 'not in your timetable';
  const dow = (c.dow + 1) % 7;
  if (!days_(it).includes(dow)) return 'no class today';
  const key = `${c.week}|${dow}|${code}`;
  if (key in sch.done) return 'already counted';
  const h = c.hour;
  const r = rec_(sch, code);
  if (params.missed === true) {
    if (h < it.end) return 'class not over';
    sch.done[key] = 2;
    r.miss += 1;
    return '';
  }
  if (h < it.start - EARLY_H || h >= it.end) return 'not class time';
  sch.done[key] = 1;
  if (h > it.start + LATE_H) r.late += 1; else r.on += 1;
  if (String(it.kind ?? '') === '') { r.hwMiss += r.hwDue; r.hwDue = 1; }
  return '';
}

function homework(sch, c, params) {
  if (sch.sem !== c.semester) return 'not enrolled this semester';
  const want = String(params.code ?? '');
  for (const it of sch.items) {
    const code = String(it.code ?? '');
    if (want !== '' && code !== want) continue;
    const r = rec_(sch, code);
    if (r.hwDue > 0) { r.hwDue -= 1; r.hwDone += 1; return ''; }
  }
  return 'no homework due';
}

// school.paper (paper true): opens the exam and puts the paper, without the key, in school.open.paper; online the seed
// has the relay's secret mixed in (data.exam_secret), so the key cannot be computed from public data (review 4 Dec 2026,
// finding 7). school.exam without answers still opens an unsalted exam for clients of the previous release (remove
// in the next release); school.exam with answers hands in and is scored with the seed it was opened with.
function exam_(sch, c, params, now, data, ev, pid, paper) {
  if (sch.sem !== c.semester) return 'not enrolled this semester';
  const code = String(params.code ?? ''), exam = String(params.exam ?? '');
  const it = item_(sch, code);
  if (!it || String(it.kind ?? '') !== '') return 'not in your timetable';
  if (!(exam in WEEK)) return 'unknown exam';
  if (c.week !== WEEK[exam]) return `${NAME[exam]} is in week ${WEEK[exam]}`;
  const r = rec_(sch, code);
  if (exam in r.ex) return 'already taken';
  const op = sch.open;
  const same = isObj(op) && String(op.code ?? '') === code && String(op.exam ?? '') === exam && num(op.sem ?? 0) === sch.sem;
  const salt = String(data.exam_secret ?? '');
  if (paper) {
    const p = makeExam(data.exams || {}, code, exam, sch.sem, salt);
    if (!p.key) return 'no exam data';
    sch.open = { code, exam, sem: sch.sem, at: same ? num(op.at ?? now) : now, salted: 1, paper: { title: p.title, q: p.q } };
    return '';
  }
  const answers = params.answers;
  if (answers === undefined || answers === null) {
    if (!same) sch.open = { code, exam, sem: sch.sem, at: now };
    return '';
  }
  if (!Array.isArray(answers)) return 'bad answers';
  if (!same) return 'open the exam first';
  const e = makeExam(data.exams || {}, code, exam, sch.sem, num(op.salted ?? 0) === 1 ? salt : '');
  if (!e.key) return 'no exam data';
  let pct = 0;
  const late = now - num(op.at ?? 0) > LIMIT_S[kindOf(exam)];
  if (!late) pct = scoreExam(e, answers);
  const studied = !late && sch.study?.[code]?.[0] === sch.sem && sch.study[code][1] === exam;
  const right = roundHalfAway(pct * e.key.length / 100);
  if (studied) pct = Math.min(100,pct + 3);
  r.ex[exam] = pct;
  sch.open = {};
  ev.push({ to: pid, kind: 'school', text: late ? `${NAME[exam]} ${code}: time was up, 0%.` : `${NAME[exam]} ${code}: ${right} of ${e.key.length} right, ${pct}%${studied ? " (study bonus)" : ""}.` });
  return '';
}

function graduate(p, sch, c, ev, pid) {
  if (sch.level === '') return 'not in a degree program';
  if (!(c.week === CEREMONY[0] && c.dow === CEREMONY[1] && c.hour >= CEREMONY[2] && c.hour < CEREMONY[3])) return 'commencement is on Saturday of week 15, 12:30 to 4 pm';
  if (sch.walked === c.semester) return 'you already walked';
  const have = sch.credits + (sch.sem === c.semester ? inProgress(sch) : 0);
  if (have < sch.need) return `not enough credits (${have} of ${sch.need})`;
  if (sch.att_cr > 0 && sch.qp10 < sch.min10 * sch.att_cr) return `GPA below ${(sch.min10 / 10).toFixed(1)}`;
  sch.walked = c.semester;
  const nm = String(p.name ?? '');
  ev.push({ to: pid, kind: 'school', text: `${nm !== '' ? nm : 'You'} walked the stage: ${degreeName(sch.level)}, ${sch.subject}.` });
  return '';
}

export function needs(world,pid,action) {
  return {players: action === 'school.graduate' ? Object.keys(world.players[pid].social?.friends ?? {}) : []};
}
export function apply(world0, pid, action, params, now, data) {
  const ev = [];
  if (!world0.players?.[pid]) return { ok: false, error: 'no such player', world: world0, events: [] };
  const world = structuredClone(world0);           // a failed action changes nothing
  const p = world.players[pid];
  if (!isObj(p)) return { ok: false, error: 'no such player', world, events: [] };
  const sch = sch_(p);
  const c = at(now, data.college || {});
  params = params || {};
  let err = '';
  switch (action) {
    case 'school.tick': tick(p, sch, c, now, data, ev, pid); break;
    case 'school.enroll': err = enroll(p, sch, c, params, now, data, ev, pid); break;
    case 'school.attend': err = attend(sch, c, params); break;
    case 'school.homework': err = homework(sch, c, params); break;
    case 'school.exam': err = exam_(sch, c, params, now, data, ev, pid, false); break;
    case 'school.paper': err = exam_(sch, c, params, now, data, ev, pid, true); break;
    case 'school.graduate':
      err = graduate(p, sch, c, ev, pid);
      if (!err && data.positions?.[pid]) {
        const pos = data.positions[pid];
        for (const id of Object.keys(p.social?.friends ?? {})) {
          const peer = world.players[id], near = data.positions[id];
          if (peer?.school?.walked === c.semester && near && Math.hypot(pos.x+152.5,pos.z-361)<100 && Math.hypot(pos.x-near.x,pos.z-near.z)<30) {
            for (const grad of [p,peer]) grad.social.ceremony = c.semester;
          }
        }
      }
      break;
    default: err = 'unknown action';
  }
  if (err !== '') return { ok: false, error: err, world: world0, events: [] };
  p.school = sch;
  return { ok: true, error: '', world, events: ev };
}
