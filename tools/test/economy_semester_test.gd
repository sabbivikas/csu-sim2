extends SceneTree
## A whole semester at real prices (owner's decisions, 4 Dec 2026: real prices; $5,000 to start; CSU financial aid
## each college month while enrolled in good standing; one 40 h weekly limit for everyone, no F-1 or campus caps).
## Offline rules (scripts/econ/econ.gd), headless:
##   gtimeout 600 godot --headless --path . --script res://tools/test/economy_semester_test.gd
## Four students share one 1900 Euclid Lofts 2BR (rent split four ways); each case works its shifts every college
## week, pays rent when due and the bills the jobs rules charge (groceries, phone, books), for 15 college weeks.
## Checks: never evicted, money never below zero, money at the end; that a casual student online one hour a day at
## varied times, drop-in shifts only, keeps a Lofts bed with rent paid automatically (review 4 Dec 2026); and the
## owner's hard requirement: a student enrolled and living alone in the most expensive per-person CSU option (Euclid
## Commons 4 bedrooms 2 baths, $1,326.50 a bed a month), working 20 h a week at the lowest wage ($11.00), with
## groceries, phone and books, ends every college month at break-even or better (the refundable deposit counted as
## the student's), with data/college.json's aid_cents_month.

const Econ := preload("res://scripts/econ/econ.gd")

var data: Dictionary
var world := {"players": {}, "units": {}, "groups": {}}
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("ok   ", what)
	else:
		fails += 1
		print("FAIL ", what)


func act(pid: String, a: String, p: Dictionary, now: int) -> Dictionary:
	var r := Econ.apply(world, pid, a, p, now, data)
	if r.ok:
		world = r.world
	return r


## Runs one student's semester. jobs: [[job id, [slot ids]]...]; each slot id is "<day>-<hour>".
func semester(pid: String, jobs: Array, E: int) -> Dictionary:
	var H := 86400.0 / 168.0
	var D := 86400.0 / 7.0
	var DOW := {"mon": 0, "tue": 1, "wed": 2, "thu": 3, "fri": 4, "sat": 5, "sun": 6}
	for j in jobs:
		var r := act(pid, "jobs.apply", {"job": j[0], "slots": j[1]}, E + 60)
		ok(r.ok, "%s hired at %s for %d shifts a week (%s)" % [pid, j[0], j[1].size(), r.error])
	var missed := 0
	var low := int(world.players[pid].money)
	var evicted := false
	var earned := 0
	for wk in 15:
		var shifts := []
		for j in jobs:
			for s in j[1]:
				var parts: PackedStringArray = str(s).split("-")
				shifts.append([int(E + wk * 86400 + DOW[parts[0]] * D + int(parts[1]) * H), j[0]])
		shifts.sort()
		for sh in shifts:
			act(pid, "housing.tick", {}, sh[0] - 120)
			act(pid, "jobs.tick", {}, sh[0] - 90)
			var h: Dictionary = world.players[pid].get("housing", {})
			if int(h.get("owed", 0)) > 0:
				act(pid, "housing.pay", {}, sh[0] - 80)
			if str(world.players[pid].get("lease", "")) == "":
				evicted = true
			low = mini(low, int(world.players[pid].money))
			var m0 := int(world.players[pid].money)
			var st := act(pid, "jobs.shift_start", {"job": sh[1]}, sh[0])
			if st.ok:
				act(pid, "jobs.shift_end", {"done": 10, "errors": 0}, sh[0] + 90)
			else:
				missed += 1
				if missed <= 2:
					print("     shift refused: ", st.error)
			earned += maxi(0, int(world.players[pid].money) - m0)
			low = mini(low, int(world.players[pid].money))
	return {"low": low, "end": int(world.players[pid].money), "evicted": evicted, "earned": earned, "missed": missed}


## A casual student (review 4 Dec 2026, money balance): no fixed shifts, online one real hour a day at a different
## time each day; on coming online the ticks run (as the relay does on connect), then drop-in shifts at job_id until
## the weekly limit, each task taking 2 real minutes. Never presses Pay: rent is paid automatically at the due date.
func casual(pid: String, job_id: String, E: int, days: int) -> Dictionary:
	var r := act(pid, "jobs.apply", {"job": job_id, "slots": []}, E + 60)
	ok(r.ok, "%s hired at %s with no fixed shifts (%s)" % [pid, job_id, r.error])
	var low := int(world.players[pid].money)
	var evicted := false
	var hours := 0
	var drops := 0
	for day in days:
		var t := E + day * 86400 + ((day * 7919) % 23) * 3600 + 600      # a different hour every real day
		act(pid, "housing.tick", {}, t)
		act(pid, "jobs.tick", {}, t)
		if str(world.players[pid].get("lease", "")) == "":
			evicted = true
		low = mini(low, int(world.players[pid].money))
		for k in 5:
			var t0 := t + 60 + k * 150
			var st := act(pid, "jobs.shift_start", {"job": job_id, "drop_in": true}, t0)
			if not st.ok:
				break
			hours += int(world.players[pid].jobs.shift.hours)
			drops += 1
			act(pid, "jobs.shift_end", {"done": 10, "errors": 0}, t0 + 120)
		low = mini(low, int(world.players[pid].money))
	var h: Dictionary = world.players[pid].get("housing", {})
	return {"low": low, "end": int(world.players[pid].money), "evicted": evicted, "hours": hours, "drops": drops,
		"owed": int(h.get("owed", 0)) + int(world.players[pid].jobs.get("owed", 0))}


## The owner's hard check (4 Dec 2026): enrolled, alone in a bed at building/type, the job's slots every week; the ticks
## run before each shift (as the relay does on connect) and at each college month's last second, when the money plus
## the deposit held is measured. Returns the per-month change, the aid paid in each month and the lowest money.
func monthly(pid: String, building: String, type: String, job: String, slots: Array, E: int) -> Dictionary:
	var H := 86400.0 / 168.0
	var D := 86400.0 / 7.0
	var DOW := {"mon": 0, "tue": 1, "wed": 2, "thu": 3, "fri": 4, "sat": 5, "sun": 6}
	var wpm := int(data.college.get("weeks_per_month", 4))
	var weeks := int(data.college.get("weeks_per_semester", 15))
	var r := act(pid, "housing.sign", {"building": building, "type": type}, E + 10)
	ok(r.ok, "%s signs alone at %s %s (%s)" % [pid, building, type, r.error])
	var sch := act(pid, "school.enroll", {"level": "undergrad", "subject": "ACT", "items": [{"code": "ACT 221", "sect": "1"}, {"code": "PSY 101", "sect": "2"}]}, E + 20)
	ok(sch.ok, "%s enrolls in two classes (%s)" % [pid, sch.error])
	var aid_now := _aid_in(sch)
	r = act(pid, "jobs.apply", {"job": job, "slots": slots}, E + 30)
	ok(r.ok, "%s hired at %s, %d shifts a week (%s)" % [pid, job, slots.size(), r.error])
	var start := int(data.college.start_money_cents)          # before signing: the deposit stays the student's
	var ends := []
	for m in range(1, 1 + ceili(float(weeks) / wpm)):
		ends.append(E + mini(m * wpm, weeks) * 86400 - 1)
	var times := []
	for wk in weeks:
		for sl in slots:
			var parts: PackedStringArray = str(sl).split("-")
			times.append([int(E + wk * 86400 + DOW[parts[0]] * D + int(parts[1]) * H), "shift"])
	for t in ends:
		times.append([t, "end"])
	times.sort()
	var nets := []
	var aids := [aid_now]
	var prev := start
	var low := int(world.players[pid].money)
	var evicted := false
	for ti in times:
		var t: int = ti[0]
		var before := int(world.players[pid].money)
		act(pid, "housing.tick", {}, t - 120)
		act(pid, "jobs.tick", {}, t - 90)
		var m0 := int(world.players[pid].money)
		act(pid, "school.tick", {}, t - 80)
		aids[aids.size() - 1] += int(world.players[pid].money) - m0
		if int(world.players[pid].get("housing", {}).get("owed", 0)) > 0:
			act(pid, "housing.pay", {}, t - 70)
		if str(world.players[pid].get("lease", "")) == "":
			evicted = true
		low = mini(low, mini(int(world.players[pid].money), before))
		if ti[1] == "end":
			var w := int(world.players[pid].money) + int(world.players[pid].get("housing", {}).get("deposit", 0))
			nets.append(w - prev)
			prev = w
			aids.append(0)
			continue
		var s0 := act(pid, "jobs.shift_start", {"job": job}, t)
		if s0.ok:
			act(pid, "jobs.shift_end", {"done": 10, "errors": 0}, t + 90)
		low = mini(low, int(world.players[pid].money))
	aids.resize(nets.size())
	return {"nets": nets, "aids": aids, "low": low, "evicted": evicted, "end": int(world.players[pid].money)}


## Aid paid by one school action (its ledger lines).
func _aid_in(r: Dictionary) -> int:
	var n := 0
	for e in r.get("events", []):
		if str(e.get("text", "")).begins_with("CSU financial aid"):
			n += int(data.college.get("aid_cents_month", 0))
	return n


func usd(c: int) -> String:
	return "$%.2f" % (c / 100.0)


func _init() -> void:
	data = Econ.load_data()
	var E := int(data.college.epoch_utc)
	var names := ["dom", "intl", "mate3", "mate4"]
	for n in names:
		world.players[n] = Econ.new_player(n, n, E, data)
	ok(act("intl", "housing.set_origin", {"origin": "international"}, E).ok, "intl says international (cosmetic: it changes no rule)")
	for n in names:
		var r := act(n, "housing.sign", {"building": "lofts", "type": "2br"}, E + 10)
		ok(r.ok, "%s signs alone at 1900 Euclid Lofts 2BR (%s)" % [n, r.error])
	var unit := str(world.players.dom.lease)
	ok(names.all(func(n): return str(world.players[n].lease) == unit), "matched into one unit with four beds (%s)" % unit)
	print("     after deposit + first month: dom %s" % usd(int(world.players.dom.money)))
	# 20 h on campus (Viking Marketplace) + 20 h off campus (Subway), both $11.00/h: the 40 h limit.
	var d := semester("dom", [["vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"]],
		["subway", ["mon-15", "tue-15", "wed-15", "thu-15", "fri-15"]]], E)
	print("     domestic, 40 h a week: earned %s, lowest %s, end %s" % [usd(d.earned), usd(d.low), usd(d.end)])
	ok(not d.evicted and d.low >= 0, "domestic sharing the Lofts with 20 h on + 20 h off campus pays every rent and bill")
	ok(d.end > int(data.college.start_money_cents), "and ends the semester with more than the %s they started with" % usd(int(data.college.start_money_cents)))
	# An international student, 20 h on campus (the same rules as everyone).
	var f := semester("intl", [["vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"]]], E)
	print("     international, 20 h a week on campus: earned %s, lowest %s, end %s" % [usd(f.earned), usd(f.low), usd(f.end)])
	ok(not f.evicted and f.low >= 0, "the international student sharing the Lofts with 20 h on campus pays every rent and bill")
	# A casual student, one real hour a day at varied times, five drop-in shifts (20 h) at $11.00/h, alone in a Lofts
	# 2BR (rent by the bed), not enrolled (no aid): covers the bed, food, phone and books, rent paid automatically.
	world.players["casual"] = Econ.new_player("casual", "casual", E, data)
	ok(act("casual", "housing.sign", {"building": "lofts", "type": "2br"}, E + 10).ok, "casual signs a Lofts 2BR bed")
	var cz := casual("casual", "vm_food", E, 15)
	print("     casual, drop-ins only: %d drop-ins, %d h (%d h a week), lowest %s, end %s, owed %s" % [cz.drops, cz.hours, cz.hours / 15, usd(cz.low), usd(cz.end), usd(cz.owed)])
	ok(cz.hours == 15 * 20, "casual: 20 h every college week from five drop-ins in an hour a day")
	ok(not cz.evicted and cz.owed == 0, "casual: never evicted, nothing owed (rent paid automatically)")
	ok(cz.end >= cz.low and cz.low > 0, "casual: money stays above zero all semester")
	# The owner's hard check: enrolled, alone in the most expensive per-person CSU option, 20 h a week at $11.00.
	var worst := ["", "", 0]
	for t in data.housing.types:
		if t.building in ["fenn", "ec", "edge", "langston"] and int(t.rent_cents) > int(worst[2]):
			worst = [str(t.building), str(t.id), int(t.rent_cents)]
	ok(worst[0] == "ec" and worst[1] == "4bd2ba", "the most expensive per-person CSU option is Euclid Commons 4 bedrooms 2 baths (%s %s, %s)" % [worst[0], worst[1], usd(worst[2])])
	world.players["solo"] = Econ.new_player("solo", "solo", E, data)
	var aid := int(data.college.get("aid_cents_month", 0))
	var mo := monthly("solo", worst[0], worst[1], "vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"], E)
	var need := 0
	for i in mo.nets.size():
		var before_aid: int = int(mo.nets[i]) - int(mo.aids[i])
		need = maxi(need, -before_aid)
		print("     month %d: change %s (aid %s, without it %s)" % [i + 1, usd(mo.nets[i]), usd(mo.aids[i]), usd(before_aid)])
		ok(int(mo.nets[i]) >= 0, "hard check, month %d: break-even or better (%s)" % [i + 1, usd(mo.nets[i])])
		ok(int(mo.aids[i]) == aid, "month %d: CSU financial aid paid once (%s)" % [i + 1, usd(mo.aids[i])])
	print("     aid %s a month; the least that breaks even every month: %s; lowest money %s, end %s" % [usd(aid), usd(need), usd(mo.low), usd(mo.end)])
	ok(not mo.evicted and mo.low >= 0, "hard check: never evicted, money never below zero")
	print("ECONOMY SEMESTER TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
