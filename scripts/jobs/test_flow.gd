extends SceneTree
## Headless flow test for jobs (jobs agent, 4 Dec 2026): the offline economy path (scripts/econ/econ.gd dispatching to
## scripts/econ/jobs_rules.gd) over a realistic timeline, plus the shift task UI played by its test hook.
##   gtimeout 600 godot --headless --path . --script res://scripts/jobs/test_flow.gd
## Checks: no lease -> refused; apply -> schedule; clock in -> task -> clock out -> paid; any job for anyone,
## 40 h a week in all; missed shifts -> warned -> warned -> fired; living costs charged; every feature script compiles.

const Econ := preload("res://scripts/econ/econ.gd")
const Rules := preload("res://scripts/econ/jobs_rules.gd")
const TASK := preload("res://scripts/jobs/task.gd")

var data: Dictionary
var world := {"players": {}, "units": {}, "groups": {}}
var fails := 0
var checks := 0


class FakeMain extends Node:
	var _hud_scale := 1.0
	var _args := {}
	var player: Node3D = null
	var features := {}
	func _is_phone() -> bool:
		return false


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func act(pid: String, a: String, p: Dictionary, now: int) -> Dictionary:
	var r := Econ.apply(world, pid, a, p, now, data)
	if r.ok:
		world = r.world
	for e in r.events:
		print("     event: ", e.text)
	return r


func money(pid: String) -> int:
	return int(world.players[pid].money)


func _init() -> void:
	data = Econ.load_data()
	var E := int(data.college.epoch_utc)
	var H := 86400.0 / 168.0
	var D := 86400.0 / 7.0
	# A domestic player without a lease, then with one (the housing agent's lease, simulated).
	world.players["dom"] = Econ.new_player("dom", "Dee", E, data)
	world.players.dom.origin = "domestic"
	ok(not act("dom", "jobs.apply", {"job": "subway", "slots": ["tue-11"]}, E + 60).ok, "no lease: apply refused")
	world.players.dom.lease = "u1"
	var r := act("dom", "jobs.apply", {"job": "subway", "slots": ["tue-11", "thu-11"]}, E + 60)
	ok(r.ok and world.players.dom.jobs.list.has("subway"), "domestic hired at Subway (off campus)")
	var start_money := money("dom")
	act("dom", "jobs.tick", {}, E + 120)
	ok(money("dom") == start_money - 2500 - 7900 - 50000, "first bills: phone, a week of groceries, textbooks (%d)" % (start_money - money("dom")))
	# Clock in at the Tuesday 11:00 shift, play the task, clock out.
	var occ := int(floor(E + D + 11.0 * H))
	r = act("dom", "jobs.shift_start", {"job": "subway"}, occ - 60)
	ok(r.ok, "clocked in a minute early")
	var main := FakeMain.new()
	root.add_child(main)
	var layer := CanvasLayer.new()
	main.add_child(layer)
	var t := TASK.new()
	layer.add_child(t)
	var job := Rules.find_job(data.jobs, "subway")
	t.begin(main, job, data.jobs.tasks[job.task], hash("subway:%d" % occ))
	var res := []
	t.finished.connect(func(d, e): res.append([d, e]))
	for i in 7:
		t.auto(true)
	t.auto(false)
	t.auto(true)
	ok(t.done == 8 and t.errors == 1, "sandwich task: 8 done, 1 mistake (%d, %d)" % [t.done, t.errors])
	t._process(70.0)
	ok(res.size() == 1, "task ends after its minimum time")
	var before := money("dom")
	r = act("dom", "jobs.shift_end", {"done": res[0][0], "errors": res[0][1]}, occ + 90)
	ok(r.ok and money("dom") - before == 4400, "paid 4 h x $11.00 = $44.00 (%d)" % (money("dom") - before))
	t.queue_free()
	# Every task kind builds rounds and can be played through.
	for kind in data.jobs.tasks:
		if kind in ["tour", "rounds"]:
			continue
		var tj := {"id": "x", "place": "Test", "task": kind}
		var tk := TASK.new()
		layer.add_child(tk)
		tk.begin(main, tj, data.jobs.tasks[kind], 7)
		for i in 40:
			tk.auto(true)
		ok(tk.done == int(data.jobs.tasks[kind].target) and tk.errors == 0, "task %s: %d/%d right" % [kind, tk.done, int(data.jobs.tasks[kind].target)])
		tk.queue_free()
	# Missed shifts: Thursday missed (warning 1), next Tuesday missed (warning 2), next Thursday missed: fired.
	act("dom", "jobs.tick", {}, int(E + 4 * D))
	ok(int(world.players.dom.jobs.list.subway.misses) == 1, "Thursday shift missed: warning 1")
	act("dom", "jobs.tick", {}, int(E + 86400 + 2 * D))
	ok(int(world.players.dom.jobs.list.subway.misses) == 2, "next Tuesday missed: warning 2")
	act("dom", "jobs.tick", {}, int(E + 86400 + 4 * D))
	ok(not world.players.dom.jobs.list.has("subway"), "next Thursday missed: fired")
	ok(not act("dom", "jobs.apply", {"job": "subway", "slots": ["tue-11"]}, int(E + 86400 + 4 * D) + 10).ok, "no rehire this semester")
	# Any job for anyone, 40 h a week in all (owner, 4 Dec 2026: no F-1 or campus-job caps; origin is cosmetic).
	world.players["intl"] = Econ.new_player("intl", "Ife", E, data)
	world.players.intl.origin = "international"
	world.players.intl.lease = "u2"
	r = act("intl", "jobs.apply", {"job": "dunkin", "slots": ["mon-6"]}, E + 60)
	ok(r.ok, "an international student hired off campus at Dunkin', 4 h a week (%s)" % r.error)
	ok(act("intl", "jobs.apply", {"job": "cfa", "slots": ["mon-11", "tue-11", "wed-11", "thu-11"]}, E + 60).ok, "and at Chick-fil-A, 16 h a week (20 h in all)")
	r = act("intl", "jobs.apply", {"job": "lib_desk", "slots": ["mon-15", "tue-15", "wed-15", "thu-15", "fri-9", "sun-14"]}, E + 60)
	ok(not r.ok and r.error == "at most 40 hours a week", "44 h a week refused (%s)" % r.error)
	ok(act("intl", "jobs.apply", {"job": "lib_desk", "slots": ["mon-15", "tue-15", "wed-15", "thu-15", "fri-9"]}, E + 60).ok, "exactly 40 h a week in three jobs")
	# Work the four Chick-fil-A shifts of the week, then the Friday library shift is still allowed.
	var paid := 0
	for dow in 4:
		var o := int(floor(E + dow * D + 11.0 * H))
		var m0 := money("intl")
		ok(act("intl", "jobs.shift_start", {"job": "cfa"}, o).ok, "clocks in at Chick-fil-A, day %d" % dow)
		act("intl", "jobs.shift_end", {"done": 10, "errors": 0}, o + 100)
		paid += money("intl") - m0
	ok(paid == 4 * 4 * 1500, "paid 16 h x $15.00 (%d)" % paid)
	var of := int(floor(E + 4 * D + 9.0 * H))
	ok(act("intl", "jobs.shift_start", {"job": "lib_desk"}, of).ok, "the Friday library shift is allowed")
	print("jobs flow: %d checks, %d failed" % [checks, fails])
	# Compile check of the feature scripts (they need the game to run).
	for p in ["res://scripts/features/jobs.gd", "res://scripts/features/budget.gd", "res://scripts/jobs/content.gd", "res://scripts/jobs/tour.gd"]:
		if ResourceLoader.exists(p):
			var s: GDScript = load(p)
			ok(s != null and s.can_instantiate(), "compiles: " + p)
	quit(1 if fails > 0 else 0)
