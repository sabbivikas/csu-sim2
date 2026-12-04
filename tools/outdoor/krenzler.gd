extends RefCounted
## Krenzler Field: CSU's soccer and lacrosse stadium on Chester Avenue, ported from the three.js game's
## src/krenzler.js (createKrenzler): turf on the real mapped footprint (the world.json "pitch" area that contains the
## stadium's map pin), the markings and goals, the grandstand and press box, and the winter dome.
##
## Labels (research/places.md, "Krenzler Field" row and "Not confirmed"):
## - Footprint: verified as mapped (OpenStreetMap pitch area in data/world.json).
## - 1,680 seats, FieldTurf, a removable air-supported winter dome: from the listing recorded in places.md.
## - Dome size about 117 m x 75 m (roughly 94,000 sq ft) and 18 m (about 60 ft) high: one source only (a Saint Ignatius
##   High School facilities page, places.md): approximate.
## - Guessed, not confirmed (the old code's words): which side the grandstand is on, its exact length, and the dome's
##   seam pattern. The grandstand's eight rows, green seats, aisles and the press box: no reference.
## - Pitch markings: standard 105 x 68 m soccer markings drawn by rule, not surveyed.
## The dome is shown only while the look_dome global is 1 (Nov-Mar), in shaders/krenzler_dome.gdshader.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const AT := Vector2(-288.9, -213.3)  # the stadium's map pin (data/places.json)
const FIELD := Vector2(105, 68)      # the marked pitch, metres
const DOME := Vector3(117, 75, 18)   # length, width, height

var stats := {}


static func _mat(name: String) -> ShaderMaterial:
	var path := "res://world/materials/%s.tres" % name
	if ResourceLoader.exists(path):
		return load(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


static func _inside(r: PackedVector2Array, x: float, z: float) -> bool:
	var c := false
	var j := r.size() - 1
	for i in r.size():
		var a := r[i]
		var b := r[j]
		if (a.y > z) != (b.y > z) and x < (b.x - a.x) * (z - a.y) / (b.y - a.y) + a.x:
			c = not c
		j = i
	return c


func build(o) -> void:
	var ring := PackedVector2Array()
	for a in o.world.areas:                                      # the mapped pitch that contains the stadium's pin
		if a.k != "pitch":
			continue
		var r := PackedVector2Array()
		for i in range(0, a.r.size() - 1, 2):
			r.append(Vector2(a.r[i] / 10.0, a.r[i + 1] / 10.0))
		if _inside(r, AT.x, AT.y):
			ring = r
			break
	if ring.size() < 4:
		push_warning("krenzler: no mapped pitch at its pin")
		return
	# A frame for the field: centre, long axis u (its longest side), short axis v; width = shortest side over 20 m.
	var c := Vector2.ZERO
	for p in ring:
		c += p / ring.size()
	var best := 0.0
	var u := Vector2(1, 0)
	var short := INF
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var l := a.distance_to(b)
		if l > best:
			best = l
			u = (b - a) / l
		if l > 20:
			short = minf(short, l)
	var v := Vector2(-u.y, u.x)
	var LEN := best
	var WID := short if short < INF else best * 0.65
	var P := func(s: float, t: float, y: float) -> Vector3:
		var q := c + u * s + v * t
		return Vector3(q.x, y, q.y)

	var k := PropKit.new()
	var flat := func(s0: float, s1: float, t0: float, t1: float, y: float, hex, layer: float) -> void:
		k.add_quad(P.call(s0, t0, y), P.call(s0, t1, y), P.call(s1, t1, y), P.call(s1, t0, y), hex, layer, 0.0, Vector3.UP)
	var block := func(s0: float, s1: float, t0: float, t1: float, y0: float, y1: float, hex) -> void:
		var sm := (s0 + s1) / 2
		var tm := (t0 + t1) / 2
		k.add_quad(P.call(s0, t0, y1), P.call(s0, t1, y1), P.call(s1, t1, y1), P.call(s1, t0, y1), hex, 0.0, 0.0, Vector3.UP)
		for e in [[s0, t0, s1, t0], [s1, t0, s1, t1], [s1, t1, s0, t1], [s0, t1, s0, t0]]:
			var a: Vector3 = P.call(e[0], e[1], y0)
			var b: Vector3 = P.call(e[2], e[3], y0)
			var mid := (a + b) / 2
			var out: Vector3 = mid - P.call(sm, tm, y0)
			out.y = 0
			k.add_quad(a, b, P.call(e[2], e[3], y1), P.call(e[0], e[1], y1), hex, 0.0, 0.0, out.normalized())

	# Artificial turf to the mapped edge, mown in bands across the pitch.
	var hl := FIELD.x / 2
	var hw := FIELD.y / 2
	flat.call(-LEN / 2, LEN / 2, -WID / 2, WID / 2, 0.05, 0x2f7d3c, 1.0)
	for i in 14:
		flat.call(-hl + i * FIELD.x / 14, -hl + (i + 1) * FIELD.x / 14, -hw, hw, 0.06, 0x3f9448 if i % 2 else 0x378a41, 2.0)
	# Markings.
	const W := 0xf3f3ee
	var y := 0.075
	var lw := 0.14
	var line_s := func(s: float, t0: float, t1: float) -> void: flat.call(s - lw / 2, s + lw / 2, t0, t1, y, W, 3.0)
	var line_t := func(t: float, s0: float, s1: float) -> void: flat.call(s0, s1, t - lw / 2, t + lw / 2, y, W, 3.0)
	line_s.call(-hl, -hw, hw); line_s.call(hl, -hw, hw); line_s.call(0.0, -hw, hw); line_t.call(-hw, -hl, hl); line_t.call(hw, -hl, hl)
	for e in [-1.0, 1.0]:                                        # penalty and goal areas, goals
		for box in [[16.5, 20.15], [5.5, 9.16]]:
			var d: float = box[0]
			var half: float = box[1]
			line_s.call(e * (hl - d), -half, half)
			line_t.call(-half, minf(e * hl, e * (hl - d)), maxf(e * hl, e * (hl - d)))
			line_t.call(half, minf(e * hl, e * (hl - d)), maxf(e * hl, e * (hl - d)))
		var g0: float = e * hl
		var g1: float = e * (hl + 1.8)
		block.call(minf(g0, g1), maxf(g0, g1), -3.72, -3.6, 0.0, 2.44, W)
		block.call(minf(g0, g1), maxf(g0, g1), 3.6, 3.72, 0.0, 2.44, W)
		block.call(minf(g0, g0 + e * 0.12), maxf(g0, g0 + e * 0.12), -3.72, 3.72, 2.32, 2.44, W)
	for i in 28:                                                 # centre circle
		var a0 := i / 28.0 * TAU
		var a1 := (i + 1) / 28.0 * TAU
		var r0 := 9.15 - lw / 2
		var r1 := 9.15 + lw / 2
		k.add_quad(P.call(cos(a0) * r0, sin(a0) * r0, y), P.call(cos(a0) * r1, sin(a0) * r1, y), P.call(cos(a1) * r1, sin(a1) * r1, y),
			P.call(cos(a1) * r0, sin(a1) * r0, y), W, 3.0, 0.0, Vector3.UP)
	# The grandstand: eight stepped rows of green seats along one touchline (which side, and its length: guessed).
	var side_t := minf(WID / 2 - 7.5, hw + 4)
	for row in 8:
		var t0 := side_t + row * 0.85
		var top := 0.5 + row * 0.42
		block.call(-42.0, 42.0, t0, t0 + 0.85, 0.0, top, 0xb9b3a6)
		flat.call(-41.5, 41.5, t0 + 0.12, t0 + 0.6, top + 0.02, 0x0f6b4c, 0.0)
		for e in [-14.0, 14.0]:                                   # aisles
			flat.call(e - 0.6, e + 0.6, t0, t0 + 0.85, top + 0.03, 0xb9b3a6, 0.0)
	block.call(-9.0, 9.0, side_t + 6.8, side_t + 9.2, 0.0, 6.2, 0x8f949a)   # press box behind the top row

	# The winter dome: a white air-supported pillow over the whole pitch, with seams along its length.
	var dk := PropKit.new()
	var NS := 30
	var NT := 18
	var dome := func(i: int, j: int) -> Vector3:
		var s := i / float(NS) * 2 - 1
		var t := j / float(NT) * 2 - 1
		return P.call(s * DOME.x / 2, t * DOME.y / 2, DOME.z * sqrt(maxf(0.0, 1 - pow(s, 4))) * sqrt(maxf(0.0, 1 - pow(t, 4))))
	for i in NS:
		for j in NT:
			var col := 0xdfe2e0 if j % 3 == 0 else 0xf4f5f2
			var q := [dome.call(i, j), dome.call(i + 1, j), dome.call(i + 1, j + 1), dome.call(i, j + 1)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = q[tri[0]]
				var b: Vector3 = q[tri[1]]
				var cc: Vector3 = q[tri[2]]
				var n := (b - a).cross(cc - a).normalized()
				if n.y < 0:
					n = -n                                           # outward (up) side as the front
				if n != Vector3.ZERO:
					dk.add_tri(a, b, cc, col, 0.0, 0.0, n)

	# One mesh each, at the field's centre (it spans tiles; it is placed by its centre).
	var origin := Vector3(c.x, 0, c.y)
	for kit in [k, dk]:
		for i in kit.v.size():
			kit.v[i] -= origin
	o.instance("krenzler_field", k.mesh(_mat("krenzler_field")), Transform3D(Basis(), origin))
	o.instance("krenzler_dome", dk.mesh(_mat("krenzler_dome")), Transform3D(Basis(), origin))
	stats = {"centre": origin, "size": Vector2i(roundi(LEN), roundi(WID)), "field_tris": k.v.size() / 3, "dome_tris": dk.v.size() / 3}
	print("krenzler: ", stats)
