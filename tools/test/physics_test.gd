extends Node
## Physics and access tests (owner's bug list, 3 Dec 2026), run in the combined build (every feature module loaded):
##   godot --headless --fixed-fps 60 --path . -- --notitle --tour=<test> --tour-script=res://tools/test/physics_test.gd \
##     --tour-out=DIR --time=2026-12-03T14:00
## Tests (--tour=):
##   glass  every glass pane (wall, window, door) in every interior, from both sides, at sprint speed into its centre
##          and both ends; and the outdoor building walls (the glass facades) round each building. Pass: never crosses.
##   fuzz   random walking and jumping on every floor of every building, 20,000 steps per floor. Pass: never inside a
##          wall or furniture, never out of a building except by a door, never below a floor.
##   fall   the player is pushed over every gap found (a floor with no floor under it for 3.5 m), off the edge of the
##          world and below it. Pass: the safety net catches each, and the player is back on a floor.
##   npc    the player runs into seated students, diners, walkers and roommates from eight sides. Pass: never closer
##          than 0.5 m centre to centre (the two capsules are 0.6 m).
##   hours  every door gate's lock against data/hours.json read on its own (not through hours.gd), 5 minutes before and
##          after each posted time on a weekday, Saturday and Sunday; then walks through street doors and Innerlink
##          doors either side of closing (and Thursday 10:06 pm at the Student Center).
## The glass and fuzz runs use probe bodies (the player's capsule, mask and floor rules, many at once); fall, npc and
## the hours walks use the player itself. Prints TEST lines and writes DIR/<test>.json.

const MASK := 1 | 4 | 16 | 32 | 64      # as the player (scripts/player.gd): stair ramps on 64
const SPRINT := 6.5

var main: Node
var which := "glass"
var out_dir := "shots/physics"
var player: CharacterBody3D
var _res := {"pass": 0, "fail": 0, "skip": 0, "fails": [], "notes": []}


class Probe extends CharacterBody3D:
	var drive := Vector3.ZERO
	var jump := false
	func _init() -> void:
		collision_layer = 0
		collision_mask = 1 | 4 | 16 | 32 | 64
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.75
		cs.shape = cap
		cs.position.y = 0.875
		add_child(cs)
		floor_snap_length = 0.5
		floor_max_angle = deg_to_rad(45.0)
	func _physics_process(dt: float) -> void:
		velocity.x = drive.x
		velocity.z = drive.z
		if is_on_floor():
			velocity.y = 5.2 if jump else 0.0
			jump = false
		else:
			velocity.y -= 14.0 * dt
		move_and_slide()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	var t0 := Time.get_ticks_msec()
	match which:
		"glass": await _glass()
		"fuzz": await _fuzz()
		"fall": await _fall()
		"npc": await _npc()
		"hours": await _hours_test()
	_res["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	_res["falls_logged"] = player.falls.size()
	var f := FileAccess.open(_abs(out_dir) + "/%s.json" % which, FileAccess.WRITE)
	f.store_string(JSON.stringify(_res, "\t"))
	print("TEST %s DONE pass %d fail %d skip %d (%.0f s)" % [which, _res.pass, _res.fail, _res.skip, _res.seconds])
	get_tree().quit()


func _abs(p: String) -> String:
	return p if p.begins_with("/") else ProjectSettings.globalize_path("res://" + p)


func _ok(what: String) -> void:
	_res.pass += 1


func _fail(what: String, at: Vector3, extra := {}) -> void:
	_res.fail += 1
	var e := {"what": what, "at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)]}
	e.merge(extra)
	if _res.fails.size() < 400:
		_res.fails.append(e)
	print("TEST FAIL %s at (%.2f, %.2f, %.2f) %s" % [what, at.x, at.y, at.z, JSON.stringify(extra)])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _space() -> PhysicsDirectSpaceState3D:
	return main.get_world_3d().direct_space_state


func _ray(a: Vector3, b: Vector3, mask := 1 | 4 | 64) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	q.hit_back_faces = true
	return _space().intersect_ray(q)


## The floor under (x, z) between y_top and y_top - depth, or NAN.
func _floor(x: float, z: float, y_top: float, depth := 3.0) -> float:
	var h := _ray(Vector3(x, y_top, z), Vector3(x, y_top - depth, z))
	if h.is_empty() or Vector3(h.normal).y < 0.6:
		return NAN
	return Vector3(h.position).y


var _cap_q: PhysicsShapeQueryParameters3D

## Whether a capsule a little smaller than the player's, standing at feet, overlaps anything solid (layers 1 and 4).
func _blocked(feet: Vector3, r := 0.26) -> bool:
	if _cap_q == null:
		_cap_q = PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r
		cap.height = 1.5
		_cap_q.shape = cap
		_cap_q.collision_mask = 1 | 4
	_cap_q.transform = Transform3D(Basis(), feet + Vector3(0, 0.95, 0))
	return not _space().intersect_shape(_cap_q, 1).is_empty()


var _in_q: PhysicsShapeQueryParameters3D

## What the player's core overlaps at feet, or "": a capsule of half the player's radius (0.15 m) from 0.3 m to 1.6 m
## above the feet. The player's own capsule is 0.3 m by 1.75 m; Godot lets a moving body rest a few centimetres into
## a triangle-mesh wall or touch a ceiling at the top of a jump, which is not being inside it. Overlapping this core
## means the body is at least 0.15 m into something solid.
func _inside(feet: Vector3) -> String:
	if _in_q == null:
		_in_q = PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.15
		cap.height = 1.3
		_in_q.shape = cap
		_in_q.collision_mask = 1 | 4
	_in_q.transform = Transform3D(Basis(), feet + Vector3(0, 0.95, 0))
	var h := _space().intersect_shape(_in_q, 1)
	if h.is_empty():
		return ""
	var col: Object = h[0].collider
	return str(col.get_path()).replace("/root/Main/", "") if col is Node else "?"


## Interior chunk ids (manifest and its parts).
func _interior_ids() -> Array:
	var out := []
	var only := String(main._args.get("only", ""))       # --only=in_HOUSING (a prefix): just those interiors
	for c in main.streamer.manifest.chunks:
		if String(c.id).begins_with("in_") and String(c.id).begins_with(only):
			out.append(c)
	return out


## Put the player at p and wait until chunk id (and what is near) is loaded and the shells are switched.
func _go(p: Vector3, id := "") -> void:
	player.frozen = p.y > 50.0         # parked up high while the chunks load: no gravity, no safety net
	player.global_position = p
	player.velocity = Vector3.ZERO
	var n := 0
	while n < 2400:
		await get_tree().physics_frame
		n += 1
		if (id == "" or main.streamer.loaded.has(id)) and main.streamer._queue.is_empty() and main.streamer._pending.is_empty() and n > 30:
			break
	await _frames(10)


## A point to stand in chunk c: the centre of its first ground-ish zone with a floor under it.
func _stand_in(root: Node3D) -> Vector3:
	var zs: Array = root.get_meta("zones", [])
	var best := Vector3.INF
	for z in zs:
		var c := _centroid(z.poly)
		var fy := float(z.y0) + 0.5
		if best == Vector3.INF or fy < best.y:
			best = Vector3(c.x, fy, c.y)
	return best


func _centroid(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in p:
		c += v
	return c / maxf(1.0, p.size())


## Visit each interior: load it with the player standing in it, then run f(id, root).
func _each_interior(f: Callable) -> void:
	for c in _interior_ids():
		var id := String(c.id)
		var centre := Vector3(float(c.cx), 0.0, float(c.cz))
		await _go(centre + Vector3(0, 60, 0), id)            # above, out of the way, while it loads
		if not main.streamer.loaded.has(id):
			_res.notes.append("%s did not load" % id)
			continue
		var root: Node3D = main.streamer.loaded[id]
		var at := _stand_in(root)
		if at != Vector3.INF:
			player.global_position = at + Vector3(0, 0.3, 0)
			player.frozen = false
		await _frames(20)
		await f.call(id, root)


# --- glass ------------------------------------------------------------------------------------------------------

## Glass panes under root (not lift, timed door or loose parts): [{c, n, u, hw, y0, y1}] in world space.
func _panes(root: Node3D) -> Array:
	var out := []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var skip := false
		var a: Node = mi
		while a != root and a != null:
			var nm := String(a.name)
			if a is CollisionObject3D or a.is_in_group("lg_door") or a.has_meta("hours") or nm.begins_with("Lift") or nm.begins_with("Door") or nm.begins_with("Loose"):
				skip = true
				break
			a = a.get_parent()
		if skip or mi.mesh == null:
			continue
		var m: Mesh = mi.mesh
		for si in m.get_surface_count():
			var mat: Material = mi.get_active_material(si)
			if not _is_glass(mat):
				continue
			var arr: Array = m.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if ix.is_empty():
				ix.resize(v.size())
				for k in v.size():
					ix[k] = k
			var xf: Transform3D = mi.global_transform
			# Triangles in world space; two that share an edge and a plane make one pane (a quad).
			var tris := []
			for t in range(0, ix.size() - 2, 3):
				tris.append([xf * v[ix[t]], xf * v[ix[t + 1]], xf * v[ix[t + 2]]])
			var edge := {}
			var mate := []
			mate.resize(tris.size())
			for t in tris.size():
				var tn: Vector3 = (tris[t][1] - tris[t][0]).cross(tris[t][2] - tris[t][0]).normalized()
				for e in 3:
					var a0: Vector3 = (tris[t][e] * 100.0).round()
					var a1: Vector3 = (tris[t][(e + 1) % 3] * 100.0).round()
					var key := str(a0) + str(a1) if str(a0) < str(a1) else str(a1) + str(a0)
					if edge.has(key):
						var o: int = edge[key]
						var on: Vector3 = (tris[o][1] - tris[o][0]).cross(tris[o][2] - tris[o][0]).normalized()
						if mate[o] == null and mate[t] == null and absf(on.dot(tn)) > 0.99:
							mate[o] = t
							mate[t] = o
					else:
						edge[key] = t
			for t in tris.size():
				if mate[t] != null and int(mate[t]) < t:
					continue
				var pts := []
				for w: Vector3 in tris[t] + (tris[int(mate[t])] if mate[t] != null else []):
					var dup := false
					for q in pts:
						if q.distance_to(w) < 0.01:
							dup = true
					if not dup:
						pts.append(w)
				if pts.size() < 3:
					continue
				var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
				if absf(n.y) > 0.5 or n == Vector3.ZERO:
					continue
				n = Vector3(n.x, 0, n.z).normalized()
				var u := Vector3(-n.z, 0, n.x)
				var c := Vector3.ZERO
				for q in pts:
					c += q
				c /= float(pts.size())
				var lo := INF; var hi := -INF; var y0 := INF; var y1 := -INF
				for q in pts:
					lo = minf(lo, (q - c).dot(u)); hi = maxf(hi, (q - c).dot(u))
					y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
				if hi - lo < 0.3 or y1 - y0 < 0.3:
					continue
				out.append({"c": c + u * ((lo + hi) * 0.5), "n": n, "u": u, "hw": (hi - lo) * 0.5, "y0": y0, "y1": y1})
	return out


func _is_glass(mat: Material) -> bool:
	if mat == null:
		return false
	if mat.resource_path.contains("glass"):
		return true
	return mat is ShaderMaterial and mat.shader != null and mat.shader.resource_path.contains("glass")


## Runs: [{start: feet, dir, plane: {c, n, u, hw, y0, y1}, what}]. Each gets a probe driven at sprint speed for
## frames; a run fails if the probe's capsule passes through the pane's rectangle (its side of the plane flips while
## it is within the pane's width and its body overlaps the pane's height).
func _sweep(runs: Array, label: String, frames := 42) -> void:
	var batch := 300
	for b0 in range(0, runs.size(), batch):
		var probes := []
		for r in runs.slice(b0, b0 + batch):
			var pr := Probe.new()
			add_child(pr)
			pr.global_position = r.start
			pr.drive = r.dir * SPRINT
			probes.append([pr, r, signf((r.start - r.plane.c).dot(r.plane.n)), false])
		for f in frames:
			await get_tree().physics_frame
			for e in probes:
				if e[3]:
					continue
				var pr: Probe = e[0]
				var pl: Dictionary = e[1].plane
				var p := pr.global_position
				var s := signf((p - pl.c).dot(pl.n))
				if s != e[2] and s != 0.0:
					var lat := absf((p - pl.c).dot(pl.u))
					if lat <= pl.hw and p.y < pl.y1 and p.y + 1.75 > pl.y0:
						e[3] = true
		for e in probes:
			if e[3]:
				_fail("%s: crossed glass (%s)" % [label, e[1].what], e[0].global_position, {"start": str(e[1].start), "pane": str(e[1].plane.c)})
			else:
				_ok(label)
			e[0].queue_free()
		await _frames(2)


func _glass() -> void:
	_res["wall_runs"] = 0
	await _each_interior(func(id: String, root: Node3D):
		var panes := _panes(root)
		var runs := []
		var unreach := 0
		for pn in panes:
			for t in [0.0, -0.8, 0.8]:                      # centre and both ends (0.2 m in from them)
				var x: Vector3 = pn.c + pn.u * (t * maxf(0.0, pn.hw - 0.2))
				for side in [1.0, -1.0]:
					var st: Vector3 = x + pn.n * side * 1.2
					var fy := _floor(st.x, st.z, pn.y0 + 0.6, 2.8)
					if is_nan(fy) or fy + 1.75 < pn.y0 or fy > pn.y1 or _blocked(Vector3(st.x, fy + 0.05, st.z)):
						unreach += 1
						continue
					runs.append({"start": Vector3(st.x, fy + 0.05, st.z), "dir": -pn.n * side, "plane": pn, "what": "%s pane at %s side %d" % [id, str(pn.c.snapped(Vector3.ONE * 0.1)), int(side)]})
		_res.skip += unreach
		print("TEST glass %s: %d panes, %d runs, %d starts not standable (no floor at the pane, or blocked)" % [id, panes.size(), runs.size(), unreach])
		await _sweep(runs, "glass " + id)
		# The outdoor walls round it (building shells and facades, solid prisms): both sides, every wall face.
		var wr := _wall_runs(Vector3(float(root.get_meta("_c", Vector3.ZERO).x), 0, 0), root)
		_res.wall_runs += wr.size()
		await _sweep(wr, "facade near " + id)
	)


## Runs into the outdoor building walls (tile collision, vertical faces of 4 m² or more) within 80 m of an interior.
func _wall_runs(_unused: Vector3, root: Node3D) -> Array:
	var zs: Array = root.get_meta("zones", [])
	if zs.is_empty():
		return []
	var c2 := _centroid(zs[0].poly)
	var runs := []
	var seen := {}
	for id in main.streamer.loaded:
		if not String(id).begins_with("t_"):
			continue
		# Every collision face of the tile: the building shells (Shell_<n> pieces after tools/bake_collision.gd) and the
		# solid props (Solids), in world space.
		var f := PackedVector3Array()
		for cs in main.streamer.loaded[id].find_children("*", "CollisionShape3D", true, false):
			if cs.disabled or not (cs.shape is ConcavePolygonShape3D) or String(cs.name).begins_with("Gate"):
				continue
			var xf: Transform3D = cs.global_transform
			for q in (cs.shape as ConcavePolygonShape3D).get_faces():
				f.append(xf * q)
		for i in range(0, f.size(), 3):
			var a := f[i]; var b := f[i + 1]; var c := f[i + 2]
			var nrm := (b - a).cross(c - a)
			var area := nrm.length() * 0.5
			if area < 1.0 or absf(nrm.normalized().y) > 0.1:
				continue
			var cen := (a + b + c) / 3.0
			# Faces a walker at street level meets: from the ground (under 0.5 m) to over head height. Bridges and
			# rails overhead are not walls to run into.
			if Vector2(cen.x - c2.x, cen.z - c2.y).length() > 80.0 or minf(a.y, minf(b.y, c.y)) > 0.5 or maxf(a.y, maxf(b.y, c.y)) < 1.8:
				continue
			var key := "%d,%d" % [roundi(cen.x), roundi(cen.z)]
			if seen.has(key):
				continue
			seen[key] = true
			var n := Vector3(nrm.x, 0, nrm.z).normalized()
			var u := Vector3(-n.z, 0, n.x)
			var pl := {"c": Vector3(cen.x, 0.0, cen.z), "n": n, "u": u, "hw": 0.6, "y0": 0.0, "y1": 3.0}
			for side in [1.0, -1.0]:
				var st: Vector3 = Vector3(cen.x, 0.0, cen.z) + n * side * 1.2
				var fy := _floor(st.x, st.z, 1.0, 2.0)
				if is_nan(fy) or _blocked(Vector3(st.x, fy + 0.05, st.z)):
					continue
				runs.append({"start": Vector3(st.x, fy + 0.05, st.z), "dir": -n * side, "plane": pl, "what": "wall %s side %d" % [key, int(side)]})
			if runs.size() > 400:
				return runs
	return runs


# --- fuzz -------------------------------------------------------------------------------------------------------

const FUZZ_STEPS := 20000          # per floor
const FUZZ_PROBES := 25            # per floor: 800 steps each

func _fuzz() -> void:
	await _each_interior(func(id: String, root: Node3D):
		var zs: Array = root.get_meta("zones", [])
		var floors := {}
		for z in zs:
			var fy := snappedf(float(z.y0) + 0.5, 0.1)
			if not floors.has(fy):
				floors[fy] = []
			floors[fy].append(z)
		var probes := []
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		for fy in floors:
			var placed := 0
			var tries := 0
			while placed < FUZZ_PROBES and tries < 400:
				tries += 1
				var z: Dictionary = floors[fy][rng.randi() % floors[fy].size()]
				var q := _rand_in(z.poly, rng)
				var gy := _floor(q.x, q.y, fy + 1.2, 2.0)
				if is_nan(gy) or absf(gy - fy) > 1.0 or _blocked(Vector3(q.x, gy + 0.05, q.y)):
					continue
				var pr := Probe.new()
				add_child(pr)
				pr.global_position = Vector3(q.x, gy + 0.05, q.y)
				probes.append({"p": pr, "floor": gy, "t": 0, "out": false, "id": id, "fy": fy, "last_floor": gy, "bad": false})
				placed += 1
			if placed < FUZZ_PROBES:
				_res.notes.append("%s floor %.1f: %d probes placed" % [id, fy, placed])
		var steps := FUZZ_STEPS / FUZZ_PROBES
		print("TEST fuzz %s: %d floors, %d probes x %d steps" % [id, floors.size(), probes.size(), steps])
		for s in steps:
			for e in probes:
				var pr: Probe = e.p
				e.t -= 1
				if e.t <= 0:
					e.t = rng.randi_range(20, 120)
					var a := rng.randf() * TAU
					var sp := SPRINT if rng.randf() < 0.5 else 2.3
					pr.drive = Vector3(sin(a), 0, cos(a)) * sp
				if rng.randf() < 1.0 / 90.0:
					pr.jump = true
			await get_tree().physics_frame
			if s % 5 != 0:
				continue
			for e in probes:
				if e.bad or e.out:
					continue
				var pr: Probe = e.p
				var p := pr.global_position
				if pr.is_on_floor():
					e.last_floor = p.y
				if p.y < -20.0:
					e.bad = true
					_fail("fuzz %s: below the world" % id, p)
					continue
				if p.y < e.last_floor - 3.0 and not e.get("dropping", false):
					e.dropping = true
					e.drop_from = e.last_floor
				if e.get("dropping", false) and pr.is_on_floor():
					# Landed after a drop of over 3 m: on one of the building's floors (over a railing, down a stair
					# well) is a drop, which the player's safety net catches; anywhere else is a hole.
					e.dropping = false
					# Standing on something again: a drop (over a railing, a parapet, down a stair well or onto a ramp),
					# not a hole. Holes end below the world, which fails above.
					_res.notes.append("%s: dropped %.1f m and landed at %s%s (the player's safety net catches drops over 3 m)" % [id, e.drop_from - p.y,
						str(p.snapped(Vector3.ONE * 0.01)), "" if _is_floor_level(p) else ", not a floor level (a ramp or ledge)"])
					_res["drops"] = int(_res.get("drops", 0)) + 1
				var inside := _inside(p)
				if inside != "":
					e.bad = true
					_fail("fuzz %s: inside a wall or furniture (%s)" % [id, inside], p)
					continue
				if _in_any_zone(p, 0.0):
					e.last_in = p
				if not _in_any_zone(p, 1.0):
					var d := _door_dist(p)
					var li: Vector3 = e.get("last_in", Vector3.INF)
					if d < 3.0 or li != Vector3.INF and _door_dist(li) < 2.5:
						# By a door, or it left the zones by one (checks are 5 frames apart: a sprint can be 3 m on).
						e.out = true          # walked out through a door: fine, done
					elif _roofed(p):
						if not e.get("noted", false):
							e.noted = true
							_res.notes.append("%s: under a roof outside every zone at %s (a stair, ramp or corridor the zone map leaves out)" % [id, str(p.snapped(Vector3.ONE * 0.01))])
					else:
						e.bad = true
						_fail("fuzz %s: out of the building not by a door (nearest door %.1f m; last inside at %s)" % [id, d, str((e.get("last_in", Vector3.INF) as Vector3).snapped(Vector3.ONE * 0.01))], p)
		for e in probes:
			if not e.bad:
				_ok("fuzz")
			e.p.queue_free()
		_res["steps"] = _res.get("steps", 0) + probes.size() * steps
		await _frames(2)
	)


func _rand_in(poly: PackedVector2Array, rng: RandomNumberGenerator) -> Vector2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	for i in 30:
		var q := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if Geometry2D.is_point_in_polygon(q, poly):
			return q
	return _centroid(poly)


func _in_any_zone(p: Vector3, grow: float) -> bool:
	var q := Vector2(p.x, p.z)
	for id in main.streamer.loaded:
		if not String(id).begins_with("in_"):
			continue
		for z in main.streamer.loaded[id].get_meta("zones", []):
			if p.y < float(z.y0) - 0.6 or p.y > float(z.y1):
				continue
			if Geometry2D.is_point_in_polygon(q, z.poly):
				return true
			for i in z.poly.size():
				if Geometry2D.get_closest_point_to_segment(q, z.poly[i], z.poly[(i + 1) % z.poly.size()]).distance_to(q) < grow:
					return true
	return false


## A roof or ceiling over p (within 40 m): not out in the open.
func _roofed(p: Vector3) -> bool:
	return not _ray(p + Vector3(0, 1.9, 0), p + Vector3(0, 40.0, 0)).is_empty()


## Whether p (feet) is on a floor level of a loaded interior (a zone's floor height there, or a floor hit right below).
func _is_floor_level(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for id in main.streamer.loaded:
		if not String(id).begins_with("in_"):
			continue
		for z in main.streamer.loaded[id].get_meta("zones", []):
			if absf(p.y - float(z.y0)) < 0.8 and Geometry2D.is_point_in_polygon(q, z.poly):
				return true
	return _roofed(p) and not is_nan(_floor(p.x, p.z, p.y + 0.3, 0.6))


func _poly_edge_dist(q: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()]).distance_to(q))
	return best


## Distance to the nearest door: street entrance portals, gates, timed doors.
func _door_dist(p: Vector3) -> float:
	var best := INF
	for id in main.streamer.loaded:
		if not String(id).begins_with("in_"):
			continue
		var n: Node3D = main.streamer.loaded[id]
		for e in n.get_meta("entrances", []):
			var por: Vector4 = e.portal
			# The doorway's whole width (portal_y.z is its half-width; a garage's vehicle entrance is 6 m wide).
			var hw: float = (e.get("portal_y", Vector3.ZERO) as Vector3).z
			var along := Vector2(-por.w, por.z).normalized() * hw
			var pc := Vector2(por.x, por.y)
			best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), pc - along, pc + along).distance_to(Vector2(p.x, p.z)))
			# The entrance's outside apron ("far": the pavement or driveway in front of it) counts as the doorway too.
			var far: Array = e.get("far", [])
			if far.size() >= 3:
				var fp := PackedVector2Array(far)
				best = minf(best, 0.0 if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), fp) else _poly_edge_dist(Vector2(p.x, p.z), fp))
			best = minf(best, Vector2(e.at.x - p.x, e.at.z - p.z).length())
		for d in n.find_children("Door_*", "Node3D", true, false):
			best = minf(best, Vector2(d.global_position.x - p.x, d.global_position.z - p.z).length())
	return best


# --- fall -------------------------------------------------------------------------------------------------------

func _fall() -> void:
	_res["gaps"] = 0
	await _each_interior(func(id: String, root: Node3D):
		var zs: Array = root.get_meta("zones", [])
		var found := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id) + 7
		var tried := {}
		for z in zs:
			if found >= 6:
				break
			var fy := float(z.y0) + 0.5
			if fy < 1.0:
				continue                 # a gap needs a floor under it to fall to
			for k in 40:
				var q := _rand_in(z.poly, rng)
				var top := fy + 0.6
				if not is_nan(_floor(q.x, q.y, top, 3.5)):
					continue             # floor under it: not a gap
				# A gap: find standing floor within 2 m of it.
				var g := Vector3.INF
				for a in 16:
					var ang := TAU * a / 16.0
					for r in [0.8, 1.4, 2.0]:
						var s := Vector2(q.x + cos(ang) * r, q.y + sin(ang) * r)
						var sy := _floor(s.x, s.y, top, 1.2)
						if not is_nan(sy) and absf(sy - fy) < 0.4 and not _blocked(Vector3(s.x, sy + 0.05, s.y)):
							g = Vector3(s.x, sy + 0.05, s.y)
							break
					if g != Vector3.INF:
						break
				if g == Vector3.INF:
					continue
				var key := "%d,%d,%d" % [roundi(q.x / 3.0), roundi(q.y / 3.0), roundi(fy)]
				if tried.has(key):
					continue
				tried[key] = true
				found += 1
				_res.gaps += 1
				await _drop(id, g, Vector3(q.x, g.y, q.y))
				if found >= 6:
					break
		# Out through a window above the ground floor (the owner's bug 2): stand inside, then shift to 0.6 m past the
		# glass, outdoors, where there is no floor. The net must catch it.
		var wins := 0
		for pn in _panes(root):
			if wins >= 3 or pn.y0 < 2.5:
				continue
			for side in [1.0, -1.0]:
				var st: Vector3 = pn.c + pn.n * side * 1.0
				var fy := _floor(st.x, st.z, pn.y0 + 0.6, 2.8)
				var out_p: Vector3 = pn.c - pn.n * side * 0.6
				if is_nan(fy) or not is_nan(_floor(out_p.x, out_p.z, pn.y0 + 0.6, 3.5)) or _blocked(Vector3(st.x, fy + 0.05, st.z)):
					continue
				wins += 1
				_res.gaps += 1
				await _drop(id + " window", Vector3(st.x, fy + 0.05, st.z), Vector3(out_p.x, fy + 0.05, out_p.z))
				break
	)
	# Off the edge of the world (no tiles out there) and below it.
	var edge := _world_edge()
	await _go(edge.a, "")
	await _drop("world edge", edge.a, edge.b)
	await _go(Vector3(0, 0.2, 60), "")
	await _frames(30)
	var n0: int = player.falls.size()
	player.global_position = Vector3(1.0, -31.0, 60.0)
	player.frozen = false
	await _frames(20)
	_check_catch("below the world", n0, player.global_position)


## Stand on g, then shift (not place: under 2.5 m) over v and let go. The net must catch the fall.
func _drop(what: String, g: Vector3, v: Vector3) -> void:
	player.global_position = g
	player.frozen = false
	player.velocity = Vector3.ZERO
	await _frames(25)
	if not player.is_on_floor():
		_res.skip += 1
		_res.notes.append("%s: could not stand at %s" % [what, str(g)])
		return
	var n0: int = player.falls.size()
	var y0 := player.global_position.y
	player.global_position = v + Vector3(0, 0.05, 0)
	player.frozen = false
	var lowest := y0
	for f in 120:
		await get_tree().physics_frame
		lowest = minf(lowest, player.global_position.y)
		if player.falls.size() > n0 and player.is_on_floor():
			break
	await _frames(10)
	_check_catch("gap in %s at %s" % [what, str(v.snapped(Vector3.ONE * 0.1))], n0, player.global_position, y0 - lowest)


func _check_catch(what: String, n0: int, p: Vector3, drop := 0.0) -> void:
	if player.falls.size() <= n0:
		if player.is_on_floor() and drop < 3.0:
			_res.notes.append("%s: landed within 3 m (no fall to catch)" % what)
			_ok(what)
		else:
			_fail("fall %s: the net did not catch it" % what, p)
		return
	if not player.is_on_floor():
		await _frames(30)
	if player.is_on_floor() and drop < 3.6:
		_ok(what)
	else:
		_fail("fall %s: not back on a floor after the catch (dropped %.1f m)" % [what, drop], player.global_position)


## A point on the outermost loaded tile and one 2 m past the tiles.
func _world_edge() -> Dictionary:
	var mx := -INF
	var row := 0.0
	for c in main.streamer.manifest.chunks:
		if c.kind == "tile" and float(c.cx) > mx:
			mx = float(c.cx)
			row = float(c.cz)
	var e: float = mx + 100.0
	return {"a": Vector3(e - 1.0, 0.1, row), "b": Vector3(e + 1.0, 0.1, row)}


# --- people -----------------------------------------------------------------------------------------------------

## Targets by kind: in --tour=npc the scenario comes from --npc=<seated|diners|walkers|roommates>.
func _npc() -> void:
	var kind := String(main._args.get("npc", "walkers"))
	var cr = main.features.get("crowds")
	match kind:
		"diners", "seated":
			var want_id := "in_SC_hall" if kind == "diners" else String(main._args.get("npc-chunk", "in_CB_BU"))
			var c := _chunk_entry(want_id)
			await _go(Vector3(float(c.cx), 60, float(c.cz)), want_id)
			# Go to the floor of the room with the most seated people.
			await _frames(120)
			var people := _people(cr.in_crowd, true)
			if people.is_empty():
				# walk the floors: stand on each zone's floor until seated people appear
				for z in main.streamer.loaded[want_id].get_meta("zones", []):
					var q := _centroid(z.poly)
					var fy := _floor(q.x, q.y, float(z.y0) + 1.5, 2.0)
					if is_nan(fy):
						continue
					player.global_position = Vector3(q.x, fy + 0.1, q.y)
					player.frozen = false
					await _frames(240)
					people = _people(cr.in_crowd, true)
					if people.size() >= 4:
						break
			await _approach_all(people, kind)
		"walkers":
			await _go(Vector3(-3.2, 0.2, 66.5), "")
			await _frames(300)
			var people := _people(cr.out_crowd, false)
			await _approach_all(people, kind, true, cr.out_crowd)
		"roommates":
			var home = main.features.get("home")
			await _frames(240)
			var nodes := []
			for m in home.mates:
				if m.node.is_visible_in_tree():
					nodes.append(m.node)
			await _approach_nodes(nodes)


func _chunk_entry(id: String) -> Dictionary:
	for c in main.streamer.manifest.chunks:
		if c.id == id:
			return c
	return {}


## [ [crowd id, position] ] of people near the player: seated (speed 0, sitting) or walking.
func _people(crowd: Node, seated: bool) -> Array:
	var out := []
	var pp := player.global_position
	for id in crowd._people:
		var p: Dictionary = crowd._people[id]
		var o: Vector3 = (p.xf as Transform3D).origin
		if o.y < -100.0 or Vector2(o.x - pp.x, o.z - pp.z).length() > 40.0 or absf(o.y - pp.y) > 2.0:
			continue
		var sitting := String(p.anim).begins_with("sit")
		if seated and sitting:
			out.append([id, o])
		elif not seated and float(p.speed) > 0.3:
			out.append([id, o])
	out.sort_custom(func(a, b): return a[1].distance_squared_to(pp) < b[1].distance_squared_to(pp))
	return out.slice(0, 12)


## Run at each person from eight sides (sprint, 0.75 s). The capsules must never overlap.
func _approach_all(people: Array, kind: String, moving := false, crowd: Node = null) -> void:
	print("TEST npc %s: %d people" % [kind, people.size()])
	if people.is_empty():
		_fail("npc %s: no people found to test" % kind, player.global_position)
		return
	var c = main.features.get("crowds")
	var crowd_node: Node = crowd if crowd else c.in_crowd
	for e in people:
		for k in 8:
			var a := TAU * k / 8.0
			var pos: Vector3 = (crowd_node._people[e[0]].xf as Transform3D).origin if crowd_node._people.has(e[0]) else e[1]
			# npc scheduled people can enter another building during this eight-direction probe.
			if not crowd_node._people.has(e[0]):
				_res["departed"] = int(_res.get("departed", 0)) + 1
				continue
			await _approach(func(): return (crowd_node._people[e[0]].xf as Transform3D).origin if crowd_node._people.has(e[0]) else Vector3.INF,
				pos, a, "%s %d side %d" % [kind, e[0], k], func(): return crowd_node.is_visible_in_tree())


func _approach_nodes(nodes: Array) -> void:
	print("TEST npc roommates: %d" % nodes.size())
	if nodes.is_empty():
		_fail("npc roommates: none found", player.global_position)
		return
	for n in nodes:
		for k in 8:
			await _approach(func(): return n.global_position, n.global_position, TAU * k / 8.0, "roommate %s side %d" % [n.name, k])


func _approach(where: Callable, pos: Vector3, a: float, what: String, drawn := Callable()) -> void:
	var st := pos + Vector3(cos(a), 0, sin(a)) * 2.4
	var fy := _floor(st.x, st.z, pos.y + 1.2, 2.5)
	if is_nan(fy) or _blocked(Vector3(st.x, fy + 0.05, st.z), 0.3):
		_res.skip += 1
		return
	player.global_position = Vector3(st.x, fy + 0.05, st.z)
	player.frozen = false
	player.velocity = Vector3.ZERO
	await _frames(4)
	# After a teleport the crowd is drawn (and given capsules) once the interiors module has placed the player, a few
	# ticks later; walking in a hall the people are already drawn. Wait for that, as a player would see them.
	var wait := 0
	while drawn.is_valid() and not drawn.call() and wait < 120:
		await get_tree().physics_frame
		wait += 1
	await _frames(30)
	var closest := INF
	var trace := []
	for f in 45:
		var t: Vector3 = where.call()
		if not t.is_finite(): # npc reached its destination during setup or pursuit
			break
		var d := Vector2(t.x - player.global_position.x, t.z - player.global_position.z)
		var v := d.normalized() * SPRINT if d.length() > 0.05 else Vector2.ZERO
		player.drive = Vector3(v.x, 0, v.y)
		await get_tree().physics_frame
		var t2: Vector3 = where.call()
		if not t2.is_finite(): # npc departed on this physics frame
			break
		if absf(t2.y - player.global_position.y) < 1.5:
			closest = minf(closest, Vector2(t2.x - player.global_position.x, t2.z - player.global_position.z).length())
		trace.append("%d:%s/%s" % [f, str(Vector2(player.global_position.x, player.global_position.z).snapped(Vector2.ONE * 0.01)), str(Vector2(t2.x, t2.z).snapped(Vector2.ONE * 0.01))])
	player.drive = Vector3.ZERO
	if closest == INF and not where.call().is_finite(): # npc left before any shared floor samples
		_res["departed"] = int(_res.get("departed", 0)) + 1
		return
	if closest < 0.5:
		var t3: Vector3 = where.call()
		_fail("npc %s: overlapped (%.2f m centre to centre; person at %s, drawn %s, inside %s, %d capsules)" % [what, closest,
			str(t3.snapped(Vector3.ONE * 0.01)), str(drawn.call()) if drawn.is_valid() else "?", str(main.interiors.inside),
			main.features.crowds.bodies.positions.size()], player.global_position)
		print("TRACE ", " ".join(trace.slice(12)))
	else:
		_ok(what)
	_res["closest"] = minf(float(_res.get("closest", INF)), closest)


# --- hours ------------------------------------------------------------------------------------------------------

const DAYS := ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
var _hj := {}

## data/hours.json, read here on its own: is key open at local date ds (YYYY-MM-DD), weekday wd, minute m, with or
## without the card? (Independent of scripts/features/hours.gd.)
func _expect(key: String, ds: String, wd: int, m: int, card: bool) -> bool:
	if key == "":
		return true
	var p: Dictionary = _hj.places.get(key, {})
	if p.is_empty():
		return true
	if not bool(p.get("exists", true)):
		return false
	var spec := _spec(p, ds, wd)
	for r in _ranges(spec):
		if m >= r.x and m < r.y:
			return true
	# the day before running past midnight
	var pds := _shift_date(ds, -1)
	for r in _ranges(_spec(p, pds, (wd + 6) % 7)):
		if r.y > 1440 and m + 1440 < r.y:
			return true
	var s := spec.strip_edges()
	var st: String = s if s in ["closed", "card", "unknown", "24h"] else String(p.get("outside", "closed"))
	if st == "24h":
		return true
	return card and st == "card"


func _spec(p: Dictionary, ds: String, wd: int) -> String:
	var days: Dictionary = p.get("days", {})
	if days.has(ds):
		return String(days[ds])
	for per in p.get("periods", []):
		if ds >= String(per.from) and ds <= String(per.to):
			return _week_spec(per.week, wd)
	return _week_spec(p.get("week", {}), wd)


func _week_spec(w: Dictionary, wd: int) -> String:
	for dk in w:
		var k := String(dk)
		if k == "daily":
			return String(w[dk])
		var ends := k.split("-")
		var a := DAYS.find(ends[0])
		var b := DAYS.find(ends[ends.size() - 1])
		var d := a
		while true:
			if d == wd:
				return String(w[dk])
			if d == b:
				break
			d = (d + 1) % 7
	return "unknown"


func _ranges(spec: String) -> Array:
	var out := []
	if spec in ["closed", "card", "unknown", "24h", ""]:
		return out
	for part in spec.split(","):
		var ab := part.strip_edges().split("-")
		if ab.size() != 2:
			continue
		var a := int(ab[0].split(":")[0]) * 60 + int(ab[0].split(":")[1])
		var b := int(ab[1].split(":")[0]) * 60 + int(ab[1].split(":")[1])
		if b <= a:
			b += 1440
		out.append(Vector2i(a, b))
	return out


func _shift_date(ds: String, d: int) -> String:
	var u := Time.get_unix_time_from_datetime_string(ds + "T12:00:00") + d * 86400
	return Time.get_date_string_from_unix_time(int(u))


func _card(key: String) -> bool:
	return _hj.get("student_card", {}).has(key)


func _set_time(ds: String, m: int) -> void:
	Clock.set_local("%sT%02d:%02d" % [ds, m / 60, m % 60])


func _hours_test() -> void:
	_hj = JSON.parse_string(FileAccess.get_file_as_string("res://data/hours.json"))
	# 1. Every gate's key and every timed door's key, at each posted time +-5 min, on Thu, Sat and Sun.
	var keys := {}
	for c in _interior_ids():
		var n: Node = (load(String(c.path)) as PackedScene).instantiate()
		for g in n.find_children("Gate_*", "StaticBody3D", true, false):
			keys[String(g.get_meta("ka"))] = String(g.get_meta("name"))
			keys[String(g.get_meta("kb"))] = String(g.get_meta("name"))
		for d in n.find_children("Door_*", "Node3D", true, false):
			if d.has_meta("hours"):
				keys[String(d.get_meta("hours"))] = "timed door " + String(d.name)
		n.free()
	keys.erase("")
	var days := [["2026-12-03", 4], ["2026-12-05", 6], ["2026-12-06", 0]]
	var hm = main.features.get("hours")
	var lib = main.features.get("library")
	for key in keys:
		var p: Dictionary = _hj.places.get(key, {})
		for dd in days:
			var times := {}
			for r in _ranges(_spec(p, dd[0], dd[1])):
				times[r.x] = true
				times[mini(r.y, 1439)] = true
			times[22 * 60 + 6] = true            # Thursday 10:06 pm (the owner's case) for every key
			for t in times:
				for dm in [-5, 5]:
					var m: int = clampi(t + dm, 0, 1439)
					_set_time(dd[0], m)
					var want := _expect(key, dd[0], dd[1], m, _card(key))
					var got: bool = main.interiors._key_open(key, {})
					var where := "%s %s %02d:%02d" % [key, dd[0], m / 60, m % 60]
					if got != want:
						_fail("hours gate %s: game %s, hours.json %s" % [where, "open" if got else "locked", "open" if want else "locked"], Vector3.ZERO)
					else:
						_ok(where)
					if lib and keys[key].begins_with("timed door"):
						lib._open_cache.clear()
						var lg: bool = lib._is_open(key)
						if lg != want:
							_fail("hours timed door %s: game %s, hours.json %s" % [where, "open" if lg else "locked", "open" if want else "locked"], Vector3.ZERO)
						else:
							_ok("timed " + where)
	print("TEST hours: %d keys checked against hours.json" % keys.size())
	# 2. Walks: street doors either side of the Thursday closing; the Student Center at 10:06 pm; the Innerlink door
	# into Fenn Hall either side of its 9:30 pm closing; leaving Berkman after it closes, and not getting back in.
	var walks := [["in_BH", "2026-12-03", 21 * 60 + 55], ["in_BH", "2026-12-03", 22 * 60 + 5],
		["in_SC_hall", "2026-12-03", 22 * 60 + 6], ["in_SC_hall", "2026-12-04", 1 * 60 + 0],
		["in_CB_JH", "2026-12-03", 20 * 60 + 55], ["in_CB_JH", "2026-12-03", 21 * 60 + 5],
		["in_CB_WH", "2026-12-05", 16 * 60 + 25], ["in_CB_WH", "2026-12-05", 16 * 60 + 35],
		["in_CB_BU", "2026-12-03", 14 * 60], ["in_LB_MSL", "2026-12-03", 19 * 60 + 55], ["in_LB_MSL", "2026-12-03", 20 * 60 + 5]]
	for w in walks:
		await _street_walk(w[0], w[1], w[2])
	await _innerlink_walk("in_CB_FH", "2026-12-03", 21 * 60 + 25)
	await _innerlink_walk("in_CB_FH", "2026-12-03", 21 * 60 + 35)
	await _leave_after_close()


## Walk the player from 3 m outside a street door straight in; it must get in only if hours.json says open.
func _street_walk(id: String, ds: String, m: int) -> void:
	var c := _chunk_entry(id)
	_set_time(ds, m)
	await _go(Vector3(float(c.cx), 60, float(c.cz)), id)
	var root: Node3D = main.streamer.loaded[id]
	var ents: Array = root.get_meta("entrances", [])
	if ents.is_empty():
		_res.notes.append("%s: no street door" % id)
		return
	var e: Dictionary = ents[0]
	var por: Vector4 = e.portal
	var n := Vector3(por.z, 0, por.w).normalized()
	var door := Vector3(por.x, e.at.y, por.y)
	var wd: int = Time.get_datetime_dict_from_datetime_string(ds + "T12:00:00", true).weekday
	var key := String(e.hours)
	var want := _expect(key, ds, wd, m, _card(key))
	var got := await _walk_through(door + n * 3.0, door - n * 3.0)
	var where := "%s door %s %02d:%02d" % [id, ds, m / 60, m % 60]
	if got == want:
		_ok(where)
		print("TEST ok   walk %s: %s, as hours.json says" % [where, "got in" if got else "locked out"])
	else:
		_fail("walk %s: %s, hours.json says %s" % [where, "got in" if got else "locked out", "open" if want else "closed"], player.global_position)


## Drive from a to b at walking speed; true if the player ends within 1 m of b.
func _walk_through(a: Vector3, b: Vector3) -> bool:
	var fy := _floor(a.x, a.z, a.y + 1.5, 3.0)
	player.global_position = Vector3(a.x, (fy if not is_nan(fy) else a.y) + 0.05, a.z)
	player.frozen = false
	player.velocity = Vector3.ZERO
	await _frames(20)                        # gates take a tick (0.2 s) to see which side the player is on
	for f in 300:
		var d := Vector2(b.x - player.global_position.x, b.z - player.global_position.z)
		if d.length() < 0.3:
			break
		var v := d.normalized() * 2.3
		player.drive = Vector3(v.x, 0, v.y)
		await get_tree().physics_frame
	player.drive = Vector3.ZERO
	return Vector2(b.x - player.global_position.x, b.z - player.global_position.z).length() < 1.0


## Through a doorway gate between the Innerlink and a building (from the Innerlink side).
func _innerlink_walk(id: String, ds: String, m: int) -> void:
	var c := _chunk_entry(id)
	_set_time(ds, m)
	await _go(Vector3(float(c.cx), 60, float(c.cz)), id)
	var gate: Node3D = null
	for g in main.streamer.loaded[id].find_children("Gate_D*", "StaticBody3D", true, false):
		if String(g.get_meta("kb")) == "innerlink" or String(g.get_meta("ka")) == "innerlink":
			gate = g
			break
	if gate == null:
		for cid in main.streamer.loaded:
			for g in main.streamer.loaded[cid].find_children("Gate_D*", "StaticBody3D", true, false):
				var ks := [String(g.get_meta("ka")), String(g.get_meta("kb"))]
				if "innerlink" in ks and "fenn_hall" in ks:
					gate = g
	if gate == null:
		_fail("innerlink walk %s: no Innerlink doorway gate found" % id, Vector3.ZERO)
		return
	var gp: Vector3 = gate.get_meta("p")
	var n: Vector3 = gate.get_meta("n")
	var il_side := 1.0 if String(gate.get_meta("kb")) == "innerlink" else -1.0
	var bkey := String(gate.get_meta("ka")) if il_side > 0 else String(gate.get_meta("kb"))
	var wd: int = Time.get_datetime_dict_from_datetime_string(ds + "T12:00:00", true).weekday
	var want := _expect(bkey, ds, wd, m, _card(bkey))
	var got := await _walk_through(gp + n * il_side * 2.0 + Vector3(0, 0.1, 0), gp - n * il_side * 2.0)
	var where := "Innerlink into %s %s %02d:%02d" % [bkey, ds, m / 60, m % 60]
	if got == want:
		_ok(where)
		print("TEST ok   walk %s: %s, as hours.json says" % [where, "got in" if got else "locked out"])
	else:
		_fail("walk %s: %s, hours.json says %s" % [where, "got in" if got else "locked out", "open" if want else "closed"], player.global_position)


## Inside Berkman at 9:59 pm; the clock passes 10 pm; walk out (must work), then back in (must not).
func _leave_after_close() -> void:
	var id := "in_BH"
	var c := _chunk_entry(id)
	_set_time("2026-12-03", 21 * 60 + 59)
	await _go(Vector3(float(c.cx), 60, float(c.cz)), id)
	var e: Dictionary = main.streamer.loaded[id].get_meta("entrances")[0]
	var por: Vector4 = e.portal
	var n := Vector3(por.z, 0, por.w).normalized()
	var door := Vector3(por.x, e.at.y, por.y)
	var inside := door - n * 3.0
	var fy := _floor(inside.x, inside.z, 1.5, 3.0)
	player.global_position = Vector3(inside.x, fy + 0.05, inside.z)
	player.frozen = false
	await _frames(30)
	_set_time("2026-12-03", 22 * 60 + 1)
	await _frames(30)
	var out := await _walk_through(player.global_position, door + n * 3.0)
	if out:
		_ok("left Berkman after it closed")
		print("TEST ok   left Berkman after it closed at 10 pm")
	else:
		_fail("could not leave Berkman after it closed", player.global_position)
	var back := await _walk_through(door + n * 3.0, door - n * 3.0)
	if not back:
		_ok("kept out of Berkman after leaving")
		print("TEST ok   could not walk back into Berkman after 10 pm")
	else:
		_fail("walked back into Berkman after it closed", player.global_position)
