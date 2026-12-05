extends Node
## School walk-through with screenshots (overnight build, 4 Dec 2026: college time, exams, commencement). Run
## windowed, at the real current time and weather (no --time):
##   godot --path . --resolution 1280x720 -- --tour=school --tour-script=res://tools/test/school_tour.gd \
##     --tour-out=shots/school --school-save=off --econ-offline --econ-reset --graduation-test
## Steps (shots marked *): the panel at start (* 01), the level and subject pickers (* 02), a timetable enrolled
## through the economy (offline rules) and folded; the exam paper for a real course, answered (* 03, 04) with the
## server-side score; the Wolstein Center arena (* 05), the ceremony with the crowd (* 06), walking the stage to
## the podium (* 07) and the caps thrown (* 08). Last, without shots (the clock is moved): attendance in BH 405 when
## CHM 151 meets in college time, queued for the server. Prints TOUR lines; fails are counted.

const Model := preload("res://scripts/school/model.gd")
const Exams := preload("res://scripts/school/exams.gd")
const College := preload("res://scripts/world/college.gd")
var main: Node
var which := "school"
var out_dir := "shots/school"
var player: CharacterBody3D
var school: Node
var grad: Node
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	var t0 := Time.get_ticks_msec()
	while main._playable_ms < 0 or not main.streamer.loaded.has("in_BH") or not main.features.has("school"):
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 90000:
			print("TOUR FAIL school feature or Berkman never loaded")
			get_tree().quit(1)
			return
	school = main.features["school"]
	grad = main.features.get("graduation")
	while not school.ready_:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var c := College.now()
	print("TOUR college now: ", College.label(Time.get_unix_time_from_system()), " · real ", Clock.local_string())
	await _wait(2.0)
	_note("panel shows college time or the housing gate (%s)" % school.ui.head.text, school.ui.head.text != "")
	await _snap("01_start")
	# Housing first: the gate is on until a lease. The tour gives the offline economy's player a lease (as signing
	# one would; the housing part's own tour signs a real one), then picks a level and subject.
	var econ = main.features.get("economy")
	if econ != null and "_world" in econ and econ.mode == "offline":
		econ._world.players[econ._pid].lease = "tour:lease"
		econ._set_state(preload("res://scripts/econ/econ.gd").state_for(econ._world, econ._pid))
		await _wait(0.5)
	_note("classes unlocked by the lease", school._lease_ok())
	school.model.reset_state()
	school._hidden = false
	school.act("type:undergrad")
	await _wait(0.6)
	_note("subject picker shown", school.ui.subject_pick != null and school.ui.subject_pick.item_count > 40 or not school._lease_ok())
	await _snap("02_subject_picker")
	school.act("subject:CHM")
	await _wait(2.5)
	var sch: Dictionary = school.sch
	_note("enrolled this semester through the rules (%d items, sem %s, level %s)" % [sch.get("items", []).size(), str(sch.get("sem")), str(sch.get("level"))],
		sch.get("items", []).size() >= 3 or not school._lease_ok())
	_note("credits needed shown: %s" % str(sch.get("need")), int(sch.get("need", 0)) == 120 or not school._lease_ok())
	# The exam paper for one real course (the server's week check is skipped here: quizzes start in week 3).
	var code := "CHM 151"
	var e := Exams.make(school.exams_data, code, "mid", int(c.semester))
	_note("midterm generated for %s: %d questions" % [code, e.get("q", []).size()], e.get("q", []).size() == 10)
	var got := []
	school.exam_ui.open(e.title, e.q, 1200.0, func(ans): got.append(ans))
	await _wait(0.8)
	await _snap("03_exam_paper")
	for i in 7:
		school.exam_ui._choose(int(e.key[i]))
		await _wait(0.15)
	for i in 3:
		school.exam_ui._choose((int(e.key[7 + i]) + 1) % 4)
	await _wait(0.3)
	school.exam_ui._hand_in()
	_note("answers handed in (%d)" % (got[0].size() if not got.is_empty() else 0), got.size() == 1 and got[0].size() == 10)
	var pct := Exams.score(e, got[0]) if not got.is_empty() else -1
	school.exam_ui.show_result("Midterm, %s: %d%% (7 of 10 right). Scored by the rules from the answers alone." % [code, pct])
	_note("score 70 %%: %d" % pct, pct == 70)
	await _wait(0.6)
	await _snap("04_exam_result")
	school.exam_ui.close()
	# Commencement at the Wolstein Center (test ceremony: --graduation-test).
	if grad == null:
		_note("graduation feature loaded", false)
	else:
		_place(Vector3(-225.0, 0.3, 372.0), 0.0)
		var t1 := Time.get_ticks_msec()
		while grad._arena() == null and Time.get_ticks_msec() - t1 < 30000:
			await get_tree().process_frame
		_note("arena chunk streamed in", grad._arena() != null)
		await _wait(1.0)
		# polish: walk the public event entrance just as a player does, then through the concourse.
		var entry: Dictionary = grad._arena().get_meta("entrances")[0]
		var inward := -Vector3(entry.portal.z, 0, entry.portal.w).normalized()
		_place(entry.at, atan2(-inward.x, -inward.z))
		player.drive = inward * 4.0
		for tick in 785:
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		await _wait(2.0)
		_note("inside the arena", grad.in_arena())
		await _snap("05_arena")
		var t2 := Time.get_ticks_msec()
		while grad.state != "called" and Time.get_ticks_msec() - t2 < 30000:
			await get_tree().process_frame
		_note("names read, then yours (%s)" % grad.caption.text.left(90), grad.state == "called")
		_note("crowd seated: %d figures" % (grad.crowd.get_child(0).multimesh.instance_count if grad.crowd else 0), grad.crowd != null and grad.crowd.get_child(0).multimesh.instance_count > 1000)
		var st: Array = grad.meta.stage
		_place(Vector3(st[0][0] - 3.0, 0.3, st[0][2]), 0.0)
		await _wait(1.0)
		await _snap("06_ceremony_called")
		for i in st.size():
			_place(Vector3(st[i][0], float(st[i][1]) + 0.3, st[i][2]), 0.0)
			await _wait(0.6)
			if i == 2:
				await _snap("07_podium")
		_note("walked the stage (step %d)" % grad._step, grad._step >= st.size())
		_place(Vector3(st[4][0] - 8.0, 0.3, st[4][2]), 0.0)
		await _wait(0.5)
		_note("caps thrown", grad.caps != null and grad.state in ["toss", "done"])
		await _snap("08_caps_thrown")
	# Attendance on college time (no shot: the clock is moved to a CHM 151 meeting, Wed 12:25 college time).
	main.interiors.set_inside(false)
	var items := []
	for s in school.model.sections:
		if s.room == "BH 405" and s.code == "CHM 151":
			items.append({"code": s.code, "title": s.title, "days": s.days.duplicate(), "start": s.start, "end": s.end, "room": s.room, "building": s.building, "sect": s.sect})
	school.model.st.type = "undergrad"
	school.model.st.subject = "CHM"
	school.model.st.items = items
	school._known = false            # keep this test timetable (no sync from the record)
	Clock._offset_s = College.to_unix(int(c.semester), int(c.week), 2, 12.40) - Time.get_unix_time_from_system()
	main.interiors.set_inside(true)
	await _place_on(Vector3(64.0, 13.1, -79.0), PI / 2.0)
	school.model.outbox.clear()
	await _wait(1.5)
	_note("in BH 405 (room_here=%s) at college %s" % [school.room_here, College.label(Clock.unix())], school.room_here == "BH 405")
	var sent := []
	for i in 30:
		await _wait(0.5)
		var r = school.model.st.rec.get("CHM 151")
		if r != null and int(r.on) + int(r.late) >= 1:
			break
	var r2 = school.model.st.rec.get("CHM 151")
	_note("CHM 151 attended in college time (on=%s)" % str(r2.on if r2 != null else "-"), r2 != null and int(r2.on) + int(r2.late) == 1)
	Clock._offset_s = 0.0
	print("TOUR school done: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


## Teleport and hold the player there until the floor under p has loaded (else the player drops through and the
## safety net puts them back, 4 Dec 2026).
func _place_on(p: Vector3, yaw: float) -> void:
	player.frozen = true
	_place(p, yaw)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await get_tree().physics_frame
		player.global_position = p
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p - Vector3(0, 1.5, 0), 1 | 4)
		if not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			break
	player.frozen = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _note(what: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print("TOUR %-4s %s" % ["ok" if ok else "FAIL", what])


func _snap(name: String) -> void:
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_width() > 1280:
		img.resize(1280, int(1280.0 * img.get_height() / img.get_width()))
	var path := ProjectSettings.globalize_path("res://%s/%s.jpg" % [out_dir, name])
	img.save_jpg(path, 0.85)
	print("SHOT ", path)
