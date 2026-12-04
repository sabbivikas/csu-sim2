extends Node
## Joins the Student Center's floors (chunk in_SC_hall, tools/interiors/student_center.gd) to the Innerlink corridor
## through the Student Center (chunk in_SC, tools/build_interiors.gd), which was baked as a closed tube.
## When both are loaded, the corridor's south wall is taken out along in_SC_hall's meta "join" segments: every
## triangle of in_SC's meshes and collision lying on one of those wall lines (three corners within tol of it,
## between y0 and y1) is clipped to the parts outside the segment (its wainscot, rail and base go with it). The baked files are not touched: a new mesh and shape replace the instance's own, once.
## Stand-in until build_interiors.gd leaves those openings itself (docs/parts/studentcenter.md, integration requests).

var main: Node
var _done := {}                  # instance id of the in_SC root -> true


func setup(m: Node) -> void:
	main = m
	main.streamer.chunk_loaded.connect(_on_chunk)


func _on_chunk(id: String) -> void:
	if id == "in_SC" or id == "in_SC_hall":
		_try()


func _try() -> void:
	var loaded: Dictionary = main.streamer.loaded
	if not (loaded.has("in_SC") and loaded.has("in_SC_hall")):
		return
	var sc: Node = loaded["in_SC"]
	if _done.has(sc.get_instance_id()):
		return
	_done[sc.get_instance_id()] = true
	var j: Dictionary = loaded["in_SC_hall"].get_meta("join", {})
	if j.is_empty():
		return
	var t := Time.get_ticks_usec()
	var cut := 0
	var stack: Array = [sc]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and n.mesh is ArrayMesh:
			cut += _cut_mesh(n, j)
		elif n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
			cut += _cut_shape(n, j)
	print("sc_join: opened the Innerlink corridor's south wall into the Student Center (%d triangles, %.1f ms)" % [cut, (Time.get_ticks_usec() - t) / 1000.0])


## A triangle on one of the join's wall lines: [segment index] or -1 (all three corners within tol of the line through
## the segment, between y0 and y1).
func _line_of(p0: Vector3, p1: Vector3, p2: Vector3, j: Dictionary) -> int:
	for k in j.segs.size():
		var a: Vector2 = j.segs[k][0]
		var b: Vector2 = j.segs[k][1]
		var u := (b - a).normalized()
		var ok := true
		for p in [p0, p1, p2]:
			if p.y < j.y0 or p.y > j.y1 or absf((Vector2(p.x, p.z) - a).cross(u)) > j.tol:
				ok = false
				break
		if ok:
			return k
	return -1


## The parts of triangle (p0, p1, p2) outside the segment's span, as [[corner 3D, barycentric Vector3], ...] triangles.
## A triangle edge-on to the wall (an end cap) is kept whole unless it lies inside the span.
func _clip(p: Array, j: Dictionary, k: int) -> Array:
	var a: Vector2 = j.segs[k][0]
	var b: Vector2 = j.segs[k][1]
	var len := a.distance_to(b)
	var u := (b - a) / len
	var q := PackedVector2Array()
	for v in p:
		q.append(Vector2((Vector2(v.x, v.z) - a).dot(u), v.y))
	var area := absf((q[1] - q[0]).cross(q[2] - q[0]))
	if area < 1e-6:
		var mid := (q[0].x + q[1].x + q[2].x) / 3.0
		return [] if mid > 0.0 and mid < len else [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
	var out := []
	var hole := PackedVector2Array([Vector2(0.0, j.y0 - 1.0), Vector2(len, j.y0 - 1.0), Vector2(len, j.y1 + 1.0), Vector2(0.0, j.y1 + 1.0)])
	for poly in Geometry2D.clip_polygons(q, hole):
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			var t := []
			for m in 3:
				t.append(_bary(poly[idx[i + m]], q))
			out.append(t)
	return out


static func _bary(x: Vector2, q: PackedVector2Array) -> Vector3:
	var v0 := q[1] - q[0]
	var v1 := q[2] - q[0]
	var v2 := x - q[0]
	var d := v0.cross(v1)
	var w1 := v2.cross(v1) / d
	var w2 := v0.cross(v2) / d
	return Vector3(1.0 - w1 - w2, w1, w2)


func _cut_mesh(mi: MeshInstance3D, j: Dictionary) -> int:
	var src: ArrayMesh = mi.mesh
	var out := ArrayMesh.new()
	var cut := 0
	for si in src.get_surface_count():
		var a: Array = src.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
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
			var ids := [tri[i], tri[i + 1], tri[i + 2]]
			var k := _line_of(v[ids[0]], v[ids[1]], v[ids[2]], j)
			var parts := [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]]
			if k >= 0:
				parts = _clip([v[ids[0]], v[ids[1]], v[ids[2]]], j, k)
				cut += 1
			for t in parts:
				for w: Vector3 in t:
					ov.append(v[ids[0]] * w.x + v[ids[1]] * w.y + v[ids[2]] * w.z)
					if nn != null:
						on.append(nn[ids[0]])
					if cc != null:
						oc.append(cc[ids[0]])
					if uv != null:
						ou.append(uv[ids[0]] * w.x + uv[ids[1]] * w.y + uv[ids[2]] * w.z)
		if ov.is_empty():
			continue
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = ov
		if nn != null: b[Mesh.ARRAY_NORMAL] = on
		if cc != null: b[Mesh.ARRAY_COLOR] = oc
		if uv != null: b[Mesh.ARRAY_TEX_UV] = ou
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(si))
	mi.mesh = out
	return cut


func _cut_shape(cs: CollisionShape3D, j: Dictionary) -> int:
	var f: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
	var keep := PackedVector3Array()
	var cut := 0
	for i in range(0, f.size(), 3):
		var k := _line_of(f[i], f[i + 1], f[i + 2], j)
		if k < 0:
			keep.append_array([f[i], f[i + 1], f[i + 2]])
			continue
		cut += 1
		for t in _clip([f[i], f[i + 1], f[i + 2]], j, k):
			for w: Vector3 in t:
				keep.append(f[i] * w.x + f[i + 1] * w.y + f[i + 2] * w.z)
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(keep)
	cs.shape = sh
	return cut
