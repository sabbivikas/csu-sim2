extends Node
## Class buildings (tools/interiors/class_buildings.gd, chunks in_CB_<KEY>): draws only the floors near the player.
## Each chunk has one node per floor ("F1", "F2", ..., "FLL" for the lower level; meta "floor_y" gives their heights)
## and "Core" (stairs and elevator shafts, always drawn). While the player is inside, a floor is drawn when it is
## within one storey of the player's feet, so a stair between floors shows both; outside, only the street floor
## (the door's floor) and the one above are drawn, which is what can be seen through the doorway.
## No per-frame allocation: a check every 0.2 s over the loaded class-building chunks.
##
## It also opens the doorways where an Innerlink building's floor 2 meets the Innerlink corridor (chunk in_<KEY>,
## baked by tools/build_interiors.gd as a closed tube): meta "il_joins" of in_CB_<KEY> lists the spans
## [ax, az, bx, bz, height]. When both chunks are loaded, every wall triangle of in_<KEY> (meshes and collision) on one
## of those lines (corners within TOL of it, not flat) is clipped to the parts outside the doorway (from the floor to
## the height). The baked files are not touched. Same method as scripts/features/sc_join.gd. Stand-in until
## build_interiors.gd leaves the openings itself (docs/parts/classbuildings.md, integration request 1).

const TICK := 0.2
const BELOW := 4.7               # draw floors from this far below the feet...
const ABOVE := 4.5               # ...to this far above

var main: Node
var _t := 0.0
var _chunks: Array = []          # [[root, [[node, y], ...]]]
var _cut := {}                   # instance id of an in_<KEY> root -> true once its doorways are cut
const TOL := 0.16                # a wall triangle is on a doorway's line when all its corners are this close


func setup(m: Node) -> void:
	main = m
	main.streamer.chunk_loaded.connect(_on_chunk)


func _on_chunk(id: String) -> void:
	if id.begins_with("in_") and not id.begins_with("in_CB_"):
		# Any class-building chunk whose doorways go into this chunk's walls (in_<KEY> for the Innerlink buildings,
		# in_LB_MSL for Rhodes Tower).
		for cid in main.streamer.loaded:
			var cb: Node = main.streamer.loaded[cid]
			if String(cid).begins_with("in_CB_") and is_instance_valid(cb) and cb.has_meta("il_joins") and String(cb.get_meta("il_joins").chunk) == id:
				_join(cid)
		return
	if not id.begins_with("in_CB_"):
		return
	_join(id)
	var root: Node3D = main.streamer.loaded.get(id)
	if root == null:
		return
	var fl := []
	var ys: Dictionary = root.get_meta("floor_y", {})
	for name in ys:
		var n := root.get_node_or_null(NodePath(name))
		if n:
			fl.append([n, float(ys[name])])
	for c in _chunks:
		if c[0] == root:
			return
	_chunks.append([root, fl])
	_apply(root, fl)


func _process(d: float) -> void:
	_t += d
	if _t < TICK:
		return
	_t = 0.0
	var i := _chunks.size() - 1
	while i >= 0:
		if not is_instance_valid(_chunks[i][0]):
			_chunks.remove_at(i)
		else:
			_apply(_chunks[i][0], _chunks[i][1])
		i -= 1


func _apply(_root: Node3D, fl: Array) -> void:
	var p: Vector3 = main.player.global_position if main.player else Vector3.ZERO
	var inside: bool = main.interiors.inside if main.interiors else false
	var y := p.y if inside else 0.0
	for e in fl:
		var on: bool = e[1] >= y - BELOW and e[1] <= y + ABOVE
		if e[0].visible != on:
			e[0].visible = on


# --- doorways into the Innerlink corridor ------------------------------------------------------------------------------

func _join(cb_id: String) -> void:
	var loaded: Dictionary = main.streamer.loaded
	var cb: Node = loaded.get(cb_id)
	if cb == null or not cb.has_meta("il_joins"):
		return
	var j: Dictionary = cb.get_meta("il_joins")
	var il: Node = loaded.get(j.chunk)
	if il == null or _cut.has(il.get_instance_id()) or (j.spans as Array).is_empty():
		return
	_cut[il.get_instance_id()] = true
	# The library bake leaves the Rhodes Tower doorways open itself (tools/interiors/library.gd meta "doorways_baked").
	var baked: Dictionary = il.get_meta("doorways_baked", {})
	for k in baked:
		if cb_id.ends_with(k) and not (baked[k] as Array).is_empty():
			return
	var t := Time.get_ticks_usec()
	var n_cut := 0
	# Where the doorways are (world, grown by TOL): triangles whose box misses this are skipped without a closer look.
	var box := AABB()
	var first := true
	for s: Array in j.spans:
		for q in [Vector3(s[0], float(j.y) - 0.3, s[1]), Vector3(s[2], float(j.get("ytop", float(j.y) + 3.3)), s[3])]:
			box = AABB(q, Vector3.ZERO) if first else box.expand(q)
			first = false
	box = box.grow(TOL + 0.05)
	var stack: Array = [il]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and n.mesh is ArrayMesh:
			n_cut += _cut_mesh(n, j, box)
		elif n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
			n_cut += _cut_shape(n, j, box)
	print("classbuildings: opened %d doorways in %s (%d triangles, %.1f ms)" % [(j.spans as Array).size(), j.chunk, n_cut, (Time.get_ticks_usec() - t) / 1000.0])


## The spans whose wall line triangle (p0, p1, p2) lies on (all corners within TOL of the line, overlapping the span
## along it, and not flat). Several doorways can cut one long wall triangle.
func _spans_of(p0: Vector3, p1: Vector3, p2: Vector3, j: Dictionary) -> Array:
	var out := []
	var y: float = j.y
	var top: float = float(j.get("ytop", y + 3.3))
	if maxf(p0.y, maxf(p1.y, p2.y)) - minf(p0.y, minf(p1.y, p2.y)) < 0.005 and p0.y < y + 0.05:
		return out                               # floors stay (a flat sliver on the wall line higher up, such as the
		                                         # top of a rail or of a notice board, goes with the wall)
	var spans: Array = j.spans
	for k in spans.size():
		var s: Array = spans[k]
		var a := Vector2(s[0], s[1])
		var b := Vector2(s[2], s[3])
		var len := a.distance_to(b)
		var u := (b - a) / len
		var ok := true
		var lo := INF
		var hi := -INF
		for p: Vector3 in [p0, p1, p2]:
			var q := Vector2(p.x, p.z) - a
			if p.y < y - 0.3 or p.y > top or absf(q.cross(u)) > TOL:
				ok = false
				break
			lo = minf(lo, q.dot(u))
			hi = maxf(hi, q.dot(u))
		if ok and hi > 0.0 and lo < len:
			out.append(k)
	return out


## The parts of the triangle outside the doorways ks (each from below the floor to y + its height), as barycentric
## triangles [[Vector3, Vector3, Vector3], ...]. An edge-on triangle is dropped when its middle is in a doorway.
func _clip(p: Array, j: Dictionary, ks: Array) -> Array:
	var s0: Array = j.spans[ks[0]]
	var a := Vector2(s0[0], s0[1])
	var u := (Vector2(s0[2], s0[3]) - a).normalized()
	var q := PackedVector2Array()
	for v: Vector3 in p:
		q.append(Vector2((Vector2(v.x, v.z) - a).dot(u), v.y))
	var holes := []
	for k in ks:
		var s: Array = j.spans[k]
		var t0 := (Vector2(s[0], s[1]) - a).dot(u)
		var t1 := (Vector2(s[2], s[3]) - a).dot(u)
		var top: float = float(j.y) + float(s[4])
		holes.append(PackedVector2Array([Vector2(minf(t0, t1), float(j.y) - 1.0), Vector2(maxf(t0, t1), float(j.y) - 1.0),
			Vector2(maxf(t0, t1), top), Vector2(minf(t0, t1), top)]))
	var whole := [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
	if absf((q[1] - q[0]).cross(q[2] - q[0])) < 1e-6:
		var m := (q[0] + q[1] + q[2]) / 3.0
		for h: PackedVector2Array in holes:
			if Geometry2D.is_point_in_polygon(m, h):
				return []
		return whole
	var polys: Array = [q]
	for h: PackedVector2Array in holes:
		var next := []
		for poly: PackedVector2Array in polys:
			next.append_array(Geometry2D.clip_polygons(poly, h))
		polys = next
	var out := []
	for poly: PackedVector2Array in polys:
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			out.append([_bary(poly[idx[i]], q), _bary(poly[idx[i + 1]], q), _bary(poly[idx[i + 2]], q)])
	return out


static func _bary(x: Vector2, q: PackedVector2Array) -> Vector3:
	var v0 := q[1] - q[0]
	var v1 := q[2] - q[0]
	var v2 := x - q[0]
	var d := v0.cross(v1)
	var w1 := v2.cross(v1) / d
	var w2 := v0.cross(v2) / d
	return Vector3(1.0 - w1 - w2, w1, w2)


func _cut_mesh(mi: MeshInstance3D, j: Dictionary, box: AABB) -> int:
	var src: ArrayMesh = mi.mesh
	var xf := mi.global_transform              # the spans are world positions; the vertices are the mesh's own
	var mb := xf * src.get_aabb()
	if not mb.intersects(box) or mb.position.y > float(j.y) + 2.5:
		return 0                                 # (a mesh that starts above the doorways, such as the next floor's)
	var out := ArrayMesh.new()
	var n_cut := 0
	for si in src.get_surface_count():
		if src.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
			return 0
		var a: Array = src.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var wv: PackedVector3Array = xf * v
		var nn = a[Mesh.ARRAY_NORMAL]
		var cc = a[Mesh.ARRAY_COLOR]
		var uv = a[Mesh.ARRAY_TEX_UV]
		var idx = a[Mesh.ARRAY_INDEX]
		var tri: PackedInt32Array = idx if idx != null and idx.size() > 0 else PackedInt32Array(range(v.size()))
		var ov := PackedVector3Array()
		var on := PackedVector3Array()
		var oc := PackedColorArray()
		var ou := PackedVector2Array()
		for i in range(0, tri.size(), 3):
			var i0 := tri[i]
			var i1 := tri[i + 1]
			var i2 := tri[i + 2]
			var parts := [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
			if AABB(wv[i0], Vector3.ZERO).expand(wv[i1]).expand(wv[i2]).intersects(box):
				var ks := _spans_of(wv[i0], wv[i1], wv[i2], j)
				if not ks.is_empty():
					parts = _clip([wv[i0], wv[i1], wv[i2]], j, ks)
					n_cut += 1
			for t in parts:
				for w: Vector3 in t:
					ov.append(v[i0] * w.x + v[i1] * w.y + v[i2] * w.z)
					if nn != null:
						on.append(nn[i0])
					if cc != null:
						oc.append(cc[i0])
					if uv != null:
						ou.append(uv[i0] * w.x + uv[i1] * w.y + uv[i2] * w.z)
		if ov.is_empty():
			continue
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = ov
		if nn != null:
			b[Mesh.ARRAY_NORMAL] = on
		if cc != null:
			b[Mesh.ARRAY_COLOR] = oc
		if uv != null:
			b[Mesh.ARRAY_TEX_UV] = ou
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	if n_cut > 0:
		mi.mesh = out
	return n_cut


func _cut_shape(cs: CollisionShape3D, j: Dictionary, box: AABB) -> int:
	var f: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
	var wf: PackedVector3Array = cs.global_transform * f
	var keep := PackedVector3Array()
	var n_cut := 0
	for i in range(0, f.size(), 3):
		var ks := []
		if AABB(wf[i], Vector3.ZERO).expand(wf[i + 1]).expand(wf[i + 2]).intersects(box):
			ks = _spans_of(wf[i], wf[i + 1], wf[i + 2], j)
		if ks.is_empty():
			keep.append_array([f[i], f[i + 1], f[i + 2]])
			continue
		n_cut += 1
		for t in _clip([wf[i], wf[i + 1], wf[i + 2]], j, ks):
			for w: Vector3 in t:
				keep.append(f[i] * w.x + f[i + 1] * w.y + f[i + 2] * w.z)
	if n_cut > 0:
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = (cs.shape as ConcavePolygonShape3D).backface_collision
		sh.set_faces(keep)
		cs.shape = sh
	return n_cut
