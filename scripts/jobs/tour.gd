extends Node
## Scripted jobs tour (jobs agent, 4 Dec 2026): the real game at the real time and weather, offline economy.
## Signs a lease (housing.set_origin + housing.sign through the economy, as a player would), walks to Subway, applies,
## clocks in, plays the shift task inside the restaurant (task.auto), clocks out, is paid, opens the budget, then
## visits other job places. Prints JOBTOUR lines; screenshots go to --tour-out (default shots/jobs).
##   godot --path . --resolution 1280x720 -- --tour=jobs --tour-script=res://scripts/jobs/tour.gd --tour-out=shots/jobs --econ-offline --econ-reset
## Test-only tweak: if no Subway shift's clock-in window is open right now (college time), one extra weekly slot
## starting this college hour is added to the in-memory data (economy and jobs module) so the shift can be shown.
## --econ-reset forgets the desktop offline save (user://csu.econ.v1.json): back it up first (docs/overnight/jobs.md).

const Rules := preload("res://scripts/econ/jobs_rules.gd")
const College := preload("res://scripts/world/college.gd")

var main: Node
var which := "jobs"
var out_dir := "shots/jobs"
var econ: Node
var jobs: Node
var budget: Node
var _fails := 0
var _last := {}


func _ready() -> void:
	_run.call_deferred()


func _note(what: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	var p: Vector3 = main.player.global_position
	print("JOBTOUR %-4s %s  at (%.1f, %.1f, %.1f)" % ["ok" if ok else "FAIL", what, p.x, p.y, p.z])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_width() > 1280:
		img.resize(1280, int(1280.0 * img.get_height() / img.get_width()))
	var path := ProjectSettings.globalize_path("res://%s/%s.jpg" % [out_dir, name])
	img.save_jpg(path, 0.85)
	print("SHOT ", path)


func _req(action: String, params := {}) -> Dictionary:
	_last = {}
	econ.request(action, params)
	var t0 := Time.get_ticks_msec()
	while _last.is_empty() and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	return _last


func _on_result(action: String, ok: bool, error: String, _st: Dictionary) -> void:
	_last = {"action": action, "ok": ok, "error": error}


func _place(p: Vector3, yaw: float) -> void:
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.player.yaw = yaw


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	econ = main.features.get("economy")
	jobs = main.features.get("jobs")
	budget = main.features.get("budget")
	_note("economy, jobs and budget modules loaded", econ != null and jobs != null and budget != null)
	if econ == null or jobs == null:
		get_tree().quit(1)
		return
	while str(econ.mode) == "":
		await get_tree().process_frame
	econ.result.connect(_on_result)
	print("JOBTOUR time: %s · real %s" % [College.label(Time.get_unix_time_from_system()), Clock.local_string()])
	# 1. Before a lease: the job board says to find housing first.
	var sub := Rules.find_job(jobs.J, "subway")
	var at: Array = sub.at
	_place(Vector3(float(at[0]) + 0.5, 0.3, float(at[2]) - 6.0), 0.0)
	await _wait(3.0)
	_note("prompt before a lease says find housing (%s)" % jobs._prompt.text, jobs._prompt.visible and jobs._prompt.text.contains("housing"))
	var r := await _req("jobs.apply", {"job": "subway", "slots": ["mon-11"]})
	_note("apply without a lease refused: " + str(r.get("error", "")), not r.get("ok", true))
	# 2. A lease, as a player signs one.
	r = await _req("housing.set_origin", {"origin": "domestic"})
	_note("origin domestic: %s %s" % [r.get("ok"), r.get("error", "")], r.get("ok", false) or str(econ.me().get("origin", "")) == "domestic")
	r = await _req("housing.sign", {"building": "fenn", "type": "double"})
	_note("lease signed (Fenn Tower double): %s %s" % [r.get("ok"), r.get("error", "")], r.get("ok", false))
	# 3. Make sure a Subway shift is open now (test-only extra slot, see the header).
	var now := int(Time.get_unix_time_from_system())
	var c := College.at(now)
	var slot_id := ""
	for s in Rules.slots_of(sub):
		var occ := int(floor(College.to_unix(c.semester, c.week, int(s.dow), float(s.start))))
		if occ - 257 <= now and now <= occ + 514:
			slot_id = s.id
	if slot_id == "":
		var day: String = Rules.DAYS[int(c.dow)]
		var start := int(floor(c.hour))
		var extra := {"days": day, "start": start, "hours": 2}
		for d in [econ._data.jobs, jobs.J]:
			for j in d.jobs:
				if j.id == "subway":
					j.slots.append(extra.duplicate())
		slot_id = "%s-%d" % [day, start]
		print("JOBTOUR test-only slot added: ", slot_id)
	await _wait(1.0)
	_note("prompt now offers Apply (%s)" % jobs._prompt.text, jobs._prompt.text.begins_with("Apply"))
	await _snap("01_subway_storefront_apply")
	jobs._use()
	await _wait(0.5)
	jobs._picked = {slot_id: true}
	jobs._render()
	await _snap("02_apply_card")
	r = await _req("jobs.apply", {"job": "subway", "slots": [slot_id]})
	_note("hired at Subway, shift %s: %s" % [slot_id, r.get("error", "")], r.get("ok", false))
	jobs.close_panel()
	# 4. Into the restaurant, clock in, play the task.
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/restaurants.json")).get("spots", {})
	var sp: Array = spots.get("subway", [at[0], 0, at[2]])
	_place(Vector3(float(sp[0]), 0.2, float(sp[2])) , 0.0)
	await _wait(2.5)
	_note("inside the Subway interior (zone found: %s)" % main.interiors.inside, main.interiors.inside)
	jobs._near = jobs._job_here()
	jobs._update_prompt()
	_note("prompt: " + jobs._prompt.text, jobs._prompt.text.begins_with("Start shift"))
	var m0 := int(econ.money())
	jobs._use()
	var t0 := Time.get_ticks_msec()
	while jobs.task == null and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	_note("clocked in, task open", jobs.task != null)
	if jobs.task:
		for i in 4:
			jobs.task.auto(true)
			await _wait(0.4)
		await _snap("03_shift_task_inside_subway")
		while jobs.task != null and not jobs.task.over:
			jobs.task.auto(true)
			await _wait(1.0)
	t0 = Time.get_ticks_msec()
	while int(econ.me().get("jobs", {}).get("last", {}).get("total", 0)) <= 0 and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	var last: Dictionary = econ.me().get("jobs", {}).get("last", {})
	_note("shift paid: wage %d cents for %d h, score %d (money %d -> %d; first bills charged at the lease tick too)" % [int(last.get("total", 0)), int(last.get("hours", 0)), int(last.get("score", 0)), m0, int(econ.money())],
		int(last.get("total", 0)) == int(last.get("hours", 0)) * 1100 and int(last.get("total", 0)) > 0)
	await _wait(1.0)
	budget.toggle()
	await _snap("04_budget_after_shift")
	budget.toggle()
	jobs.open_panel()
	await _snap("05_jobs_panel")
	jobs.close_panel()
	# 5. Other places: the library service desk and Yours Truly (sit-down diner interior).
	var yt := Rules.find_job(jobs.J, "yourstruly")
	var ys: Array = spots.get("yourstruly", yt.at)
	_place(Vector3(float(ys[0]), 0.2, float(ys[2])), PI)
	await _wait(3.0)
	_note("inside Yours Truly (%s)" % main.interiors.inside, main.interiors.inside)
	var views: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/restaurants.json")).get("views", {})
	var cam := Camera3D.new()
	main.add_child(cam)
	for id in ["yourstruly", "subway"]:
		if views.has(id):
			var v: Array = views[id]
			var sp2: Array = spots[id]
			_place(Vector3(float(sp2[0]), 0.2, float(sp2[2])), 0.0)
			await _wait(1.5)
			cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
			cam.current = true
			await _snap("06_%s_inside" % id)
	cam.current = false
	cam.queue_free()
	var lib := Rules.find_job(jobs.J, "lib_desk")
	_place(Vector3(float(lib.at[0]) + 3.0, 0.2, float(lib.at[2]) + 6.0), 0.0)
	await _wait(3.0)
	jobs._near = jobs._job_here()
	jobs._update_prompt()
	_note("library desk prompt: " + jobs._prompt.text, jobs._prompt.visible)
	await _snap("07_library_desk_apply")
	print("JOBTOUR done, %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
