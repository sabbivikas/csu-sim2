extends Node
## Screenshots and checks for the crowds part (docs/parts/crowds.md). Run windowed, one scene per run:
##   godot --path . --resolution 1280x720 -- --tour=crossing --tour-script=res://tools/test/crowds_tour.gd \
##         --tour-out=shots/crowds --time=2026-12-03T12:25
## Scenes (--tour=):
##   euclid     a camera on Euclid Avenue's sidewalk by the Student Center (class change at 12:25)
##   crossing   waits until three or more walkers wait at one signal crossing, then looks at them
##   class      walks into the Berkman room with the biggest class meeting now and looks from the back
##   dining     the Viking Marketplace (Student Center floor 2), from a corner
##   night      outdoors on Euclid, wherever --time puts it
## Each prints CROWDTOUR lines (counts) and SHOT lines; exit status 0.

var main: Node
var which := "euclid"
var out_dir := "shots/crowds"
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	main.add_child(cam)
	match which:
		"euclid":
			_look(Vector3(24.0, 5.0, 122.0), Vector3(-18.0, 0.5, 99.0))
			await _wait(6.0)
			await _snap("euclid_class_change")
		"night":
			_look(Vector3(24.0, 5.0, 122.0), Vector3(-18.0, 0.5, 99.0))
			await _wait(6.0)
			await _snap("euclid_night")
		"crossing":
			await _crossing()
		"class":
			await _class()
		"dining":
			await _dining()
	print("CROWDTOUR ", JSON.stringify(main.features["crowds"].counts()))
	get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)
	cam.current = true


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name: String) -> void:
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path, " ", JSON.stringify(main.features["crowds"].counts()))


## Wait (up to 120 s) until at least three walkers wait within 4 m of each other at a crossing, then look there.
func _crossing() -> void:
	var od = main.features["crowds"].outdoor
	_look(Vector3(-20.0, 30.0, 140.0), Vector3(-30.0, 0.0, 100.0))
	var t0 := Time.get_ticks_msec()
	var best := Vector3.INF
	var best_n := 0
	while Time.get_ticks_msec() - t0 < 120000:
		await _wait(0.5)
		var waiting := []
		for w in od.walkers:
			if w.on and w.waiting:
				waiting.append(Vector3(w.x, 0.0, w.z))
		for p in waiting:
			var n := 0
			for q in waiting:
				if p.distance_to(q) < 4.0:
					n += 1
			if n > best_n:
				best_n = n
				best = p
		if best_n >= 3:
			break
	print("CROWDTOUR crossing: %d waiting together at %s after %.0f s" % [best_n, str(best), (Time.get_ticks_msec() - t0) / 1000.0])
	if best == Vector3.INF:
		return
	# Look at them from the far kerb, across the street they are waiting to cross.
	var g := _gate_near(od, Vector2(best.x, best.z))
	var across := (g - Vector2(best.x, best.z)).normalized() if g != Vector2.INF else Vector2(1, 0)
	var eye := Vector2(best.x, best.z) + across * 16.0 + Vector2(-across.y, across.x) * 4.0
	_look(Vector3(eye.x, 2.0, eye.y), best + Vector3(0, 1.0, 0))
	await _snap("crossing_waiting")


func _gate_near(od, p: Vector2) -> Vector2:
	var best := Vector2.INF
	for g in od.gates:
		for k in g.size() / 4:
			var c := Vector2(g[k * 4 + 2], g[k * 4 + 3])
			if c.distance_to(p) < best.distance_to(p):
				best = c
	return best


func _enter(p: Vector3, yaw: float) -> void:
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.player.yaw = yaw
	main.interiors.set_inside(true)


## The Berkman room with the biggest class meeting now: walk in, let it fill (camera on the ceiling, so seats fill
## out of sight as in play), then look from the back of the room at the teacher.
func _class() -> void:
	var ind = main.features["crowds"].indoor
	while not main.streamer.loaded.has("in_BH"):
		await get_tree().process_frame
	var bh: Node3D = main.streamer.loaded["in_BH"]
	var rooms: Array = bh.get_meta("rooms")
	_enter(Vector3(38.5, 0.1, -88.0), 0.0)
	cam.current = false
	await _wait(1.5)
	var pick = null
	var pick_cap := 0
	for r in rooms:
		var sess = ind._sessions.get(String(r.num).replace(" ", "").to_upper())
		if sess != null and r.kind == "classroom" and int(sess.cap) > pick_cap and int(sess.cap) <= int(r.seats) + 10:
			pick = r
			pick_cap = int(sess.cap)
	if pick == null:
		print("CROWDTOUR class: no Berkman room in session now")
		return
	var c := Vector2.ZERO
	for v in pick.poly:
		c += v
	c /= pick.poly.size()
	var y := float(pick.y0)
	_enter(Vector3(c.x, y + 0.1, c.y), 0.0)
	_look(Vector3(c.x, y + 2.5, c.y), Vector3(c.x + 0.01, y + 9.0, c.y))      # at the ceiling: seats out of view
	await _wait(5.0)
	var s: Dictionary = ind.sites.get("in_BH", {})
	var room = null
	for rr in s.get("rooms", []):
		if rr.num == pick.num:
			room = rr
	print("CROWDTOUR class: %s, %s, cap %d, seats %d, seated %d, teacher %s" % [pick.num, ind._sessions[String(pick.num).replace(" ", "").to_upper()].codes,
		pick_cap, pick.seats, room.ids.size() if room else -1, str(room != null and room.teacher != null)])
	if room and room.has("front"):
		var fr: Dictionary = room.front
		var back: Vector2 = fr.c - fr.f * 100.0
		# The farthest point of the room behind the class, a little in from the wall.
		var far := c
		for v in pick.poly:
			if (v - fr.c).dot(-fr.f) > (far - fr.c).dot(-fr.f):
				far = v
		var eye: Vector2 = far.lerp(c, 0.15)
		_look(Vector3(eye.x, y + 2.3, eye.y), Vector3(fr.c.x, y + 1.0, fr.c.y))
		var behind: Vector2 = eye - (fr.c - eye).normalized() * 0.6
		main.player.global_position = Vector3(behind.x, y + 0.1, behind.y)
	await _wait(1.0)
	await _snap("class_in_session")
	if room:
		var ind_crowd = ind.crowd
		var k := 0
		for i in room.ids:
			if k < 6:
				var pp: Dictionary = ind_crowd._people[room.ids[i]]
				print("CROWDTOUR seat ", i, " ", room.seats[i].pos, " -> ", pp.xf.origin, " ", pp.anim, " row ", pp.row)
			k += 1
		print("CROWDTOUR room ids ", room.ids.size(), " seats ", room.seats.size(), " target ", room.target)
		if main._args.has("class-front"):
			var fr2: Dictionary = room.front
			var e2: Vector2 = fr2.c + fr2.f * 0.3 + fr2.r * 1.5
			_look(Vector3(e2.x, y + 1.7, e2.y), Vector3(c.x, y + 0.6, c.y))
			await _snap("class_from_front")


func _dining() -> void:
	while not main.streamer.loaded.has("in_SC_hall"):
		await get_tree().process_frame
	var sc: Node3D = main.streamer.loaded["in_SC_hall"]
	var room = null
	for r in sc.get_meta("rooms"):
		if r.num == "SC Viking Marketplace":
			room = r
	var c := Vector2.ZERO
	for v in room.poly:
		c += v
	c /= room.poly.size()
	var y := float(room.y0)
	var start: Vector3 = room.get("door_hint", Vector3(-30.0, y + 0.1, 30.0))
	_enter(start, 0.0)
	_look(Vector3(start.x, y + 2.5, start.z), Vector3(start.x + 0.01, y + 9.0, start.z))
	await _wait(12.0)                         # the nav grid, the seats and the queues fill out of sight
	var ind = main.features["crowds"].indoor
	var s: Dictionary = ind.sites.get("in_SC_hall", {})
	var counter := Vector3(c.x, y, c.y)
	for rr in s.get("rooms", []):
		if rr.num == "SC Viking Marketplace" and not rr.places.is_empty():
			counter = rr.places[0].at
	# An eye on a walkable cell of this floor, 8 to 14 m from the counter, inside the hall.
	var eye := c
	var fl_cells: Dictionary = {}
	for k in s.get("floors", {}):
		if absf(s.floors[k].y - y) < 0.4:
			fl_cells = s.floors[k].fy
	var best_d := 0.0
	for cell in fl_cells:
		var q := Vector2((cell.x + 0.5) * 0.5, (cell.y + 0.5) * 0.5)
		var d := q.distance_to(Vector2(counter.x, counter.z))
		if d > 10.0 and d < 17.0 and d > best_d and Geometry2D.is_point_in_polygon(q, room.poly):
			best_d = d
			eye = q
	var away := (eye - Vector2(counter.x, counter.z)).normalized()
	var cam_at := eye + away * 0.5
	var tgt := Vector2(counter.x, counter.z).lerp(c, 0.3)
	_look(Vector3(cam_at.x, y + 3.4, cam_at.y), Vector3(tgt.x, y + 0.3, tgt.y))
	main.player.global_position = Vector3(eye.x + away.x * 1.2, y + 0.1, eye.y + away.y * 1.2)
	await _wait(4.0)
	await _snap("dining_" + str(main._args.get("tour-tag", "now")))
	for rr in s.get("rooms", []):
		if rr.kind in ["dining", "lounge"]:
			var pls := []
			for pl in rr.places:
				pls.append("%s open=%s slots=%d queue=%d" % [pl.key, pl.open, pl.slots.size(), pl.ids.size()])
			print("CROWDTOUR %s: fy %.2f seats %d target %d seated %d places %s" % [rr.num, rr.fy, rr.seats.size(), rr.target, rr.ids.size(), str(pls)])
	print("CROWDTOUR player ", main.player.global_position, " site fk ", s.get("fk"), " floors ", s.floors.keys())
