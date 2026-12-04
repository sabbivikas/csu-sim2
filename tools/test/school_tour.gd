extends Node
## School walk-through with screenshots (scripts/features/school.gd). Run windowed:
##   godot --path . --resolution 1280x720 -- --tour=school --tour-script=res://tools/test/school_tour.gd \
##     --tour-out=shots/school --school-save=off --time=2026-12-02T09:00
## Steps: the level picker, the subject picker, a timetable with CHM 151 in BH 405 (Wed 12:25 PM; instructor not shown,
## the owner's rule), stand in BH 405 from 12:20 for 13 s (attended, homework set), Week & grades, homework at the
## Michael Schwartz Library (outside it, as the old game allowed), the senate on Monday 7 pm at the Student
## Center, the folded panel. Prints TOUR lines; fails are counted.

const Model := preload("res://scripts/school/model.gd")
var main: Node
var which := "school"
var out_dir := "shots/school"
var player: CharacterBody3D
var school: Node
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	var t0 := Time.get_ticks_msec()
	while main._playable_ms < 0 or not main.streamer.loaded.has("in_BH") or not main.features.has("school"):
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 60000:
			print("TOUR FAIL school feature or Berkman never loaded")
			get_tree().quit(1)
			return
	school = main.features["school"]
	while not school.ready_:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	school.model.reset_state()
	school._render()
	await _wait(1.0)
	_note("level picker shown", school.ui.picker.get_child_count() == 3)
	await _snap("01_level_picker")
	school.act("type:undergrad")
	await _wait(0.6)
	_note("subject picker shown", school.ui.subject_pick != null and school.ui.subject_pick.item_count > 40)
	await _snap("02_subject_picker")
	# A timetable: the real CHM 151 section in BH 405 and PSY 220 (BH 405, MWF 9:10).
	school.act("subject:PSY")
	var items: Array = []
	for s in school.model.sections:
		if s.room == "BH 405" and (s.code == "CHM 151" or s.code == "PSY 220"):
			items.append({"code": s.code, "title": s.title, "days": s.days.duplicate(), "start": s.start, "end": s.end, "room": s.room, "building": s.building, "sect": s.sect, "instr": s.instr})
	school.model.st.items = items
	_note("timetable: %d items" % items.size(), items.size() == 2)
	# Once chosen, the panel folds to the one-line Classes button; one tap on it (or J) opens it again.
	school._render()
	await _wait(0.6)
	_note("panel collapsed after choosing (button: %s)" % school.ui.mini.text, not school.ui.panel.visible and school.ui.mini.visible)
	await _snap("02c_collapsed_after_choice")
	school.ui.mini.pressed.emit()
	await _wait(0.6)
	_note("one tap on the Classes button reopens it", school.ui.panel.visible and not school.ui.mini.visible)
	await _snap("02d_reopened_by_tap")
	for want in [false, true]:
		var k := InputEventKey.new()
		k.keycode = KEY_J
		k.physical_keycode = KEY_J
		k.pressed = true
		Input.parse_input_event(k)
		await _wait(0.4)
		var up := InputEventKey.new()
		up.keycode = KEY_J
		up.physical_keycode = KEY_J
		Input.parse_input_event(up)
		await _wait(0.3)
		_note("J key: panel %s" % ("open" if want else "folded"), school.ui.panel.visible == want and school.ui.mini.visible != want)
	# Skip to class and back to real time.
	Clock.set_local("2026-12-02T08:00")
	school.act("skip")
	var h1: float = school._now().h
	await _wait(2.0)
	var h2: float = school._now().h
	_note("skip to class: 10 min before PSY 220, then a minute a second (%.3f -> %.3f)" % [h1, h2], absf(h1 - (9.0 + 10.0 / 60.0 - 10.0 / 60.0)) < 0.01 and h2 - h1 > 1.5 / 60.0)
	await _snap("02b_skipped_to_class")
	school.act("real")
	_note("real time again", absf(school._now().h - 8.0) < 0.05)
	# Into BH 405 at 12:20 on Wednesday 2 Dec 2026.
	Clock.set_local("2026-12-02T12:20")
	main.interiors.set_inside(true)
	_place(Vector3(64.0, 13.1, -79.0), PI / 2.0)
	await _wait(1.5)
	_note("in BH 405 (room_here=%s)" % school.room_here, school.room_here == "BH 405")
	await _snap("03_next_class_in_room")
	await _wait(13.5)
	var r = school.model.st.rec.get("CHM 151")
	_note("CHM 151 attended on time, homework set", r != null and r.on == 1 and r.hwDue == 1)
	await _snap("04_attended_toast")
	school.act("week")
	await _wait(0.6)
	await _snap("05_week_and_grades")
	school.act("week")
	# Homework: outside the Michael Schwartz Library (the old game counted standing at it).
	main.interiors.set_inside(false)
	var lib := _name_point("Michael Schwartz Library")
	_place(Vector3(lib.x, 0.3, lib.y), 0.0)
	await _wait(12.0)
	r = school.model.st.rec.get("CHM 151")
	_note("homework done at the library (building=%s)" % school._where.get("building", ""), r != null and r.hwDone == 1)
	await _snap("06_homework_done")
	# Senate: Monday 7 Dec 2026, 6:58 pm, at the Student Center.
	Clock.set_local("2026-12-07T18:58")
	# The Ballroom is built now (in_SC_hall rooms meta), so the senate counts only inside it: stand in the room.
	var sc := _name_point("Student Center")
	_place(Vector3(sc.x, 0.3, sc.y), 0.0)
	var t1 := Time.get_ticks_msec()
	while not main.streamer.loaded.has("in_SC_hall") and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	if main.streamer.loaded.has("in_SC_hall"):
		for rm in main.streamer.loaded["in_SC_hall"].get_meta("rooms", []):
			if rm.num == "SC Ballroom":
				var c := Vector2.ZERO
				for v in rm.poly:
					c += v
				c /= rm.poly.size()
				main.interiors.set_inside(true)
				_place(Vector3(c.x, float(rm.y0) + 0.3, c.y), 0.0)
	await _wait(1.0)
	await _snap("07_senate_next")
	await _wait(13.0)
	_note("senate attended (sga=%d)" % int(school.model.st.sga), int(school.model.st.sga) == 1)
	await _snap("08_senate_attended")
	school.act("toggle")
	await _wait(0.6)
	_note("panel folded", not school.ui.panel.visible and school.ui.mini.visible)
	await _snap("09_folded")
	school.act("toggle")
	print("TOUR school done: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## A point just outside the named building whose OSM name contains this text, where the HUD names that building.
func _name_point(text: String) -> Vector2:
	for n in main.streamer.manifest.names:
		if String(n.n).contains(text):
			var ring: Array = n.ring
			var c := Vector2.ZERO
			for q in ring:
				c += Vector2(q[0], q[1])
			c /= ring.size()
			for q in ring:
				var a := Vector2(q[0], q[1])
				var t := a + (a - c).normalized() * 3.0
				player.global_position = Vector3(t.x, 0.3, t.y)
				if String(main._nearest_name()).contains(text):
					return t
	return Vector2.ZERO


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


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
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	print("SHOT ", path)
