extends Node
## People indoors (parity rows "Indoor walkers, seated students", "Teacher at the front of every class in session",
## Dining "Students queue, carry trays, sit and eat" / "Busier at meal times, empty when closed", Hours "people
## leave at closing"). Everything is read from the interior chunks' meta (the contract in tools/build_interiors.gd
## _save()), so every interior built now or later gets people without changes here:
##   zones    corridors, lobbies, links, lounges and the like ("walk zones", by their text) are walked;
##   rooms    [{num, poly, y0, y1, seats, kind}]: classrooms fill with students sitting on the room's own chairs
##            while a class meets (school module's rooms_in_session(), else the timetable by the clock), with a
##            teacher pacing at the front; dining rooms fill at meal times while their counters serve;
##   chairs   every chair, seat, sofa and bench copy the bake tools saved (scripts/world/instances.gd buffers):
##            people sit exactly on them, facing the way the chair faces (worked out from the chair's back);
##   dining   [{key, at, floor}]: a queue at each serving counter (Student Center);
##   entrances: where walkers head when the building closes.
## Navigation: per floor, a 0.5 m grid over the walk zones and open rooms. Each cell is checked once with rays against
## the interior collision (layer value 4): a ray down finds the floor (no floor: an atrium void), short rays across
## find walls, counters and furniture; chair and table copies block their footprint. AStarGrid2D finds paths; they
## are straightened where the line stays clear. The rays are spread over frames (RAYS per physics frame).
## Only the floor the player (or a fixed camera) is on, within RANGE of it, has people; they are added and removed
## only where the camera cannot see them (old innerlink.js rule), so nobody pops up in view.
## No physics bodies; one shared crowd (crowd_mm.gd, indoor lighting); teachers are Person nodes (they point and
## write on the board, which the crowd's baked poses do not have).

const Rules := preload("res://scripts/crowds/rules.gd")
const Staff := preload("res://scripts/wardrobe/staff.gd") # styles
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")

const C := 0.5                    # grid cell, metres
const RANGE := 45.0               # rooms within this of the focus get students
const WALK_RE := "(?i)corridor|concourse|lobby|lounge|link\\.|the link|gallery|atrium|street door|entrance|floor 1:|floor 2|floor 3:"
const SKIP_RE := "(?i)stair|elevator|auditorium|garage|ramp|level \\d of|restroom|^[A-Z]{2,3} ?\\d"
const CLASS_KINDS := ["classroom", "class", "lecture", "lecture hall", "lab", "auditorium"]
const OPEN_ROOM_KINDS := ["dining", "lounge"]
const STUDY_KINDS := ["study", "reading", "computers"]     # the library's study floors and rooms

# codex/food: meals use the existing indoor crowd transforms and dining timers.
var _food := preload("res://scripts/food/diners.gd").new()

var main: Node
var crowd: Node3D
var phone := false
var rays_per_frame := 1500
var max_walkers := 40
var max_seated := 320
var floor_override := NAN         # tests: --crowds-floor=Y
var sites := {}                   # chunk id -> site
var stats := {"walkers": 0, "seated": 0, "raised": 0, "teachers": 0, "queued": 0, "carriers": 0, "rooms": 0, "floors_built": 0}
var force_hour := -1.0

var _rng := RandomNumberGenerator.new()
var _focus := Vector3.ZERO
var _cam: Camera3D
var _cam_pos := Vector3.ZERO
var _walkers: Array = []          # {id, site, fk, pts: PackedVector3Array, k, speed, pause, h, pos, leaving, carry, seat}
var _room_t := 0.0
var _spawn_t := 0.0
var _build_queue: Array = []      # [site, floor key] waiting for rays
var _job = null                   # the floor being built: {site, fk, cells: Array, i, ...}
var _sessions := {}               # norm room -> session
var _sess_key := ""
var _fallback_model = null
var _re_walk := RegEx.new()
var _re_skip := RegEx.new()
var _seat_cache := {}             # mesh instance id -> info
var _active := false
var _h := 12.0
var _dow := 4
var _meal := 0.0
var _cc := 0.0                    # class change now, 0..1 (Rules.class_change)
var _day := 1.0                   # how busy campus is now, weekends scaled down (Rules.day_scale)


func setup(m: Node, c: Node3D, is_phone: bool) -> void:
	main = m
	crowd = c
	add_child(_food) # codex/food
	phone = is_phone
	_rng.seed = 404
	_re_walk.compile(WALK_RE)
	_re_skip.compile(SKIP_RE)
	if phone:
		rays_per_frame = 700
		max_walkers = 20
		max_seated = 160
	if main._args.has("crowds-floor"):
		floor_override = float(main._args["crowds-floor"])
	main.streamer.chunk_loaded.connect(_on_chunk)


func _on_chunk(id: String) -> void:
	if sites.has(id):
		_drop_site(id)


# ---------------------------------------------------------------------------------------------------------------
# styles: Rec Center hallway occupants and walkers wear athletic clothing.
# Sites: one per interior chunk, read lazily.

func _site(id: String, root: Node3D) -> Dictionary:
	if sites.has(id) and is_instance_valid(sites[id].root) and sites[id].root == root:
		return sites[id]
	if sites.has(id):
		_drop_site(id)
	var s := {"id": id, "root": root, "floors": {}, "rooms": [], "hall_seats": [], "dining": [], "entrances": [],
		"box": Rect2(), "key": _hours_key(id, root), "open": true, "fk": -9999}
	var first := true
	var zs: Array = root.get_meta("zones", [])
	# Floors from the walk zones: floor height = zone bottom + 0.5 (the bake tools' convention), refined by rays.
	for z in zs:
		for v in z.poly:
			s.box = Rect2(v, Vector2.ZERO) if first else s.box.expand(v)
			first = false
		var t: String = z.text
		if _re_walk.search(t) == null or _re_skip.search(t) != null:
			continue
		var fy: float = snappedf(float(z.y0) + 0.5, 0.05)
		var fk := _floor_key(s, fy)
		s.floors[fk].polys.append(z.poly)
	var seats := _scan_seats(root)
	for r in root.get_meta("rooms", []):
		var poly: PackedVector2Array = r.poly
		var y0 := float(r.y0)
		var y1 := float(r.get("y1", y0 + 4.0))
		var room := {"num": String(r.num), "norm": String(r.num).replace(" ", "").to_upper(), "kind": String(r.get("kind", "")),
			"poly": poly, "y0": y0, "y1": y1, "seats": [], "ids": {}, "order": PackedInt32Array(), "teacher": null,
			"t": {}, "centroid": _centroid(poly), "fy": NAN, "places": [], "door_in": null, "door_out": null, "target": 0,
			"eat": {}}
		if r.has("door_in"):
			room.door_in = Vector2(r.door_in.x, r.door_in.y)
			room.door_out = Vector2(r.door_out.x, r.door_out.y)
		elif r.has("door"):
			var d: Vector3 = r.door
			room.door_out = Vector2(d.x, d.z)
			var e := _nearest_on(poly, room.door_out)
			room.door_in = e + (room.centroid - e).normalized() * 0.7
		s.rooms.append(room)
	# Seats into rooms (or the halls: lounges and benches outside rooms).
	for st in seats:
		var p: Vector3 = st.pos
		var q := Vector2(p.x, p.z)
		var placed := false
		for room in s.rooms:
			if p.y >= room.y0 - 0.7 and p.y <= room.y1 and Geometry2D.is_point_in_polygon(q, room.poly):
				room.seats.append(st)
				if is_nan(room.fy) or p.y < room.fy:
					room.fy = p.y
				placed = true
				break
		if not placed:
			s.hall_seats.append(st)
	for room in s.rooms:
		var n: int = room.seats.size()
		var order := PackedInt32Array()
		for i in n:
			order.append(i)
		var r2 := RandomNumberGenerator.new()
		r2.seed = hash(room.num)
		for i in range(n - 1, 0, -1):
			var j := r2.randi() % (i + 1)
			var tmp := order[i]
			order[i] = order[j]
			order[j] = tmp
		room.order = order
		if is_nan(room.fy):
			room.fy = room.y0
		if room.kind in OPEN_ROOM_KINDS:
			var fk := _floor_key(s, room.fy)
			s.floors[fk].polys.append(room.poly)
			s.floors[fk].open_rooms.append(room)
		if room.kind in CLASS_KINDS and n > 0:
			room.front = _front(room)
	var hall_order := PackedInt32Array()
	for i in s.hall_seats.size():
		hall_order.append(i)
	s.hall = {"seats": s.hall_seats, "ids": {}, "order": hall_order, "num": id + " halls", "kind": "hall", "eat": {}}
	# Dining places: which room each counter is in.
	for d in root.get_meta("dining", []):
		var at: Vector3 = d.at
		for room in s.rooms:
			if room.kind == "dining" and absf(at.y - room.fy) < 1.0 and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), _grow(room.poly, 1.5)):
				room.places.append({"key": String(d.key), "name": String(d.name), "at": at, "slots": [], "ids": [], "pos": [], "t": 3.0, "open": false})
				break
	for e in root.get_meta("entrances", []):
		if e.has("at"):
			s.entrances.append(e.at)
	sites[id] = s
	return s


func _floor_key(s: Dictionary, fy: float) -> int:
	for k in s.floors:
		if absf(s.floors[k].y - fy) < 0.4:
			return k
	var k := int(round(fy * 4.0))
	s.floors[k] = {"y": fy, "polys": [], "open_rooms": [], "built": false, "queued": false, "astar": null, "free": [],
		"walk": [], "fy": {}, "area": 0.0, "region": Rect2i()}
	return k


func _drop_site(id: String) -> void:
	var s: Dictionary = sites[id]
	for w in _walkers.duplicate():
		if w.site == id:
			_remove_walker(w)
	for room in s.rooms + [s.hall]:
		_empty_room(room, true)
		for pl in room.get("places", []):
			Staff.update(crowd,pl,false) # styles
			for pid in pl.ids:
				if pid != 0:
					crowd.remove(pid)
			pl.ids.clear()
	if _job and _job.site == s:
		_job = null
	_build_queue = _build_queue.filter(func(j): return j[0] != s)
	sites.erase(id)


func _hours_key(id: String, n: Node) -> String:
	if n.has_meta("hours_key"):
		return String(n.get_meta("hours_key"))
	for e in n.get_meta("entrances", []):
		if e.has("hours") and String(e.hours) != "":
			return String(e.hours)
	var h = main.features.get("hours")
	if h and "CHUNK_KEYS" in h:
		return String(h.CHUNK_KEYS.get(id, ""))
	return ""


# ---------------------------------------------------------------------------------------------------------------
# Chairs: every instanced copy whose mesh looks like a seat.

func _scan_seats(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "MultiMeshInstance3D", true, false):
		if not ("buffer" in n) or n.buffer.is_empty():
			continue
		var mesh: Mesh = n.mesh if "mesh" in n and n.mesh else (n.multimesh.mesh if n.multimesh else null)
		if mesh == null:
			continue
		var info := _seat_info(mesh, String(n.name))
		var buf: PackedFloat32Array = n.buffer
		var g: Transform3D = n.global_transform
		var obstacle: bool = info.get("obstacle", true)
		for i in buf.size() / 12:
			var o := i * 12
			var xf := g * Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]),
				Vector3(buf[o + 2], buf[o + 6], buf[o + 10])), Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
			if obstacle:
				var box: AABB = xf * mesh.get_aabb()
				out.append({"obstacle": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "y": xf.origin.y})
			if not info.seat:
				continue
			for k in info.n:
				var local: Vector3 = info.c + Vector3((k - (info.n - 1) / 2.0) * info.span, 0.0, 0.0)
				var p := xf * local
				p.y = xf.origin.y
				var f: Vector3 = xf.basis * info.fwd
				f.y = 0.0
				f = f.normalized()
				out.append({"pos": p - f * 0.05, "h": atan2(f.x, f.z), "f": f})
	# Split obstacles from seats; obstacles are kept on the root for the nav build.
	var seats := []
	var obs := []
	for e in out:
		if e.has("obstacle"):
			obs.append(e)
		else:
			seats.append(e)
	root.set_meta("_crowd_obstacles", obs)
	return seats


func _seat_info(mesh: Mesh, name: String) -> Dictionary:
	var key := "%d|%s" % [mesh.get_instance_id(), name]
	if _seat_cache.has(key):
		return _seat_cache[key]
	var info := {"seat": false, "obstacle": true}
	var a := mesh.get_aabb()
	var ln := name.to_lower()
	var named := ln.begins_with("seats") or ln.contains("chair") or ln.contains("sofa") or ln.contains("bench") \
		or ln.contains("banquet") or ln.contains("stool") or ln.contains("seat")
	if ln.contains("bin") or ln.contains("desk") or (ln.contains("table") and not ln.contains("chair")):
		named = false
	if named and a.size.y > 0.35 and a.size.y < 1.4 and not (ln.begins_with("seats") and (a.size.x > 1.0 or a.size.z > 1.0)):
		var top := a.position.y + a.size.y * 0.7
		var zs := 0.0
		var n := 0
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for p in v:
				if p.y > top:
					zs += p.z
					n += 1
		var cz := a.position.z + a.size.z / 2.0
		var fwd := Vector3(0, 0, 1)             # kit convention: the sitter faces +z
		if n > 0 and zs / n > cz + 0.03:
			fwd = Vector3(0, 0, -1)             # the back is at +z: the sitter faces -z
		var wide := a.size.x > 1.0 and (ln.contains("sofa") or ln.contains("bench"))
		var count := maxi(1, int(a.size.x / 0.62)) if wide else 1
		info = {"seat": true, "obstacle": true, "fwd": fwd, "n": count, "span": a.size.x / count,
			"c": Vector3(a.position.x + a.size.x / 2.0, 0.0, cz)}
	_seat_cache[key] = info
	return info


## The front of a classroom: where the chairs face. The teacher walks a line a little in front of the front row.
func _front(room: Dictionary) -> Dictionary:
	var f := Vector2.ZERO
	var c := Vector2.ZERO
	for st in room.seats:
		f += Vector2(st.f.x, st.f.z)
		c += Vector2(st.pos.x, st.pos.z)
	c /= room.seats.size()
	if f.length() < 0.01:
		f = (room.centroid - c).normalized() if room.centroid.distance_to(c) > 0.1 else Vector2(0, -1)
	f = f.normalized()
	var r := Vector2(-f.y, f.x)
	var smax := -INF
	var lo := INF
	var hi := -INF
	for st in room.seats:
		var q := Vector2(st.pos.x, st.pos.z) - c
		smax = maxf(smax, q.dot(f))
		lo = minf(lo, q.dot(r))
		hi = maxf(hi, q.dot(r))
	var pmax := -INF
	for v in room.poly:
		pmax = maxf(pmax, (v - c).dot(f))
	var s := minf(smax + 1.7, pmax - 0.8)
	var half := maxf(0.3, (hi - lo) * 0.3)
	var mid := (lo + hi) / 2.0
	return {"c": c + f * s + r * mid, "f": f, "r": r, "half": half}


# ---------------------------------------------------------------------------------------------------------------
# Navigation grid, built with rays in physics frames.

func physics_step() -> void:
	if _job == null:
		if _build_queue.is_empty():
			return
		var j: Array = _build_queue.pop_front()
		_start_job(j[0], j[1])
		if _job == null:
			return
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 4 | 64          # interiors and their stair ramps (the drawn steps' treads are 128: not walked)
	q.hit_back_faces = true
	var budget := rays_per_frame
	var cells: Array = _job.cells
	var fy: float = _job.fy
	while _job.i < cells.size() and budget > 0:
		var cell: Vector2i = cells[_job.i]
		_job.i += 1
		var x := (cell.x + 0.5) * C
		var z := (cell.y + 0.5) * C
		q.from = Vector3(x, fy + 1.1, z)
		q.to = Vector3(x, fy - 0.7, z)
		var hit: Dictionary = space.intersect_ray(q)
		budget -= 1
		if hit.is_empty():
			continue                          # no floor: a void (the Student Center atrium), or outside the shell
		var y: float = hit.position.y
		if y > fy + 0.25 or y < fy - 0.6:
			continue                          # furniture, a counter or a step
		var clear := true
		for d in [Vector3(0.32, 0, 0), Vector3(-0.32, 0, 0), Vector3(0, 0, 0.32), Vector3(0, 0, -0.32)]:
			q.from = Vector3(x, y + 1.0, z)
			q.to = q.from + d
			budget -= 1
			if not space.intersect_ray(q).is_empty():
				clear = false
				break
			q.from = Vector3(x, y + 0.35, z)     # low things: benches, counters' kick plates
			q.to = q.from + d
			if not space.intersect_ray(q).is_empty():
				clear = false
				break
		if clear:
			_job.ok[cell] = y
	if _job.i >= cells.size():
		_finish_job()


func _start_job(s: Dictionary, fk: int) -> void:
	var fl: Dictionary = s.floors[fk]
	var set := {}
	for poly in fl.polys:
		var b := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			b = b.expand(v)
		for i in range(floori(b.position.x / C), floori(b.end.x / C) + 1):
			for j in range(floori(b.position.y / C), floori(b.end.y / C) + 1):
				var cell := Vector2i(i, j)
				if not set.has(cell) and Geometry2D.is_point_in_polygon(Vector2((i + 0.5) * C, (j + 0.5) * C), poly):
					set[cell] = true
	# Classrooms and other closed rooms are not walked through (their walls are at the zone edges).
	for room in s.rooms:
		if room.kind in OPEN_ROOM_KINDS or absf(room.fy - fl.y) > 1.0:
			continue
		for cell in set.keys():
			if Geometry2D.is_point_in_polygon(Vector2((cell.x + 0.5) * C, (cell.y + 0.5) * C), room.poly):
				set.erase(cell)
	# Furniture copies (chairs, tables, benches, bins) block their footprint.
	for o in s.root.get_meta("_crowd_obstacles", []):
		if absf(float(o.y) - fl.y) > 0.8:
			continue
		var r: Rect2 = o.obstacle
		r = r.grow(0.2)
		for i in range(floori(r.position.x / C), floori(r.end.x / C) + 1):
			for j in range(floori(r.position.y / C), floori(r.end.y / C) + 1):
				set.erase(Vector2i(i, j))
	_job = {"site": s, "fk": fk, "fy": fl.y, "cells": set.keys(), "i": 0, "ok": {}}


func _finish_job() -> void:
	var s: Dictionary = _job.site
	var fl: Dictionary = s.floors[_job.fk]
	var ok: Dictionary = _job.ok
	_job = null
	fl.built = true
	stats.floors_built += 1
	if ok.is_empty():
		return
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for cell in ok:
		lo = Vector2i(mini(lo.x, cell.x), mini(lo.y, cell.y))
		hi = Vector2i(maxi(hi.x, cell.x), maxi(hi.y, cell.y))
	var region := Rect2i(lo, hi - lo + Vector2i.ONE)
	var a := AStarGrid2D.new()
	a.region = region
	a.cell_size = Vector2(C, C)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	a.update()
	a.fill_solid_region(region, true)
	var walk := []
	var free := []
	for cell in ok:
		a.set_point_solid(cell, false)
		free.append(cell)
		var q := Vector2((cell.x + 0.5) * C, (cell.y + 0.5) * C)
		var in_room := false
		for room in fl.open_rooms:
			if Geometry2D.is_point_in_polygon(q, room.poly):
				in_room = true
				break
		if not in_room:
			walk.append(cell)
	fl.astar = a
	fl.free = free
	fl.walk = walk
	fl.fy = ok
	fl.region = region
	fl.area = walk.size() * C * C
	if main._args.has("crowds-debug"):
		print("crowds: nav %s floor %.2f: %d cells free (%d walk, %.0f m2)" % [s.id, fl.y, free.size(), walk.size(), fl.area])


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / C), floori(p.y / C))


## The nearest free cell to p (within 3 m), or Vector2i(-99999, 0).
func _free_near(fl: Dictionary, p: Vector2) -> Vector2i:
	var c := _cell(p)
	if fl.fy.has(c):
		return c
	for r in range(1, 7):
		for i in range(-r, r + 1):
			for j in [-r, r]:
				for cc in [Vector2i(c.x + i, c.y + j), Vector2i(c.x + j, c.y + i)]:
					if fl.fy.has(cc):
						return cc
	return Vector2i(-99999, 0)


func _clear_line(fl: Dictionary, a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := int(d / (C * 0.5)) + 1
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		if not fl.fy.has(_cell(p)):
			return false
	return true


## A walkable path from p to cell `to` on floor fl, straightened: world points (y from the rays).
func _path(fl: Dictionary, p: Vector2, to: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := _free_near(fl, p)
	if a.x == -99999 or not fl.fy.has(to):
		return out
	var ids: Array[Vector2i] = fl.astar.get_id_path(a, to)
	if ids.is_empty():
		return out
	var pts := PackedVector2Array()
	for c in ids:
		pts.append(Vector2((c.x + 0.5) * C, (c.y + 0.5) * C))
	var i := 0
	while i < pts.size() - 1:
		var j := mini(pts.size() - 1, i + 40)
		while j > i + 1 and not _clear_line(fl, pts[i], pts[j]):
			j -= 1
		var c: Vector2i = ids[j]
		out.append(Vector3(pts[j].x, fl.fy[c], pts[j].y))
		i = j
	return out


# ---------------------------------------------------------------------------------------------------------------
# Every frame.

func tick(dt: float) -> void:
	_cam = main.get_viewport().get_camera_3d()
	if _cam == null:
		return
	_cam_pos = _cam.global_position
	var it = main.interiors
	var inside: bool = it.inside or it.show_all
	if main.get("_fixed_cam") and main._fixed_cam:
		_focus = _cam_pos - Vector3(0, 1.6, 0)
	else:
		_focus = main.player.global_position
	if not is_nan(floor_override):
		_focus.y = floor_override
	if not inside:
		if _active:
			_active = false
			_clear_all()
			_food.hide() # codex/food
		return
	_active = true
	var n := Rules.now()
	_h = n.h if force_hour < 0.0 else force_hour
	_dow = n.dow
	_meal = Rules.meal(_h)
	_day = Rules.day_scale(_h, _dow)
	_cc = Rules.class_change(_h, _dow, _model())
	# Which interiors and floors are live.
	var live := {}
	for id in main.streamer.loaded:
		if not String(id).begins_with("in_"):
			continue
		var root: Node3D = main.streamer.loaded[id]
		if root == null or not is_instance_valid(root):
			continue
		var box: Rect2 = root.get_meta("_box") if root.has_meta("_box") else Rect2()
		if root.has_meta("_box") and not box.grow(10.0).has_point(Vector2(_focus.x, _focus.z)):
			continue
		var s := _site(id, root)
		if not s.box.grow(10.0).has_point(Vector2(_focus.x, _focus.z)):
			continue
		live[id] = s
		var fk := _floor_at(s, _focus.y)
		s.fk = fk
		if fk != -9999:
			var fl: Dictionary = s.floors[fk]
			if not fl.built and not fl.queued:
				fl.queued = true
				_build_queue.push_front([s, fk])
	for id in sites.keys():
		if not live.has(id):
			_sleep_site(sites[id])
	_room_t -= dt
	if _room_t <= 0.0:
		_room_t = 0.5
		_update_sessions()
		for id in live:
			_rooms(live[id])
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn_t = 0.5
		for id in live:
			_spawn(live[id])
	_move(dt)
	for id in live:
		_queues(live[id], dt)
		_teachers(live[id], dt)
	_food.show() # codex/food
	_food.sync(crowd, live, _walkers, dt, _cam_pos) # codex/food: prop detail follows the camera.
	_count()


func _floor_at(s: Dictionary, y: float) -> int:
	var best := -9999
	var bd := 2.2
	for k in s.floors:
		var d := absf(s.floors[k].y - y)
		if d < bd and not s.floors[k].polys.is_empty():
			bd = d
			best = k
	return best


func _count() -> void:
	var seated := 0
	var teachers := 0
	var queued := 0
	var raised := 0
	for id in sites:
		var s: Dictionary = sites[id]
		for room in s.rooms + [s.hall]:
			seated += room.ids.size()
			raised += int(room.get("raised", 0)) if not room.ids.is_empty() else 0
			if room.get("teacher") != null:
				teachers += 1
			for pl in room.get("places", []):
				for pid in pl.ids:
					if pid != 0:
						queued += 1
	var carriers := 0
	for w in _walkers:
		if w.carry:
			carriers += 1
	stats.walkers = _walkers.size()
	stats.seated = seated
	stats.teachers = teachers
	stats.queued = queued
	stats.carriers = carriers
	stats.raised = raised


func _clear_all() -> void:
	for id in sites:
		_sleep_site(sites[id])


## Nobody stays in a building the player is not in.
func _sleep_site(s: Dictionary) -> void:
	for w in _walkers.duplicate():
		if w.site == s.id:
			_remove_walker(w)
	for room in s.rooms + [s.hall]:
		_empty_room(room, true)
		for pl in room.get("places", []):
			Staff.update(crowd,pl,false) # styles
			for pid in pl.ids:
				if pid != 0:
					crowd.remove(pid)
			pl.ids.clear()
			pl.pos.clear()


func _hidden(p: Vector3, room = null) -> bool:
	if not _cam.is_position_in_frustum(p + Vector3(0, 1.0, 0)):
		return true
	if room != null and room.has("poly"):
		var inroom: bool = Geometry2D.is_point_in_polygon(Vector2(_focus.x, _focus.z), room.poly) and absf(_focus.y - room.fy) < 2.5
		if not inroom and Vector2(p.x - _cam_pos.x, p.z - _cam_pos.z).length() > 9.0:
			return true
	return false


func _open(s: Dictionary) -> bool:
	# codex/food: the old retail chunk has no baked hours key.
	if s.id == "in_R_yum":
		return preload("res://scripts/food/availability.gd").open_at("YumVillage")
	var h = main.features.get("hours")
	if h == null or s.key == "":
		return true
	return String(h.state(s.key)) != "closed"


# ---------------------------------------------------------------------------------------------------------------
# Classes, lounges, dining seats.

func _update_sessions() -> void:
	var list: Array = []
	var m = _model()
	if m:
		var key := "%d|%d" % [_dow, int(_h * 60.0)]
		if key == _sess_key:
			return
		_sess_key = key
		# Meeting now, or starting within Rules.ARRIVE_MIN (students arrive over the last minutes before class).
		list = m.rooms_in_session(_h, _dow) + m.rooms_in_session(_h + Rules.ARRIVE_MIN / 60.0, _dow)
	else:
		var school = main.features.get("school")
		if school and school.has_method("rooms_in_session") and school.ready_:
			list = school.rooms_in_session()
	_sessions.clear()
	for r in list:
		var k := String(r.room).replace(" ", "").to_upper()
		if not _sessions.has(k) or float(r.start) <= _h:      # the meeting under way wins over the next one
			_sessions[k] = r


## The timetable: the school module's model, else data/courses.json read here (desktop runs without the school).
func _model():
	var school = main.features.get("school")
	if school and "model" in school and school.ready_:
		return school.model
	if _fallback_model == null and FileAccess.file_exists("res://data/courses.json"):
		_fallback_model = load("res://scripts/school/model.gd").new()
		_fallback_model.load_courses(JSON.parse_string(FileAccess.get_file_as_string("res://data/courses.json")))
	return _fallback_model


func _rooms(s: Dictionary) -> void:
	var open := _open(s)
	s.open = open
	var fl_y: float = s.floors[s.fk].y if s.fk != -9999 else _focus.y
	var budget := max_seated
	for room in s.rooms:
		var near: bool = absf(room.fy - fl_y) < 2.5 and room.centroid.distance_to(Vector2(_focus.x, _focus.z)) < RANGE
		if not near or room.seats.is_empty():
			_empty_room(room, true)
			continue
		var target := 0
		var sess = _sessions.get(room.norm)
		if room.kind in CLASS_KINDS:
			if sess != null and open:
				var attend := 0.7 + 0.25 * Rules.h01(room.num + str(sess.start))
				var full := mini(room.seats.size(), int(round(float(sess.cap) * attend)))
				if full == 0:
					full = mini(room.seats.size(), 8)
				target = int(round(full * Rules.seat_fill(_h, float(sess.start), float(sess.end))))
		elif room.kind == "dining":
			var serving := false
			for pl in room.places:
				pl.open = _serving(pl.key)
				serving = serving or pl.open
			target = int(round(room.seats.size() * 0.75 * _meal)) if serving else 0
			room.serving = serving
		elif room.kind == "lounge" and open:
			target = int(round(room.seats.size() * 0.5 * Rules.lounge_level(_h, _dow, _cc)))
		elif room.kind in STUDY_KINDS and open:
			target = int(round(room.seats.size() * 0.45 * Rules.lounge_level(_h, _dow, _cc)))
		target = mini(target, budget)
		budget -= target
		room.target = target
		room.session = sess
		_fill(room, target, s)
		if room.kind in CLASS_KINDS:
			_hands(room)
	# Hall seats (corridor benches, lounge chairs outside rooms): a few people while open.
	var hall: Dictionary = s.hall
	var ht := int(round(hall.seats.size() * 0.3 * Rules.lounge_level(_h, _dow, _cc))) if open else 0
	var near_seats := 0
	for i in hall.seats.size():
		var st: Dictionary = hall.seats[i]
		if absf(st.pos.y - fl_y) > 1.5 or Vector2(st.pos.x, st.pos.z).distance_to(Vector2(_focus.x, _focus.z)) > RANGE:
			if hall.ids.has(i):
				crowd.remove(hall.ids[i])
				hall.ids.erase(i)
			continue
		near_seats += 1
		var want := Rules.h01(i * 31 + 7) < float(ht) / maxf(1.0, hall.seats.size()) * 1.0 and budget > 0
		if want and not hall.ids.has(i) and _hidden(st.pos):
			hall.ids[i] = crowd.add(CrowdMM.wardrobe_look(hash(s.id) % 1000 + i * 13, "rec" if s.id == "in_RC" else ""), _seat_xf(st), LOUNGE_ANIMS[i % LOUNGE_ANIMS.size()], 0.0)
			budget -= 1
		elif not want and hall.ids.has(i) and _hidden(st.pos):
			crowd.remove(hall.ids[i])
			hall.ids.erase(i)


func _serving(key: String) -> bool:
	return _food.counter_open(key) # codex/food: queues use the same operating hours as checkout.


func _seat_xf(st: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, st.h + PI), st.pos)


const STUDY_ANIMS := ["sit_read", "sit_type", "sit_write", "sit_read", "sit_type", "sit_phone"]
const DINER_ANIMS := ["sit_eat", "sit_eat", "sit_talk", "sit_eat", "sit_phone", "sit_eat", "sit_talk", "sit_eat"]
const LOUNGE_ANIMS := ["sit_phone", "sit_read", "sit", "sit_type", "sit_talk"]


## Bring the room to `target` seated people: the first `target` seats in its shuffled order. Seats change only
## where the camera cannot see them; people who must go while seen get up and walk out.
## The first fill after a room comes into range (arriving on its floor) seats everyone at once, seen or not:
## otherwise a hall you walk into stays empty in front of you, since seen seats never fill (integration, 3 Dec 2026).
func _fill(room: Dictionary, target: int, s: Dictionary) -> void:
	var warm: bool = room.get("warm", false)
	room.warm = true
	var dining: bool = room.kind == "dining"
	var lounge: bool = room.kind == "lounge"
	var study: bool = room.kind in STUDY_KINDS
	var arrivals := 0
	# Leaving in view: a class ends in a wave (most up within half a minute); at closing, over a minute or two.
	# Closing (the building, or a dining place that stopped serving): seen or not, people get up a few at a time
	# and walk out over a few minutes rather than vanishing; only past the walker cap do unseen ones just go.
	var closing: bool = not s.open or (dining and not room.get("serving", true))
	var leave_p := 0.06 if room.kind in CLASS_KINDS and s.open else 0.012
	for k in room.order.size():
		var i: int = room.order[k]
		var st: Dictionary = room.seats[i]
		var has: bool = room.ids.has(i)
		if k < target and not has:
			var anim: String
			if dining or lounge or study:
				var anims: Array = DINER_ANIMS if dining else (STUDY_ANIMS if study else LOUNGE_ANIMS)
				anim = anims[(i + int(Rules.h01(room.num) * 5)) % anims.size()]
			else:
				anim = Rules.class_anim(hash(room.num), i)
			if not warm or _hidden(st.pos, room):
				room.ids[i] = crowd.add(CrowdMM.wardrobe_look(hash(room.num) % 5000 + i * 7), _seat_xf(st), anim, 0.0)
				if dining:
					room.eat[i] = 120.0 + _rng.randf() * 360.0
			elif not dining and arrivals < 2 and s.fk != -9999 and not _claimed(room, i):
				# In view: they walk in through the door and sit down (dining has its queues for that).
				if _arrive(room, i, s, anim):
					arrivals += 1
		elif k >= target and has:
			var room_for_walkers: bool = s.fk != -9999 and _walkers.size() < max_walkers + 12
			if _hidden(st.pos, room) and not (closing and room_for_walkers):
				crowd.remove(room.ids[i])
				room.ids.erase(i)
				room.eat.erase(i)
			elif _rng.randf() < leave_p and s.fk != -9999:
				_stand_up(room, i, s)


## Someone walks from a corridor out of sight, through the room's door, to seat i, and sits down there.
func _arrive(room: Dictionary, i: int, s: Dictionary, anim: String) -> bool:
	var fl: Dictionary = s.floors[s.fk]
	if fl.astar == null or fl.walk.is_empty() or _walkers.size() >= max_walkers + 12:
		return false
	var st: Dictionary = room.seats[i]
	var seat2 := Vector2(st.pos.x, st.pos.z)
	var door = room.door_out
	var ref: Vector2 = door if door != null else seat2
	var start := Vector2i(-99999, 0)
	for tries in 14:
		var c: Vector2i = fl.walk[_rng.randi() % fl.walk.size()]
		var q := Vector2((c.x + 0.5) * C, (c.y + 0.5) * C)
		var d := q.distance_to(ref)
		if d > 5.0 and d < 25.0 and _hidden(Vector3(q.x, fl.fy[c], q.y)):
			start = c
			break
	if start.x == -99999:
		return false
	var from := Vector2((start.x + 0.5) * C, (start.y + 0.5) * C)
	var pts := PackedVector3Array()
	var inside_from := from
	if door != null:
		pts = _path(fl, from, _free_near(fl, door))
		if pts.is_empty():
			return false
		pts.append(Vector3(door.x, st.pos.y, door.y))
		pts.append(Vector3(room.door_in.x, st.pos.y, room.door_in.y))
		inside_from = room.door_in
	var to := _free_near(fl, seat2 + Vector2(st.f.x, st.f.z) * 0.5)
	var last := _path(fl, inside_from, to) if to.x != -99999 else PackedVector3Array()
	if last.is_empty() and pts.is_empty():
		return false
	pts.append_array(last)
	pts.append(st.pos)
	var p0: Vector3 = pts[0]
	var id: int = crowd.add(CrowdMM.wardrobe_look(hash(room.num) % 5000 + i * 7), Transform3D(Basis(), p0), "walk", 0.0)
	_walkers.append({"id": id, "site": s.id, "fk": s.fk, "pts": pts, "k": 0, "speed": 1.05 + _rng.randf() * 0.4, "pause": 0.0,
		"h": 0.0, "pos": p0, "leaving": false, "carry": true, "seat": [room, i], "sit": anim, "off": Vector2.ZERO})
	return true


## A few students put a hand up for a few seconds (Rules.hands_up); everyone else keeps their own seated pose.
## Seats are taken in seat order, so the same student raises the same hand for the whole few seconds.
func _hands(room: Dictionary) -> void:
	if room.ids.is_empty():
		return
	var seats: Array = room.ids.keys()
	seats.sort()
	var up := {}
	if room.get("session") != null and float(room.session.start) <= _h:
		for k in Rules.hands_up(hash(room.num), seats.size(), Clock.unix()):
			up[seats[k]] = true
	var raised := 0
	for i in seats:
		var a := "sit_raise" if up.has(i) else Rules.class_anim(hash(room.num), i)
		crowd.set_anim(room.ids[i], a)
		raised += int(up.has(i))
	room.raised = raised


## A seated person gets up and walks out (end of class, finished eating, closing).
func _stand_up(room: Dictionary, i: int, s: Dictionary) -> void:
	var fl: Dictionary = s.floors[s.fk]
	if fl.astar == null or _walkers.size() >= max_walkers + 12:
		return
	var st: Dictionary = room.seats[i]
	var start := Vector2(st.pos.x, st.pos.z) + Vector2(st.f.x, st.f.z) * 0.5
	var pre := PackedVector3Array()
	var from := start
	if room.door_in != null:
		pre.append(Vector3(room.door_in.x, st.pos.y, room.door_in.y))
		pre.append(Vector3(room.door_out.x, st.pos.y, room.door_out.y))
		from = room.door_out
	var dest := _exit_cell(fl, s, from)
	var path := _path(fl, from, dest)
	if path.is_empty() and pre.is_empty():
		return
	pre.append_array(path)
	var id: int = room.ids[i]
	room.ids.erase(i)
	room.eat.erase(i)
	crowd.set_anim(id, "walk")
	_walkers.append({"id": id, "site": s.id, "fk": s.fk, "pts": pre, "k": 0, "speed": 1.15 + _rng.randf() * 0.3,
		"pause": 0.3 + _rng.randf() * 1.5, "h": st.h, "pos": Vector3(start.x, st.pos.y, start.y), "leaving": true,
		"carry": false, "seat": null})


## Where a leaver heads: the street door if the building is closed, else a corridor cell 8 to 30 m away.
func _exit_cell(fl: Dictionary, s: Dictionary, from: Vector2) -> Vector2i:
	if not s.open:
		var best := Vector2i(-99999, 0)
		var bd := INF
		for e in s.entrances:
			if absf(e.y - fl.y) < 1.5:
				var c := _free_near(fl, Vector2(e.x, e.z))
				var d := Vector2(e.x, e.z).distance_to(from)
				if c.x != -99999 and d < bd:
					bd = d
					best = c
		if best.x != -99999:
			return best
	if fl.walk.is_empty():
		return Vector2i(-99999, 0)
	for tries in 10:
		var c: Vector2i = fl.walk[_rng.randi() % fl.walk.size()]
		var d := Vector2((c.x + 0.5) * C, (c.y + 0.5) * C).distance_to(from)
		if d > 8.0 and d < 30.0:
			return c
	return fl.walk[_rng.randi() % fl.walk.size()]


func _empty_room(room: Dictionary, now: bool) -> void:
	room.warm = false
	for i in room.ids:
		crowd.remove(room.ids[i])
	room.ids.clear()
	room.eat.clear()
	if room.get("teacher") != null:
		room.teacher.queue_free()
		room.teacher = null


# ---------------------------------------------------------------------------------------------------------------
# Teachers: one at the front of every class in session near the player.

func _teachers(s: Dictionary, dt: float) -> void:
	for room in s.rooms:
		if not room.has("front"):
			continue
		var on: bool = room.get("session") != null and not room.ids.is_empty()
		var fr: Dictionary = room.front
		var t = room.teacher
		if on and t == null:
			var p2: Vector2 = fr.c
			var p := Vector3(p2.x, room.fy, p2.y)
			if not _hidden(p, room):
				continue
			var av = main.features.get("avatar")
			var look := CrowdMM.wardrobe_look(hash(room.num + str(room.session.start)) & 0xffffff) # styles: everyday teaching outfit
			t = av.make_person(look) if av else Person.new()
			if av == null:
				t.set_look(look)
			t.indoor = true
			t.add_to_group("npc")            # solid (scripts/crowds/bodies.gd)
			add_child(t)
			t.global_position = p
			room.teacher = t
			room.t = {"u": 0.0, "to": 0.0, "wait": 2.0 + _rng.randf() * 3.0, "board": false}
		elif not on and t != null:
			if _hidden(t.global_position, room):
				t.queue_free()
				room.teacher = null
			continue
		if t == null:
			continue
		# Pace slowly along the front, stopping to face the class (point) or the board (write on it).
		var T: Dictionary = room.t
		var moved := 0.0
		if absf(T.to - T.u) > 0.05:
			var step := minf(absf(T.to - T.u), 0.6 * dt)
			T.u += signf(T.to - T.u) * step
			moved = step
		else:
			T.wait -= dt
			if T.wait <= 0.0:
				T.wait = 3.0 + _rng.randf() * 5.0
				T.board = _rng.randf() < 0.35
				if _rng.randf() < 0.6:
					T.to = (_rng.randf() * 2.0 - 1.0) * fr.half
		var pos: Vector2 = fr.c + fr.r * T.u
		t.global_position = Vector3(pos.x, room.fy, pos.y)
		var face: Vector2 = fr.f if T.board and moved == 0.0 else -fr.f
		if moved > 0.0:
			face = fr.r * signf(T.to - T.u)
		t.rotation = Vector3(0, atan2(face.x, face.y) + PI, 0)
		t.set_speed(moved / maxf(dt, 1e-4))
		var anim := "walk" if moved > 0.0 else ("board" if T.board else ("point" if T.wait > 2.0 else "talk"))
		if t.anim != anim:
			t.play(anim)


# ---------------------------------------------------------------------------------------------------------------
# Dining: queues at the counters, carriers taking food to a seat.

func _queues(s: Dictionary, dt: float) -> void:
	if s.fk == -9999:
		return
	var fl: Dictionary = s.floors[s.fk]
	for room in s.rooms:
		if room.places.is_empty():
			continue
		var near: bool = absf(room.fy - fl.y) < 2.5 and room.centroid.distance_to(Vector2(_focus.x, _focus.z)) < RANGE
		for pl in room.places:
			pl.open = _serving(pl.key)
			if pl.slots.is_empty() and fl.astar != null:
				_queue_slots(pl, room, fl)
			Staff.update(crowd,pl,near and pl.open) # styles
			var want := 0
			if near and pl.open:
				want = mini(pl.slots.size(), int(round(1.0 + 5.0 * _meal)))
			if not pl.open and not pl.ids.is_empty():
				# Closed: the queue breaks up and walks away (out of the hall), one or two at a time.
				var last: int = pl.ids.size() - 1
				if pl.ids[last] != 0 and _rng.randf() < 0.05:
					if not _walk_off(pl.ids[last], pl.pos[last], s, fl):
						crowd.remove(pl.ids[last])
					pl.ids.remove_at(last)
					pl.pos.remove_at(last)
				continue
			# Trim from the tail (out of sight), refill the tail (out of sight).
			while pl.ids.size() > want:
				var last: int = pl.ids.size() - 1
				if pl.ids[last] != 0 and not _hidden(pl.pos[last]) and near:
					break
				if pl.ids[last] != 0:
					crowd.remove(pl.ids[last])
				pl.ids.remove_at(last)
				pl.pos.remove_at(last)
			if pl.ids.size() < want:
				var k: int = pl.ids.size()
				var sp: Vector3 = pl.slots[k]
				if _hidden(sp):
					pl.ids.append(crowd.add(CrowdMM.wardrobe_look(hash(pl.key) % 3000 + _rng.randi() % 997), _slot_xf(pl, k, sp), "queue_idle", 0.0))
					pl.pos.append(sp)
			# Step forward towards each slot.
			for k in pl.ids.size():
				if pl.ids[k] == 0:
					continue
				var to: Vector3 = pl.slots[k]
				var p: Vector3 = pl.pos[k]
				var d := p.distance_to(to)
				var sp := 0.0
				if d > 0.03:
					var step := minf(d, 0.9 * dt)
					p = p.move_toward(to, step)
					pl.pos[k] = p
					sp = step / maxf(dt, 1e-4)
				crowd.set_speed(pl.ids[k], sp)
				crowd.set_xform(pl.ids[k], _slot_xf(pl, k, p))
			# The head is served: off to a seat with the food.
			if pl.ids.is_empty() or not pl.open:
				continue
			pl.t -= dt
			if pl.t <= 0.0:
				pl.t = 9.0 / (0.3 + _meal) * (0.7 + _rng.randf() * 0.6)
				var head: int = pl.ids[0]
				if pl.pos[0].distance_to(pl.slots[0]) < 0.2 and _carry(head, pl, room, s, fl):
					pl.ids.remove_at(0)
					pl.pos.remove_at(0)


## A standing person (a queue) walks off toward the exit and then on as a corridor walker, or leaves at a door.
func _walk_off(id: int, pos: Vector3, s: Dictionary, fl: Dictionary) -> bool:
	if fl.astar == null or _walkers.size() >= max_walkers + 12:
		return false
	var from := Vector2(pos.x, pos.z)
	var path := _path(fl, from, _exit_cell(fl, s, from))
	if path.is_empty():
		return false
	crowd.set_anim(id, "walk")
	_walkers.append({"id": id, "site": s.id, "fk": s.fk, "pts": path, "k": 0, "speed": 1.1 + _rng.randf() * 0.3,
		"pause": _rng.randf() * 1.5, "h": 0.0, "pos": pos, "leaving": true, "carry": false, "seat": null,
		"off": Vector2(_rng.randf() - 0.5, _rng.randf() - 0.5) * 0.5})
	return true


func _slot_xf(pl: Dictionary, k: int, p: Vector3) -> Transform3D:
	var ahead: Vector3 = pl.slots[k - 1] if k > 0 else pl.at
	var f := Vector2(ahead.x - p.x, ahead.z - p.z)
	var h := atan2(f.x, f.y) if f.length() > 0.01 else 0.0
	return Transform3D(Basis(Vector3.UP, h + PI), p)


## Queue spots from the counter out into the room, on free cells (a line that bends round tables).
func _queue_slots(pl: Dictionary, room: Dictionary, fl: Dictionary) -> void:
	var at := Vector2(pl.at.x, pl.at.z)
	var dir: Vector2 = (room.centroid - at).normalized()
	var p := at
	var start := Vector2i(-99999, 0)
	for k in 12:                      # first free cell out from the counter
		var c := _cell(at + dir * (0.8 + k * 0.4))
		if fl.fy.has(c):
			start = c
			p = at + dir * (0.8 + k * 0.4)
			break
	if start.x == -99999:
		pl.slots = [Vector3(at.x, pl.at.y, at.y)]
		return
	var slots := []
	for k in 8:
		var placed := false
		for turn in [0.0, 0.45, -0.45, 0.9, -0.9]:
			var q := p + dir.rotated(turn) * (0.0 if k == 0 else 0.75)
			var c := _cell(q)
			if fl.fy.has(c):
				slots.append(Vector3(q.x, fl.fy[c], q.y))
				if k > 0:
					dir = (q - p).normalized()
				p = q
				placed = true
				break
		if not placed:
			break
	pl.slots = slots


## The served person carries the food to a free seat in the dining room. Viking Marketplace: no tray (CSU's
## reports call it tray-less; research note); the retail counters: a tray (placed by rule).
func _carry(id: int, pl: Dictionary, room: Dictionary, s: Dictionary, fl: Dictionary) -> bool:
	var free := []
	for i in room.seats.size():
		if not room.ids.has(i) and not _claimed(room, i):
			free.append(i)
	if free.is_empty():
		return false
	var i: int = free[_rng.randi() % free.size()]
	var st: Dictionary = room.seats[i]
	var dest := _free_near(fl, Vector2(st.pos.x, st.pos.z) + Vector2(st.f.x, st.f.z) * -0.2)
	var from := Vector2(pl.pos[0].x, pl.pos[0].z)
	var path := _path(fl, from, dest)
	if path.is_empty():
		return false
	path.append(st.pos)
	var tray: bool = pl.key != "viking_marketplace" and pl.key != "viking_express"
	# codex/food: only leave the queue with a dish from its operating counter.
	var dish: String = _food.dish_for_counter(pl.key, id) if pl.open else ""
	if dish.is_empty(): return false
	crowd._people[id].food_dish = dish
	crowd.set_anim(id, "carry_tray") # codex/food: both trays and plates use the carrying pose.
	_walkers.append({"id": id, "site": s.id, "fk": s.fk, "pts": path, "k": 0, "speed": 1.0 + _rng.randf() * 0.2, "pause": 0.0,
		"h": 0.0, "pos": pl.pos[0], "food_tray": tray, "leaving": false, "carry": true, "seat": [room, i]})
	return true


func _claimed(room: Dictionary, i: int) -> bool:
	for w in _walkers:
		if w.seat != null and w.seat[0] == room and w.seat[1] == i:
			return true
	return false


# ---------------------------------------------------------------------------------------------------------------
# Corridor walkers.

func _spawn(s: Dictionary) -> void:
	if s.fk == -9999:
		return
	var fl: Dictionary = s.floors[s.fk]
	if fl.astar == null or fl.walk.size() < 8:
		return
	var cap := 0
	if s.open:
		cap = clampi(int(fl.area / 16.0), 3, max_walkers)      # at a full class change, one per 16 m² of corridor
		cap = int(round(cap * (0.08 + 0.92 * Rules.corridor_level(_h, _dow, _cc))))
	var here := 0
	for w in _walkers:
		if w.site == s.id and not w.leaving and not w.carry:
			here += 1
			if not s.open and w.fk == s.fk:
				w.leaving = true              # closing: everyone heads for the door
				var dest := _exit_cell(fl, s, Vector2(w.pos.x, w.pos.z))
				var path := _path(fl, Vector2(w.pos.x, w.pos.z), dest)
				if not path.is_empty():
					w.pts = path
					w.k = 0
	# Too many (the clock moved on): drop some that cannot be seen.
	if here > cap:
		for w in _walkers.duplicate():
			if here <= cap:
				break
			if w.site == s.id and not w.carry and _hidden(w.pos) and w.pos.distance_to(_cam_pos) > 10.0:
				_remove_walker(w)
				here -= 1
	var placed := 0
	var total := _walkers.size()
	# The first time a floor comes in range it is peopled at once, seen or not (as the first fill of a room's
	# seats): otherwise a busy corridor you arrive in would only fill from behind you.
	var seed: bool = not fl.get("seeded", false)
	fl.seeded = true
	var per := cap if seed else 3
	while here < cap and placed < per and total < max_walkers:
		var ok := false
		for tries in 8:
			var c: Vector2i = fl.walk[_rng.randi() % fl.walk.size()]
			var p := Vector3((c.x + 0.5) * C, fl.fy[c], (c.y + 0.5) * C)
			var d := Vector2(p.x - _focus.x, p.z - _focus.z).length()
			if d < (3.0 if seed else 8.0) or d > RANGE or (not seed and not _hidden(p)):
				continue
			var crowded := false
			for w in _walkers:
				if w.pos.distance_to(p) < 2.5:
					crowded = true
					break
			if crowded:
				continue
			var w := {"id": crowd.add(CrowdMM.wardrobe_look(_rng.randi() % 100000, "rec" if s.id == "in_RC" else ""), Transform3D(Basis(), p), "walk", 0.0),
				"site": s.id, "fk": s.fk, "pts": PackedVector3Array(), "k": 0, "speed": 1.1 + _rng.randf() * 0.45, "pause": 0.0,
				"h": _rng.randf() * TAU, "pos": p, "leaving": false, "carry": false, "seat": null}
			_new_goal(w, fl)
			_walkers.append(w)
			ok = true
			break
		placed += 1
		total += 1
		if ok:
			here += 1


func _new_goal(w: Dictionary, fl: Dictionary) -> void:
	for tries in 6:
		var c: Vector2i = fl.walk[_rng.randi() % fl.walk.size()]
		var to := Vector2((c.x + 0.5) * C, (c.y + 0.5) * C)
		if to.distance_to(Vector2(w.pos.x, w.pos.z)) < 6.0:
			continue
		var path := _path(fl, Vector2(w.pos.x, w.pos.z), c)
		if not path.is_empty():
			w.pts = path
			w.k = 0
			w.off = Vector2(_rng.randf() - 0.5, _rng.randf() - 0.5) * 0.5
			w.speed = clampf(w.speed + (_rng.randf() - 0.5) * 0.15, 0.95, 1.6)
			return
	w.pts = PackedVector3Array()
	w.pause = 1.0


func _remove_walker(w: Dictionary) -> void:
	crowd.remove(w.id)
	_walkers.erase(w)


func _move(dt: float) -> void:
	var pp: Vector3 = main.player.global_position
	for wi in range(_walkers.size() - 1, -1, -1):
		var w: Dictionary = _walkers[wi]
		var s = sites.get(w.site)
		if s == null or s.fk != w.fk:
			_remove_walker(w)              # the player left that floor: the floor is not drawn
			continue
		var fl: Dictionary = s.floors[w.fk]
		var moved := 0.0
		if w.pause > 0.0:
			w.pause -= dt
		elif w.k >= w.pts.size():
			if w.carry:
				var room: Dictionary = w.seat[0]
				var i: int = w.seat[1]
				if not room.ids.has(i):
					room.ids[i] = w.id
					if room.kind == "dining":
						room.eat[i] = 180.0 + _rng.randf() * 300.0
					var st: Dictionary = room.seats[i]
					crowd.set_xform(w.id, _seat_xf(st))
					crowd.set_speed(w.id, 0.0)
					crowd.set_anim(w.id, w.get("sit", "sit_eat"))
					_walkers.erase(w)
					continue
				w.carry = false
				crowd.set_anim(w.id, "walk")
			if w.leaving:
				if _hidden(w.pos) or not s.open:
					_remove_walker(w)
					continue
				w.leaving = false             # out of the room in view: carry on as a corridor walker
			if fl.astar:
				_new_goal(w, fl)
			w.pause = _rng.randf() * 2.5 if _rng.randf() < 0.4 else 0.0
		else:
			var to: Vector3 = w.pts[w.k]
			# Not in single file: each walker keeps a little to one side of the grid path (re-picked per path) and
			# drifts slowly; carriers and arrivals keep to the path, since it ends on a seat.
			if not w.carry and w.k < w.pts.size() - 1:
				var off: Vector2 = w.get("off", Vector2.ZERO)
				var nudge := Vector2(to.x + off.x, to.z + off.y)
				if fl.fy.has(_cell(nudge)):
					to = Vector3(nudge.x, to.y, nudge.y)
			var p: Vector3 = w.pos
			var d := Vector2(to.x - p.x, to.z - p.z)
			var L := d.length()
			var step: float = w.speed * dt
			var np: Vector3
			if L <= step:
				np = to
				w.k += 1
			else:
				np = p + Vector3(d.x, 0.0, d.y) / L * step
				np.y = lerpf(p.y, to.y, minf(1.0, step / L))
			# Avoidance (scripts/crowds/bodies.gd: the navigation server's RVO agents): round the player and the
			# others, on walkable cells only; a walker the player blocks waits, then sidesteps.
			var cr = main.features.get("crowds")
			if cr and cr.bodies and dt > 0.0:
				var v := (np - p) / dt
				var sv: Vector3 = cr.bodies.steer(Vector2i(crowd.get_instance_id(), w.id), p, v)
				if not sv.is_equal_approx(v):
					var cand := Vector3(p.x + sv.x * dt, np.y, p.z + sv.z * dt)
					if fl.fy.has(_cell(Vector2(cand.x, cand.z))):
						np = cand
			# Keep a little room from the player and each other (old innerlink.js: 0.65 m and 0.6 m).
			if not w.carry and w.k < w.pts.size():
				var dp := Vector2(np.x - pp.x, np.z - pp.z)
				if absf(pp.y - np.y) < 1.2 and dp.length() < 0.65 and dp.length() > 1e-3:
					var off := dp.normalized() * (0.65 - dp.length())
					if fl.fy.has(_cell(Vector2(np.x + off.x, np.z + off.y))):
						np.x += off.x
						np.z += off.y
			# Never into the player (owner, 3 Dec 2026: nobody overlaps): a step that ends within 0.65 m of the player
			# and closer than before is not taken; the walker waits until there is room.
			if absf(pp.y - np.y) < 1.2:
				var dn := Vector2(np.x - pp.x, np.z - pp.z).length()
				if dn < 0.65 and dn < Vector2(p.x - pp.x, p.z - pp.z).length():
					np = p
			moved = Vector2(np.x - p.x, np.z - p.z).length()
			if moved > 0.002:
				var want := atan2(np.x - p.x, np.z - p.z)
				var dh := wrapf(want - w.h, -PI, PI)
				w.h += clampf(dh * minf(1.0, dt * 9.0), -5.0 * dt, 5.0 * dt)
			w.pos = np
		crowd.set_xform(w.id, Transform3D(Basis(Vector3.UP, w.h + PI), w.pos))
		crowd.set_speed(w.id, moved / maxf(dt, 1e-4))
	# Diners who have finished eating leave (out of sight: just gone; in sight: they get up and walk out).
	for id in sites:
		var s: Dictionary = sites[id]
		for room in s.rooms:
			if room.kind != "dining" or room.eat.is_empty():
				continue
			for i in room.eat.keys():
				room.eat[i] -= dt
				if room.eat[i] <= 0.0 and room.ids.has(i):
					if _hidden(room.seats[i].pos, room):
						crowd.remove(room.ids[i])
						room.ids.erase(i)
						room.eat.erase(i)
					elif s.fk != -9999:
						_stand_up(room, i, s)
					else:
						room.eat[i] = 30.0


# ---------------------------------------------------------------------------------------------------------------

static func _centroid(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in p:
		c += v
	return c / maxf(1.0, p.size())


static func _nearest_on(P: PackedVector2Array, q: Vector2) -> Vector2:
	var best := P[0]
	var bd := INF
	for i in P.size():
		var a := P[i]
		var b := P[(i + 1) % P.size()]
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		if c.distance_to(q) < bd:
			bd = c.distance_to(q)
			best = c
	return best


static func _grow(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(p, d)
	return g[0] if not g.is_empty() else p
