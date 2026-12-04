extends Node
## Screenshots of the day's rhythm indoors (docs/parts/crowds.md "Day and closing"). Run windowed, one scene per run:
##   godot --path . --resolution 1280x720 -- --tour=room --tour-script=res://tools/people/day_tour.gd \
##         --tour-out=shots/people_fix --time=2026-12-02T12:24
## Scenes (--tour=):
##   room       the biggest Berkman classroom whose class meets 12:30 to 13:45 on Wednesdays, from the front corner
##   corridor   the corridor outside that room, looking along it
##   seats      any room by name: --tour-room=CHUNK|ROOM (default the Student Center's Cafe Atrium lounge)
##   closing    the Viking Marketplace from 19:59: shots as it closes at 20:00 and while it empties
## Shots are named <scene>_<HHMM>.png from the game clock. Prints DAYTOUR count lines.

var main: Node
var which := "room"
var out_dir := "shots/people_fix"
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 4000.0
	main.add_child(cam)
	match which:
		"room", "corridor":
			await _room(which == "corridor")
		"seats":
			var spec := String(main._args.get("tour-room", "in_SC_hall|SC Cafe Atrium")).split("|")
			await _seats(spec[0], spec[1])
		"closing":
			await _closing()
	print("DAYTOUR ", JSON.stringify(main.features["crowds"].counts()))
	get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)
	cam.current = true


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _hhmm() -> String:
	var d := Clock.local_dict()
	return "%02d%02d" % [d.hour, d.minute]


func _snap(name: String) -> void:
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path, " ", Clock.local_string(), " ", JSON.stringify(main.features["crowds"].counts()))


func _enter(p: Vector3) -> void:
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.interiors.set_inside(true)


func _chunk(id: String) -> Node3D:
	while not main.streamer.loaded.has(id):
		await get_tree().process_frame
	return main.streamer.loaded[id]


func _site_room(id: String, num: String):
	var s: Dictionary = main.features["crowds"].indoor.sites.get(id, {})
	var best = null
	for rr in s.get("rooms", []):            # a name can appear twice (a room split by the bake): the fullest
		if rr.num == num and (best == null or rr.seats.size() > best.seats.size()):
			best = rr
	return best


## The Berkman classroom with the biggest class meeting 12:30-13:45 on Wednesday (fixed, so 12:17, 12:24 and 13:16
## show the same room before, as and during the class).
func _room(corridor: bool) -> void:
	var ind = main.features["crowds"].indoor
	var bh := await _chunk("in_BH")
	_enter(Vector3(38.5, 0.1, -88.0))
	cam.current = false
	await _wait(1.0)
	var model = ind._model()
	var pick = null
	var cap := 0
	var meets: Array = model.rooms_in_session(12.6, 3)
	for r in bh.get_meta("rooms"):
		for m in meets:
			if String(m.room).replace(" ", "") == String(r.num).replace(" ", "") and absf(float(m.start) - 12.5) < 0.01 \
					and r.kind == "classroom" and int(m.cap) > cap and int(m.cap) <= int(r.seats) + 10:
				pick = r
				cap = int(m.cap)
	if pick == null:
		print("DAYTOUR no Berkman room meets at 12:30 on Wednesday")
		return
	var c := Vector2.ZERO
	for v in pick.poly:
		c += v
	c /= pick.poly.size()
	var y := float(pick.y0)
	_enter(Vector3(c.x, y + 0.1, c.y))
	_look(Vector3(c.x, y + 2.5, c.y), Vector3(c.x + 0.01, y + 9.0, c.y))       # the ceiling: seats fill out of sight
	await _wait(6.0)
	var room = _site_room("in_BH", pick.num)
	if room == null:
		return
	if corridor and room.door_out != null:
		var d_out: Vector2 = room.door_out
		var n: Vector2 = (room.door_out - room.door_in).normalized()
		var axis := Vector2(-n.y, n.x)
		_enter(Vector3(d_out.x + n.x * 0.6, y + 0.1, d_out.y + n.y * 0.6))
		var eye := d_out + n * 0.9 - axis * 4.0
		_look(Vector3(eye.x, y + 2.2, eye.y), Vector3(d_out.x + axis.x * 14.0, y + 0.9, d_out.y + axis.y * 14.0))
		await _wait(20.0)
		await _snap("corridor_" + _hhmm())
		var st: Dictionary = ind.sites["in_BH"]
		var fl: Dictionary = st.floors[st.fk]
		print("DAYTOUR corridor floor %.1f area %.0f built %s walk cells %d, walkers on site %d" % [fl.y, fl.area, fl.astar != null,
			fl.walk.size(), ind._walkers.filter(func(w): return w.site == "in_BH").size()])
	else:
		var fr: Dictionary = room.front
		var e2: Vector2 = fr.c + fr.f * 0.3 + fr.r * (fr.half * 0.8)
		_look(Vector3(e2.x, y + 2.0, e2.y), Vector3(c.x, y + 0.5, c.y))
		await _wait(2.0)
		await _snap("room_" + _hhmm())
		print("DAYTOUR room %s cap %d seats %d target %d seated %d raised %d" % [pick.num, cap, room.seats.size(), room.target,
			room.ids.size(), int(room.get("raised", 0))])
		if main._args.has("tour-later"):            # 30 s on: who has walked in since
			await _wait(30.0)
			await _snap("room_" + _hhmm() + "_later")
			print("DAYTOUR room later: target %d seated %d" % [room.target, room.ids.size()])


## A room's seats from a corner (lounges, library study floors).
func _seats(id: String, num: String) -> void:
	var ch := await _chunk(id)
	var r = null
	for rr in ch.get_meta("rooms"):
		if rr.num == num:
			r = rr
	if r == null:
		print("DAYTOUR no room ", num)
		return
	var c := Vector2.ZERO
	for v in r.poly:
		c += v
	c /= r.poly.size()
	var y := float(r.y0)
	_enter(Vector3(c.x, y + 0.1, c.y))
	_look(Vector3(c.x, y + 2.5, c.y), Vector3(c.x + 0.01, y + 9.0, c.y))
	await _wait(8.0)
	# The corner farthest from the centre, a little in.
	var far: Vector2 = r.poly[0]
	for v in r.poly:
		if v.distance_to(c) > far.distance_to(c):
			far = v
	var eye: Vector2 = far.lerp(c, 0.2)
	_look(Vector3(eye.x, y + 2.6, eye.y), Vector3(c.x, y + 0.4, c.y))
	await _wait(2.0)
	var room = _site_room(id, num)
	await _snap("seats_" + num.to_snake_case() + "_" + _hhmm())
	if room:
		var st: Dictionary = main.features["crowds"].indoor.sites[id]
		print("DAYTOUR %s seats %d target %d seated %d (fy %.2f, site floor %s, open %s, hours key %s)" % [num, room.seats.size(),
			room.target, room.ids.size(), room.fy, st.fk, st.open, st.key])
		for rr in st.rooms:
			if not rr.ids.is_empty() or rr.target > 0:
				print("DAYTOUR   room %s kind %s target %d seated %d" % [rr.num, rr.kind, rr.target, rr.ids.size()])
		print("DAYTOUR   hall seats %d seated %d" % [st.hall.seats.size(), st.hall.ids.size()])


## The Marketplace as it closes (20:00 on weekdays, data/hours.json): queues break up, diners get up and walk out.
func _closing() -> void:
	var sc := await _chunk("in_SC_hall")
	var room = null
	for r in sc.get_meta("rooms"):
		if r.num == "SC Viking Marketplace":
			room = r
	var c := Vector2.ZERO
	for v in room.poly:
		c += v
	c /= room.poly.size()
	var y := float(room.y0)
	var start: Vector3 = room.get("door_hint", Vector3(c.x, y + 0.1, c.y))
	_enter(start)
	_look(Vector3(start.x, y + 2.5, start.z), Vector3(start.x + 0.01, y + 9.0, start.z))
	await _wait(12.0)
	var ind = main.features["crowds"].indoor
	var s: Dictionary = ind.sites.get("in_SC_hall", {})
	var counter := Vector3(c.x, y, c.y)
	var site_room = _site_room("in_SC_hall", "SC Viking Marketplace")
	if site_room and not site_room.places.is_empty():
		counter = site_room.places[0].at
	var eye := c
	var best_d := 0.0
	for k in s.get("floors", {}):
		if absf(s.floors[k].y - y) < 0.4:
			for cell in s.floors[k].fy:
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
	await _wait(3.0)
	await _snap("market_" + _hhmm() + "_open")
	_report(site_room)
	# Until 20:00:20, then two more shots as it empties.
	while Clock.local_dict().hour < 20 or (Clock.local_dict().minute == 0 and Clock.local_dict().second < 20):
		await _wait(1.0)
	await _snap("market_" + _hhmm() + "_closing")
	_report(site_room)
	await _wait(90.0)
	await _snap("market_" + _hhmm() + "_emptying")
	_report(site_room)
	await _wait(120.0)
	await _snap("market_" + _hhmm() + "_closed")
	_report(site_room)


func _report(r) -> void:
	if r == null:
		return
	var q := 0
	for pl in r.places:
		q += pl.ids.size()
	print("DAYTOUR marketplace %s: seated %d queued %d walkers %d" % [Clock.local_string(), r.ids.size(), q, main.features["crowds"].indoor._walkers.size()])
