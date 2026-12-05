extends RefCounted
## Street furniture painted and built from the map, as the three.js game made it (src/streets.js createStreets):
## raised curbs, white lane lines, stop bars, zebra crossings, the green bike lanes on Euclid and traffic lights.
## Reads data/streets.json (junctions, signals, crossings; tools/build_world.py in the old game) and world.json roads,
## within REACH of the campus centre. The rules and constants are the old game's, so everything lands in the same
## spots. Placed by rule from mapped data (road lines, widths, lane counts, signal and crossing points from the map),
## not from a survey of the real paint and signals.
##
## Not ported here: the questions traffic asks (stopsFor: where to stop; light(): is it green) and the HealthLine
## station distances are gameplay for later. The phase maths is kept in phase() below and in
## shaders/streets_signal.gdshader, which cycles the lamps from the look_time global (tiles are static).
## Bus-stop geometry belongs to tools/outdoor/transit.gd. streets.js draws no street name signs.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

var REACH := 760.0                   # metres from the campus centre that get street detail (downtown: a var, its bake lifts the limit)
const CYCLE := 46.0                  # seconds: main road green 20, yellow 3, all red 1.5, cross street green 15.5, yellow 3, all red 3
const CURBED := ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]
const LINED := ["primary", "secondary", "tertiary"]
const H := 0.18                      # curb height
const T := 0.32                      # curb top width
const Y := 0.045                     # paint height
const SLOT := [5.3, 5.75, 6.2]       # lamp heights: green, yellow, red
const TILE := 200.0

const CURB := 0xdedacf
const WHITE := 0xeeece4
const BIKE := 0x4f9a68
const POLE := 0x23272b

var _paint := {}                     # Vector2i tile -> PropKit (world coordinates), drawn with streets_paint.gdshader
var _lamps := {}                     # Vector2i tile -> [verts, normals, uvs]


## The light a junction shows on its main road (axis 0, the road whose green comes first: Euclid, else the widest)
## or cross street (axis 1) at `clock` seconds: 0 green, 1 yellow, 2 red. offset = (junction x + z) * 0.035.
## For traffic later (the old light(J, axis)); the lamps run the same maths in shaders/streets_signal.gdshader.
static func phase(clock: float, offset: float, axis: int) -> int:
	var t := fposmod(clock + offset, CYCLE)
	if axis == 0:
		return 0 if t < 20.0 else (1 if t < 23.0 else 2)
	return 2 if t < 24.5 else (0 if t < 40.0 else (1 if t < 43.0 else 2))


## Point d metres along road R, `side` metres to the right of travel in the mapped direction, at height y.
static func at(R: Dictionary, d: float, side := 0.0, y := 0.0) -> Vector3:
	var cum: PackedFloat64Array = R.cum
	var p: Array = R.p
	d = clampf(d, 0.0, R.len)
	var i := 0
	while i < cum.size() - 2 and d > cum[i + 1]:
		i += 1
	var a: Vector2 = p[i]
	var b: Vector2 = p[i + 1]
	var l: float = cum[i + 1] - cum[i]
	if l == 0.0:
		l = 1.0
	var t: float = (d - cum[i]) / l
	var dx := (b.x - a.x) / l
	var dz := (b.y - a.y) / l
	return Vector3(a.x + (b.x - a.x) * t - dz * side, y, a.y + (b.y - a.y) * t + dx * side)


## The stretches of a road between junctions: [from, to] pairs.
static func clear(R: Dictionary, margin := 0.0) -> Array:
	var out := []
	var from := 0.0
	for c in R.cuts:
		var a: float = c.d - c.rad - margin
		var b: float = c.d + c.rad + margin
		if a > from + 0.5:
			out.append([from, a])
		from = maxf(from, b)
	if R.len > from + 0.5:
		out.append([from, R.len])
	return out


func _key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour, snow: float) -> void:
	var k := _key(a)
	if not _paint.has(k):
		_paint[k] = PropKit.new()
	_paint[k].add_quad(a, b, c, d, colour, 0.0, 1.0 - snow, Vector3.UP)


func build(o) -> void:
	var t0 := Time.get_ticks_msec()
	# Roads near campus as measured lines, keyed by their position in world.roads.
	var roads := {}
	var order := []
	for idx in o.world.roads.size():
		var r: Dictionary = o.world.roads[idx]
		if r.k != "road":
			continue
		var p := []
		var near := false
		for q in Geo.ring(r.p):
			p.append(Vector2(q.x, q.z))
			if Vector2(q.x, q.z).length() < REACH:
				near = true
		if not near:
			continue
		var cum := PackedFloat64Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		var w: float = r.w
		var lanes: int = int(r.get("l", 0))
		if lanes == 0:
			lanes = maxi(1, roundi(w / 3.4))
		roads[idx] = {"idx": idx, "p": p, "cum": cum, "len": cum[cum.size() - 1], "w": w, "o": int(r.get("o", 0)),
			"c": r.get("c", ""), "lanes": lanes, "name": r.get("n", ""), "cuts": []}
		order.append(idx)

	# Junctions: where roads meet. Each road remembers where it is cut, so curbs and lines stop short of them.
	var junctions := []
	for j in o.streets.junctions:
		var arms := []
		for a in j.r:
			if roads.has(int(a[0])):
				arms.append([int(a[0]), float(a[1])])
		if arms.size() < 2 or Vector2(j.x, j.z).length() > REACH:
			continue
		var widest = arms[0]
		var euclid = null
		var maxw := 0.0
		for a in arms:
			if roads[a[0]].w > roads[widest[0]].w:
				widest = a
			if euclid == null and roads[a[0]].name.to_lower().contains("euclid"):
				euclid = a
			maxw = maxf(maxw, roads[a[0]].w)
		var main: String = roads[(euclid if euclid != null else widest)[0]].name   # the road whose green comes first
		var J := {"i": junctions.size(), "x": float(j.x), "z": float(j.z), "sig": bool(j.get("sig", 0)),
			"rad": minf(11.0, maxf(3.5, maxw / 2.0 + 1.5)), "main": main, "offset": (j.x + j.z) * 0.035, "arms": []}
		for a in arms:
			var R: Dictionary = roads[a[0]]
			var axis := 0 if main != "" and R.name == main else 1
			R.cuts.append({"d": a[1], "rad": J.rad, "J": J.i, "axis": axis})
			J.arms.append({"R": R, "d": a[1], "axis": axis})
		junctions.append(J)
	for idx in order:
		roads[idx].cuts.sort_custom(func(a, b): return a.d < b.d)

	# --- curbs: a raised lip along both edges of a street, left open across junctions ----------------------------
	o.shadows("streets_curbs", false)
	var curb_quads := 0
	for idx in order:
		var R: Dictionary = roads[idx]
		if not CURBED.has(R.c) or R.w < 5:
			continue
		for st in clear(R):
			var from: float = st[0]
			var to: float = st[1]
			var stops := [from]
			for d in R.cum:
				if d > from + 0.3 and d < to - 0.3:
					stops.append(d)
			stops.append(to)
			for i in stops.size() - 1:
				for side in [-1.0, 1.0]:
					var e: float = side * R.w / 2.0
					var ou: float = side * (R.w / 2.0 + T)
					var a: float = stops[i]
					var b: float = stops[i + 1]
					var k = o.geo(at(R, a, e), "streets_curbs")
					k.add_quad(at(R, a, e, H), at(R, b, e, H), at(R, b, ou, H), at(R, a, ou, H), CURB, 0.0, 0.2, Vector3.UP)   # top
					var m := (a + b) / 2.0
					var face := at(R, m, 0.0) - at(R, m, e)                                                              # toward the road
					k.add_quad(at(R, a, e, 0.0), at(R, b, e, 0.0), at(R, b, e, H), at(R, a, e, H), CURB, 0.0, 0.2, face.normalized())
					# The old material was DoubleSide: from the pavement, under the open outer edge, you see the back of
					# that face (lit with its normal flipped), which gives the curb its visible height from that side.
					k.add_quad(at(R, a, e, 0.0), at(R, b, e, 0.0), at(R, b, e, H), at(R, a, e, H), CURB, 0.0, 0.2, -face.normalized())
					curb_quads += 3

	# --- paint on the road: lane lines, stop bars, zebra crossings -------------------------------------------------
	var bar := func(R: Dictionary, d0: float, d1: float, s0: float, s1: float) -> void:
		_quad(at(R, d0, s0, Y), at(R, d1, s0, Y), at(R, d1, s1, Y), at(R, d0, s1, Y), WHITE, 0.42)
	var zebra := func(R: Dictionary, d: float) -> void:
		var s: float = -R.w / 2.0 + 0.35
		while s < R.w / 2.0 - 0.5:
			bar.call(R, d - 1.5, d + 1.5, s, s + 0.48)
			s += 0.95
	var dashes := 0
	for idx in order:
		var R: Dictionary = roads[idx]
		if not LINED.has(R.c):
			continue
		var per_dir: int = R.lanes if R.o else R.lanes / 2      # white dashes between lanes going the same way
		var offsets := []
		if R.o:
			for k in range(1, per_dir):
				offsets.append(-R.w / 2.0 + k * R.w / per_dir)
		elif per_dir >= 2:
			offsets.append_array([-R.w / 4.0, R.w / 4.0])
		for off in offsets:
			for st in clear(R, 5.0):
				var d: float = st[0]
				while d + 3.0 < st[1]:
					bar.call(R, d, d + 3.0, off - 0.06, off + 0.06)
					dashes += 1
					d += 9.0
	# Bike lanes on the outer edge of Euclid past campus (E 17th to E 30th): a green band with a white line inside it.
	var bike_metres := 0.0
	for idx in order:
		var R: Dictionary = roads[idx]
		if not R.name.to_lower().contains("euclid") or not R.o or R.lanes < 2:
			continue
		var inside := true
		for q in R.p:
			if not (q.x > -340.0 and q.x < 720.0):
				inside = false
		if not inside:
			continue
		for st in clear(R, 3.0):
			var from: float = st[0]
			var to: float = st[1]
			_quad(at(R, from, R.w / 2.0 - 1.2, Y), at(R, to, R.w / 2.0 - 1.2, Y), at(R, to, R.w / 2.0 - 0.08, Y),
				at(R, from, R.w / 2.0 - 0.08, Y), BIKE, 0.42)
			bar.call(R, from, to, R.w / 2.0 - 1.32, R.w / 2.0 - 1.2)
			bike_metres += to - from
	var zebra_at := []
	var stop_bars := 0
	for J in junctions:
		if not J.sig:
			continue
		for arm in J.arms:
			var R: Dictionary = arm.R
			var d: float = arm.d
			for dir in [-1.0, 1.0]:                                            # each arm of the junction that actually exists
				var walk: float = d + dir * (J.rad + 1.8)
				var stop: float = d + dir * (J.rad + 4.3)
				if walk < 1.0 or walk > R.len - 1.0:
					continue
				var wp := at(R, walk)
				var inner := false                                             # a short link to the next signal: inside the junction
				for c in R.cuts:
					if c.J != J.i and junctions[c.J].sig and (c.d - d) * dir > 0.0 and absf(c.d - d) < 34.0:
						inner = true
				if inner:
					continue
				zebra.call(R, walk)
				zebra_at.append(wp)
				var approaching: bool = R.o == -int(dir) if R.o else true      # traffic reaches this side of the junction
				if not approaching or stop < 0.5 or stop > R.len - 0.5:
					continue
				var half: Array                                                # two-way: only the approaching half
				if R.o:
					half = [-R.w / 2.0 + 0.2, R.w / 2.0 - 0.2]
				elif dir < 0.0:
					half = [0.15, R.w / 2.0 - 0.2]
				else:
					half = [-R.w / 2.0 + 0.2, -0.15]
				bar.call(R, stop - 0.22, stop + 0.22, half[0], half[1])
				stop_bars += 1
	var lined := []
	for idx in order:
		if roads[idx].w >= 5:
			lined.append(roads[idx])
	var mapped := 0
	var cr: Array = o.streets.crossings
	for i in range(0, cr.size(), 2):                                        # mapped mid-block and unsignalled crossings
		var x: float = cr[i]
		var z: float = cr[i + 1]
		if Vector2(x, z).length() > REACH:
			continue
		var taken := false
		for q in zebra_at:
			if Vector2(q.x - x, q.z - z).length() < 9.0:
				taken = true
				break
		if taken:
			continue
		var best = null
		var best_d := 0.0
		var bd := 5.0
		for R in lined:
			for k in R.p.size() - 1:
				var a: Vector2 = R.p[k]
				var b: Vector2 = R.p[k + 1]
				var dx := b.x - a.x
				var dz := b.y - a.y
				var l2 := dx * dx + dz * dz
				if l2 == 0.0:
					l2 = 1e-9
				var t := clampf(((x - a.x) * dx + (z - a.y) * dz) / l2, 0.0, 1.0)
				var dd := Vector2(a.x + dx * t - x, a.y + dz * t - z).length()
				if dd < bd:
					bd = dd
					best = R
					best_d = R.cum[k] + sqrt(l2) * t
		if best != null and best_d > 1.6 and best_d < best.len - 1.6:
			zebra.call(best, best_d)
			zebra_at.append(Vector3(x, 0, z))
			mapped += 1
	var paint_mat := _shared_mat("streets_paint")
	var paint_tris := 0
	for k in _paint:
		var c := Vector3((k.x + 0.5) * TILE, 0.0, (k.y + 0.5) * TILE)
		var local := PropKit.new()
		local.add_kit(_paint[k], Transform3D(Basis(), -c))
		paint_tris += local.v.size() / 3
		var mi := MeshInstance3D.new()
		mi.name = "streets_paint"
		mi.mesh = local.mesh(paint_mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.node(c, mi)

	# --- traffic lights ----------------------------------------------------------------------------------------------
	var pk := PropKit.new()
	pk.add_aabb(Vector3(-0.08, 0.0, -0.08), Vector3(0.08, 5.2, 0.08), POLE, 0.0, 0.7)
	pk.add_aabb(Vector3(-0.25, 5.0, -0.25), Vector3(0.25, 6.5, 0.25), POLE, 0.0, 0.7)
	pk.add_aabb(Vector3(-0.31, 6.48, -0.31), Vector3(0.31, 6.56, 0.31), POLE, 0.0, 0.7)
	var pole_mat := ShaderMaterial.new()          # the prop look, but receives no shadows, as the old poles did
	pole_mat.shader = load("res://shaders/streets_pole.gdshader")
	var pole_mesh := pk.mesh(pole_mat)
	var signals := 0
	for J in junctions:
		if not J.sig:
			continue
		var main_arm = J.arms[0]
		for a in J.arms:
			if a.axis == 0:
				main_arm = a
				break
		var a0 := at(main_arm.R, main_arm.d - 1.0)
		var a1 := at(main_arm.R, main_arm.d + 1.0)
		var heading := atan2(a1.x - a0.x, a1.z - a0.z)                   # the main road's direction through the junction
		var rr: float = J.rad + 0.9
		var px: float = J.x + cos(heading) * rr + sin(heading) * rr        # a corner of the junction
		var pz: float = J.z - sin(heading) * rr + cos(heading) * rr
		var pos := Vector3(px, 0.0, pz)
		o.instance("streets_signal_poles", pole_mesh, Transform3D(Basis(Vector3.UP, heading), pos))
		# One glowing lamp per direction pair, in the red, yellow or green slot, showing from both sides: all six
		# boxes are here and the shader shows the one that is lit.
		for axis in 2:
			var basis := Basis(Vector3.UP, heading + axis * PI / 2.0)
			for slot in 3:
				_lamp_box(pos + Vector3(0, SLOT[slot], 0), basis, Vector2(J.offset, axis * 3 + slot))
		signals += 1
	var lamp_mat := _shared_mat("streets_signal")
	for k in _lamps:
		var c := Vector3((k.x + 0.5) * TILE, 0.0, (k.y + 0.5) * TILE)
		var arr: Array = _lamps[k]
		var v := PackedVector3Array()
		for p in arr[0]:
			v.append(p - c)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = arr[1]
		a[Mesh.ARRAY_TEX_UV] = arr[2]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, lamp_mat)
		var mi := MeshInstance3D.new()
		mi.name = "streets_signal_lamps"
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.node(c, mi)

	print("streets: %d roads, %d junctions, %d signals, %d zebras (%d mapped), %d stop bars, %d lane dashes, bike lane %d m" % [
		order.size(), junctions.size(), signals, zebra_at.size(), mapped, stop_bars, dashes, roundi(bike_metres)])
	print("streets: curbs %d tris, paint %d tris, pole %d tris each, lamps %d tris each signal (2 lit), %d ms" % [
		curb_quads * 2, paint_tris, pole_mesh.get_faces().size() / 3, 6 * 12, Time.get_ticks_msec() - t0])


## A lamp box 0.3 wide, 0.32 tall, 0.62 deep (the old BoxGeometry), centred at p, turned by basis.
func _lamp_box(p: Vector3, basis: Basis, uv: Vector2) -> void:
	var k := _key(p)
	if not _lamps.has(k):
		_lamps[k] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
	var box := PropKit.new()
	box.add_box(Vector3.ZERO, Vector3(0.15, 0.16, 0.31), 0xffffff)
	for i in box.v.size():
		_lamps[k][0].append(p + basis * box.v[i])
		_lamps[k][1].append(basis * box.n[i])
		_lamps[k][2].append(uv)


## One material file for every tile (world/materials/<name>.tres), so tile scenes reference it instead of each embedding a copy.
static func _shared_mat(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	var path := "res://world/materials/%s.tres" % name
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m
