extends RefCounted
## Jobs rules (overnight build, 4 Dec 2026, jobs agent). Pure: apply(world, pid, action, params, now, data) ->
## {ok, error, world, events}, the same behaviour as relay/src/rules/jobs.js (tests/econ/jobs_cases.json checks both;
## keep the two files line for line alike). Money in integer cents, time in unix seconds; college time from
## data.college (1 real day = 1 college week; weeks start at epoch_utc). Static data: data.jobs = data/jobs.json.
##
## Actions
##   jobs.apply      {job, slots: ["tue-11", ...]}  slots: the shifts you commit to (may be none: drop-in only; a
##                   committed shift not worked is a miss); a job quit this semester comes back with its misses and
##                   hours (jobs.left); needs a lease; any job for anyone (origin changes nothing since 4 Dec 2026);
##                   requirements (RA: 1 completed semester and GPA 2.5; tutor: GPA 3.0) from player.school
##                   {semesters_done | completed_semesters, gpa}; weekly hours: all jobs <= max_week_hours (40) for everyone
##   jobs.shift_start {job, drop_in?}              within [start - early_h, start + late_h] college hours of a committed
##                   slot: that shift; otherwise, with drop_in: true, a drop-in shift starting now, drop_in_hours long
##                   (or what is left of the weekly limit). The 40 h limit counted on
##                   hours worked in that college week, jobs left this semester included
##   jobs.shift_end  {done, errors}                 at least min_real_s after the start, before the end + grace_h; pay =
##                   hours x wage, tips (tipped jobs) = hours x tip_max x score, Ohio make-up to the minimum wage
##   jobs.quit {job} · jobs.set_food {plan} · jobs.buy_food {kind: "swipe"}
##   jobs.tick       closes a shift left open (wage only), counts missed shifts (warning, then fired after
##                   fire_after_misses), charges phone (monthly), food (weekly, by plan) and books (each semester) once
##                   the player has a lease, and pays the RA housing credit (monthly). Bills a player cannot pay are
##                   kept in jobs.owed and taken from the next wages; money never goes below zero here.
## Player.jobs: {list: {job_id: {id, slots, hired, checked, misses, worked: [[occ, hours]], shifts, earned}},
##   shift: {job, occ, started, hours, drop: 0|1} or {}, history: [[unix, job, "quit"|"fired"]],
##   left: {job_id: {misses, worked, shifts, earned, left: unix}} (jobs quit or lost this semester), costs: {since, phone_next,
##   food_next, books_sem, ra_next}, food_plan, owed, earned, last: {...last shift's pay}}

const DAYS := ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
const LEDGER_MAX := 50
const HISTORY_MAX := 20


static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, data: Dictionary) -> Dictionary:
	var players: Dictionary = world.get("players", {})
	if not players.has(pid):
		return _fail(world, "no such player")
	var p: Dictionary = players[pid]
	var t := _time(data)
	var J: Dictionary = data.get("jobs", {})
	_ensure(p)
	var ev := []
	var err := ""
	match action:
		"jobs.apply":
			err = _apply_job(p, pid, params, now, J, t, ev)
		"jobs.shift_start":
			err = _shift_start(p, pid, params, now, J, t, ev)
		"jobs.shift_end":
			err = _shift_end(p, pid, params, now, J, t, ev)
		"jobs.quit":
			err = _quit(p, pid, params, now, t, ev)
		"jobs.set_food":
			var plan := str(params.get("plan", ""))
			if not J.get("costs", {}).get("food_plans", {}).has(plan):
				err = "no such food plan"
			else:
				p.jobs.food_plan = plan
		"jobs.buy_food":
			var price := int(J.get("costs", {}).get("swipe_cents", 1100))
			if str(params.get("kind", "swipe")) != "swipe":
				err = "no such food"
			elif int(p.money) < price:
				err = "not enough money"
			else:
				p.money = int(p.money) - price
				_ledger(p, now, -price, "meal (one swipe)")
				ev.append({"to": pid, "kind": "jobs", "text": "Bought a meal: $%s" % _usd(price)})
		"jobs.tick":
			_tick(p, pid, now, J, t, ev)
		_:
			err = "unknown action"
	if err != "":
		return _fail(world, err)
	return {"ok": true, "error": "", "world": world, "events": ev}


static func _fail(world: Dictionary, e: String) -> Dictionary:
	return {"ok": false, "error": e, "world": world, "events": []}


# ---- time --------------------------------------------------------------------------------------------------------

static func _time(data: Dictionary) -> Dictionary:
	var c: Dictionary = data.get("college", {})
	var week_s := float(c.get("real_days_per_college_week", 1.0)) * 86400.0
	return {"epoch": float(c.get("epoch_utc", 1796360400)), "week_s": week_s, "day_s": week_s / 7.0,
		"hour_s": week_s / 168.0, "month_s": week_s * float(c.get("weeks_per_month", 4)),
		"sem_s": week_s * float(c.get("weeks_per_semester", 15))}


static func _wk(t: Dictionary, unix: float) -> int:
	return int(floor((unix - t.epoch) / t.week_s))


static func _sem(t: Dictionary, unix: float) -> int:
	return int(floor((unix - t.epoch) / t.sem_s))


static func _occ(t: Dictionary, wk: int, s: Dictionary) -> int:
	return int(floor(t.epoch + wk * t.week_s + int(s.dow) * t.day_s + float(s.start) * t.hour_s))


## "mon-fri", "sat", "daily", "sun-thu" (wraps) -> [dow, ...] with 0 = Monday.
static func days_of(spec: String) -> Array:
	if spec == "daily":
		return [0, 1, 2, 3, 4, 5, 6]
	var parts := spec.split("-")
	var a := DAYS.find(parts[0])
	var b := DAYS.find(parts[1]) if parts.size() > 1 else a
	if a < 0 or b < 0:
		return []
	var out := []
	var i := a
	for _n in 7:
		out.append(i)
		if i == b:
			break
		i = (i + 1) % 7
	out.sort()
	return out


## Every weekly slot a job offers: [{id: "tue-11", dow, start, hours}] in data order.
static func slots_of(job: Dictionary) -> Array:
	var out := []
	for s in job.get("slots", []):
		for d in days_of(str(s.days)):
			out.append({"id": "%s-%d" % [DAYS[d], int(s.start)], "dow": d, "start": int(s.start), "hours": int(s.hours)})
	return out


static func find_job(J: Dictionary, id: String) -> Dictionary:
	for j in J.get("jobs", []):
		if str(j.id) == id:
			return j
	return {}


static func _held_slots(job: Dictionary, ids: Array) -> Array:
	var out := []
	for s in slots_of(job):
		for i in ids:
			if str(i) == s.id:
				out.append(s)
	return out


# ---- state helpers -----------------------------------------------------------------------------------------------

static func _ensure(p: Dictionary) -> void:
	if not (p.get("jobs") is Dictionary):
		p["jobs"] = {}
	var j: Dictionary = p.jobs
	for k in ["list", "shift", "costs", "last", "left"]:
		if not (j.get(k) is Dictionary):
			j[k] = {}
	if not (j.get("history") is Array):
		j["history"] = []
	if not j.has("food_plan"):
		j["food_plan"] = "groceries"
	for k in ["owed", "earned"]:
		j[k] = int(j.get(k, 0))
	if not (p.get("ledger") is Array):
		p["ledger"] = []
	p["money"] = int(p.get("money", 0))


static func _ledger(p: Dictionary, now: int, cents: int, reason: String) -> void:
	p.ledger.append([now, cents, reason])
	while p.ledger.size() > LEDGER_MAX:
		p.ledger.pop_front()


static func _usd(c: int) -> String:
	var s := "-" if c < 0 else ""
	c = absi(c)
	return "%s%d.%02d" % [s, c / 100, c % 100]


## A bill: paid from money as far as it goes, the rest owed (taken from the next wages).
static func _charge(p: Dictionary, now: int, cents: int, reason: String) -> void:
	var pay := clampi(cents, 0, maxi(int(p.money), 0))
	p.money = int(p.money) - pay
	p.jobs.owed = int(p.jobs.owed) + cents - pay
	_ledger(p, now, -pay, reason if pay == cents else reason + " (part owed)")


## Earnings: what is owed is paid first.
static func _credit(p: Dictionary, now: int, cents: int, reason: String) -> void:
	var take := mini(int(p.jobs.owed), cents)
	p.jobs.owed = int(p.jobs.owed) - take
	p.money = int(p.money) + cents - take
	_ledger(p, now, cents, reason)
	if take > 0:
		_ledger(p, now, -take, "owed bills paid from wages")


## Hours worked in college week wk, in jobs held and jobs left this semester (so quitting does not reset the
## weekly limit); before: only shifts that began before that time (-1: all).
static func _week_hours(p: Dictionary, J: Dictionary, t: Dictionary, wk: int, before: int = -1) -> int:
	var h := 0
	for src in [p.jobs.list, p.jobs.left]:
		for id in src:
			for w in src[id].get("worked", []):
				if _wk(t, float(w[0])) == wk and (before < 0 or int(w[0]) < before):
					h += int(w[1])
	return h


static func _sched_hours(p: Dictionary, J: Dictionary) -> int:
	var h := 0
	for id in p.jobs.list:
		var job := find_job(J, str(id))
		for s in _held_slots(job, p.jobs.list[id].get("slots", [])):
			h += int(s.hours)
	return h


static func _worked(rec: Dictionary, occ: int) -> bool:
	for w in rec.get("worked", []):
		if int(w[0]) == occ:
			return true
	return false


## Completed semesters: school.semesters_done (or completed_semesters) if given, else the distinct semesters in
## school.hist (scripts/econ/school_rules.gd rows [sem, code, credits, letter, ...]) with a grade other than W.
static func _sems_done(school: Dictionary) -> int:
	if school.has("semesters_done") or school.has("completed_semesters"):
		return int(school.get("semesters_done", school.get("completed_semesters", 0)))
	var seen := []
	for h in school.get("hist", []):
		if h is Array and h.size() > 3 and str(h[3]) != "W" and not seen.has(int(h[0])):
			seen.append(int(h[0]))
	return seen.size()


## GPA at least g: school.gpa if given, else school_rules' qp10 / (10 x att_cr) (no graded credits: false).
static func _gpa_at_least(school: Dictionary, g: float) -> bool:
	if school.has("gpa"):
		return float(school.gpa) >= g
	var att := int(school.get("att_cr", 0))
	return att > 0 and int(school.get("qp10", 0)) >= int(round(g * 10.0)) * att


static func _slot_text(s: Dictionary) -> String:
	return "%s %d:00-%d:00" % [str(DAYS[int(s.dow)]).capitalize(), int(s.start), int(s.start) + int(s.hours)]


# ---- actions -----------------------------------------------------------------------------------------------------

static func _apply_job(p: Dictionary, pid: String, params: Dictionary, now: int, J: Dictionary, t: Dictionary, ev: Array) -> String:
	var R: Dictionary = J.get("rules", {})
	if str(p.get("lease", "")) == "":
		return "Find housing first"
	var id := str(params.get("job", ""))
	var job := find_job(J, id)
	if job.is_empty():
		return "no such job"
	if p.jobs.list.has(id):
		return "you already work here"
	if p.jobs.list.size() >= int(R.get("max_jobs", 3)):
		return "you already have %d jobs" % int(R.get("max_jobs", 3))
	for h in p.jobs.history:
		if str(h[1]) == id and str(h[2]) == "fired" and _sem(t, float(h[0])) == _sem(t, now):
			return "fired from this job this semester"
	var req: Dictionary = job.get("req", {})
	var school: Dictionary = p.get("school", {}) if p.get("school") is Dictionary else {}
	if req.has("semesters") and _sems_done(school) < int(req.semesters):
		return "needs %d completed semester(s)" % int(req.semesters)
	if req.has("gpa") and not _gpa_at_least(school, float(req.gpa)):
		return "needs a GPA of at least %.1f" % float(req.gpa)
	var want: Array = params.get("slots", []) if params.get("slots") is Array else []
	# No shifts picked is fine: drop-in shifts only (nothing to miss). Picked shifts are commitments: missing one is a warning.
	var chosen := []
	for w in want:
		var found := {}
		for s in slots_of(job):
			if s.id == str(w):
				found = s
		if found.is_empty():
			return "no such shift: %s" % str(w)
		for c in chosen:
			if c.id == found.id:
				return "the same shift twice"
		chosen.append(found)
	# No overlap with each other or with the shifts of jobs already held.
	var all := chosen.duplicate()
	for hid in p.jobs.list:
		all.append_array(_held_slots(find_job(J, str(hid)), p.jobs.list[hid].get("slots", [])))
	for i in all.size():
		for k in range(i + 1, all.size()):
			var a: Dictionary = all[i]
			var b: Dictionary = all[k]
			if int(a.dow) == int(b.dow) and int(a.start) < int(b.start) + int(b.hours) and int(b.start) < int(a.start) + int(a.hours):
				return "shifts overlap: %s and %s" % [_slot_text(a), _slot_text(b)]
	var add := 0
	for c in chosen:
		add += int(c.hours)
	# One weekly limit for everyone and every job (owner, 4 Dec 2026: no F-1 or campus-job caps in the game).
	if _sched_hours(p, J) + add > int(R.get("max_week_hours", 40)):
		return "at most %d hours a week" % int(R.get("max_week_hours", 40))
	var ids := []
	var texts := []
	for c in chosen:
		ids.append(c.id)
		texts.append(_slot_text(c))
	var rec := {"id": id, "slots": ids, "hired": now, "checked": now, "misses": 0, "worked": [], "shifts": 0, "earned": 0}
	# The same job again in the semester you quit it: its warnings and hours come back (review 4 Dec 2026, finding 9).
	var old = p.jobs.left.get(id)
	if old is Dictionary and _sem(t, float(old.get("left", 0))) == _sem(t, now):
		rec.misses = int(old.get("misses", 0))
		rec.worked = old.worked if old.get("worked") is Array else []
		rec.shifts = int(old.get("shifts", 0))
		rec.earned = int(old.get("earned", 0))
	p.jobs.left.erase(id)
	p.jobs.list[id] = rec
	var txt := "Hired: %s at %s. Drop in for a shift any time, up to the weekly hour limit." % [str(job.role), str(job.place)]
	if not chosen.is_empty():
		txt += " Shifts you committed to (college time): %s; missing one is a warning." % ", ".join(texts)
	if int(rec.misses) > 0:
		txt += " Your %d warning(s) from before still count." % int(rec.misses)
	ev.append({"to": pid, "kind": "jobs", "text": txt})
	return ""


## The slot occurrence of rec whose clock-in window holds now: {occ, slot} or {}.
static func _current(rec: Dictionary, job: Dictionary, now: int, t: Dictionary, R: Dictionary) -> Dictionary:
	var wk := _wk(t, now)
	for w in [wk - 1, wk, wk + 1]:
		for s in _held_slots(job, rec.get("slots", [])):
			var occ := _occ(t, w, s)
			if float(occ) - float(R.get("early_h", 0.5)) * t.hour_s <= now and now <= float(occ) + float(R.get("late_h", 1.0)) * t.hour_s:
				return {"occ": occ, "slot": s}
	return {}


static func _shift_start(p: Dictionary, pid: String, params: Dictionary, now: int, J: Dictionary, t: Dictionary, ev: Array) -> String:
	var R: Dictionary = J.get("rules", {})
	var id := str(params.get("job", ""))
	if not p.jobs.list.has(id):
		return "you do not work here"
	if not p.jobs.shift.is_empty():
		return "already on a shift"
	var job := find_job(J, id)
	var rec: Dictionary = p.jobs.list[id]
	var cur := _current(rec, job, now, t, R)
	var maxh := int(R.get("max_week_hours", 40))
	if not cur.is_empty() and not _worked(rec, int(cur.occ)):     # a shift you committed to
		var occ: int = cur.occ
		var hours := int(cur.slot.hours)
		if _week_hours(p, J, t, _wk(t, occ)) + hours > maxh:
			return "at most %d hours a week" % maxh
		p.jobs.shift = {"job": id, "occ": occ, "started": now, "hours": hours, "drop": 0}
		ev.append({"to": pid, "kind": "jobs", "text": "Clocked in at %s" % str(job.place)})
		return ""
	if not (params.get("drop_in") is bool and params.get("drop_in") == true):
		return "you already worked this shift" if not cur.is_empty() else "not your shift now"
	# A drop-in shift (review 4 Dec 2026, money balance): any time, drop_in_hours long or what is left of the weekly
	# limit, whichever is less. It starts now; it never counts as a miss.
	var all := _week_hours(p, J, t, _wk(t, now))
	if all >= maxh:
		return "at most %d hours a week" % maxh
	var hours := mini(int(R.get("drop_in_hours", 4)), maxh - all)
	p.jobs.shift = {"job": id, "occ": now, "started": now, "hours": hours, "drop": 1}
	ev.append({"to": pid, "kind": "jobs", "text": "Clocked in at %s for a %d-hour drop-in shift" % [str(job.place), hours]})
	return ""


## Pay for a shift: {wage, tips, makeup, total}. pct: task score 0..100 (tips only on tipped jobs).
static func shift_pay(job: Dictionary, R: Dictionary, hours: int, pct: int, with_tips: bool) -> Dictionary:
	var wage := hours * int(job.get("wage_cents", 0))
	var tips := 0
	var makeup := 0
	if bool(job.get("tipped", false)):
		if with_tips:
			tips = int(floor(float(hours * int(job.get("tip_max_cents_h", 0)) * pct) / 100.0))
		var floor_pay := hours * int(R.get("min_wage_cents", 1100))
		if wage + tips < floor_pay:
			makeup = floor_pay - wage - tips
	return {"wage": wage, "tips": tips, "makeup": makeup, "total": wage + tips + makeup}


static func _close(p: Dictionary, J: Dictionary, now: int, pay: Dictionary, pct: int) -> void:
	var sh: Dictionary = p.jobs.shift
	var id := str(sh.job)
	var R: Dictionary = J.get("rules", {})
	var rec: Dictionary = p.jobs.list.get(id, {})
	if not rec.is_empty():
		if not (rec.get("worked") is Array):
			rec["worked"] = []
		rec.worked.append([int(sh.occ), int(sh.hours)])
		while rec.worked.size() > int(R.get("worked_keep", 40)):
			rec.worked.pop_front()
		rec.shifts = int(rec.get("shifts", 0)) + 1
		rec.earned = int(rec.get("earned", 0)) + int(pay.total)
	p.jobs.earned = int(p.jobs.earned) + int(pay.total)
	if int(pay.total) > 0:
		_credit(p, now, int(pay.total), "shift: " + str(find_job(J, id).get("place", id)))
	p.jobs.last = {"job": id, "occ": int(sh.occ), "hours": int(sh.hours), "score": pct, "wage": int(pay.wage), "tips": int(pay.tips),
		"makeup": int(pay.makeup), "total": int(pay.total), "at": now}
	p.jobs.shift = {}


static func _shift_end(p: Dictionary, pid: String, params: Dictionary, now: int, J: Dictionary, t: Dictionary, ev: Array) -> String:
	var R: Dictionary = J.get("rules", {})
	var sh: Dictionary = p.jobs.shift
	if sh.is_empty():
		return "not on a shift"
	if now - int(sh.started) < int(R.get("min_real_s", 60)):
		return "too soon: finish the task first"
	if float(now) > float(sh.occ) + (float(sh.hours) + float(R.get("grace_h", 1.0))) * t.hour_s:
		return "the shift is over"
	var job := find_job(J, str(sh.job))
	var target := int(J.get("tasks", {}).get(str(job.get("task", "")), {}).get("target", 10))
	var done := clampi(int(params.get("done", 0)), 0, target * 2)
	var errors := clampi(int(params.get("errors", 0)), 0, 1000)
	var pct := clampi(int(floor(100.0 * (float(done) - 0.5 * float(errors)) / float(maxi(target, 1)))), 0, 100)
	var pay := shift_pay(job, R, int(sh.hours), pct, true)
	_close(p, J, now, pay, pct)
	var txt := "Shift done at %s: $%s" % [str(job.get("place", "")), _usd(int(pay.total))]
	if bool(job.get("tipped", false)):
		txt += " (wage $%s, tips $%s%s)" % [_usd(int(pay.wage)), _usd(int(pay.tips)), (", make-up $%s" % _usd(int(pay.makeup))) if int(pay.makeup) > 0 else ""]
	ev.append({"to": pid, "kind": "jobs", "text": txt})
	return ""


static func _quit(p: Dictionary, pid: String, params: Dictionary, now: int, t: Dictionary, ev: Array) -> String:
	var id := str(params.get("job", ""))
	if not p.jobs.list.has(id):
		return "you do not work here"
	if not p.jobs.shift.is_empty() and str(p.jobs.shift.job) == id:
		return "end your shift first"
	_leave(p, t, now, id)
	_history(p, now, id, "quit")
	ev.append({"to": pid, "kind": "jobs", "text": "You quit."})
	return ""


## A job record you leave (quit or fired) is kept for the rest of the semester: its hours still count toward the weekly
## limits and its warnings come back if you apply again (review 4 Dec 2026, finding 9). Older ones are dropped.
static func _leave(p: Dictionary, t: Dictionary, now: int, id: String) -> void:
	var rec: Dictionary = p.jobs.list[id]
	p.jobs.list.erase(id)
	for k in p.jobs.left.keys():
		if _sem(t, float(p.jobs.left[k].get("left", 0))) != _sem(t, now):
			p.jobs.left.erase(k)
	p.jobs.left[id] = {"misses": int(rec.get("misses", 0)), "worked": rec.worked if rec.get("worked") is Array else [],
		"shifts": int(rec.get("shifts", 0)), "earned": int(rec.get("earned", 0)), "left": now}


static func _history(p: Dictionary, now: int, id: String, what: String) -> void:
	p.jobs.history.append([now, id, what])
	while p.jobs.history.size() > HISTORY_MAX:
		p.jobs.history.pop_front()


## A shift you committed to that the weekly limit no longer allowed (the hours were already worked before it): not a miss.
static func _full(p: Dictionary, J: Dictionary, t: Dictionary, _job: Dictionary, s: Dictionary, occ: int) -> bool:
	return _week_hours(p, J, t, _wk(t, occ), occ) + int(s.hours) > int(J.get("rules", {}).get("max_week_hours", 40))


# ---- tick --------------------------------------------------------------------------------------------------------

static func _tick(p: Dictionary, pid: String, now: int, J: Dictionary, t: Dictionary, ev: Array) -> void:
	var R: Dictionary = J.get("rules", {})
	# A shift left open past its end: closed, wage only (no tips: the task was not finished).
	var sh: Dictionary = p.jobs.shift
	if not sh.is_empty() and float(now) > float(sh.occ) + (float(sh.hours) + float(R.get("grace_h", 1.0))) * t.hour_s:
		var job := find_job(J, str(sh.job))
		var pay := shift_pay(job, R, int(sh.hours), 0, false)
		_close(p, J, now, pay, 0)
		ev.append({"to": pid, "kind": "jobs", "text": "Your shift at %s ended without the task finished: wage only, $%s" % [str(job.get("place", "")), _usd(int(pay.total))]})
	# Missed shifts: every slot occurrence whose clock-in window closed since the last check and was not worked.
	var fire := int(R.get("fire_after_misses", 3))
	for id in p.jobs.list.keys():
		var rec: Dictionary = p.jobs.list[id]
		var job := find_job(J, str(id))
		var checked := float(rec.get("checked", now))
		var hired := float(rec.get("hired", now))
		var w1 := _wk(t, now)
		var w0 := maxi(_wk(t, checked), w1 - 30)
		var fired := false
		for wk in range(w0, w1 + 1):
			for s in _held_slots(job, rec.get("slots", [])):
				var occ := _occ(t, wk, s)
				var deadline: float = float(occ) + float(R.get("late_h", 1.0)) * t.hour_s
				var on_it: bool = not p.jobs.shift.is_empty() and str(p.jobs.shift.job) == str(id) and int(p.jobs.shift.occ) == occ
				if float(occ) >= hired and deadline > checked and deadline <= now and not _worked(rec, occ) and not on_it and not _full(p, J, t, job, s, occ):
					rec.misses = int(rec.get("misses", 0)) + 1
					if int(rec.misses) >= fire:
						fired = true
						break
					ev.append({"to": pid, "kind": "jobs_warning", "text": "You missed your shift at %s (%s). Warning %d of %d: one more and you may be let go." % [str(job.get("place", id)), _slot_text(s), int(rec.misses), fire - 1]})
			if fired:
				break
		rec.checked = now
		if fired:
			_leave(p, t, now, str(id))
			_history(p, now, str(id), "fired")
			ev.append({"to": pid, "kind": "jobs_fired", "text": "You were let go from %s after %d missed shifts." % [str(job.get("place", id)), fire]})
	# Living costs, from the lease on (jobs and classes unlock with it).
	if str(p.get("lease", "")) == "":
		return
	var C: Dictionary = J.get("costs", {})
	var co: Dictionary = p.jobs.costs
	if not co.has("since"):
		co.since = now
		co.phone_next = now
		co.food_next = now
		co.books_sem = -1
	var ra: bool = p.jobs.list.has("ra")
	var ra_job := find_job(J, "ra")
	var n := 0
	while float(co.phone_next) <= now and n < 60:
		_charge(p, now, int(C.get("phone_cents_month", 2500)), "phone bill")
		co.phone_next = int(float(co.phone_next) + t.month_s)
		n += 1
	n = 0
	var plan: Dictionary = C.get("food_plans", {}).get(str(p.jobs.food_plan), {})
	var free_food: bool = ra and bool(ra_job.get("reward", {}).get("free_food", false))
	while float(co.food_next) <= now and n < 60:
		if not free_food:
			_charge(p, now, int(plan.get("cents_week", 0)), "food: " + str(p.jobs.food_plan))
		co.food_next = int(float(co.food_next) + t.week_s)
		n += 1
	var sem := _sem(t, now)
	if int(co.books_sem) < sem:
		_charge(p, now, int(C.get("books_cents_semester", 50000)), "textbooks (semester %d)" % (sem + 1))
		co.books_sem = sem
	if ra:
		if not co.has("ra_next"):
			co.ra_next = int(float(p.jobs.list.ra.get("hired", now)) + t.month_s)
		n = 0
		while float(co.ra_next) <= now and n < 60:
			_credit(p, now, int(ra_job.get("reward", {}).get("rent_credit_cents_month", 0)), "RA housing credit")
			co.ra_next = int(float(co.ra_next) + t.month_s)
			n += 1
	elif co.has("ra_next"):
		co.erase("ra_next")


# ---- client helpers (not actions; the JS twin does not need them) ---------------------------------------------

## The next occurrence of each held shift from now on (the current one while its clock-in window is open):
## [{job, slot, occ, open: bool (clock-in window open now)}] sorted by occ.
static func upcoming(p: Dictionary, data: Dictionary, now: int) -> Array:
	var t := _time(data)
	var J: Dictionary = data.get("jobs", {})
	var R: Dictionary = J.get("rules", {})
	var out := []
	var list: Dictionary = p.get("jobs", {}).get("list", {}) if p.get("jobs") is Dictionary else {}
	for id in list:
		var job := find_job(J, str(id))
		var rec: Dictionary = list[id]
		var best := {}
		for wk in [_wk(t, now) - 1, _wk(t, now), _wk(t, now) + 1]:
			for s in _held_slots(job, rec.get("slots", [])):
				var occ := _occ(t, wk, s)
				if float(occ) + float(R.get("late_h", 1.0)) * t.hour_s < now or _worked(rec, occ):
					continue
				if best.is_empty() or occ < int(best.occ):
					best = {"job": str(id), "slot": s, "occ": occ,
						"open": float(occ) - float(R.get("early_h", 0.5)) * t.hour_s <= now}
		if not best.is_empty():
			out.append(best)
	out.sort_custom(func(a, b): return int(a.occ) < int(b.occ))
	return out


static func slot_text(s: Dictionary) -> String:
	return _slot_text(s)


## Hours worked this college week and the hours a drop-in shift at job_id would get now (0: the weekly limit is
## reached), as _shift_start counts them: {worked, limit, drop}.
static func week_hours(p: Dictionary, data: Dictionary, now: int, _job_id: String = "") -> Dictionary:
	var q := {"jobs": (p.get("jobs", {}) as Dictionary).duplicate(true) if p.get("jobs") is Dictionary else {}}
	_ensure(q)
	var t := _time(data)
	var J: Dictionary = data.get("jobs", {})
	var R: Dictionary = J.get("rules", {})
	var all := _week_hours(q, J, t, _wk(t, now))
	var limit := int(R.get("max_week_hours", 40))
	return {"worked": all, "limit": limit, "drop": maxi(mini(int(R.get("drop_in_hours", 4)), limit - all), 0)}


static func usd(c: int) -> String:
	return _usd(c)
