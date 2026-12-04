extends Node
## A walk to one timetabled room in each of the last three class buildings (tools/interiors/class_buildings.gd:
## Physical Education PE, Health Sciences HS, Rhodes Tower RT), plus the room count. Driven like the keys would
## (player.drive), with the same helpers as tools/test/classbuildings_tour.gd.
##   PE: from the pavement in through the street door, the floor 1 corridor, the elevator down to the lower level,
##       along it into PE 59 (in session Thursday 2 pm), its students; then placed in PE 211 (the photographed lab).
##   HS: in through the street door, along floor 1 into HS 114 (in session Thursday 2 pm), its students; the elevator
##       down to the lower level.
##   RT: in through the library's street door, across its floor 1 to the tower core, up the first stair flight and
##       back (the doorway cut into the library's wall), the elevator to floor 15, along it into RT 1501 (in session
##       Thursday 10:30 am), its students.
##   count: every rooms-meta entry in every interior chunk of the manifest, matched against the timetable's rooms
##       (data/courses.json) plus UR 254 and LB 202 (CSU's room table): built when a chunk has a room with that
##       number whose seats (chairs) equal the room's seat count.
##   godot --path . --resolution 1280x720 --always-on-top -- --tour=PE --tour-script=res://tools/test/cb_rooms_tour.gd \
##         --tour-out=shots/rooms_fix --time=2026-12-03T14:00
## (RT with --time=2026-12-03T10:30; count with any time.) Prints TOUR lines; writes <out>/tour_<which>_log.txt.

var main: Node
var which := "PE"
var out_dir := "shots/rooms_fix"
var player: CharacterBody3D
var interiors: Node
var _log: Array = []
var _fails := 0
const EXTRA_ROOMS := {"UR 254": 80, "LB 202": 94}     # in CSU's 2020 room table, no Fall 2026 section (T2, T3)
const TABLE_SEATS := {"UR 241": 40}                # CSU's room table seat count used instead of the cap (T3)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	match which:
		"PE":
			await _pe()
		"HS":
			await _hs()
		"RT":
			await _rt()
		"count":
			_count()
		_:
			_note("unknown tour %s" % which, false)
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_%s_log.txt" % [out_dir, which]), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\nTOUR done, %d checks failed\n" % _fails)
	f.close()
	get_tree().quit()


# --- per building ---------------------------------------------------------------------------------------------------

func _load(id: String) -> Node3D:
	var c := {}
	for ch in main.streamer.manifest.chunks:
		if ch.id == id:
			c = ch
	if c.is_empty():
		_note("%s in the manifest" % id, false)
		return null
	if interiors.inside:
		interiors.set_inside(false)
	_place(Vector3(c.cx, 61.0, c.cz), 0.0)
	player.frozen = true
	var t0 := Time.get_ticks_msec()
	while not main.streamer.loaded.has(id) and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	player.frozen = false
	_note("%s loaded" % id, main.streamer.loaded.has(id))
	return main.streamer.loaded.get(id)


## From the pavement in through entrance e (walked), to p on the far side of the door.
func _walk_in(k: String, e: Dictionary, inner: Vector2) -> void:
	var dir := Vector2(e.portal.z, e.portal.w).normalized()          # outwards
	var wall := Vector2(e.portal.x, e.portal.y)
	var out := wall + dir * 2.4
	_place(Vector3(out.x, 0.3, out.y), atan2(dir.x, dir.y))
	await _wait(1.5)
	_note("%s: on the pavement outside the street door" % k, not interiors.inside)
	await _walk([wall - dir * 0.3, inner])
	_note("%s: walked in through the street door (hours key %s)" % [k, e.get("hours", "")], interiors.inside)


func _pe() -> void:
	var root := await _load("in_CB_PE")
	if root == null:
		return
	var cb: Dictionary = root.get_meta("cb")
	var end: Vector2 = cb.main[cb.door_end]
	var other: Vector2 = cb.main[1 - cb.door_end]
	var u := (other - end).normalized()
	await _walk_in("PE", root.get_meta("entrances")[0], end + u * 0.8)
	await _walk([end + u * 3.0], 1.4, atan2(-u.x, -u.y))
	await _snap("PE_corridor_floor1")
	var lift: Node3D = root.get_node("Core/Lift")
	await _ride("PE", cb, lift, 0)
	var r := _room(root, "PE 59")
	await _to_room("PE", cb, r, cb.main)
	await _room_checks("PE", root, r)
	# The photographed lab (PE1), placed: compare with the photo.
	var lab := _room(root, "PE 211")
	if not lab.is_empty():
		interiors._last_floor = Vector3.INF
		var din: Vector2 = lab.door_in
		_place(Vector3(din.x, float(lab.y0) + 0.8, din.y), 0.0)
		await _wait(1.5)
		_note("PE: placed in PE 211, floor 2 (%d seats, kind %s)" % [lab.seats, lab.kind], String(interiors._zone(player.global_position).get("text", "")).begins_with("PE 211"))
		await _wide("PE", lab)


func _hs() -> void:
	var root := await _load("in_CB_HS")
	if root == null:
		return
	var cb: Dictionary = root.get_meta("cb")
	var end: Vector2 = cb.main[cb.door_end]
	var other: Vector2 = cb.main[1 - cb.door_end]
	var u := (other - end).normalized()
	# Outside, 9 m out from the street door, looking back at it (the outdoor block is build_world's).
	var e0: Dictionary = root.get_meta("entrances")[0]
	var od := Vector2(e0.portal.z, e0.portal.w).normalized()
	var op := Vector2(e0.portal.x, e0.portal.y) + od * 9.0
	_place(Vector3(op.x, 0.3, op.y), atan2(od.x, od.y))
	await _wait(2.0)
	_note("HS: outside the street door at (%.1f, %.1f), facing %s" % [e0.portal.x, e0.portal.y, "west" if od.x > 0.0 else "east"], not interiors.inside)
	await _snap("HS_street_door_outside")
	await _walk_in("HS", e0, end + u * 0.8)
	await _walk([end + u * 3.0], 1.4, atan2(-u.x, -u.y))
	await _snap("HS_corridor_floor1")
	var r := _room(root, "HS 114")
	await _to_room("HS", cb, r, cb.main)
	await _room_checks("HS", root, r)
	await _walk([r.door_in, r.door_out])
	var lift: Node3D = root.get_node("Core/Lift")
	await _ride("HS", cb, lift, 0)
	var p := Vector2(player.global_position.x, player.global_position.z)
	var on := Geometry2D.get_closest_point_to_segment(p, cb.main[0], cb.main[1])
	await _walk([on], 1.4)
	var far: Vector2 = cb.main[0] if on.distance_to(cb.main[0]) > on.distance_to(cb.main[1]) else cb.main[1]
	player.yaw = atan2(-(far.x - on.x), -(far.y - on.y))
	await _snap("HS_lower_level")


func _rt() -> void:
	var lib := await _load("in_LB_MSL")
	var root := await _load("in_CB_RT")
	if root == null or lib == null:
		return
	await _wait(1.0)
	var cb: Dictionary = root.get_meta("cb")
	var j: Dictionary = root.get_meta("il_joins")
	_note("RT: %d doorways to cut in %s" % [(j.spans as Array).size(), j.chunk], (j.spans as Array).size() == 2)
	var e: Dictionary = lib.get_meta("entrances")[0]
	var dir := Vector2(e.portal.z, e.portal.w).normalized()
	var wall := Vector2(e.portal.x, e.portal.y)
	await _walk_in("RT (library door)", e, wall - dir * 4.0)
	# Across the library's floor 1 to the tower core: the stair door on its east face.
	var st: Dictionary = cb.stair
	var sf: Transform3D = st.frame
	var L: float = st.len
	var W: float = st.w
	var S := func(x: float, z: float) -> Vector2:
		var p := sf * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var at_door: Vector2 = S.call(L - st.land / 2.0, -st.gap - 1.2)
	await _walk([wall - dir * 17.0, at_door + (at_door - S.call(L - st.land / 2.0, 0.0)).normalized() * 1.5, at_door], 1.6)
	var look: Vector2 = S.call(L - st.land / 2.0, 1.0)
	player.yaw = atan2(-(look.x - at_door.x), -(look.y - at_door.y))
	await _snap("RT_floor1_tower_doors")
	# Up the first flight and back: the doorway through the library's wall must let the player in.
	var xs: float = L - st.land
	var xe: float = st.mid
	await _walk([S.call(L - st.land / 2.0, 0.6), S.call(L - st.land / 2.0, W * 0.75)], 1.4)
	_note("RT: through the cut doorway onto the floor 1 stair landing", absf(player.global_position.y) < 0.3 and Geometry2D.is_point_in_polygon(Vector2(player.global_position.x, player.global_position.z), PackedVector2Array([S.call(0, 0), S.call(L, 0), S.call(L, W), S.call(0, W)])))
	await _walk([S.call(xs - 0.3, W * 0.75), S.call(xe * 0.5, W * 0.75)], 1.4)
	_note("RT: up the first flight to the mid landing (%.2f m)" % (float(cb.y[2]) / 2.0), absf(player.global_position.y - float(cb.y[2]) / 2.0) < 0.35)
	await _walk([S.call(xs - 0.3, W * 0.75), S.call(L - st.land / 2.0, W * 0.75), S.call(L - st.land / 2.0, 0.6), at_door], 1.4)
	_note("RT: back down on the library floor", absf(player.global_position.y) < 0.3)
	# The elevator (doors on the core's south face) to floor 15.
	var lift: Node3D = root.get_node("Core/Lift")
	var lfr: Transform3D = cb.lift.frame
	var c2 := float(cb.lift.size) / 2.0
	var landing := Vector2((lfr * Vector3(c2, 0, -1.3)).x, (lfr * Vector3(c2, 0, -1.3)).z)
	var corner := at_door + (landing - at_door).project(Vector2(sf.basis.x.x, sf.basis.x.z).normalized())
	await _walk([corner, landing], 1.6)
	var ld := Vector2((lfr * Vector3(c2, 0, 0.0)).x, (lfr * Vector3(c2, 0, 0.0)).z)
	player.yaw = atan2(-(ld.x - landing.x), -(ld.y - landing.y))
	await _snap("RT_floor1_elevator")
	var top := (lift.stops as PackedFloat32Array).size() - 1
	await _ride("RT", cb, lift, top, landing)
	var r := _room(root, "RT 1501")
	var spur: Array = cb.spur
	var sp := Geometry2D.get_closest_point_to_segment(landing, spur[0], spur[1])
	await _walk([sp], 1.6)
	player.yaw = atan2(-(spur[0].x - sp.x), -(spur[0].y - sp.y))
	await _snap("RT_floor15_corridor")
	await _to_room("RT", cb, r, spur)
	await _room_checks("RT", root, r)


# --- shared steps --------------------------------------------------------------------------------------------------

func _room(root: Node, num: String) -> Dictionary:
	for r in root.get_meta("rooms"):
		if r.num == num:
			return r
	_note("room %s in the chunk's rooms meta" % num, false)
	return {}


## The elevator: from its landing on this floor (walked to), in, to stop i, out onto the landing.
func _ride(k: String, cb: Dictionary, lift: Node3D, i: int, landing = null) -> void:
	var lfr: Transform3D = cb.lift.frame
	var c2 := float(cb.lift.size) / 2.0
	var Lp := func(x: float, z: float) -> Vector2:
		var p := lfr * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	if landing == null:
		await _walk([Geometry2D.get_closest_point_to_segment(Lp.call(c2, -1.2), cb.main[0], cb.main[1]), Lp.call(c2, -1.2)])
	_note("%s: at the elevator landing" % k, interiors._lift == lift and interiors._lift_floor >= 0)
	interiors._use()
	await _until(func(): return lift.at == interiors._lift_floor and lift.state == "open", 40.0)
	await _walk([Lp.call(c2, c2)], 1.4)
	await _wait(0.5)
	_note("%s: in the car (stops %s)" % [k, ", ".join(lift.names)], interiors._lift == lift and interiors._lift_floor < 0)
	interiors.ride(i)
	await _until(func(): return lift.at == i and lift.state == "open", 60.0)
	var want: float = lift.stops[i]
	_note("%s: elevator to %s (%.2f m)" % [k, lift.names[i], want], absf(player.global_position.y - want) < 0.3)
	await _walk([Lp.call(c2, -1.2)], 1.4)


## Along corridor line seg to the room's door and in, to its back aisle; the zone must name the room.
func _to_room(k: String, cb: Dictionary, r: Dictionary, seg: Array) -> void:
	if r.is_empty():
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	var path := [Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])]
	var on := Geometry2D.get_closest_point_to_segment(r.door_out, seg[0], seg[1])
	if on.distance_to(r.door_out) > 2.5 and seg != cb.main:
		# The room is off the main corridor: along the spur to the main corridor first.
		var j := Geometry2D.get_closest_point_to_segment(seg[1], cb.main[0], cb.main[1])
		path.append(j)
		on = Geometry2D.get_closest_point_to_segment(r.door_out, cb.main[0], cb.main[1])
	path.append_array([on, r.door_out])
	await _walk(path, 1.8)
	var din: Vector2 = r.door_in
	var aisle: Vector2 = din + (din - Vector2(r.door_out)).normalized() * 0.7
	await _walk([din, aisle])
	await _wait(0.5)
	var z: Dictionary = interiors._zone(player.global_position)
	_note("%s: walked into %s, floor %s (%d seats)" % [k, r.num, str(r.floor), r.seats], String(z.get("text", "")).begins_with(String(r.num)))


## Seats are chairs, and the crowd module fills the room while its class meets.
func _room_checks(k: String, root: Node, r: Dictionary) -> void:
	if r.is_empty():
		return
	var cr = main.features.get("crowds")
	var ind = cr.indoor if cr else null
	if ind == null:
		_note("%s: crowds feature on" % k, false)
		await _snap("%s_classroom_%s" % [k, String(r.num).replace(" ", "")])
		return
	# Look out of the door while the students come in (they are seated only where the camera cannot see).
	var din: Vector2 = r.door_in
	var dout: Vector2 = r.door_out
	player.yaw = atan2(-(dout.x - din.x), -(dout.y - din.y))
	var room := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		var s = ind.sites.get(root.name)
		if s:
			for x in s.rooms:
				if x.num == r.num:
					room = x
		if not room.is_empty() and room.target > 0 and room.ids.size() >= mini(room.target, 3):
			break
		await _wait(0.5)
	var s0 = ind.sites.get(root.name)
	if room.is_empty() or room.seats.size() != int(r.seats):
		print("DEBUG site %s: %s rooms %s; sessions %s" % [root.name, s0 != null, s0.rooms.map(func(x): return [x.num, x.seats.size(), x.fy]) if s0 else [], ind._sessions.keys().slice(0, 40)])
	_note("%s: %s has %d chairs for %d seats" % [k, r.num, room.get("seats", []).size(), r.seats], not room.is_empty() and room.seats.size() == int(r.seats))
	var sess = room.get("session")
	_note("%s: %s in session (%s), crowd target %d, seated %d, teacher %s" % [k, r.num, str(sess).substr(0, 80) if sess is Dictionary else "none",
		int(room.get("target", 0)), (room.get("ids", {}) as Dictionary).size(), room.get("teacher") != null],
		not room.is_empty() and int(room.target) > 0 and (room.ids as Dictionary).size() > 0)
	player.yaw += PI
	await _snap("%s_classroom_%s" % [k, String(r.num).replace(" ", "")])
	await _wide(k, r)


# --- the count -----------------------------------------------------------------------------------------------------

func _count() -> void:
	var want := {}
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/courses.json"))
	for row in c.rows:
		want[String(row[8])] = maxi(int(want.get(String(row[8]), 0)), int(row[5]))   # the largest section cap
	for k in EXTRA_ROOMS:
		want[k] = EXTRA_ROOMS[k]
	for k in TABLE_SEATS:
		want[k] = TABLE_SEATS[k]
	var have := {}                                    # room -> [chunk, seats]
	var chunks := 0
	for ch in main.streamer.manifest.chunks:
		if ch.kind != "interior":
			continue
		chunks += 1
		var ps: PackedScene = load(ch.path)
		var root := ps.instantiate()
		for r in root.get_meta("rooms", []):
			var n := String(r.num)
			if want.has(n):
				have[n] = [ch.id, int(r.seats)]
		root.free()
	var built := []
	var missing := []
	var off := []                                     # built, but with another seat count
	for n in want:
		if have.has(n):
			built.append(n)
			if int(have[n][1]) != int(want[n]):
				off.append("%s %d/%d" % [n, have[n][1], want[n]])
		else:
			missing.append(n)
	missing.sort()
	off.sort()
	_note("seat counts equal to the timetable's largest section cap (or CSU's room table): %d of %d (others: %s)" % [built.size() - off.size(), built.size(), off], true)
	var per := {}
	for n in built:
		per[have[n][0]] = int(per.get(have[n][0], 0)) + 1
	var keys := per.keys()
	keys.sort()
	for k in keys:
		_log.append("COUNT %s %d" % [k, per[k]])
	_note("timetabled rooms built: %d of %d (rooms meta in %d interior chunks; missing %s)" % [built.size(), want.size(), chunks, missing], missing.is_empty())


# --- helpers (as tools/test/classbuildings_tour.gd) -----------------------------------------------------------------

func _wide(k: String, r: Dictionary) -> void:
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 75.0
	var poly: PackedVector2Array = r.poly
	var cc := _centre(poly)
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
	var p := player.global_position if player else Vector3.ZERO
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
		var limit := 3000.0 + 1500.0 * Vector2(q.x - p0.x, q.y - p0.z).length() / speed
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
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)
