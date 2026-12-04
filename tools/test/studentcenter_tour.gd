extends Node
## A walk through the Student Center (tools/interiors/student_center.gd, chunk in_SC_hall) for tests and screenshots:
##   1. from Euclid Avenue in through the Innerlink access door (walked, no teleport) into the atrium;
##   2. push a loose chair in the atrium (scripts/features/sc_physics.gd);
##   3. the atrium elevator up to floor 2 (4.6 m), the Innerlink level; north into the Innerlink corridor (in_SC)
##      through the opening scripts/features/sc_join.gd cuts, and back;
##   4. the Viking Marketplace, Viking Express, retail dining and SGA (floor 2), open at 2 pm and shut at 3 am
##      (scripts/features/dining.gd, data/hours.json);
##   5. the elevator to floor 3, the Center for Campus Engagement (SC 343) and the floor 3 lounge;
##   6. the core stair from floor 2 down to floor 1.
##   godot --path . --resolution 1280x720 -- --tour=all --tour-script=res://tools/test/studentcenter_tour.gd \
##         --tour-out=shots/studentcenter --time=2026-12-03T14:00
## Prints TOUR lines and writes <out>/tour_log.txt.

var main: Node
var which := "all"
var out_dir := "shots/studentcenter"
var player: CharacterBody3D
var interiors: Node
var _log: Array = []
var _fails := 0
var root: Node3D

const ID := "in_SC_hall"
const O := Vector2(-50.7, 7.3)
const FY := [0.0, 4.6, 9.2]
var U := Vector2(30.0, -3.8).normalized()
var V := Vector2(3.8, 30.0).normalized()


func W(a: float, b: float) -> Vector2:
	return O + U * a + V * b


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	Clock.set_local("2026-12-03T14:00")
	var c := W(30.0, 40.0)
	_place(Vector3(c.x, 60.0, c.y), 0.0)
	player.frozen = true
	var t0 := Time.get_ticks_msec()
	while not (main.streamer.loaded.has(ID) and main.streamer.loaded.has("in_SC")) and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	player.frozen = false
	_note("chunks in_SC_hall and in_SC loaded", main.streamer.loaded.has(ID) and main.streamer.loaded.has("in_SC"))
	if not main.streamer.loaded.has(ID):
		return _end()
	root = main.streamer.loaded[ID]
	if which == "walls":
		await _who_walls()
		return _end()
	await _entrance()
	await _push()
	await _floor2()
	await _dining_hours()
	await _floor3()
	await _stair_down()
	_end()


func _end() -> void:
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_log.txt" % out_dir), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit()


# 1. Euclid Avenue: from the pavement, in through the door, through the vestibule into the atrium.
func _entrance() -> void:
	var e: Dictionary = root.get_meta("entrances")[0]
	var wall := Vector2(e.portal.x, e.portal.y)
	var dir := Vector2(e.portal.z, e.portal.w).normalized()       # outwards
	var out := wall + dir * 2.5
	_place(Vector3(out.x, 0.3, out.y), atan2(dir.x, dir.y))
	await _wait(1.5)
	_note("Euclid Avenue: on the pavement outside the Innerlink door", not interiors.inside)
	await _snap("entrance_outside")
	await _walk([wall - dir * 1.0])
	_note("walked in through the Euclid door (collision switched)", interiors.inside)
	await _walk([wall - dir * 4.0], 1.4, atan2(dir.x, dir.y))
	await _snap("entrance")
	await _walk([W(30.0, 52.0), W(30.0, 44.0)])
	var z: Dictionary = interiors._zone(player.global_position)
	_note("in the atrium on floor 1: %s" % String(z.get("text", "")).left(60), absf(player.global_position.y) < 0.3)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 75.0
	var eye := W(31.0, 50.0)
	var look := W(41.0, 20.0)
	cam.look_at_from_position(Vector3(eye.x, 1.7, eye.y), Vector3(look.x, 7.0, look.y))
	cam.current = true
	await _snap("atrium")
	var eye2 := W(33.0, 47.0)
	var look2 := W(42.0, 24.0)
	cam.look_at_from_position(Vector3(eye2.x, 6.4, eye2.y), Vector3(look2.x, 1.0, look2.y))
	await _snap("atrium_from_floor2")
	cam.queue_free()
	player.cam.current = true


# 2. Push a loose chair in the atrium.
func _push() -> void:
	var phys: Node = main.features.get("sc_physics")
	if phys == null:
		_note("sc_physics module loaded", false)
		return
	var b: Node3D = root.get_node("Loose2")
	var p := Vector2(b.global_position.x, b.global_position.z)
	var away := (Vector2(player.global_position.x, player.global_position.z) - p).normalized()
	await _walk([p + away * 2.5])
	await _wait(0.6)
	await _walk([p - away * 1.5], 1.6)
	await _wait(1.0)
	var m: Array = phys.moved()
	var most := 0.0
	for d in m:
		most = maxf(most, d)
	_note("pushed a loose chair in the atrium (moved %.2f m)" % most, most > 0.1)
	await _snap("atrium_pushed")


# 3. The atrium elevator to floor 2, then north into the Innerlink corridor through the join.
func _floor2() -> void:
	await _lift_to(1)
	_note("elevator to floor 2, the Innerlink level (4.6 m)", absf(player.global_position.y - 4.6) < 0.3)
	await _walk([W(33.0, 16.0), W(33.0, 11.0)])
	await _snap("join_from_sc")
	await _walk([W(33.0, 4.6)])
	var z: Dictionary = interiors._zone(player.global_position)
	_note("through the join into the Innerlink corridor: %s" % String(z.get("text", "")).left(50), absf(player.global_position.y - 4.6) < 0.3 and Vector2(player.global_position.x, player.global_position.z).distance_to(W(33.0, 4.6)) < 0.5)
	player.yaw = _yaw_to(W(33.0, 20.0))
	await _wait(0.6)
	await _snap("join_from_corridor")
	await _walk([W(33.0, 12.0)])
	# The dining hall, SGA, retail: placed with the camera for shots (the floor's own walls are not the subject).
	await _dining_shot()
	for r in [["SC Viking Express", "viking_express"], ["SC SGA", "sga"], ["SC Retail Dining", "retail"], ["SC Lounge 2", "lounge2"]]:
		await _room_shot(r[0], r[1])


func _room_shot(num: String, shot: String) -> void:
	for m in root.get_meta("rooms"):
		if m.num != num:
			continue
		var poly: PackedVector2Array = m.poly
		var c := Vector2.ZERO
		for q in poly:
			c += q
		c /= poly.size()
		var far := poly[0]
		for q in poly:
			if q.distance_to(c) > far.distance_to(c):
				far = q
		var eye := far + (c - far) * 0.3
		_place(Vector3(eye.x, float(m.y0) + 0.2, eye.y), _yaw_to(c))
		await _wait(0.8)
		var z: Dictionary = interiors._zone(player.global_position)
		_note("%s: zone says %s" % [num, String(z.get("text", "")).left(70)], interiors.inside and String(z.get("text", "")) != "")
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.fov = 75.0
		cam.look_at_from_position(Vector3(eye.x, float(m.y0) + 2.1, eye.y), Vector3(c.x, float(m.y0) + 1.0, c.y))
		cam.current = true
		await _snap(shot)
		cam.queue_free()
		player.cam.current = true
		return
	_note("%s: room meta" % num, false)


## The Viking Marketplace from inside the dining room, looking back at its serving counters.
func _dining_shot() -> void:
	var e := W(5.0, 24.0)                 # local (a, b): the stations face west along a = 15, b 22-42
	var t := W(15.0, 31.0)
	_place(Vector3(e.x, 4.8, e.y), 0.0)
	await _wait(0.6)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 75.0
	cam.look_at_from_position(Vector3(e.x, 6.6, e.y), Vector3(t.x, 5.6, t.y))
	cam.current = true
	await _snap("dining")
	# The hall's ceiling is closed (raised to 8.8 m with a solid top and a bulkhead round it): from several eyes,
	# high ones too and looking straight up, no floor-3 furniture (maroon banquet chairs, dark seats) shows.
	var views := [
		["dining_up", W(8.0, 30.0), 6.0, W(8.05, 30.0), 9.5],
		["dining_up_south", W(6.0, 44.0), 6.4, W(6.0, 40.0), 9.2],
		["dining_high_ne", W(13.0, 16.0), 8.0, W(3.0, 44.0), 5.0],
		["dining_high_sw", W(4.0, 45.0), 8.0, W(14.0, 15.0), 6.5],
	]
	for v in views:
		var e2: Vector2 = v[1]
		var t2: Vector2 = v[3]
		cam.look_at_from_position(Vector3(e2.x, v[2], e2.y), Vector3(t2.x, v[4], t2.y), Vector3(U.x, 0, U.y) if absf(v[4] - v[2]) > 3.0 else Vector3.UP)
		await _snap(v[0])
		var img := get_viewport().get_texture().get_image()
		var top := 0
		var n := 0
		for yy in range(0, img.get_height() / 2, 6):
			for xx in range(0, img.get_width(), 6):
				var px := img.get_pixel(xx, yy)
				n += 1
				if px.r > px.g + 0.15 and px.r > px.b + 0.15:      # maroon banquet chairs on floor 3
					top += 1
		_note("Marketplace ceiling closed (%s): %.2f %% maroon in the upper half" % [v[0], 100.0 * top / maxf(n, 1)], top <= n / 200)
	cam.queue_free()
	player.cam.current = true


# 4. Dining at its hours: open at 2 pm Thursday, shut at 3 am.
func _dining_hours() -> void:
	var dn: Node = main.features.get("dining")
	if dn == null:
		_note("dining module loaded", false)
		return
	for k in ["viking_marketplace", "viking_express", "starbucks", "chick_fil_a"]:
		_note("2 pm Thu (%s): %s serving" % [Clock.local_string(), k], dn.serving(k))
	var mp: Dictionary = {}
	for d in root.get_meta("dining"):
		if d.key == "viking_marketplace":
			mp = d
	var at: Vector3 = mp.at
	_place(at + Vector3(0, 0.2, 0) + Vector3(V.x, 0, V.y) * 3.0, _yaw_to(Vector2(at.x, at.z)))
	await _wait(1.5)
	_note("Marketplace HUD: %s" % dn._hud.text, dn._hud.visible)
	await _snap("dining_counter_open")
	Clock.set_local("2026-12-04T03:00")
	await _wait(1.5)
	for k in ["viking_marketplace", "viking_express", "starbucks", "chick_fil_a"]:
		_note("3 am Fri (%s): %s shut" % [Clock.local_string(), k], not dn.serving(k))
	_note("Marketplace HUD: %s" % dn._hud.text, dn._hud.visible and dn._hud.text.contains("Closed"))
	await _snap("dining_counter_closed")
	Clock.set_local("2026-12-03T14:00")
	await _wait(1.2)


# 5. The elevator to floor 3.
func _floor3() -> void:
	var c := W(33.0, 22.0)
	_place(Vector3(c.x, 4.8, c.y), 0.0)
	await _wait(0.5)
	await _lift_to(2)
	_note("elevator to floor 3 (9.2 m)", absf(player.global_position.y - 9.2) < 0.3)
	await _snap("floor3_lift")
	await _room_shot("SC 343", "sc343")
	await _room_shot("SC Lounge 3", "lounge3")
	await _room_shot("SC Ballroom", "ballroom")


# 6. Down the core stair from floor 2 to floor 1 (door on its east wall at b = 20). Down: the west
## flight (a 24.5-26.5) north to the mid landing (2.3 m), then the east flight south to floor 1.
func _stair_down() -> void:
	var s := W(30.0, 20.0)
	_place(Vector3(s.x, 4.8, s.y), _yaw_to(W(27.5, 20.0)))
	await _wait(0.8)
	await _walk([W(27.5, 20.0), W(25.5, 20.0), W(25.5, 17.0), W(25.5, 14.8)], 1.4)
	_note("stair: mid landing (2.3 m)", absf(player.global_position.y - 2.3) < 0.4)
	await _snap("stair")
	await _walk([W(27.5, 14.8), W(27.5, 20.0), W(30.0, 20.0)], 1.4)
	_note("down the stair to floor 1", absf(player.global_position.y) < 0.3)


## --tour=walls: which loaded meshes still have faces on the join line (debugging the join).
func _who_walls() -> void:
	var c := W(33.0, 4.6)
	_place(Vector3(c.x, 4.8, c.y), 0.0)
	await _wait(3.0)
	var j: Dictionary = root.get_meta("join")
	var a: Vector2 = j.segs[0][0]
	var b: Vector2 = j.segs[0][1]
	var u := (b - a).normalized()
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is MeshInstance3D) or n.mesh == null or not n.is_visible_in_tree():
			continue
		var xf: Transform3D = n.global_transform
		var hits := 0
		for si in n.mesh.get_surface_count():
			var arr = n.mesh.surface_get_arrays(si)
			if arr == null or arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			for p in arr[Mesh.ARRAY_VERTEX]:
				var w: Vector3 = xf * p
				if w.y > 5.0 and w.y < 7.5:
					var t := (Vector2(w.x, w.z) - a).dot(u)
					if t > 5.0 and t < a.distance_to(b) - 5.0 and absf((Vector2(w.x, w.z) - a).cross(u)) < 0.4:
						hits += 1
		if hits > 0:
			_note("mesh on the join line: %s (%d vertices)" % [main.get_path_to(n), hits], true)


func _lift_to(stop: int) -> void:
	var lift: Node3D = root.get_node("Lift_SC0")
	var land := lift.transform * Vector3(-2.3, 0, 0)
	var car := lift.transform * Vector3(0, 0, 0)
	var y := player.global_position.y
	if y < 1.0:                                                # floor 1: round the glass shaft from the atrium
		await _walk([W(41.0, 23.5), W(34.0, 23.5)])
	await _walk([Vector2(land.x, land.z)])
	await _wait(0.4)
	_note("at the atrium elevator landing (%.1f m)" % y, interiors._lift == lift and interiors._lift_floor >= 0)
	interiors._use()
	await _until(func(): return lift.at == interiors._lift_floor and lift.state == "open", 40.0)
	await _walk([Vector2(car.x, car.z)], 1.4)
	await _wait(0.5)
	_note("in the elevator car", interiors._lift == lift and interiors._lift_floor < 0)
	interiors.ride(stop)
	await _until(func(): return lift.at == stop and lift.state == "open", 40.0)
	await _walk([Vector2(land.x, land.z)], 1.4)


func _yaw_to(q: Vector2) -> float:
	var d := q - Vector2(player.global_position.x, player.global_position.z)
	return atan2(-d.x, -d.y)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


func _note(what: String, ok: bool) -> void:
	var p := player.global_position
	var line := "TOUR %-4s %s  at (%.1f, %.2f, %.1f)  t=%.1fs" % ["ok" if ok else "FAIL", what, p.x, p.y, p.z, Time.get_ticks_msec() / 1000.0]
	if not ok:
		_fails += 1
	_log.append(line)
	print(line)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(f: Callable, timeout: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < timeout * 1000.0:
		await get_tree().physics_frame


func _walk(pts: Array, speed := 2.0, yaw = null) -> void:
	for q in pts:
		var t0 := Time.get_ticks_msec()
		var stuck := false
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.15:
				break
			if Time.get_ticks_msec() - t0 > 15000:
				stuck = true
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = yaw if yaw != null else atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		if stuck:
			_note("stuck walking to (%.1f, %.1f)" % [q.x, q.y], false)
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)
