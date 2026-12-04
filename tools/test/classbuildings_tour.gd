extends Node
## A walk through the class buildings (tools/interiors/class_buildings.gd) for tests and screenshots. For each
## building: from the pavement in through the street door (walked, no teleport), a look along the floor 1 corridor,
## into a classroom, then up the stair one floor and the elevator to the next stop (Innerlink buildings: to floor 2,
## 4.6 m). Every step is driven like the keys would (player.drive).
##   godot --path . --resolution 1280x720 -- --tour=all --tour-script=res://tools/test/classbuildings_tour.gd \
##         --tour-out=shots/classbuildings --time=2026-12-03T14:00
## --tour=UR,CH (some buildings) or all. Prints TOUR lines; writes <out>/tour_log.txt.

var main: Node
var which := "all"
var out_dir := "shots/classbuildings"
var player: CharacterBody3D
var interiors: Node
var _log: Array = []
var _fails := 0
const KEYS := ["UR", "BU", "LAW", "MU", "SR", "FH", "WH", "CH", "TA", "FM", "CM", "JH"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var keys: Array = KEYS if which == "all" else Array(which.split(","))
	for k in keys:
		await _building(k)
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_log.txt" % out_dir), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit()


func _building(k: String) -> void:
	var id := "in_CB_" + k
	var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/classbuildings.json"))
	var c: Dictionary = {}
	for ch in part.chunks:
		if ch.id == id:
			c = ch
	if interiors.inside:
		interiors.set_inside(false)
	_place(Vector3(c.cx, 1.0, c.cz) + Vector3(0, 60, 0), 0.0)       # above the building while it streams in
	player.frozen = true
	var t0 := Time.get_ticks_msec()
	while not main.streamer.loaded.has(id) and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	player.frozen = false
	if not main.streamer.loaded.has(id):
		_note("%s: chunk loaded" % k, false)
		return
	var root: Node3D = main.streamer.loaded[id]
	var cb: Dictionary = root.get_meta("cb")
	var e: Dictionary = root.get_meta("entrances")[0]
	var dir := Vector2(e.portal.z, e.portal.w).normalized()          # outwards
	var wall := Vector2(e.portal.x, e.portal.y)
	var end: Vector2 = cb.main[cb.door_end]
	var other: Vector2 = cb.main[1 - cb.door_end]
	var u := (other - end).normalized()
	# 1. From the pavement, in through the door.
	var out := wall + dir * 2.2
	_place(Vector3(out.x, 0.3, out.y), atan2(dir.x, dir.y))
	await _wait(1.2)
	_note("%s: on the pavement outside the street door" % k, not interiors.inside)
	await _walk([wall - dir * 0.3, end + u * 0.8])
	_note("%s: walked in (collision switched)" % k, interiors.inside)
	await _walk([end + u * 3.0], 1.4, atan2(-u.x, -u.y))
	await _wait(0.3)
	await _snap("%s_corridor" % k)
	# 2. Into a classroom on floor 1 (the largest there), with a wide view from its back corner.
	var rooms: Array = root.get_meta("rooms").filter(func(r): return r.floor == 1)
	if rooms.is_empty():
		rooms = root.get_meta("rooms").filter(func(r): return r.floor == cb.floors[0])
	rooms.sort_custom(func(a, b): return a.seats > b.seats)
	if not rooms.is_empty() and rooms[0].floor == 1:
		var r: Dictionary = rooms[0]
		var on := Geometry2D.get_closest_point_to_segment(r.door_out, cb.main[0], cb.main[1])
		var din2: Vector2 = r.door_in
		var aisle: Vector2 = din2 + (din2 - Vector2(r.door_out)).normalized() * 0.7     # the back aisle (the middle is chairs)
		await _walk([on, r.door_out, r.door_in, aisle])
		await _wait(0.5)
		var z: Dictionary = interiors._zone(player.global_position)
		_note("%s: in %s (%d seats)" % [k, r.num, r.seats], String(z.get("text", "")).begins_with(String(r.num)))
		await _snap("%s_classroom_%s" % [k, String(r.num).replace(" ", "")])
		await _wide(k, r)
		await _walk([din2, r.door_out])
	if not cb.has("stair"):
		return
	var upper := {}                              # no classroom on floor 1: the largest one above, visited at the end
	if rooms.is_empty() or rooms[0].floor != 1:
		var all: Array = root.get_meta("rooms").duplicate()
		all.sort_custom(func(a, b): return a.seats > b.seats)
		if not all.is_empty():
			upper = all[0]
	# 3. Up the stair one floor (from floor 1).
	var floors: Array = cb.floors
	var ys: Dictionary = cb.y
	var st: Dictionary = cb.stair
	var sf: Transform3D = st.frame
	var L: float = st.len
	var W: float = st.w
	var xs: float = L - st.land
	var xe: float = st.mid
	var S := func(x: float, z: float) -> Vector2:
		var p := sf * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var on2 := Geometry2D.get_closest_point_to_segment(S.call(L - st.land / 2.0, -st.gap - 0.8), cb.main[0], cb.main[1])
	await _walk([on2, S.call(L - st.land / 2.0, -st.gap - 0.8), S.call(L - st.land / 2.0, 0.6), S.call(L - st.land / 2.0, W * 0.75)])
	_note("%s: at the floor 1 stair landing" % k, absf(player.global_position.y - float(ys[1])) < 0.3)
	await _walk([S.call(xs - 0.3, W * 0.75), S.call(xe * 0.5, W * 0.75)], 1.4)
	var next_y := 0.0
	for f in ys:
		if int(f) == 2:
			next_y = float(ys[f])
	_note("%s: stair mid landing" % k, absf(player.global_position.y - next_y / 2.0) < 0.35)
	if floors.has(2):
		await _walk([S.call(xe * 0.5, W * 0.25), S.call(xs + 0.4, W * 0.25)], 1.4)
		await _snap("%s_stair" % k)
		await _walk([S.call(L - st.land / 2.0, W * 0.25), S.call(L - st.land / 2.0, -st.gap - 0.8)], 1.4)
		_note("%s: up the stair to floor 2 (%.1f m)" % [k, next_y], absf(player.global_position.y - next_y) < 0.3)
	else:
		# Floor 2 is not built (no classroom there): its stair door is shut. Look up the flight, then back down.
		await _snap("%s_stair" % k)
		await _walk([S.call(xs - 0.3, W * 0.75), S.call(L - st.land / 2.0, W * 0.75), S.call(L - st.land / 2.0, 0.6),
			S.call(L - st.land / 2.0, -st.gap - 0.8)], 1.4)
		_note("%s: back down the stair (floor 2 not built)" % k, absf(player.global_position.y - float(ys[1])) < 0.3)
	# 4. The elevator back down to floor 1 and up to its top stop.
	var lf: Dictionary = cb.lift
	var lfr: Transform3D = lf.frame
	var Lp := func(x: float, z: float) -> Vector2:
		var p := lfr * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var c2 := LIFT_C(lf)
	var lift: Node3D = root.get_node("Core/Lift")
	await _walk([Geometry2D.get_closest_point_to_segment(Lp.call(c2, -1.2), cb.main[0], cb.main[1]), Lp.call(c2, -1.2)])
	_note("%s: at the elevator landing" % k, interiors._lift == lift and interiors._lift_floor >= 0)
	interiors._use()
	await _until(func(): return lift.at == interiors._lift_floor and lift.state == "open", 40.0)
	await _walk([Lp.call(c2, c2)], 1.4)
	await _wait(0.5)
	_note("%s: in the car" % k, interiors._lift == lift and interiors._lift_floor < 0)
	var topi := floors.size() - 1
	interiors.ride(mini(topi, 3))
	await _until(func(): return lift.car.position.y > float(ys[floors[1]]) + 1.0 or lift.at == mini(topi, 3), 30.0)
	await _snap("%s_elevator_riding" % k)
	await _until(func(): return lift.at == mini(topi, 3) and lift.state == "open", 40.0)
	var want: float = lift.stops[mini(topi, 3)]
	_note("%s: elevator to stop %s (%.1f m)" % [k, lift.names[mini(topi, 3)], want], absf(player.global_position.y - want) < 0.3)
	await _walk([Lp.call(c2, -1.0)], 1.4)
	await _snap("%s_top_floor" % k)
	if not upper.is_empty():
		# Placed (not walked): the stair and the elevator are checked above.
		var uc := _centre(upper.poly)
		interiors._last_floor = Vector3.INF     # else its fall guard (6 m below the last floor) puts the player back
		_place(Vector3(uc.x, float(upper.y0) + 0.6, uc.y), 0.0)
		await _wait(1.0)
		var z: Dictionary = interiors._zone(player.global_position)
		_note("%s: placed in %s, floor %s (%d seats)" % [k, upper.num, upper.floor, upper.seats], String(z.get("text", "")).begins_with(String(upper.num)))
		await _snap("%s_classroom_%s" % [k, String(upper.num).replace(" ", "")])
		await _wide(k, upper)
	interiors.set_inside(false)


func _wide(k: String, r: Dictionary) -> void:
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 75.0
	var poly: PackedVector2Array = r.poly
	var cc := _centre(poly)
	# The corner of the back (door) end, looking at the board end.
	var din: Vector2 = r.door_in
	var corner := poly[0]
	for q in poly:
		if q.distance_to(din) < corner.distance_to(din):
			corner = q
	var eye := corner + (cc - corner).normalized() * 0.8
	var look := cc + (cc - din).normalized() * 3.0
	var y0: float = float(r.y0) + 0.5
	cam.look_at_from_position(Vector3(eye.x, y0 + 2.4, eye.y), Vector3(look.x, y0 + 0.9, look.y))
	cam.current = true
	await _snap("%s_classroom_%s_wide" % [k, String(r.num).replace(" ", "")])
	cam.queue_free()
	player.cam.current = true


static func LIFT_C(lf: Dictionary) -> float:
	return float(lf.size) / 2.0


func _centre(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q in p:
		c += q
	return c / p.size()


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
		var p0 := player.global_position
		var limit := 3000.0 + 1500.0 * Vector2(q.x - p0.x, q.y - p0.z).length() / speed     # 1.5 x the walk, plus 3 s
		var stuck := false
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.15:
				break
			if Time.get_ticks_msec() - t0 > limit:
				stuck = true
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = yaw if yaw != null else atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		if stuck:
			var hit := ""
			var col := player.get_last_slide_collision()
			if col:
				hit = " against %s" % str(col.get_collider())
			_note("stuck walking to (%.1f, %.1f)%s" % [q.x, q.y, hit], false)
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.5)
	# Not frame_post_draw: macOS stops drawing a hidden window and it never comes (as main.gd _bench).
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)
