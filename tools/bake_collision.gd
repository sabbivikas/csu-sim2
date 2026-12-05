extends SceneTree
## The collision pass (owner's physics bug list, 3 Dec 2026). Runs after every bake (tools/export_web.sh):
##   godot --headless --path . --script res://tools/bake_collision.gd
## Rewrites every chunk in world/chunks once (a chunk carrying meta "collision_pass" is left alone):
##  1. Solids: what the builders drew as solid (tools/outdoor/prop_kit.gd mesh meta "solid": boxes and posts big
##     enough to bump into, every glass pane) becomes a StaticBody3D "Solids" (interiors layer 4, outdoors layer 1).
##     Meshes under moving or switched things (lift cars and doors, timed doors, loose bodies) are left out; kit
##     props placed with Kit.place() keep the kit's own rule (meta "kit_prop").
##  2. One collision world. The player always collides with layers 1 and 4. Each tile's building shells (the OSM
##     prisms) are cut into pieces of at most PIECE metres; a piece within an interior's zones (or its street door)
##     moves to a CollisionShape3D "Shell_<n>" with meta "interiors" (the chunks that replace it). The ground (it was
##     an endless plane at y 0) is baked per tile, and the ground over an interior's basement is a shell piece too.
##     scripts/world/interiors.gd switches a shell piece off while any chunk that replaces it is loaded.
##  3. Gates (group "hours_gate"): a blocker in every street door with posted hours and in every doorway between
##     places with different hours (the Innerlink into a building, one building into the next), found by walking the
##     zones' edges and casting rays through the gaps. Meta: ka (the key on the side the normal leaves), kb (the
##     other side), p and n (a point on the door's plane and its normal from ka's side to kb's), name.
##     scripts/world/interiors.gd turns a gate on against whoever is on the open side of a place that is closed.

const DIR := "res://world/chunks"
const IN_LAYER := 4
const OUT_LAYER := 1
const PIECE := 2.0                # shell pieces: longest edge, metres
const GROW := 1.5                 # a shell piece this close to an interior's zone belongs to that interior
const STEP := 0.25                # doorway search: sample spacing along zone edges
const GATE_H := 2.6

var interiors := {}               # id -> {root, zones: [{poly, y0, y1, key, box}], basement: [polys], ents: []}
var _grid := {}                   # Vector2i(5 m cell) -> [[chunk id, zone index]]
var _stats := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".scn"))
	files.sort()
	# 1. Interiors: solids and street gates, then all of them into one physics world for the doorway search.
	for f in files:
		if not f.begins_with("in_"):
			continue
		var id := String(f).get_basename()
		var root: Node3D = (load(DIR + "/" + f) as PackedScene).instantiate()
		var done := root.has_meta("collision_pass")
		if not done:
			_solids(root, IN_LAYER)
			_furniture_rec(id, root)
		var info := {"root": root, "zones": [], "basement": [], "doors": [], "ents": root.get_meta("entrances", []), "done": done}
		var zs: Array = root.get_meta("zones", [])
		for i in zs.size():
			var z: Dictionary = zs[i]
			var poly: PackedVector2Array = z.poly
			var key := _zone_key(id, root, z)
			var box := _rect(poly)
			info.zones.append({"poly": poly, "y0": float(z.y0), "y1": float(z.y1), "key": key, "box": box})
			if float(z.y0) < -1.0:
				info.basement.append(poly)
			for c in _cells(box.grow(0.6)):
				if not _grid.has(c):
					_grid[c] = []
				_grid[c].append([id, i])
		for d in root.find_children("Door_*", "Node3D", true, false):
			if d.is_in_group("lg_door"):
				info.doors.append(d.transform.origin)
		if not done:
			_street_gates(id, root)
			root.set_meta("collision_pass", true)
		interiors[id] = info
	for id in interiors:
		root.add_child(interiors[id].root)
	for i in 3:
		await physics_frame
	for id in interiors:
		if not interiors[id].done:
			_doorway_gates(id)
	if interiors.has("in_SC_hall") and not interiors["in_SC_hall"].done:
		_sc_join_gates()
	# Walls as thin boxes (see _box_walls), except where a doorway is cut at run time.
	var cuts := _runtime_cuts()
	for id in interiors:
		var r: Node3D = interiors[id].root
		if not r.has_meta("basement_slab"):
			_basement_slab(r)
			r.set_meta("basement_slab", true)
			interiors[id].done = false
	for id in interiors:
		var r: Node3D = interiors[id].root
		if not r.has_meta("walls_boxed"):
			_box_walls(r, cuts.get(id, []))
			r.set_meta("walls_boxed", true)
			interiors[id].done = false
	for i in 3:
		await physics_frame
	# 2. Tiles: their props' solids, the shells cut per interior, the ground.
	for f in files:
		if not f.begins_with("t_"):
			continue
		var root: Node3D = (load(DIR + "/" + f) as PackedScene).instantiate()
		if root.has_meta("collision_pass"):
			root.free()
			continue
		_solids(root, OUT_LAYER)
		_shells(root)
		root.set_meta("collision_pass", true)
		_save(root, DIR + "/" + f)
	# The interiors stayed in the physics world for the shell claims (_covered); now they are saved.
	for id in interiors:
		var r: Node3D = interiors[id].root
		root.remove_child(r)
		if interiors[id].done:
			r.free()
		else:
			_save(r, DIR + "/" + id + ".scn")
		interiors[id].erase("root")
	print("collision pass: %s in %.1f s" % [str(_stats), (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


## The kits' record of what they built (tools/interiors/kit.gd "kit_rec" metas, one per attach() root) goes to
## world/furniture/<id>.bin for tools/test/furniture_check.gd (not exported: not a resource, not in include_filter),
## and is stripped from the chunk. Each record is tagged with the node path it was attached under.
func _furniture_rec(id: String, root: Node) -> void:
	var recs := []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.has_meta("kit_rec"):
			var r: Dictionary = n.get_meta("kit_rec")
			r["node"] = str(root.get_path_to(n))
			var xf := Transform3D()        # the node's frame in the chunk (restaurants, garages: under "Frame")
			var m: Node = n
			while m != root:
				if m is Node3D:
					xf = (m as Node3D).transform * xf
				m = m.get_parent()
			r["xf"] = xf
			recs.append(r)
			n.remove_meta("kit_rec")
		stack.append_array(n.get_children())
	if recs.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/furniture"))
	var f := FileAccess.open_compressed("res://world/furniture/%s.bin" % id, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var({"id": id, "zones": root.get_meta("zones", []), "recs": recs})
	f.close()


# --- basement slabs ------------------------------------------------------------------------------------------------
# The class buildings' basements had no floor under their stair (the physics fuzz fell through it to below the world
# in BU, PE and HS, 3 Dec 2026). Nothing lies under a basement, so every basement zone (y0 below -1 m) gets a floor
# slab over its whole outline, 5 mm under the floor measured by rays in it.

func _basement_slab(root: Node3D) -> void:
	var space := self.root.get_world_3d().direct_space_state
	var faces := PackedVector3Array()
	for z in root.get_meta("zones", []):
		if float(z.y0) > -1.0:
			continue
		var poly: PackedVector2Array = z.poly
		var tri := Geometry2D.triangulate_polygon(poly)
		if tri.is_empty():
			continue
		# The floor height: the most common ray hit inside the zone (cm buckets).
		var votes := {}
		var r := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			r = r.expand(q)
		for i in 12:
			for j in 12:
				var q := r.position + r.size * Vector2((i + 0.5) / 12.0, (j + 0.5) / 12.0)
				if not Geometry2D.is_point_in_polygon(q, poly):
					continue
				var rq := PhysicsRayQueryParameters3D.create(Vector3(q.x, float(z.y0) + 1.2, q.y), Vector3(q.x, float(z.y0) - 1.5, q.y), IN_LAYER)
				var h := space.intersect_ray(rq)
				if not h.is_empty() and Vector3(h.normal).y > 0.9:
					var k := roundi(Vector3(h.position).y * 100.0)
					votes[k] = int(votes.get(k, 0)) + 1
		if votes.is_empty():
			continue
		var best: int = votes.keys()[0]
		for k in votes:
			if votes[k] > votes[best]:
				best = k
		var fy := best / 100.0 - 0.005
		for t in range(0, tri.size(), 3):
			for k in 3:
				var q: Vector2 = poly[tri[t + k]]
				faces.append(Vector3(q.x, fy, q.y))
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "BasementSlab"
	body.collision_layer = IN_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)
	_stats["basement_slab_tris"] = _stats.get("basement_slab_tris", 0) + faces.size() / 3


# --- walls as boxes -------------------------------------------------------------------------------------------------
# Jolt lets a capsule sliding fast along a zero-thickness wall (two triangles of a triangle mesh) sink up to 0.1 m
# into it, and with a larger safe margin go through it (measured 3 Dec 2026: tools/test/physics_test.gd fuzz, and a
# run at the Innerlink wall in in_UR at 0.5 rad, 6.5 m/s). The same wall as a 0.1 m box holds the capsule at 0.30 m
# or more. So every rectangular vertical face of an interior's static collision (two triangles sharing an edge, at
# least 0.3 m by 0.3 m) becomes a BoxShape3D 0.1 m thick centred on the face, and leaves the triangle mesh.
# Faces within 0.6 m of a doorway cut at run time (classbuildings.gd il_joins spans, sc_join.gd join segments) stay
# triangles, which those scripts clip.

const WALL_T := 0.1
const WALL_PER_BODY := 200


## chunk id -> [[a: Vector2, b: Vector2, y0, y1]]: the wall spans cut out at run time.
func _runtime_cuts() -> Dictionary:
	var out := {}
	for id in interiors:
		var r: Node3D = interiors[id].root
		if r.has_meta("il_joins"):
			var j: Dictionary = r.get_meta("il_joins")
			var y := float(j.get("y", 0.0))
			for sp: Array in j.get("spans", []):
				if not out.has(j.chunk):
					out[j.chunk] = []
				out[j.chunk].append([Vector2(sp[0], sp[1]), Vector2(sp[2], sp[3]), y - 0.5, float(j.get("ytop", y + 3.3)) + 0.5])
		if r.has_meta("join"):
			var jn: Dictionary = r.get_meta("join")
			for sg: Array in jn.get("segs", []):
				if not out.has("in_SC"):
					out["in_SC"] = []
				out["in_SC"].append([Vector2(sg[0]), Vector2(sg[1]), float(jn.y0) - 0.5, float(jn.y1) + 0.5])
	return out


func _box_walls(root: Node3D, cuts: Array) -> void:
	var made := 0
	var wb: StaticBody3D = null
	for cs: CollisionShape3D in root.find_children("*", "CollisionShape3D", true, false):
		if not (cs.shape is ConcavePolygonShape3D) or not (cs.get_parent() is StaticBody3D):
			continue
		var skip := false
		var a: Node = cs
		while a != null and a != root:
			var nm := String(a.name)
			if nm.begins_with("Lift") or nm.begins_with("Door") or nm.begins_with("Gate") or nm.begins_with("Loose") or nm.begins_with("Stair") or a is AnimatableBody3D:
				skip = true
			a = a.get_parent()
		if skip:
			continue
		var sh: ConcavePolygonShape3D = cs.shape
		var f := sh.get_faces()
		var gx: Transform3D = cs.global_transform
		var nt := f.size() / 3
		var edge := {}
		var mate := PackedInt32Array()
		mate.resize(nt)
		mate.fill(-1)
		var nrm := []
		for t in nt:
			var n := (f[t * 3 + 1] - f[t * 3]).cross(f[t * 3 + 2] - f[t * 3])
			nrm.append(n.normalized() if n.length() > 1e-6 else Vector3.ZERO)
		for t in nt:
			if absf((gx.basis * nrm[t]).normalized().y) > 0.05 or nrm[t] == Vector3.ZERO:
				continue
			for e in 3:
				# Only across a diagonal edge (rising and running): a wall rectangle's two triangles share one; a
				# vertical or level edge is shared with the next wall piece, which would pair the wrong triangles.
				var e0: Vector3 = f[t * 3 + e]
				var e1: Vector3 = f[t * 3 + (e + 1) % 3]
				var de := gx.basis * (e1 - e0)
				if absf(de.y) < 0.01 or Vector2(de.x, de.z).length() < 0.01:
					continue
				var k0 := (e0 * 200.0).round()
				var k1 := (e1 * 200.0).round()
				var key := [k0, k1] if str(k0) < str(k1) else [k1, k0]
				var ks := str(key)
				if edge.has(ks):
					var o: int = edge[ks]
					if mate[o] < 0 and mate[t] < 0 and absf(nrm[o].dot(nrm[t])) > 0.999:
						mate[o] = t
						mate[t] = o
				else:
					edge[ks] = t
		var drop := {}
		var tri_keep := PackedVector3Array()
		var body: StaticBody3D = cs.get_parent()
		for t in nt:
			var o := mate[t]
			if o < t:
				continue
			var pts: Array[Vector3] = []
			for q in [f[t * 3], f[t * 3 + 1], f[t * 3 + 2], f[o * 3], f[o * 3 + 1], f[o * 3 + 2]]:
				var w: Vector3 = gx * q
				var dup := false
				for r in pts:
					if r.distance_to(w) < 0.005:
						dup = true
				if not dup:
					pts.append(w)
			if pts.size() != 4:
				continue
			var ys: Array = pts.map(func(q): return q.y)
			var ylo: float = ys.min()
			var yhi: float = ys.max()
			var lo := pts.filter(func(q): return absf(q.y - ylo) < 0.01)
			var hi := pts.filter(func(q): return absf(q.y - yhi) < 0.01)
			if lo.size() != 2 or hi.size() != 2 or yhi - ylo < 0.3:
				continue
			var a2 := Vector2(lo[0].x, lo[0].z)
			var b2 := Vector2(lo[1].x, lo[1].z)
			var c2 := Vector2(hi[0].x, hi[0].z)
			var d2 := Vector2(hi[1].x, hi[1].z)
			# a rectangle: the top edge over the bottom one
			if not ((c2.distance_to(a2) < 0.01 and d2.distance_to(b2) < 0.01) or (c2.distance_to(b2) < 0.01 and d2.distance_to(a2) < 0.01)):
				continue
			var ln := a2.distance_to(b2)
			if ln < 0.3:
				continue
			var u := (b2 - a2) / ln
			var nv := Vector2(-u.y, u.x)
			# Stretches of this wall that a run-time cut may open: [t0, t1] along it (0.3 m spare each side).
			var holes := []
			for c in cuts:
				if yhi < c[2] or ylo > c[3]:
					continue
				if absf((c[0] - a2).dot(nv)) > 0.6 or absf((c[1] - a2).dot(nv)) > 0.6:
					continue
				var t0: float = minf((c[0] - a2).dot(u), (c[1] - a2).dot(u)) - 0.3
				var t1: float = maxf((c[0] - a2).dot(u), (c[1] - a2).dot(u)) + 0.3
				if t1 > 0.0 and t0 < ln:
					holes.append(Vector2(maxf(t0, 0.0), minf(t1, ln)))
			holes.sort_custom(func(x, y): return x.x < y.x)
			# The pieces outside them become boxes; the stretches inside stay triangles (full height) for the cut.
			var pieces := []
			var at := 0.0
			for h: Vector2 in holes:
				if h.x > at:
					pieces.append(Vector2(at, h.x))
				at = maxf(at, h.y)
			if at < ln:
				pieces.append(Vector2(at, ln))
			var inv := gx.affine_inverse()
			for h: Vector2 in holes:
				var p0 := a2 + u * h.x
				var p1 := a2 + u * h.y
				var q0 := Vector3(p0.x, ylo, p0.y); var q1 := Vector3(p1.x, ylo, p1.y)
				var q2 := Vector3(p1.x, yhi, p1.y); var q3 := Vector3(p0.x, yhi, p0.y)
				tri_keep.append_array([inv * q0, inv * q1, inv * q2, inv * q0, inv * q2, inv * q3])
			var bs := Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x))
			for pc: Vector2 in pieces:
				var pl := pc.y - pc.x
				if pl < 0.05:
					continue
				if pl < 0.3:                 # too short for a box: keep it as triangles
					var r0 := a2 + u * pc.x
					var r1 := a2 + u * pc.y
					tri_keep.append_array([inv * Vector3(r0.x, ylo, r0.y), inv * Vector3(r1.x, ylo, r1.y), inv * Vector3(r1.x, yhi, r1.y),
						inv * Vector3(r0.x, ylo, r0.y), inv * Vector3(r1.x, yhi, r1.y), inv * Vector3(r0.x, yhi, r0.y)])
					continue
				var mid := a2 + u * ((pc.x + pc.y) * 0.5)
				var box := BoxShape3D.new()
				box.size = Vector3(pl, yhi - ylo, WALL_T)
				# In bodies of their own, WALL_PER_BODY each: Jolt refuses one body holding thousands of shapes beside a
				# large triangle mesh ("compound hierarchy is too deep").
				if wb == null or wb.get_child_count() >= WALL_PER_BODY:
					wb = StaticBody3D.new()
					wb.name = "Walls_%d" % (made / WALL_PER_BODY)
					wb.collision_layer = body.collision_layer
					wb.collision_mask = 0
					root.add_child(wb)
				var ncs := CollisionShape3D.new()
				ncs.name = "Wall_%d" % made
				ncs.shape = box
				wb.add_child(ncs)
				ncs.global_transform = Transform3D(bs, Vector3(mid.x, (ylo + yhi) * 0.5, mid.y))
				made += 1
			drop[t] = true
			drop[o] = true
		if drop.is_empty():
			continue
		var keep := tri_keep
		for t in nt:
			if not drop.has(t):
				keep.append_array([f[t * 3], f[t * 3 + 1], f[t * 3 + 2]])
		var ns := ConcavePolygonShape3D.new()
		ns.backface_collision = sh.backface_collision
		ns.set_faces(keep)
		cs.shape = ns
	_stats["wall_boxes"] = _stats.get("wall_boxes", 0) + made
	print("  walls boxed in %s: %d" % [root.name, made])


# --- 1. solids ----------------------------------------------------------------------------------------------------

func _solids(root: Node3D, layer: int) -> void:
	var faces := PackedVector3Array()
	_gather(root, Transform3D(), faces, true)
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Solids"
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	_stats["solid_tris"] = _stats.get("solid_tris", 0) + faces.size() / 3


func _gather(n: Node, xf: Transform3D, faces: PackedVector3Array, take: bool, top := true) -> void:
	var here := xf if top or not (n is Node3D) else xf * (n as Node3D).transform      # chunk space
	var nm := String(n.name)
	var skip := n is CollisionObject3D or n.is_in_group("lg_door") or n.has_meta("hours") or nm.begins_with("Lift") \
		or nm.begins_with("Door") or nm.begins_with("Loose") or nm.begins_with("Gate")
	if skip:
		take = false
	if n is MeshInstance3D and n.mesh:
		var m: Mesh = n.mesh
		if take and m.has_meta("solid") and not m.has_meta("kit_prop"):
			for p in m.get_meta("solid"):
				faces.append(here * p)
		_strip(m)
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		var mm: MultiMesh = n.multimesh
		var m: Mesh = mm.mesh
		if take and m.has_meta("solid") and not m.has_meta("kit_prop"):
			var sol: PackedVector3Array = m.get_meta("solid")
			for i in mm.instance_count:
				var ix := here * mm.get_instance_transform(i)
				for p in sol:
					faces.append(ix * p)
		_strip(m)
	for c in n.get_children():
		_gather(c, here, faces, take, false)


## The collision triangles leave the saved mesh (they are in the chunk's collision now).
func _strip(m: Mesh) -> void:
	if m.has_meta("solid") and (m.resource_path == "" or m.resource_path.contains("::")):
		m.remove_meta("solid")


# --- gates ----------------------------------------------------------------------------------------------------

## The hours key of the place a zone belongs to ("" for places that are never locked).
func _zone_key(id: String, root: Node, z: Dictionary) -> String:
	if String(z.get("hours", "")) != "":
		return String(z.hours)
	if id.begins_with("in_CB_"):
		return String(root.get_meta("hours_key", ""))
	match id:
		"in_SC_hall": return "student_center"
		"in_LB_MSL": return "library"
		"in_BH": return "berkman"
	if id.begins_with("in_G_") or id.begins_with("in_LOFTS"):
		return ""
	return "innerlink"            # the Innerlink's pieces through the buildings (in_BU, in_SC, in_RC, ...)


func _gate(root: Node3D, name: String, centre: Vector3, along: Vector3, n: Vector3, w: float, h: float, depth: float,
		ka: String, kb: String, label: String, p: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = IN_LAYER
	body.collision_mask = 0
	body.add_to_group("hours_gate", true)
	body.set_meta("ka", ka)
	body.set_meta("kb", kb)
	body.set_meta("p", p)
	body.set_meta("n", n)
	body.set_meta("name", label)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, h, depth)
	cs.shape = sh
	cs.disabled = true
	var b := Basis(along, Vector3.UP, n)
	body.transform = Transform3D(b, centre)
	body.add_child(cs)
	root.add_child(body)
	_stats["gates"] = _stats.get("gates", 0) + 1


## Street doors with posted hours: a block filling the door's near band (from the door's plane inwards), so the
## doorway is shut from outside while the place is closed. Inside (ka) is the building's key, outside (kb) "".
func _street_gates(id: String, root: Node3D) -> void:
	var i := 0
	for e in root.get_meta("entrances", []):
		var key := String(e.get("hours", ""))
		if key == "":
			continue
		var por: Vector4 = e.portal
		var py: Vector3 = e.portal_y
		var n := Vector3(por.z, 0, por.w).normalized()          # out of the building
		var t := Vector3(-n.z, 0, n.x)
		var pp := Vector3(por.x, 0, por.y)
		var near: PackedVector2Array = e.near
		var s0 := INF; var s1 := -INF; var u0 := INF; var u1 := -INF
		for q in near:
			var d := Vector3(q.x, 0, q.y) - pp
			s0 = minf(s0, d.dot(n)); s1 = maxf(s1, d.dot(n))
			u0 = minf(u0, d.dot(t)); u1 = maxf(u1, d.dot(t))
		s1 = minf(s1, 0.0)            # from the door's plane inwards only
		s0 = minf(s0, s1 - 0.3)
		u0 = minf(u0, -py.z) - 0.3
		u1 = maxf(u1, py.z) + 0.3
		var y0: float = e.at.y - 0.05
		var h: float = maxf(py.y, 2.4) - y0
		var c := pp + n * ((s0 + s1) * 0.5) + t * ((u0 + u1) * 0.5) + Vector3(0, y0 + h * 0.5, 0)
		_gate(root, "Gate_E%d" % i, c, t, n, u1 - u0, h, s1 - s0, key, "", String(e.name), pp + Vector3(0, y0, 0))
		i += 1


func _cells(r: Rect2) -> Array:
	var out := []
	for x in range(floori(r.position.x / 5.0), floori(r.end.x / 5.0) + 1):
		for z in range(floori(r.position.y / 5.0), floori(r.end.y / 5.0) + 1):
			out.append(Vector2i(x, z))
	return out


func _rect(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	return r


## The zones (other than skip) holding point q at height y: [[chunk id, zone dict]].
func _zones_at(q: Vector2, y: float, skip_id := "", skip_i := -1) -> Array:
	var out := []
	for e in _grid.get(Vector2i(floori(q.x / 5.0), floori(q.y / 5.0)), []):
		if e[0] == skip_id and e[1] == skip_i:
			continue
		var z: Dictionary = interiors[e[0]].zones[e[1]]
		if y >= z.y0 and y <= z.y1 and z.box.grow(0.01).has_point(q) and Geometry2D.is_point_in_polygon(q, z.poly):
			out.append([e[0], z])
	return out


var _seen := {}

## Doorways out of each zone into a place with other hours: sample the zone's edges, keep the samples where the
## neighbouring zone has another key and nothing solid stands between (two rays, knee and chest height).
func _doorway_gates(id: String) -> void:
	var info: Dictionary = interiors[id]
	var space: PhysicsDirectSpaceState3D = (info.root as Node3D).get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = IN_LAYER
	var made := 0
	for zi in info.zones.size():
		var z: Dictionary = info.zones[zi]
		var poly: PackedVector2Array = z.poly
		var floor_y: float = z.y0 + 0.5
		for k in poly.size():
			var a: Vector2 = poly[k]
			var b: Vector2 = poly[(k + 1) % poly.size()]
			var L := a.distance_to(b)
			if L < 0.5:
				continue
			var u := (b - a) / L
			var nrm := Vector2(-u.y, u.x)
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + nrm * 0.05, poly):
				nrm = -nrm
			var run := []             # [t, key on the far side]
			var spans := []
			var t := STEP * 0.5
			while t < L:
				var q := a + u * t
				var hit_key = null
				var others := _zones_at(q + nrm * 0.4, floor_y + 1.0, id, zi)
				var inside_same := false
				for o in others:
					if o[1].key == z.key:
						inside_same = true
				if not inside_same and not others.is_empty() and not _near_door(q, floor_y):
					var kb: String = others[0][1].key
					var free := true
					for hy in [0.5, 1.2]:
						ray.from = Vector3(q.x - nrm.x * 0.4, floor_y + hy, q.y - nrm.y * 0.4)
						ray.to = Vector3(q.x + nrm.x * 0.4, floor_y + hy, q.y + nrm.y * 0.4)
						if not space.intersect_ray(ray).is_empty():
							free = false
							break
					if free:
						hit_key = kb
				if hit_key != null and (run.is_empty() or (run[-1][1] == hit_key and t - run[-1][0] <= STEP * 2.1)):
					run.append([t, hit_key])
				else:
					if run.size() > 0:
						spans.append(run)
					run = [[t, hit_key]] if hit_key != null else []
				t += STEP
			if run.size() > 0:
				spans.append(run)
			for sp in spans:
				var t0: float = sp[0][0] - STEP * 0.5
				var t1: float = sp[-1][0] + STEP * 0.5
				if t1 - t0 < 0.5:
					continue
				var mid := a + u * ((t0 + t1) * 0.5)
				var tag := "%d,%d,%d" % [roundi(mid.x * 2.0), roundi(mid.y * 2.0), roundi(floor_y)]
				if _seen.has(tag):
					continue
				_seen[tag] = true
				var kb: String = sp[0][1]
				var n3 := Vector3(nrm.x, 0, nrm.y)
				var c := Vector3(mid.x, floor_y - 0.05 + GATE_H * 0.5, mid.y)
				_gate(info.root, "Gate_D%d" % made, c, Vector3(u.x, 0, u.y), n3, t1 - t0 + 0.3, GATE_H, 0.12, z.key, kb,
					"doorway", Vector3(mid.x, floor_y, mid.y))
				made += 1
	if made:
		print("collision: %s %d doorway gates" % [id, made])


func _near_door(q: Vector2, y: float) -> bool:
	for id in interiors:
		for d in interiors[id].doors:
			if Vector2(d.x, d.z).distance_to(q) < 2.5 and absf(d.y - y) < 2.0:
				return true
	return false


## The Student Center's floor 2 meets the Innerlink corridor along a wall that scripts/features/sc_join.gd takes
## out at run time, so the rays above find no gap there: its segments are gates (Student Center | Innerlink).
func _sc_join_gates() -> void:
	if not interiors.has("in_SC_hall"):
		return
	var r: Node3D = interiors["in_SC_hall"].root
	var j: Dictionary = r.get_meta("join", {})
	var i := 0
	for s in j.get("segs", []):
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var u := (b - a).normalized()
		var nrm := Vector2(-u.y, u.x)
		var mid := (a + b) * 0.5
		var y0: float = j.y0
		if _zones_at(mid + nrm * 0.6, y0 + 1.0).any(func(o): return o[0] == "in_SC_hall"):
			nrm = -nrm               # the normal leaves the Student Center
		var c := Vector3(mid.x, (y0 + j.y1) * 0.5, mid.y)
		_gate(r, "Gate_J%d" % i, c, Vector3(u.x, 0, u.y), Vector3(nrm.x, 0, nrm.y), a.distance_to(b) + 0.3, j.y1 - y0, 0.12,
			"student_center", "innerlink", "doorway", Vector3(mid.x, y0, mid.y))
		i += 1


# --- 2. shells and ground ---------------------------------------------------------------------------------------

func _shells(root: Node3D) -> void:
	var body := root.get_node_or_null("Collision") as StaticBody3D
	var faces := PackedVector3Array()
	if body:
		faces = (body.get_child(0).shape as ConcavePolygonShape3D).get_faces()
	else:
		body = StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = OUT_LAYER
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = ConcavePolygonShape3D.new()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		body.add_child(cs)
		root.add_child(body)
	var nm := String(root.name).split("_")
	var key := Vector2i(int(nm[1]), int(nm[2]))
	var tile := Rect2(Vector2(key) * 200.0, Vector2(200, 200))
	# A building's prism is in the tile holding its centroid, so it can reach well past the tile's square.
	var reach := tile
	for f in faces:
		reach = reach.expand(Vector2(f.x, f.z))
	var near := []
	for id in interiors:
		for z in interiors[id].zones:
			if z.box.grow(GROW + 2.0).intersects(reach):
				near.append(id)
				break
	var keep := PackedVector3Array()
	var groups := {}                  # "id+id" -> PackedVector3Array
	for i in range(0, faces.size(), 3):
		var tri := [faces[i], faces[i + 1], faces[i + 2]]
		if near.is_empty() or not _tri_near(tri, near):
			keep.append_array(tri)
			continue
		for piece in _split(tri):
			var who := _claim(piece, near)
			if who == "":
				keep.append_array(piece)
			else:
				if not groups.has(who):
					groups[who] = PackedVector3Array()
				groups[who].append_array(piece)
	# The ground: the tile's square at y 0, with the ground over basements claimed by their interiors.
	_ground(tile, near, keep, groups)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(keep)
	shape.backface_collision = true
	(body.get_child(0) as CollisionShape3D).shape = shape
	var gi := 0
	for who in groups:
		var cs := CollisionShape3D.new()
		cs.name = "Shell_%d" % gi
		var s := ConcavePolygonShape3D.new()
		s.set_faces(groups[who])
		s.backface_collision = true
		cs.shape = s
		cs.set_meta("interiors", PackedStringArray(String(who).split("+")))
		body.add_child(cs)
		gi += 1
		_stats["shell_pieces"] = _stats.get("shell_pieces", 0) + groups[who].size() / 3


func _tri_near(tri: Array, ids: Array) -> bool:
	var r := Rect2(Vector2(tri[0].x, tri[0].z), Vector2.ZERO).expand(Vector2(tri[1].x, tri[1].z)).expand(Vector2(tri[2].x, tri[2].z))
	for id in ids:
		for z in interiors[id].zones:
			if z.box.grow(GROW + 0.5).intersects(r):
				return true
		for e in interiors[id].ents:
			var por: Vector4 = e.portal
			if r.grow(3.0).has_point(Vector2(por.x, por.y)):
				return true
	return false


## Halve the longest edge until every edge is at most PIECE.
func _split(tri: Array) -> Array:
	var out := []
	var todo := [tri]
	while not todo.is_empty():
		var t: Array = todo.pop_back()
		var l := [t[0].distance_to(t[1]), t[1].distance_to(t[2]), t[2].distance_to(t[0])]
		var m := l.find(l.max())
		if l[m] <= PIECE:
			out.append(t)
			continue
		var a: Vector3 = t[m]
		var b: Vector3 = t[(m + 1) % 3]
		var c: Vector3 = t[(m + 2) % 3]
		var mid := (a + b) * 0.5
		todo.append([a, mid, c])
		todo.append([mid, b, c])
	return out


## Which interiors replace this piece: "id+id" (sorted), or "".
func _claim(piece: Array, ids: Array) -> String:
	var c: Vector3 = (piece[0] + piece[1] + piece[2]) / 3.0
	var q := Vector2(c.x, c.z)
	var who := []
	for id in ids:
		var got := false
		for z in interiors[id].zones:
			if c.y < z.y0 - 0.6 or c.y > z.y1 + 0.6 or not z.box.grow(GROW).has_point(q):
				continue
			if Geometry2D.is_point_in_polygon(q, z.poly):
				got = true
				break
			# Just outside the interior: only where the interior has its own wall right behind the shell. Where it
			# has none (the Lofts' north side, 3 Dec 2026) the shell stays, or the building is open to the street.
			if _poly_dist(q, z.poly) <= GROW and _covered(piece):
				got = true
				break
		if not got:
			for e in interiors[id].ents:     # the street door through the shell
				var por: Vector4 = e.portal
				var py: Vector3 = e.portal_y
				var n := Vector2(por.z, por.w).normalized()
				var d := q - Vector2(por.x, por.y)
				if absf(d.dot(n)) < 1.5 and absf(d.dot(Vector2(-n.y, n.x))) < py.z + 0.6 and c.y < py.y + 0.6:
					got = true
					break
		if got:
			who.append(id)
	who.sort()
	return "+".join(who)


## Whether an interior wall stands within GROW + 0.6 m of this shell piece, on one side of it, over all of it (three
## rays from points near its corners). A level piece (roof, floor) counts as covered.
func _covered(piece: Array) -> bool:
	var n: Vector3 = (piece[1] - piece[0]).cross(piece[2] - piece[0])
	if n.length() < 1e-6:
		return true
	n = n.normalized()
	if absf(n.y) > 0.7:
		return true
	n = Vector3(n.x, 0, n.z).normalized()
	var c: Vector3 = (piece[0] + piece[1] + piece[2]) / 3.0
	var space := root.get_world_3d().direct_space_state
	for side in [1.0, -1.0]:
		var all := true
		for k in 3:
			var o: Vector3 = c.lerp(piece[k], 0.7)
			var q := PhysicsRayQueryParameters3D.create(o + n * side * 0.02, o + n * side * (GROW + 0.6), IN_LAYER)
			q.hit_back_faces = true
			var h := space.intersect_ray(q)
			if h.is_empty() or absf(Vector3(h.normal).dot(n)) < 0.7:
				all = false
				break
		if all:
			return true
	return false


func _poly_dist(q: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		var p: Vector2 = Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])
		best = minf(best, p.distance_to(q))
	return best


func _ground(tile: Rect2, near: Array, keep: PackedVector3Array, groups: Dictionary) -> void:
	var holes := []                    # [id, poly]
	var hb := Rect2()
	for id in near:
		for poly in interiors[id].basement:
			var g := Geometry2D.offset_polygon(poly, 0.5)
			var gp: PackedVector2Array = g[0] if not g.is_empty() else poly
			var r := _rect(gp)
			if not r.intersects(tile):
				continue
			hb = r if holes.is_empty() else hb.merge(r)
			holes.append([id, gp])
	if holes.is_empty():
		_quad(keep, tile)
		return
	hb = hb.intersection(tile)
	hb = Rect2(hb.position.floor(), (hb.end.ceil() - hb.position.floor()))
	# Around the holes' box: up to four plain rectangles.
	_quad(keep, Rect2(tile.position, Vector2(tile.size.x, hb.position.y - tile.position.y)))
	_quad(keep, Rect2(Vector2(tile.position.x, hb.end.y), Vector2(tile.size.x, tile.end.y - hb.end.y)))
	_quad(keep, Rect2(Vector2(tile.position.x, hb.position.y), Vector2(hb.position.x - tile.position.x, hb.size.y)))
	_quad(keep, Rect2(Vector2(hb.end.x, hb.position.y), Vector2(tile.end.x - hb.end.x, hb.size.y)))
	# Inside it: 1 m cells, runs of plain ground merged per row; cells over a basement are claimed.
	for z in range(int(hb.position.y), int(hb.end.y)):
		var run_x := -1
		for x in range(int(hb.position.x), int(hb.end.x) + 1):
			var who := ""
			if x < int(hb.end.x):
				var q := Vector2(x + 0.5, z + 0.5)
				var ids := []
				for h in holes:
					if not (h[0] in ids) and Geometry2D.is_point_in_polygon(q, h[1]):
						ids.append(h[0])
				ids.sort()
				who = "+".join(ids)
			if x < int(hb.end.x) and who == "":
				if run_x < 0:
					run_x = x
				continue
			if run_x >= 0:
				_quad(keep, Rect2(run_x, z, x - run_x, 1))
				run_x = -1
			if who != "":
				if not groups.has(who):
					groups[who] = PackedVector3Array()
				_quad(groups[who], Rect2(x, z, 1, 1))


func _quad(out: PackedVector3Array, r: Rect2) -> void:
	if r.size.x <= 0.001 or r.size.y <= 0.001:
		return
	var a := Vector3(r.position.x, 0, r.position.y)
	var b := Vector3(r.end.x, 0, r.position.y)
	var c := Vector3(r.end.x, 0, r.end.y)
	var d := Vector3(r.position.x, 0, r.end.y)
	out.append_array([a, b, c, a, c, d])


# --- save -------------------------------------------------------------------------------------------------------

func _save(r: Node, path: String) -> void:
	_own(r, r)
	var ps := PackedScene.new()
	ps.pack(r)
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	r.free()


func _own(root: Node, n: Node) -> void:
	for c in n.get_children():
		if c.owner == null:
			c.owner = root
		_own(root, c)
