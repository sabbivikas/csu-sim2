extends Node
## Stair test (owner's request, 4 Dec 2026): every staircase in every interior, walked up and down by the player at
## walk and at sprint speed. Each visible flight has one smooth invisible ramp under it (collision layer 64, the
## "StairRamps" bodies the bake writes into world/chunks/in_*.scn); the drawn treads are on layer 128 (the feet only).
##   godot --headless --fixed-fps 60 --path . -- --notitle --tour=stairs --tour-script=res://tools/test/stair_test.gd \
##     --tour-out=shots/stairs --time=2026-12-03T14:00 --server=off
## Each flight is one sloped piece of a StairRamps body (triangles joined by shared corners). The walk starts 1 m
## before its foot on the landing below and ends 1 m past its head on the landing above (less if a wall is nearer),
## and back down. Pass for each walk:
##   never airborne        is_on_floor() every physics frame
##   upright               the body (and the drawn Avatar) tilts no more than 2 degrees
##   no bounce             the body's height never turns from rising to falling (or back) by more than 4 mm a frame
##   smooth camera         the height the camera follows (its pivot over the head) never jumps: its second difference
##                         stays under 1.5 cm a frame, and it does not turn back either. (The third-person spring
##                         arm still shortens at once where a wall comes between; those are counted as arm_pops.)
##   arrives               ends within 0.3 m of the far landing's spot, on its floor (within 10 cm of its height:
##                         stood at a flight's very foot, the capsule's round bottom rests on the ramp's start)
## Also: every drawn tread (StairTreads) has a ramp under or over it within 0.35 m (no staircase without a ramp).
## Prints STAIR lines and "STAIR TEST: N flights, M walks, K failed"; writes DIR/stairs.json.

const UP_MS := [["walk", 2.3], ["sprint", 6.5]]
const MASK := 1 | 4 | 16 | 32 | 64      # the player's

var main: Node
var which := "stairs"
var out_dir := "shots/stairs"
var player: CharacterBody3D
var _res := {"flights": [], "walks": 0, "fail": 0, "fails": [], "uncovered_treads": []}


func _ready() -> void:
	_run.call_deferred()


func _abs(p: String) -> String:
	if p.begins_with("res://"):
		return ProjectSettings.globalize_path(p)
	return p if p.is_absolute_path() else ProjectSettings.globalize_path("res://" + p)


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	var t0 := Time.get_ticks_msec()
	var flights := _flights()
	print("STAIR %d flights in %d interiors" % [flights.size(), _res.chunks])
	var only := OS.get_environment("STAIRS_ONLY")      # debugging: only flights whose name has this in it
	for fl in flights:
		if only != "" and not ("%s (%.1f, %.1f, %.1f)" % [fl.chunk, fl.a.x, fl.a.y, fl.a.z]).contains(only):
			continue
		await _flight(fl)
	_res["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	var f := FileAccess.open(_abs(out_dir) + "/stairs.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_res, "\t"))
	print("STAIR TEST: %d flights, %d walks, %d failed, %d treads without a ramp (%.0f s)" % [flights.size(), _res.walks,
		_res.fail, _res.uncovered_treads.size(), _res.seconds])
	get_tree().quit(1 if _res.fail > 0 or not _res.uncovered_treads.is_empty() else 0)


## Every sloped ramp piece in every interior chunk: [{chunk, a (foot, on the slope's centre line), b (head), u (up the
## slope, flat), w (width), slope (deg)}]. Also checks the treads are covered.
func _flights() -> Array:
	var out := []
	var chunks := 0
	for f in DirAccess.get_files_at("res://world/chunks"):
		var cid := String(f).get_basename()
		if not cid.begins_with("in_") or not String(f).ends_with(".scn"):
			continue
		var root: Node = (load("res://world/chunks/" + f) as PackedScene).instantiate()
		var ramps := _faces(root, "StairRamps")
		var treads := _faces(root, "StairTreads")
		root.free()
		if ramps.is_empty() and treads.is_empty():
			continue
		chunks += 1
		var comps := _components(ramps)
		for c in comps:
			var fl := _flight_of(c)
			if fl.is_empty():
				continue
			fl["chunk"] = cid
			out.append(fl)
		_cover(cid, treads, ramps)
	_res["chunks"] = chunks
	return out


func _faces(root: Node, nm: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for body in root.find_children(nm, "StaticBody3D", true, false):
		var xf := Transform3D()
		var n: Node = body
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for cs in body.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is ConcavePolygonShape3D:
				var x2: Transform3D = xf * (cs as Node3D).transform
				for p in ((cs as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces():
					out.append(x2 * p)
	return out


func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 50.0), roundi(p.y * 50.0), roundi(p.z * 50.0))


## Sloped triangles (5..60 degrees) joined into pieces by shared corners, split by the slope's direction.
func _components(f: PackedVector3Array) -> Array:
	var tris := []
	for t in range(0, f.size(), 3):
		var n := (f[t + 1] - f[t]).cross(f[t + 2] - f[t])
		if n.length() < 1e-6:
			continue
		n = n.normalized()
		if n.y < 0.0:
			n = -n
		if n.y > 0.996 or n.y < 0.5:
			continue
		tris.append([f[t], f[t + 1], f[t + 2], n])
	var parent := range(tris.size())
	var find := func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	var at := {}
	for i in tris.size():
		for k in 3:
			var kk := _key(tris[i][k])
			for j in at.get(kk, []):
				if (tris[i][3] as Vector3).dot(tris[j][3]) > 0.999:
					parent[find.call(i)] = find.call(j)
			if not at.has(kk):
				at[kk] = []
			at[kk].append(i)
	var groups := {}
	for i in tris.size():
		var r: int = find.call(i)
		if not groups.has(r):
			groups[r] = []
		groups[r].append(tris[i])
	return groups.values()


func _flight_of(c: Array) -> Dictionary:
	var n: Vector3 = c[0][3]
	var u := Vector3(-n.x, 0, -n.z).normalized()
	var w := Vector3(u.z, 0, -u.x)
	var s0 := INF
	var s1 := -INF
	var l0 := INF
	var l1 := -INF
	var y0 := INF
	var y1 := -INF
	for t in c:
		for k in 3:
			var p: Vector3 = t[k]
			s0 = minf(s0, p.dot(u))
			s1 = maxf(s1, p.dot(u))
			l0 = minf(l0, p.dot(w))
			l1 = maxf(l1, p.dot(w))
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
	if s1 - s0 < 0.3 or l1 - l0 < 0.5:
		return {}
	var lm := (l0 + l1) / 2.0
	var a := u * s0 + w * lm
	var b := u * s1 + w * lm
	return {"a": Vector3(a.x, y0, a.z), "b": Vector3(b.x, y1, b.z), "u": u, "width": l1 - l0,
		"slope": rad_to_deg(acos(n.y)), "rise": y1 - y0, "run": s1 - s0}


## Every drawn step has a ramp over it: each tread box (12 triangles, as Kit._box_faces and build_interiors'
## _tread_box write them) has, somewhere over its top face, the ramp no more than 0.4 m above its top
## (the ramp runs through the steps' noses, so it is at the top at the nose and a riser above at the back), and
## nowhere over the step is the ramp more than 5 cm under its top (a ramp through the back corners sinks the feet).
func _cover(cid: String, treads: PackedVector3Array, ramps: PackedVector3Array) -> void:
	for t in range(0, treads.size() - 35, 36):
		var bb := AABB(treads[t], Vector3.ZERO)
		for k in 36:
			bb = bb.expand(treads[t + k])
		var top := bb.end.y
		var ok := false
		var sunk := false
		# points on the box's top face (its two triangles all at the top's height), in from its edges
		var pts := []
		for o in range(t, t + 36, 3):
			if absf(treads[o].y - top) > 0.001 or absf(treads[o + 1].y - top) > 0.001 or absf(treads[o + 2].y - top) > 0.001:
				continue
			for w in [[0.6, 0.2, 0.2], [0.2, 0.6, 0.2], [0.2, 0.2, 0.6], [0.34, 0.33, 0.33], [0.45, 0.45, 0.1], [0.1, 0.45, 0.45], [0.45, 0.1, 0.45]]:
				pts.append(treads[o] * w[0] + treads[o + 1] * w[1] + treads[o + 2] * w[2])
		for p in pts:
			if true:
				var q := Vector3(p.x, top + 0.45, p.z)
				var best := -INF
				for r in range(0, ramps.size(), 3):
					var hit = Geometry3D.ray_intersects_triangle(q, Vector3.DOWN, ramps[r], ramps[r + 1], ramps[r + 2])
					if hit != null and (hit as Vector3).y > top - 0.5:
						best = maxf(best, (hit as Vector3).y)
				if best > top - 0.05:
					ok = true
				elif best > -INF:
					sunk = true          # the ramp runs under this step's top: the feet would sink into the steps
		if not ok or sunk:
			var c := bb.get_center()
			_res.uncovered_treads.append("%s (%.2f, %.2f, %.2f)%s" % [cid, c.x, top, c.z, " ramp under the step" if ok else ""])
			if _res.uncovered_treads.size() < 20:
				print("STAIR FAIL step %s: %s at (%.2f, %.2f, %.2f)" % ["with the ramp under it" if ok else "without a ramp", cid, c.x, top, c.z])


## A landing spot `d` metres beyond p along dir: the floor under it (player's mask), or {} if none near p's height.
## The landing spot beyond p along dir (1 m out, or less if something is nearer: down to the flight's foot itself: the
## Berkman stage steps' foot is 50 cm from row A): the floor under it at p's height
## (the player's mask) with room for the capsule. {} if there is none.
func _landing(p: Vector3, dir: Vector3) -> Dictionary:
	for d in [1.0, 0.8, 0.6, 0.45, 0.3, 0.15, 0.0]:
		var hit := _floor_at(p + dir * d, p.y)
		if not hit.is_empty() and _clear(hit.at):
			return {"at": hit.at, "d": d}
	return {}


func _floor_at(q: Vector3, y: float) -> Dictionary:
	var space := player.get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.6, 0), q + Vector3(0, -0.6, 0), MASK)
	rq.exclude = [player.get_rid()]
	var hit := space.intersect_ray(rq)
	if hit.is_empty() or absf(float(hit.position.y) - y) > 0.12 or (hit.normal as Vector3).y < 0.98:
		return {}
	return {"at": Vector3(hit.position)}


func _clear(at: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var sh := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35                       # the capsule's 0.3 and 5 cm: touching a ledge there, it would step up
	cap.height = 1.6
	sh.shape = cap
	sh.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0))
	sh.collision_mask = MASK & ~64          # the ramp itself may run under the capsule's edge at a flight's foot
	sh.exclude = [player.get_rid()]
	return space.intersect_shape(sh, 1).is_empty()


## A flight whose foot (or head) is hard by something (the Berkman stage steps: row A's platform 0.5 m from the
## ramp's foot): come in along the strip in front of it from one side, then turn up (or down) the flight.
## [side spot, the flight's foot] or [] if neither side is clear. (u: out from the flight; unused but for the name.)
func _side_way(p: Vector3, u: Vector3, w: Vector3, width: float) -> Array:
	var front := p
	for side in [1.0, -1.0]:
		for d in [0.9, 1.4]:
			var hit := _floor_at(p + w * side * (width / 2.0 + d), p.y)
			if OS.get_environment("STAIRS_ONLY") != "":
				var q: Vector3 = p + w * side * (width / 2.0 + d)
				var space := player.get_world_3d().direct_space_state
				var rq := PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.6, 0), q + Vector3(0, -0.6, 0), MASK)
				var h2 := space.intersect_ray(rq)
				var sh := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.3
				cap.height = 1.6
				sh.shape = cap
				sh.transform = Transform3D(Basis(), q + Vector3(0, 0.9, 0))
				sh.collision_mask = MASK
				var hits := space.intersect_shape(sh, 4).map(func(x): return str(x.collider.name) + "/" + str(x.collider.get_parent().name))
				print("STAIR debug side ", q, " ray ", h2.get("position"), " ", h2.get("collider"), " capsule hits ", hits)
			if not hit.is_empty() and _clear(hit.at):
				return [hit.at, front]
	return []


func _flight(fl: Dictionary) -> void:
	var a: Vector3 = fl.a
	var b: Vector3 = fl.b
	var u: Vector3 = fl.u
	var name := "%s (%.1f, %.1f, %.1f) %.1f m up at %.0f deg" % [fl.chunk, a.x, a.y, a.z, fl.rise, fl.slope]
	# stream the interior in, standing at the foot
	_place(a - u * 0.6 + Vector3(0, 0.1, 0), u)
	var t0 := Time.get_ticks_msec()
	while not main.streamer.loaded.has(fl.chunk) and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().physics_frame
	for i in 30:
		await get_tree().physics_frame
	var lo := _landing(a, -u)
	var hi := _landing(b, u)
	var w := Vector3(u.z, 0, -u.x)
	var lo_path := [lo.at] if not lo.is_empty() else _side_way(a, -u, w, fl.width)
	var hi_path := [hi.at] if not hi.is_empty() else _side_way(b, u, w, fl.width)
	if OS.get_environment("STAIRS_ONLY") != "":
		print("STAIR debug landings ", lo, " ", hi, " a ", a, " b ", b)
	var rec := {"name": name, "chunk": fl.chunk, "slope": snappedf(fl.slope, 0.1), "rise": snappedf(fl.rise, 0.01),
		"width": snappedf(fl.width, 0.01), "walks": []}
	if lo_path.is_empty() or hi_path.is_empty():
		rec["fail"] = "no landing %s" % ("below" if lo_path.is_empty() else "above")
		_fail(name + ": no clear landing " + ("below" if lo_path.is_empty() else "above"))
		_res.flights.append(rec)
		return
	for dir in ["up", "down"]:
		for sp in UP_MS:
			var path := lo_path.duplicate()
			var back := hi_path.duplicate()
			back.reverse()
			path.append_array(back)
			if dir == "down":
				path.reverse()
			var r := await _walk(path, float(sp[1]))
			r["dir"] = dir
			r["pace"] = sp[0]
			rec.walks.append(r)
			_res.walks += 1
			var why := []
			if r.airborne > 0:
				why.append("airborne %d frames" % r.airborne)
			if r.tilt > 2.0:
				why.append("tilt %.1f deg" % r.tilt)
			if r.bounce > 0:
				why.append("%d bounces" % r.bounce)
			if r.cam_jerk > 0.015 or r.cam_turns > 0:
				why.append("camera %.3f m jerk, %d turns" % [r.cam_jerk, r.cam_turns])
			if r.view_jerk > 0.035: # polish: third difference of rendered eye height at 60 Hz.
				why.append("view jerk %.4f m/frame³" % r.view_jerk)
			if not r.arrived:
				why.append("did not arrive (%.2f m short, %.2f m off its height)" % [r.short, r.dy])
			if why.is_empty():
				print("STAIR ok   %s %s at %s: max tilt %.1f deg, cam jerk %.3f m, arm pops %d" % [name, dir, sp[0], r.tilt, r.cam_jerk, r.arm_pops])
			else:
				_fail("%s %s at %s: %s" % [name, dir, sp[0], ", ".join(why)])
	_res.flights.append(rec)


func _fail(s: String) -> void:
	_res.fail += 1
	_res.fails.append(s)
	print("STAIR FAIL " + s)


func _place(p: Vector3, face: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.drive = Vector3.ZERO
	player.yaw = atan2(-face.x, -face.z)
	player.heading = player.yaw


## Walk the path (landing, [the spot in front,] ..., the other landing) at speed v, as the keys would (player.drive).
func _walk(path: Array, v: float) -> Dictionary:
	var from: Vector3 = path[0]
	var to: Vector3 = path[-1]
	var d0 := Vector3(path[1].x - from.x, 0, path[1].z - from.z)
	_place(from + Vector3(0, 0.02, 0), d0.normalized())
	var settle := 0
	for i in 120:
		await get_tree().physics_frame
		settle = settle + 1 if player.is_on_floor() else 0
		if settle >= 20:
			break
	var avatar: Node3D = player.get_node_or_null("Avatar")
	var r := {"airborne": 0, "tilt": 0.0, "bounce": 0, "cam_jerk": 0.0, "cam_turns": 0, "arrived": false, "short": 0.0, "dy": 0.0}
	var ys := []
	var cs := []
	var arm_y := []
	var dbg := OS.get_environment("STAIRS_ONLY") != "" and OS.get_environment("STAIRS_TRACE") != ""
	var trace := []
	for k in range(1, path.size()):
		var a: Vector3 = path[k - 1]
		var b: Vector3 = path[k]
		var last := k == path.size() - 1
		var dd := Vector3(b.x - a.x, 0, b.z - a.z)
		var dist := dd.length()
		var dir := dd / dist
		var t_max := int((dist / v + 2.0) * 60.0)
		var stop := 0
		for i in t_max:
			var p := player.global_position
			var left := Vector2(b.x - p.x, b.z - p.z).dot(Vector2(dir.x, dir.z))
			if left <= 0.02:
				if not last:
					break
				player.drive = Vector3.ZERO
				stop += 1
				if stop > 20:
					break
			else:
				# steer back onto the line (a wall brushed can push the capsule sideways)
				var off := Vector2(b.x - p.x, b.z - p.z) - Vector2(dir.x, dir.z) * left
				var dv := Vector3(dir.x + off.x * 2.0, 0, dir.z + off.y * 2.0).normalized() * (minf(v, left * 60.0) if last else v)
				player.drive = dv
			await get_tree().physics_frame
			await get_tree().process_frame
			if not player.is_on_floor():
				r.airborne += 1
			r.tilt = maxf(r.tilt, rad_to_deg(player.global_basis.y.normalized().angle_to(Vector3.UP)))
			if avatar:
				r.tilt = maxf(r.tilt, rad_to_deg(avatar.global_basis.y.normalized().angle_to(Vector3.UP)))
			ys.append(player.global_position.y)
			cs.append(player._pivot.global_position.y)
			if dbg:
				var col := player.get_last_slide_collision()
				var cn := ""
				if col:
					cn = "%s@%.2f n%.2f" % [col.get_collider().name, col.get_position().y, col.get_normal().y]
				trace.append("%d %.3f,%.3f,%.3f %s %s cam %.3f" % [ys.size(), player.global_position.x, player.global_position.y, player.global_position.z, "F" if player.is_on_floor() else "A", cn, cs[-1]])
			arm_y.append(player.cam.global_position.y)
	player.drive = Vector3.ZERO
	if dbg:
		print("STAIR trace v=%.1f\n  %s" % [v, "\n  ".join(trace)])
	# bounce: the height's frame-to-frame change turning from up to down (or back), beyond 4 mm a frame
	r.bounce = _turns(ys, 0.004)
	if r.bounce > 0 and OS.get_environment("STAIRS_ONLY") != "":
		var dy := []
		for i in range(1, ys.size()):
			dy.append(snappedf((ys[i] - ys[i - 1]) * 1000.0, 0.1))
		print("STAIR debug dy (mm a frame): ", dy)
	r.cam_turns = _turns(cs, 0.004)
	for i in range(2, cs.size()):
		r.cam_jerk = maxf(r.cam_jerk, absf(cs[i] - 2.0 * cs[i - 1] + cs[i - 2]))
	# the third-person camera's own height as drawn: the spring arm shortens at once when a wall or the flight
	# above comes between it and the head (reported, not a fail: that is the arm keeping the view out of walls)
	r["view_jerk"] = 0.0
	for i in range(3, arm_y.size()):
		var jerk: float = arm_y[i] - 3.0 * arm_y[i-1] + 3.0 * arm_y[i-2] - arm_y[i-3]
		r.view_jerk = maxf(r.view_jerk, absf(jerk))
	r["arm_pops"] = 0
	for i in range(1, arm_y.size()):
		if absf(arm_y[i] - arm_y[i - 1]) > 0.1:
			r.arm_pops += 1
	var p := player.global_position
	r.short = Vector2(to.x - p.x, to.z - p.z).length()
	r.dy = absf(p.y - to.y)
	r.arrived = r.short < 0.3 and r.dy < 0.1 and player.is_on_floor()
	r.tilt = snappedf(r.tilt, 0.01)
	r.cam_jerk = snappedf(r.cam_jerk, 0.0001)
	return r


func _turns(v: Array, eps: float) -> int:
	var n := 0
	var last := 0
	for i in range(1, v.size()):
		var dv: float = v[i] - v[i - 1]
		var s := 0
		if dv > eps:
			s = 1
		elif dv < -eps:
			s = -1
		if s != 0:
			if last != 0 and s != last:
				n += 1
			last = s
	return n
