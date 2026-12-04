extends RefCounted
## Geometry for props built by rule, written for shaders/prop.gdshader (see its header for COLOR and UV).
## Every add_* call appends triangles to this kit; mesh() turns the kit into an ArrayMesh with the prop material.
## Positions are in whatever space the caller wants (world metres for merged tile geometry, local for a mesh that
## is instanced). Colours are sRGB hex ints (0xRRGGBB) or Colors, as the three.js source wrote them.
##
##   var k := PropKit.new()
##   k.add_cyl(Vector3.ZERO, Vector3(0, 3.5, 0), 0.09, 0.06, 0x2a2f33)          # post
##   k.add_sphere(Vector3(0, 3.65, 0), 0.24, 0xece8de, 1.0, 1.0)                # head: glows at night, no snow
##   var lamp: ArrayMesh = k.mesh()

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
## Collision triangles of what looks solid (boxes and posts big enough to bump into; with a glass material, every
## pane), in the kit's own space. mesh() stores them as the mesh's meta "solid"; tools/bake_collision.gd turns them
## into each chunk's collision (owner, 3 Dec 2026: every surface that looks solid is solid, baked).
var solid := PackedVector3Array()
var collide := true             # false: nothing in this kit is solid (chairs people sit on, hanging signs)

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/prop.gdshader")
		var path := "res://world/materials/prop.tres"
		if ResourceLoader.exists(path):
			_material = load(path)
		else:
			ResourceSaver.save(_material, path)
			_material.take_over_path(path)
	return _material


static func col(x) -> Color:
	if x is Color:
		return x
	return Color8((int(x) >> 16) & 255, (int(x) >> 8) & 255, int(x) & 255)


func is_empty() -> bool:
	return v.is_empty()


## One triangle; front face towards `nrm` (computed from the winding if nrm is zero). glow, nosnow: see header.
func add_tri(a: Vector3, b: Vector3, cc: Vector3, colour, glow := 0.0, nosnow := 0.0, nrm := Vector3.ZERO) -> void:
	var face := (b - a).cross(cc - a)
	if nrm == Vector3.ZERO:
		nrm = face.normalized()           # as wound counter-clockwise seen from the front (three.js)
		if nrm == Vector3.ZERO:
			return
	if face.dot(nrm) > 0.0:               # Godot: clockwise front faces
		var t := b; b = cc; cc = t
	var lin := col(colour).srgb_to_linear()
	v.append_array([a, b, cc])
	n.append_array([nrm, nrm, nrm])
	c.append_array([lin, lin, lin])
	var u := Vector2(glow, nosnow)
	uv.append_array([u, u, u])


## A quad a-b-c-d (in order around it), facing `nrm` (or as wound, counter-clockwise front, if zero).
func add_quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, colour, glow := 0.0, nosnow := 0.0, nrm := Vector3.ZERO) -> void:
	if nrm == Vector3.ZERO:
		nrm = (b - a).cross(cc - a).normalized()   # counter-clockwise seen from the front
	add_tri(a, b, cc, colour, glow, nosnow, nrm)
	add_tri(a, cc, d, colour, glow, nosnow, nrm)


## An oriented box: centre, half sizes, basis (rotation). Six faces.
func add_box(centre: Vector3, half: Vector3, colour, basis := Basis(), glow := 0.0, nosnow := 0.0) -> void:
	var ax := [basis.x.normalized(), basis.y.normalized(), basis.z.normalized()]
	var hs := [half.x, half.y, half.z]
	if collide and solid_box(hs):
		for i in 3:
			for s in [-1.0, 1.0]:
				var f: Vector3 = centre + ax[i] * s * hs[i]
				var u: Vector3 = ax[(i + 1) % 3] * hs[(i + 1) % 3]
				var w: Vector3 = ax[(i + 2) % 3] * hs[(i + 2) % 3]
				solid.append_array([f - u - w, f + u - w, f + u + w, f - u - w, f + u + w, f - u + w])
	for i in 3:
		for s in [-1.0, 1.0]:
			var nrm: Vector3 = ax[i] * s
			var u: Vector3 = ax[(i + 1) % 3] * hs[(i + 1) % 3]
			var w: Vector3 = ax[(i + 2) % 3] * hs[(i + 2) % 3]
			var f: Vector3 = centre + nrm * hs[i]
			add_tri(f - u - w, f + u - w, f + u + w, colour, glow, nosnow, nrm)
			add_tri(f - u - w, f + u + w, f - u + w, colour, glow, nosnow, nrm)


## Whether a box (half sizes) is something to bump into: at least 0.4 m long and 2 cm thick in its second size
## (rails, posts, panels, counters, shelves). Smaller things (books, papers, trim, cups) are not.
static func solid_box(hs: Array) -> bool:
	var d := [hs[0] * 2.0, hs[1] * 2.0, hs[2] * 2.0]
	d.sort()
	return d[2] >= 0.4 and d[1] >= 0.02


## An axis-aligned box from (x0, y0, z0) to (x1, y1, z1).
func add_aabb(p0: Vector3, p1: Vector3, colour, glow := 0.0, nosnow := 0.0) -> void:
	add_box((p0 + p1) * 0.5, (p1 - p0).abs() * 0.5, colour, Basis(), glow, nosnow)


## A tapered cylinder (frustum) from a (radius r0) to b (radius r1), with end caps. Smooth sides.
func add_cyl(a: Vector3, b: Vector3, r0: float, r1: float, colour, sides := 8, glow := 0.0, nosnow := 0.0, caps := true) -> void:
	var axis := (b - a).normalized()
	var ref := Vector3.RIGHT if absf(axis.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var e1 := axis.cross(ref).normalized()
	var e2 := axis.cross(e1)
	var lin := col(colour).srgb_to_linear()
	var u := Vector2(glow, nosnow)
	var slope := (r0 - r1) / maxf(a.distance_to(b), 1e-4)
	var hard := collide and maxf(r0, r1) >= 0.03 and a.distance_to(b) >= 0.4     # posts, poles, columns, rails
	for i in sides:
		var t0 := TAU * i / sides
		var t1 := TAU * (i + 1) / sides
		var d0 := e1 * cos(t0) + e2 * sin(t0)
		var d1 := e1 * cos(t1) + e2 * sin(t1)
		var n0 := (d0 + axis * slope).normalized()
		var n1 := (d1 + axis * slope).normalized()
		var p := [a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1]
		var pn := [n0, n1, n1, n0]
		for tri in [[0, 2, 1], [0, 3, 2]]:     # clockwise seen from outside (Godot front faces)
			for k in tri:
				v.append(p[k]); n.append(pn[k]); c.append(lin); uv.append(u)
				if hard:
					solid.append(p[k])
		if caps:
			if r1 > 0.001:
				add_tri(b, b + d0 * r1, b + d1 * r1, colour, glow, nosnow, axis)
			if r0 > 0.001:
				add_tri(a, a + d0 * r0, a + d1 * r0, colour, glow, nosnow, -axis)


## A cone from base centre a (radius r) to tip b.
func add_cone(a: Vector3, b: Vector3, r: float, colour, sides := 8, glow := 0.0, nosnow := 0.0) -> void:
	add_cyl(a, b, r, 0.0, colour, sides, glow, nosnow, true)


## A UV sphere (low poly). Smooth normals.
func add_sphere(centre: Vector3, r: float, colour, glow := 0.0, nosnow := 0.0, seg := 8, rings := 6, scale := Vector3.ONE) -> void:
	var lin := col(colour).srgb_to_linear()
	var u := Vector2(glow, nosnow)
	var pt := func(i: int, j: int) -> Vector3:
		var th := PI * j / rings
		var ph := TAU * i / seg
		return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
	for j in rings:
		for i in seg:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var tv := []
				for k in tri:
					tv.append(q[k])
				var a: Vector3 = tv[0] * scale
				var b: Vector3 = tv[1] * scale
				var cc: Vector3 = tv[2] * scale
				if (b - a).cross(cc - a).length_squared() < 1e-12:
					continue
				var out := (a + b + cc)
				if (b - a).cross(cc - a).dot(out) > 0.0:   # make it clockwise from outside
					var t: Vector3 = tv[1]; tv[1] = tv[2]; tv[2] = t
				for p in tv:
					v.append(centre + p * scale * r); n.append((p / scale).normalized()); c.append(lin); uv.append(u)


## A flat ribbon along a polyline on the ground at height y (centre lines, stop bars, crossings), width w.
func add_ribbon(pts: PackedVector2Array, w: float, y: float, colour, glow := 0.0, nosnow := 0.0) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		if d.length() < 1e-4:
			continue
		var s := Vector2(-d.y, d.x).normalized() * w * 0.5
		add_quad(Vector3(a.x - s.x, y, a.y - s.y), Vector3(b.x - s.x, y, b.y - s.y), Vector3(b.x + s.x, y, b.y + s.y),
			Vector3(a.x + s.x, y, a.y + s.y), colour, glow, nosnow, Vector3.UP)


## Append another kit transformed by xf.
func add_kit(k, xf := Transform3D()) -> void:
	var nb := xf.basis.inverse().transposed()
	for i in k.v.size():
		v.append(xf * k.v[i])
		n.append((nb * k.n[i]).normalized())
	c.append_array(k.c)
	uv.append_array(k.uv)
	if collide:
		for p in k.solid:
			solid.append(xf * p)


func mesh(mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat if mat else material())
	var sol := solid
	if collide and is_glass(mat):
		sol = solid.duplicate()
		sol.append_array(v)          # glass: every pane is a wall (windows, glass walls, shut glass doors)
	if not sol.is_empty():
		m.set_meta("solid", sol)
	return m


## Whether mat draws glass (shaders/interior_glass.gdshader and the outdoor glass shaders).
static func is_glass(mat: Material) -> bool:
	if mat == null:
		return false
	if mat.resource_path.contains("glass"):
		return true
	return mat is ShaderMaterial and mat.shader != null and mat.shader.resource_path.contains("glass")


## mulberry32, seeded like the three.js game's rng(): r.next() in [0, 1).
class Rng:
	var a: int
	func _init(seed: int) -> void:
		a = seed & 0xffffffff
	func next() -> float:
		a = (a + 0x6d2b79f5) & 0xffffffff
		var t: int = ((a ^ (a >> 15)) * (1 | a)) & 0xffffffff
		t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xffffffff)) & 0xffffffff) ^ t
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0
