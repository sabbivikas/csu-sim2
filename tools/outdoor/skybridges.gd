extends RefCounted
## The Innerlink's links between buildings, as the step 3 research found them (data/innerlink_route.json, written by
## tools/innerlink_route.py; research/step3-innerlink-berkman-2026-12-03.md). Seven sky bridges and two short joins.
##
## Labels:
##   which pairs are joined, and which links are bridges over which street: verified (R1 CSU news 2022, R4 2026 map).
##   each bridge's position: approximate (closest facing walls of the two OSM footprints; Law -> Music from OSM way
##   774730581); width 3.6 m and clear height 3.0 m: approximate (P1 photo, four people abreast).
##   glass bridges' look: the one Innerlink bridge photo found (P1, csuohio.edu innerlink.jpg, which bridge is not
##   stated): floor-to-ceiling glazing with white mullions and a transom at about 0.5 m, an exposed white steel
##   truss (Warren diagonals) inside the glazing, a dark stud-rubber floor, an exposed white ceiling with a strip light
##   down the middle, small green hanging signs. Verified as "an Innerlink bridge looks like this"; approximate on
##   each named bridge.
##   the Music bridge (Music & Communication -> Student Center over East 21st): structural concrete (R8 text, no
##   photo); concrete sides with a glazed band: the band is a guess (approximate).
##   the West Garage and Urban joins: form unknown (R4 draws the blocks touching): plain enclosed connectors.
##   supports under the bridges: no reference, not built (the old game's columns were its own design).
## Inside faces use the indoor shader (shaders/interior.gdshader: lit by the bridge's own light, not left in the
## roof's shadow); outside faces use the prop look. The walk itself (collision) is in the interior chunks
## (tools/build_interiors.gd).
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const CEIL := 3.0
const SLAB := 0xb9b4a8          # outside of the floor slab and roof: plain concrete (no reference)
const TRUSS := 0xceced6         # P1, sampled
const FLOOR := 0x2e3136         # P1, eyeballed (the samples were reflections)
const CEILING := 0xd2d2cc       # P1, sampled
const SIGN := 0x2f8f4e          # P1, eyeballed
const CONCRETE := 0xbdb6a8      # the Music bridge's sides (no photo)
const CONNECTOR := 0xcfc8b8     # the two joins of unknown form

var _glass := {}     # Vector2i tile -> PackedVector3Array (world coordinates, triangles)


func build(o) -> void:
	var t0 := Time.get_ticks_msec()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink_route.json"))
	var Y: float = data.y
	var HALF: float = float(data.width) / 2.0
	o.material("skybridges_inner", _shared_mat("interior", "skybridges_inner"))
	o.shadows("skybridges_inner", false)
	var n_br := 0
	var tris := 0
	for l in data.links:
		if l.kind == "direct":
			continue
		var a := Vector2(l.p[0], l.p[1])
		var b := Vector2(l.q[0], l.q[1])
		var u2 := (b - a).normalized()
		a -= u2 * 0.4                      # into each building's wall, so no gap shows at the ends
		b += u2 * 0.4
		var L := a.distance_to(b)
		var u := Vector3(u2.x, 0, u2.y)
		var nrm := Vector3(-u2.y, 0, u2.x)
		var bas := Basis(u, Vector3.UP, u.cross(Vector3.UP))
		var P := func(t: float, side: float, y: float) -> Vector3:
			return Vector3(a.x, Y, a.y) + u * t + nrm * side + Vector3.UP * y
		var mid: Vector3 = P.call(L / 2.0, 0.0, 0.0)
		var out: PropKit = o.geo(mid, "skybridges_shell")
		var inn: PropKit = o.geo(mid, "skybridges_inner")
		var before := out.v.size() + inn.v.size()
		# Floor and ceiling inside; slab and roof outside.
		inn.add_quad(P.call(0, -HALF, 0.0), P.call(L, -HALF, 0.0), P.call(L, HALF, 0.0), P.call(0, HALF, 0.0), FLOOR, 0.0, 1.0, Vector3.UP)
		inn.add_quad(P.call(0, -HALF, CEIL), P.call(L, -HALF, CEIL), P.call(L, HALF, CEIL), P.call(0, HALF, CEIL), CEILING, 0.0, 1.0, Vector3.DOWN)
		_box(out, P.call(L / 2.0, 0.0, -0.31), u, L, 0.6, HALF * 2.0 + 0.4, SLAB)
		_box(out, P.call(L / 2.0, 0.0, CEIL + 0.31), u, L, 0.6, HALF * 2.0 + 0.4, SLAB)
		inn.add_box(P.call(L / 2.0, 0.0, CEIL - 0.04), Vector3(L / 2.0 - 0.5, 0.03, 0.08), 0xffffff, bas, 2.0, 1.0)   # strip light
		for side in [-1.0, 1.0]:
			var s: float = side * HALF
			if l.kind == "glass":
				_pane(P.call(0, s, 0.0), P.call(L, s, 0.0), P.call(L, s, CEIL), P.call(0, s, CEIL))
				for y in [0.06, 0.5, CEIL - 0.06]:             # sill, transom, head
					inn.add_box(P.call(L / 2.0, s, y), Vector3(L / 2.0, 0.05, 0.06), TRUSS, bas)
				var bays := maxi(1, roundi(L / 1.5))
				for i in bays + 1:                               # mullions
					inn.add_box(P.call(L * i / bays, s, CEIL / 2.0), Vector3(0.04, CEIL / 2.0, 0.06), TRUSS, bas)
				var panels := maxi(1, roundi(L / 3.0))           # Warren truss diagonals, just inside the glass
				for i in panels:
					var ta := L * i / panels
					var tb := L * (i + 1) / panels
					var lo: Vector3 = P.call(ta if i % 2 == 0 else tb, s - side * 0.12, 0.12)
					var hi: Vector3 = P.call(tb if i % 2 == 0 else ta, s - side * 0.12, CEIL - 0.12)
					inn.add_cyl(lo, hi, 0.08, 0.08, TRUSS, 4)
			else:
				var wall := CONCRETE if l.kind == "concrete" else CONNECTOR
				var band: bool = l.kind == "concrete"
				var y0 := 1.0 if band else CEIL
				var so: float = s + side * 0.15
				inn.add_quad(P.call(0, s, 0.0), P.call(L, s, 0.0), P.call(L, s, y0), P.call(0, s, y0), wall, 0.0, 1.0, -nrm * side)
				out.add_quad(P.call(0, so, 0.0), P.call(L, so, 0.0), P.call(L, so, y0), P.call(0, so, y0), wall, 0.0, 0.0, nrm * side)
				if band:
					_pane(P.call(0, s, 1.0), P.call(L, s, 1.0), P.call(L, s, 2.4), P.call(0, s, 2.4))
					inn.add_quad(P.call(0, s, 2.4), P.call(L, s, 2.4), P.call(L, s, CEIL), P.call(0, s, CEIL), wall, 0.0, 1.0, -nrm * side)
					out.add_quad(P.call(0, so, 2.4), P.call(L, so, 2.4), P.call(L, so, CEIL), P.call(0, so, CEIL), wall, 0.0, 0.0, nrm * side)
		if l.kind == "glass":                                     # small green hanging signs, about every 10 m
			var ns := maxi(1, int(L / 10.0))
			for i in ns:
				var t := L * (i + 0.5) / ns
				inn.add_box(P.call(t, 0.0, CEIL - 0.35), Vector3(0.02, 0.17, 0.17), SIGN, bas)
				inn.add_cyl(P.call(t, 0.0, CEIL - 0.18), P.call(t, 0.0, CEIL), 0.01, 0.01, TRUSS, 3)
		tris += (out.v.size() + inn.v.size() - before) / 3
		n_br += 1
	var mat := _shared_mat("skybridges_glass")
	for k in _glass:
		var c := Vector3((k.x + 0.5) * 200.0, 0.0, (k.y + 0.5) * 200.0)
		var v := PackedVector3Array()
		for p in _glass[k]:
			v.append(p - c)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "skybridges_glass"
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.node(c, mi)
	print("skybridges: %d links, %d tris, %d ms" % [n_br, tris, Time.get_ticks_msec() - t0])


## A box along u with the old face shades baked into its colour (top 1, bottom 0.7, sides 0.86).
func _box(g: PropKit, c: Vector3, u: Vector3, len: float, h: float, wid: float, hex: int) -> void:
	var n := Vector3(-u.z, 0, u.x)
	var hl := len / 2.0
	var hw := wid / 2.0
	var y0 := c.y - h / 2.0
	var y1 := c.y + h / 2.0
	var P := func(s: float, t: float, y: float) -> Vector3:
		return Vector3(c.x + u.x * s + n.x * t, y, c.z + u.z * s + n.z * t)
	g.add_quad(P.call(-hl, -hw, y1), P.call(hl, -hw, y1), P.call(hl, hw, y1), P.call(-hl, hw, y1), _shade(hex, 1.0), 0.0, 0.0, Vector3.UP)
	g.add_quad(P.call(-hl, -hw, y0), P.call(hl, -hw, y0), P.call(hl, hw, y0), P.call(-hl, hw, y0), _shade(hex, 0.7), 0.0, 1.0, Vector3.DOWN)
	g.add_quad(P.call(-hl, -hw, y0), P.call(hl, -hw, y0), P.call(hl, -hw, y1), P.call(-hl, -hw, y1), _shade(hex, 0.86), 0.0, 1.0, -n)
	g.add_quad(P.call(-hl, hw, y0), P.call(hl, hw, y0), P.call(hl, hw, y1), P.call(-hl, hw, y1), _shade(hex, 0.86), 0.0, 1.0, n)


static func _shade(hex: int, k: float) -> Color:
	var lin := PropKit.col(hex).srgb_to_linear()
	return Color(lin.r * k, lin.g * k, lin.b * k).linear_to_srgb()


func _pane(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var k := Vector2i(floori(a.lerp(c, 0.5).x / 200.0), floori(a.lerp(c, 0.5).z / 200.0))
	if not _glass.has(k):
		_glass[k] = PackedVector3Array()
	_glass[k].append_array([a, b, c, a, c, d])


## One material file for every tile (world/materials/<name>.tres), as streets.gd does.
static func _shared_mat(shader: String, name := "") -> ShaderMaterial:
	if name == "":
		name = shader
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	var path := "res://world/materials/%s.tres" % name
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m
