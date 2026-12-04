extends SceneTree
## A whole semester at real prices (owner's decision, 4 Dec 2026: keep real prices; players afford rent by sharing
## rooms and, for domestic students, working off campus too). Offline rules (scripts/econ/econ.gd), headless:
##   gtimeout 600 godot --headless --path . --script res://tools/test/economy_semester_test.gd
## Four students share one 1900 Euclid Lofts 2BR (rent split four ways); each case works its shifts every college
## week, pays rent when due and the bills the jobs rules charge (groceries, phone, books), for 15 college weeks.
## Checks: never evicted, money never below zero, money at the end; and that a student alone in a CSU hall on 20 h
## a week of campus work alone cannot keep up (the reason to share or work off campus).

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


func usd(c: int) -> String:
	return "$%.2f" % (c / 100.0)


func _init() -> void:
	data = Econ.load_data()
	var E := int(data.college.epoch_utc)
	var names := ["dom", "intl", "mate3", "mate4"]
	for n in names:
		world.players[n] = Econ.new_player(n, n, E, data)
	ok(act("dom", "housing.set_origin", {"origin": "domestic"}, E).ok, "dom is a domestic student")
	ok(act("intl", "housing.set_origin", {"origin": "international"}, E).ok, "intl is an F-1 student")
	for n in ["mate3", "mate4"]:
		act(n, "housing.set_origin", {"origin": "domestic"}, E)
	for n in names:
		var r := act(n, "housing.sign", {"building": "lofts", "type": "2br"}, E + 10)
		ok(r.ok, "%s signs alone at 1900 Euclid Lofts 2BR (%s)" % [n, r.error])
	var unit := str(world.players.dom.lease)
	ok(names.all(func(n): return str(world.players[n].lease) == unit), "matched into one unit with four beds (%s)" % unit)
	print("     after deposit + first month: dom %s" % usd(int(world.players.dom.money)))
	# Domestic: 20 h on campus (Viking Marketplace) + 20 h off campus (Subway), both $11.00/h.
	var d := semester("dom", [["vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"]],
		["subway", ["mon-15", "tue-15", "wed-15", "thu-15", "fri-15"]]], E)
	print("     domestic, 40 h a week: earned %s, lowest %s, end %s" % [usd(d.earned), usd(d.low), usd(d.end)])
	ok(not d.evicted and d.low >= 0, "domestic sharing the Lofts with 20 h on + 20 h off campus pays every rent and bill")
	ok(d.end > 200000, "and ends the semester with more than the $2,000 they started with")
	# F-1: 20 h on campus only (the legal maximum).
	var f := semester("intl", [["vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"]]], E)
	print("     F-1, 20 h a week on campus: earned %s, lowest %s, end %s" % [usd(f.earned), usd(f.low), usd(f.end)])
	ok(not f.evicted and f.low >= 0, "F-1 sharing the Lofts with 20 h on campus pays every rent and bill")
	# Alone in a CSU hall (per-bed rate) with 20 h of campus work only: falls behind.
	world.players["solo"] = Econ.new_player("solo", "solo", E, data)
	act("solo", "housing.set_origin", {"origin": "domestic"}, E)
	ok(act("solo", "housing.sign", {"building": "fenn", "type": "double"}, E + 10).ok, "solo signs a Fenn Tower double bed")
	var s := semester("solo", [["vm_food", ["mon-11", "tue-11", "wed-11", "thu-11", "fri-11"]]], E)
	print("     Fenn double, 20 h on campus only: lowest %s, end %s, evicted %s" % [usd(s.low), usd(s.end), s.evicted])
	ok(s.evicted or s.end < 50000, "a CSU hall on 20 h of campus work alone does not keep up (the reason to share or work off campus)")
	print("ECONOMY SEMESTER TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
