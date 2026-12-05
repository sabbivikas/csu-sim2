extends RefCounted
## School rules (overnight build, 4 Dec 2026): enrolment, attendance, homework, exams, end-of-semester grades,
## credits, GPA, academic standing and graduation. Pure and deterministic, the contract's
##   apply(world, pid, action, params, now, data) -> {ok, error, world, events}
## The same rules in JS: relay/src/rules/school.js (keep the two identical; tests/econ/school_cases.json runs both).
## Static data: data.college (college clock), data.exams.courses (data/exams/courses.json: titles, subjects, credit
## hours, real Fall 2026 section days and times), data.exams.bank (data/exams/bank.json: exam templates).
##
## Actions (player.school is this domain's own dictionary):
##   school.enroll    {level, subject, items: [{code, sect} | {code: "TA"|"LAB"|"ADV", room}], legacy?}
##   school.attend    {code, missed?}      a class meeting now (college time); missed: one that ended today, unattended
##   school.homework  {code?}              one homework done (the client checks the library)
##   school.paper     {code, exam}         opens an exam of this week: school.open.paper = {title, q} (no key; online
##                                         the seed has the relay's secret, data.exam_secret, mixed in)
##   school.exam      {code, exam, answers: [int]} hands it in (scored by the rules); {code, exam} without answers:
##                                         the previous release's unsalted open (kept one release)
##   school.tick      {}                   semester over: final grades, credits, GPA, standing, degree; CSU financial
##                                         aid for each college month enrolled in good standing (also on enrolment)
##   school.graduate  {}                   walk the stage at commencement (Saturday of week 15, 12:30 to 4 pm)
## Sources and rules: research/school-2026-12-04.md, docs/overnight/school.md.

const Exams := preload("res://scripts/school/exams.gd")

## Course number ranges and the most classes a timetable may hold (as scripts/school/model.gd LEVELS).
const LEVELS := {"undergrad": [100, 499], "masters": [500, 699], "phd": [600, 999]}
const MAX_ITEMS := 6
## Credits to graduate (research C2..C6): bachelor's 120; master's 30 (CSU's MBA minimum), 32 for CIS (Master of
## Computer Science); PhD 90 beyond the bachelor's (CSU's Engineering and Chemistry PhDs). GPA x10 to graduate.
const NEED := {"undergrad": 120, "masters": 30, "phd": 90}
const NEED_SUBJ := {"masters|CIS": 32}
const MIN10 := {"undergrad": 20, "masters": 30, "phd": 30}
## PhD blocks (the game's, as model.gd): days 0 Sun .. 6 Sat, minutes.
const BLOCKS := {
	"TA": {"title": "Teach a section", "days": [1, 3], "start": 615, "end": 665},
	"LAB": {"title": "Research block", "days": [1, 2, 3, 4, 5], "start": 810, "end": 870},
	"ADV": {"title": "Advisor meeting", "days": [5], "start": 900, "end": 945},
}
const LAB_CREDITS := 9           # dissertation research credits for a semester's research block (game rule)
const LAB_PASS := 0.6            # share of reported research meetings attended to earn them (game rule)
## Grade weights, percent (game rule; attendance:homework stays 60:40 as the old game).
const W_ATT := 15.0
const W_HW := 10.0
const W_QUIZ := 15.0
const W_MID := 25.0
const W_FIN := 35.0
## CSU's scales (research C7, C8): letter, percent cut-off (game rule), quality points x10.
const UG_SCALE := [[93, "A", 40], [90, "A-", 37], [87, "B+", 33], [83, "B", 30], [80, "B-", 27], [77, "C+", 23], [70, "C", 20], [60, "D", 10], [-1, "F", 0]]
const GR_SCALE := [[93, "A", 40], [90, "A-", 37], [87, "B+", 33], [83, "B", 30], [80, "B-", 27], [70, "C", 20], [-1, "F", 0]]
const EARLY_H := 5.0 / 60.0
const LATE_H := 10.0 / 60.0
const CEREMONY := [15, 5, 12.5, 16.0]      # week 15, Saturday (college dow 5), 12:30 pm to 4 pm (CSU: 12:30 processional, 1 pm)
const QUIZZES := ["q3", "q6", "q10", "q13"]


static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, data: Dictionary) -> Dictionary:
	var ev := []
	var p = world.get("players", {}).get(pid)
	if not (p is Dictionary):
		return _no(world, "no such player")
	var sch := _sch(p)
	var cfg: Dictionary = data.get("college", {})
	var c := _at(float(now), cfg)
	var cur: int = c.semester
	var err := ""
	match action:
		"school.tick":
			_tick(p, sch, c, now, data, ev, pid)
		"school.enroll":
			err = _enroll(p, sch, c, params, now, data, ev, pid)
		"school.attend":
			err = _attend(sch, c, params)
		"school.homework":
			err = _homework(sch, c, params)
		"school.exam":
			err = _exam(sch, c, params, now, data, ev, pid, false)
		"school.paper":
			err = _exam(sch, c, params, now, data, ev, pid, true)
		"school.graduate":
			err = _graduate(p, sch, c, data, ev, pid)
		_:
			err = "unknown action"
	if err != "":
		return _no(world, err)
	p["school"] = sch
	return {"ok": true, "error": "", "world": world, "events": ev}


static func _no(world: Dictionary, e: String) -> Dictionary:
	return {"ok": false, "error": e, "world": world, "events": []}


## College time from data.college (the maths of scripts/world/college.gd, which reads its own file). dow 0 = Mon.
static func _at(unix: float, cfg: Dictionary) -> Dictionary:
	var week_s := float(cfg.get("real_days_per_college_week", 1.0)) * 86400.0
	var day_s := week_s / 7.0
	var hour_s := day_s / 24.0
	var sem_s := week_s * float(cfg.get("weeks_per_semester", 15))
	var real := maxf(0.0, unix - float(cfg.get("epoch_utc", 1796360400)))
	var sem := int(floor(real / sem_s))
	var in_sem := real - sem * sem_s
	var week := int(floor(in_sem / week_s))
	var in_week := in_sem - week * week_s
	var dow := clampi(int(floor(in_week / day_s)), 0, 6)
	return {"semester": sem + 1, "week": week + 1, "dow": dow, "hour": (in_week - dow * day_s) / hour_s}


## The player's school record with every field present (old or empty records filled in).
static func _sch(p: Dictionary) -> Dictionary:
	var s = p.get("school")
	if not (s is Dictionary):
		s = {}
	var d := {"level": "", "subject": "", "need": 0, "min10": 0, "sem": 0, "items": [], "rec": {}, "done": {}, "open": {},
		"hist": [], "credits": 0, "att_cr": 0, "qp10": 0, "standing": "good", "susp_until": 0, "walked": 0, "degrees": [], "last": {}, "aid_m": 0}
	for k in d:
		if not s.has(k) or typeof(s[k]) != typeof(d[k]) and not (d[k] is int and s[k] is float):
			s[k] = d[k]
	for k in ["need", "min10", "sem", "credits", "att_cr", "qp10", "susp_until", "walked", "aid_m"]:
		s[k] = int(s[k])
	return s


static func _num(v) -> int:
	return int(v) if (v is int or v is float) else 0


static func _rec_new() -> Dictionary:
	return {"on": 0, "late": 0, "miss": 0, "hwDue": 0, "hwDone": 0, "hwMiss": 0, "ex": {}}


static func _rec(sch: Dictionary, code: String) -> Dictionary:
	if not (sch.rec.get(code) is Dictionary):
		sch.rec[code] = _rec_new()
	var r: Dictionary = sch.rec[code]
	for f in ["on", "late", "miss", "hwDue", "hwDone", "hwMiss"]:
		r[f] = _num(r.get(f, 0))
	if not (r.get("ex") is Dictionary):
		r["ex"] = {}
	return r


static func _item(sch: Dictionary, code: String) -> Variant:
	for it in sch.items:
		if it is Dictionary and String(it.get("code", "")) == code:
			return it
	return null


static func _days(it: Dictionary) -> Array:
	var out := []
	for d in it.get("days", []):
		out.append(int(d))
	return out


static func _overlap(a: Dictionary, b: Dictionary) -> bool:
	var db := _days(b)
	for d in _days(a):
		if d in db:
			return float(a.start) < float(b.end) and float(b.start) < float(a.end)
	return false


## Grade of one course record. final: the end of the semester (missing work counts 0). null: nothing to grade yet.
static func grade(rec: Dictionary, level: String, final: bool) -> Variant:
	var on := float(_num(rec.get("on", 0)))
	var late := float(_num(rec.get("late", 0)))
	var held := on + late + float(_num(rec.get("miss", 0)))
	var done := float(_num(rec.get("hwDone", 0)))
	var hmiss := float(_num(rec.get("hwMiss", 0)))
	var due := float(_num(rec.get("hwDue", 0)))
	var ex: Dictionary = rec.get("ex", {}) if rec.get("ex") is Dictionary else {}
	var raw := 0.0
	if final:
		var att := (on + 0.7 * late) / held if held > 0 else 0.0
		var hwd := done + hmiss + due
		var hw := done / hwd if hwd > 0 else 0.0
		var q := 0.0
		for e in QUIZZES:
			q += float(_num(ex.get(e, 0)))
		raw = W_ATT * att + W_HW * hw + W_QUIZ * q / 400.0 + W_MID * float(_num(ex.get("mid", 0))) / 100.0 + W_FIN * float(_num(ex.get("fin", 0))) / 100.0
	else:
		var w := 0.0
		var s := 0.0
		if held > 0:
			w += W_ATT
			s += W_ATT * (on + 0.7 * late) / held
			var hwd := done + hmiss
			w += W_HW
			s += W_HW * (done / hwd if hwd > 0 else 1.0)
		var qn := 0
		var qs := 0.0
		for e in QUIZZES:
			if ex.has(e):
				qn += 1
				qs += float(_num(ex[e]))
		if qn > 0:
			w += W_QUIZ
			s += W_QUIZ * qs / (100.0 * qn)
		if ex.has("mid"):
			w += W_MID
			s += W_MID * float(_num(ex.mid)) / 100.0
		if ex.has("fin"):
			w += W_FIN
			s += W_FIN * float(_num(ex.fin)) / 100.0
		if w == 0.0:
			return null
		raw = 100.0 * s / w
	var scale: Array = UG_SCALE if level == "undergrad" else GR_SCALE
	for L in scale:
		if raw >= L[0]:
			return {"pct": int(round(raw)), "letter": L[1], "p10": L[2], "raw": raw}
	return null


## GPA (float) of a record, or -1 with no graded credits.
static func gpa(sch: Dictionary) -> float:
	var a := _num(sch.get("att_cr", 0))
	return float(_num(sch.get("qp10", 0))) / (10.0 * a) if a > 0 else -1.0


static func need_of(level: String, subject: String) -> int:
	return int(NEED_SUBJ.get(level + "|" + subject, NEED.get(level, 0)))


## Credits of this semester's courses (and research block) not graded yet.
static func in_progress(sch: Dictionary) -> int:
	var n := 0
	for it in sch.items:
		if String(it.get("kind", "")) == "":
			n += _num(it.get("credits", 0))
		elif String(it.get("code", "")) == "LAB":
			n += LAB_CREDITS
	return n


static func _passed_before(sch: Dictionary, code: String) -> bool:
	for h in sch.hist:
		if h is Array and h.size() >= 7 and String(h[1]) == code and _num(h[6]) == 1:
			return true
	return false


# ---- actions ----

static func _withdrawn_in(sch: Dictionary, code: String, sem: int) -> bool:
	for h in sch.hist:
		if h is Array and h.size() >= 4 and _num(h[0]) == sem and String(h[1]) == code and String(h[3]) == "W":
			return true
	return false


static func _tick(p: Dictionary, sch: Dictionary, c: Dictionary, now: int, data: Dictionary, ev: Array, pid: String) -> void:
	var cur: int = c.semester
	if sch.sem > 0 and sch.sem < cur:
		_finalize(sch, ev, pid)
	if sch.standing == "suspended" and cur >= sch.susp_until:
		sch.standing = "probation"
		ev.append({"to": pid, "kind": "school", "text": "Your suspension is over: you may enroll again, on academic notice."})
	_aid(p, sch, c, now, data, ev, pid)


## CSU financial aid (owner's game rule, 4 Dec 2026; approximate, not a real CSU figure): data.college.aid_cents_month
## paid once for each college month of a semester (weeks_per_month weeks from the semester's start; the last month is
## shorter) while the student is enrolled that semester in good standing (not on academic notice). sch.aid_m is the
## last month paid, semester * 100 + month (0 based). Paid by school.tick and on enrolment; a tick that comes late
## pays the months it missed, but never months of this semester from before the first payment.
static func _aid(p: Dictionary, sch: Dictionary, c: Dictionary, now: int, data: Dictionary, ev: Array, pid: String) -> void:
	var cfg: Dictionary = data.get("college", {})
	var cents := int(cfg.get("aid_cents_month", 0))
	var cur: int = c.semester
	if cents <= 0 or sch.sem != cur or sch.items.is_empty() or sch.standing != "good":
		return
	var m: int = (int(c.week) - 1) / maxi(1, int(cfg.get("weeks_per_month", 4)))
	var from: int = sch.aid_m % 100 + 1 if sch.aid_m / 100 == cur else m
	while from <= m:
		p["money"] = int(p.get("money", 0)) + cents
		if not (p.get("ledger") is Array):
			p["ledger"] = []
		p.ledger.append([now, cents, "CSU financial aid"])
		while p.ledger.size() > 50:
			p.ledger.pop_front()
		ev.append({"to": pid, "kind": "school", "text": "CSU financial aid: %s for month %d of semester %d." % [_usd(cents), from + 1, cur]})
		sch.aid_m = cur * 100 + from
		from += 1


## "$1,186.25" (as housing_rules.money).
static func _usd(c: int) -> String:
	var d := str(c / 100)
	var out := ""
	while d.length() > 3:
		out = "," + d.substr(d.length() - 3) + out
		d = d.substr(0, d.length() - 3)
	return "$" + d + out + "." + str(c % 100).pad_zeros(2)


static func _finalize(sch: Dictionary, ev: Array, pid: String) -> void:
	var sem: int = sch.sem
	var term_cr := 0
	var term_qp := 0
	var lines := []
	var pass10 := 10 if sch.level == "undergrad" else 20
	for it in sch.items:
		var code := String(it.get("code", ""))
		var r := _rec(sch, code)
		if String(it.get("kind", "")) != "":
			if code == "LAB":
				var held: int = r.on + r.late + r.miss
				var ok: bool = held > 0 and float(r.on + r.late) / float(held) >= LAB_PASS
				sch.hist.append([sem, "LAB", LAB_CREDITS, "S" if ok else "U", -1, 0, 1 if ok else 0])
				if ok:
					sch.credits += LAB_CREDITS
				lines.append("research %s" % ("S" if ok else "U"))
			continue
		var g = grade(r, sch.level, true)
		var cr := _num(it.get("credits", 3))
		var passed: bool = g.p10 >= pass10
		var before := _passed_before(sch, code)
		sch.hist.append([sem, code, cr, g.letter, g.p10, g.pct, 1 if passed else 0])
		sch.att_cr += cr
		sch.qp10 += int(g.p10) * cr
		term_cr += cr
		term_qp += int(g.p10) * cr
		if passed and not before:
			sch.credits += cr
		lines.append("%s %s" % [code, g.letter])
	var min10: int = sch.min10 if sch.min10 > 0 else int(MIN10.get(sch.level, 20))
	if sch.att_cr > 0:
		if sch.qp10 < min10 * sch.att_cr:
			if sch.level == "undergrad" and sch.standing == "probation" and term_cr > 0 and term_qp < 20 * term_cr:
				sch.standing = "suspended"
				sch.susp_until = sem + 3
			else:
				sch.standing = "probation"
		else:
			sch.standing = "good"
	sch.last = {"sem": sem, "term_cr": term_cr, "term_qp10": term_qp, "credits": sch.credits}
	sch.items = []
	sch.rec = {}
	sch.done = {}
	sch.open = {}
	sch.sem = 0
	var gp := gpa(sch)
	var text := "Semester %d grades: %s. Credits %d of %d, GPA %s." % [sem, ", ".join(lines), sch.credits, sch.need,
		("%.2f" % gp) if gp >= 0 else "none"]
	if sch.standing == "probation":
		text += " Academic notice (probation): your GPA is below %.1f." % (min10 / 10.0)
	elif sch.standing == "suspended":
		text += " Academic suspension: you may enroll again in semester %d." % sch.susp_until
	ev.append({"to": pid, "kind": "school", "text": text})
	if sch.need > 0 and sch.credits >= sch.need and sch.qp10 >= min10 * sch.att_cr:
		sch.degrees.append({"level": sch.level, "subject": sch.subject, "sem": sem, "gpa100": sch.qp10 * 10 / maxi(1, sch.att_cr), "credits": sch.credits, "walked": 1 if sch.walked == sem else 0})
		ev.append({"to": pid, "kind": "school", "text": "Degree conferred: %s, %s. Congratulations!" % [_degree_name(sch.level), sch.subject]})
		for k in ["credits", "att_cr", "qp10", "need", "min10", "walked"]:
			sch[k] = 0
		sch.level = ""
		sch.subject = ""
		sch.standing = "good"


static func _degree_name(level: String) -> String:
	return {"undergrad": "Bachelor's degree", "masters": "Master's degree", "phd": "PhD"}.get(level, level)


## Meetings of a timetable item held so far this semester (ended before the college time c).
static func held_so_far(it: Dictionary, c: Dictionary) -> int:
	var n := 0
	for d in _days(it):
		var cd := (int(d) + 6) % 7            # timetable days 0 Sun .. 6 Sat; college dow 0 Mon
		n += int(c.week) - 1
		if cd < int(c.dow) or (cd == int(c.dow) and float(c.hour) >= float(it.end)):
			n += 1
	return n


static func _cl(v, m: int) -> int:
	return mini(clampi(_num(v), 0, 45), maxi(0, m))


static func _enroll(p: Dictionary, sch: Dictionary, c: Dictionary, params: Dictionary, now: int, data: Dictionary, ev: Array, pid: String) -> String:
	if String(p.get("lease", "")) == "":
		return "find housing first"
	var cur: int = c.semester
	if sch.sem > 0 and sch.sem < cur:
		_finalize(sch, ev, pid)
	if sch.standing == "suspended" and cur < sch.susp_until:
		return "suspended until semester %d" % sch.susp_until
	var level := String(params.get("level", ""))
	if not LEVELS.has(level):
		return "unknown level"
	if sch.level != "" and sch.level != level and sch.att_cr > 0:
		return "finish your current degree first"
	for d in sch.degrees:
		if d is Dictionary and String(d.get("level", "")) == level:
			return "you already have this degree"
	var list = params.get("items", [])
	if not (list is Array) or list.is_empty() or list.size() > MAX_ITEMS:
		return "pick 1 to %d classes" % MAX_ITEMS
	var courses: Dictionary = data.get("exams", {}).get("courses", {})
	var cc: Dictionary = courses.get("c", {})
	var ss: Dictionary = courses.get("s", {})
	var items := []
	var seen := {}
	for x in list:
		if not (x is Dictionary):
			return "bad class"
		var code := String(x.get("code", ""))
		if seen.has(code):
			return "%s twice" % code
		seen[code] = true
		if BLOCKS.has(code):
			if level != "phd":
				return "%s is for PhD students" % code
			var b: Dictionary = BLOCKS[code]
			var room := String(x.get("room", "BH 201")).substr(0, 12)
			items.append({"code": code, "title": b.title, "days": b.days.duplicate(), "start": b.start / 60.0, "end": b.end / 60.0,
				"room": room, "credits": LAB_CREDITS if code == "LAB" else 0, "kind": {"TA": "teach", "LAB": "research", "ADV": "meeting"}[code]})
			continue
		if not cc.has(code):
			return "unknown course %s" % code
		var row: Array = cc[code]
		var num := _num(row[2])
		var rg: Array = LEVELS[level]
		if num < rg[0] or num > rg[1]:
			return "%s is not a %s course" % [code, level]
		if _passed_before(sch, code):
			return "%s already passed" % code
		# A course dropped with a W this semester stays dropped: re-adding it would start a fresh record (exams retaken).
		if _withdrawn_in(sch, code, cur):
			return "%s: you withdrew from it this semester" % code
		var sect := String(x.get("sect", ""))
		var want := int(x.start) if (x.get("start") is int or x.get("start") is float) else -1
		var hit = null
		for s in ss.get(code, []):
			if String(s[0]) == sect and (want < 0 or _num(s[2]) == want):
				hit = s
				break
		if hit == null:
			return "%s has no section %s" % [code, sect]
		var days := []
		for ch in String(hit[1]):
			days.append(int(ch))
		items.append({"code": code, "title": String(row[0]), "sect": sect, "days": days, "start": _num(hit[2]) / 60.0,
			"end": _num(hit[3]) / 60.0, "room": String(hit[4]), "credits": _num(row[3])})
	for i in items.size():
		for j in range(i + 1, items.size()):
			if _overlap(items[i], items[j]):
				return "%s clashes with %s" % [items[i].code, items[j].code]
	var fresh: bool = sch.sem == 0 and sch.hist.is_empty() and sch.att_cr == 0 and sch.items.is_empty()
	if sch.sem == cur:
		for it in sch.items:           # dropped after work began: W (no credit, not in the GPA)
			var code := String(it.get("code", ""))
			if seen.has(code) or String(it.get("kind", "")) != "":
				continue
			var r := _rec(sch, code)
			var opened: bool = sch.open is Dictionary and String(sch.open.get("code", "")) == code   # an exam seen counts
			if r.on + r.late + r.miss + r.ex.size() > 0 or opened:
				sch.hist.append([cur, code, _num(it.get("credits", 0)), "W", -1, 0, 0])
	else:
		sch.rec = {}
		sch.done = {}
		sch.open = {}
	var rec := {}
	for it in items:
		rec[it.code] = sch.rec[it.code] if sch.rec.get(it.code) is Dictionary else _rec_new()
	if fresh and params.get("legacy") is Dictionary:
		# csu.school.v2 counts, once, clamped to 45 and to the meetings held so far this semester (attendance) and the
		# meetings attended (homework): the server cannot check them (review 4 Dec 2026, finding 8).
		for code in params.legacy:
			if rec.has(code) and params.legacy[code] is Dictionary:
				var L: Dictionary = params.legacy[code]
				var r: Dictionary = rec[code]
				var held := 0
				for it in items:
					if it.code == code:
						held = held_so_far(it, c)
				r["on"] = _cl(L.get("on", 0), held)
				r["late"] = _cl(L.get("late", 0), held - r.on)
				r["miss"] = _cl(L.get("miss", 0), held - r.on - r.late)
				var att: int = r.on + r.late
				r["hwDone"] = _cl(L.get("hwDone", 0), att)
				r["hwMiss"] = _cl(L.get("hwMiss", 0), att - r.hwDone)
				r["hwDue"] = mini(clampi(_num(L.get("hwDue", 0)), 0, 1), maxi(0, att - r.hwDone - r.hwMiss))
	sch.level = level
	sch.subject = String(params.get("subject", "")).substr(0, 8)
	sch.need = need_of(level, sch.subject)
	sch.min10 = int(MIN10[level])
	sch.sem = cur
	sch.items = items
	sch.rec = rec
	if not (sch.open is Dictionary) or not rec.has(String(sch.open.get("code", ""))):
		sch.open = {}
	_aid(p, sch, c, now, data, ev, pid)
	return ""


static func _attend(sch: Dictionary, c: Dictionary, params: Dictionary) -> String:
	if sch.sem != int(c.semester) or sch.items.is_empty():
		return "not enrolled this semester"
	var code := String(params.get("code", ""))
	var it = _item(sch, code)
	if it == null:
		return "not in your timetable"
	var dow := (int(c.dow) + 1) % 7         # timetable days: 0 Sun .. 6 Sat
	if not dow in _days(it):
		return "no class today"
	var key := "%d|%d|%s" % [c.week, dow, code]
	if sch.done.has(key):
		return "already counted"
	var h: float = c.hour
	var r := _rec(sch, code)
	if params.get("missed", false) is bool and params.get("missed", false) == true:
		if h < float(it.end):
			return "class not over"
		sch.done[key] = 2
		r.miss += 1
		return ""
	if h < float(it.start) - EARLY_H or h >= float(it.end):
		return "not class time"
	sch.done[key] = 1
	if h > float(it.start) + LATE_H:
		r.late += 1
	else:
		r.on += 1
	if String(it.get("kind", "")) == "":
		r.hwMiss += r.hwDue
		r.hwDue = 1
	return ""


static func _homework(sch: Dictionary, c: Dictionary, params: Dictionary) -> String:
	if sch.sem != int(c.semester):
		return "not enrolled this semester"
	var want := String(params.get("code", ""))
	for it in sch.items:
		var code := String(it.get("code", ""))
		if want != "" and code != want:
			continue
		var r := _rec(sch, code)
		if r.hwDue > 0:
			r.hwDue -= 1
			r.hwDone += 1
			return ""
	return "no homework due"


## school.paper (paper true): opens the exam and puts the paper, without the key, in school.open.paper; online the seed
## has the relay's secret mixed in (data.exam_secret), so the key cannot be computed from public data (review 4 Dec
## 2026, finding 7). school.exam without answers still opens an unsalted exam for clients of the previous release
## (remove in the next release); school.exam with answers hands in and is scored with the seed it was opened with.
static func _exam(sch: Dictionary, c: Dictionary, params: Dictionary, now: int, data: Dictionary, ev: Array, pid: String, paper: bool) -> String:
	if sch.sem != int(c.semester):
		return "not enrolled this semester"
	var code := String(params.get("code", ""))
	var exam := String(params.get("exam", ""))
	var it = _item(sch, code)
	if it == null or String(it.get("kind", "")) != "":
		return "not in your timetable"
	if not Exams.WEEK.has(exam):
		return "unknown exam"
	if int(c.week) != int(Exams.WEEK[exam]):
		return "%s is in week %d" % [Exams.NAME[exam], Exams.WEEK[exam]]
	var r := _rec(sch, code)
	if r.ex.has(exam):
		return "already taken"
	var op = sch.open
	var same: bool = op is Dictionary and String(op.get("code", "")) == code and String(op.get("exam", "")) == exam and _num(op.get("sem", 0)) == sch.sem
	var salt := str(data.get("exam_secret", "")) if data.get("exam_secret") != null else ""
	if paper:
		var pp := Exams.make(data.get("exams", {}), code, exam, sch.sem, salt)
		if pp.is_empty():
			return "no exam data"
		sch.open = {"code": code, "exam": exam, "sem": sch.sem, "at": _num(op.get("at", now)) if same else now, "salted": 1,
			"paper": {"title": pp.title, "q": pp.q}}
		return ""
	var answers = params.get("answers")
	if answers == null:
		if not same:
			sch.open = {"code": code, "exam": exam, "sem": sch.sem, "at": now}
		return ""
	if not (answers is Array):
		return "bad answers"
	if not same:
		return "open the exam first"
	var e := Exams.make(data.get("exams", {}), code, exam, sch.sem, salt if _num(op.get("salted", 0)) == 1 else "")
	if e.is_empty():
		return "no exam data"
	var pct := 0
	var late: bool = now - _num(op.get("at", 0)) > int(Exams.LIMIT_S[Exams.kind_of(exam)])
	if not late:
		pct = Exams.score(e, answers)
	r.ex[exam] = pct
	sch.open = {}
	var right := int(round(pct * e.key.size() / 100.0))
	ev.append({"to": pid, "kind": "school", "text": ("%s %s: time was up, 0%%." % [Exams.NAME[exam], code]) if late else
		("%s %s: %d of %d right, %d%%." % [Exams.NAME[exam], code, right, e.key.size(), pct])})
	return ""


static func _graduate(p: Dictionary, sch: Dictionary, c: Dictionary, data: Dictionary, ev: Array, pid: String) -> String:
	if sch.level == "":
		return "not in a degree program"
	if not (int(c.week) == CEREMONY[0] and int(c.dow) == CEREMONY[1] and float(c.hour) >= CEREMONY[2] and float(c.hour) < CEREMONY[3]):
		return "commencement is on Saturday of week 15, 12:30 to 4 pm"
	if sch.walked == int(c.semester):
		return "you already walked"
	var have: int = sch.credits + (in_progress(sch) if sch.sem == int(c.semester) else 0)
	if have < sch.need:
		return "not enough credits (%d of %d)" % [have, sch.need]
	if sch.att_cr > 0 and sch.qp10 < sch.min10 * sch.att_cr:
		return "GPA below %.1f" % (sch.min10 / 10.0)
	sch.walked = int(c.semester)
	ev.append({"to": pid, "kind": "school", "text": "%s walked the stage: %s, %s." % [String(p.get("name", "")) if String(p.get("name", "")) != "" else "You", _degree_name(sch.level), sch.subject]})
	return ""
