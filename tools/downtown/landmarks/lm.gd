extends RefCounted
## What a downtown landmark module (tools/downtown/landmarks/<name>.gd) builds with. A module is a script with
##   const LM := preload("res://tools/downtown/landmarks/lm.gd")
##   func build(lm: LM) -> void
## that adds geometry in WORLD metres (+x east, +y up, +z south; the ground is y = 0) through the calls below.
## Everything a module adds is saved as one streamed chunk, world/chunks/dt_lm_<name>.scn (kind "landmark": it loads
## from 1000 m, and beyond that the far city shows the OpenStreetMap shape of the buildings it replaces).
##
##   lm.wall(ring, y0, y1, family, colour, opts)   an extruded wall band with the game's window grid (facade shader:
##                                                 lit windows at night, snow, haze). ring: PackedVector2Array of
##                                                 (x, z) corners. family: one of the WALLS families of
##                                                 tools/build_world.gd (concrete, precast, tanBrick, redBrick,
##                                                 limestone, curtain, panel, garage, shed). colour: 0xRRGGBB.
##                                                 opts: floor_h, bay, glass (0..1 window share), roof (colour: a
##                                                 flat roof at y1; -1 none), floor (true: an underside at y0),
##                                                 dark (true: a closed or vacant building, no rooms lit at night),
##                                                 solid (false: no collision), open (true: an open polyline, no
##                                                 closing edge), parapet (false: no coping line at the top, for
##                                                 a band that continues above), storefront (true: shop glass on
##                                                 the ground floor), tone (0..1 seed for which windows are lit)
##   lm.prop                                       a PropKit (tools/outdoor/prop_kit.gd) for everything else: add_box,
##                                                 add_cyl, add_cone, add_sphere, add_quad, add_tri, add_ribbon.
##                                                 Opaque, vertex-coloured, glow for lights. Big boxes are solid.
##   lm.glass                                      a PropKit drawn with the outdoor glass look (see-through panes)
##   lm.flat                                       a PropKit for paving, lawns and markings: no shadow, not solid
##   lm.sign(text, pos, yaw, height, colour)       a plain-text sign (Label3D), facing yaw (0 faces south, +z)
##   lm.node(n)                                    any other Node3D, already placed in world space
##   lm.label = 0 | 1 | 2                          no reference / approximate / verified (the ?labels view); set it
##                                                 before adding walls
## Helpers: lm.rect(cx, cz, w, d, yaw) -> ring;  lm.circle(cx, cz, r, sides) -> ring;  lm.inset(ring, m) -> ring
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

var bake                          # the running bake (tools/build_world.gd helpers)
var name := ""
var prop := PropKit.new()
var glass := PropKit.new()
var flat := PropKit.new()
var walls := {}
var collide := PackedVector3Array()
var nodes: Array = []
var label := 1


func _init(b, n: String) -> void:
	bake = b
	name = n
	walls = bake._new_arrays(true)
	flat.collide = false


static func rect(cx: float, cz: float, w: float, d: float, yaw := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in [Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d)]:
		out.append(Vector2(cx, cz) + (p * 0.5).rotated(-yaw))
	return out


static func circle(cx: float, cz: float, r: float, sides := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := TAU * i / sides
		out.append(Vector2(cx + cos(a) * r, cz + sin(a) * r))
	return out


## The ring moved inwards by m metres (outwards if negative). Falls back to the ring itself if it collapses.
static func inset(ring: PackedVector2Array, m: float) -> PackedVector2Array:
	var res := Geometry2D.offset_polygon(ring, -m, Geometry2D.JOIN_MITER)
	var best := ring
	var area := 0.0
	for r in res:
		var a := 0.0
		for i in r.size():
			a += r[i].cross(r[(i + 1) % r.size()])
		if absf(a) > area:
			area = absf(a)
			best = r
	return best


func wall(ring: PackedVector2Array, y0: float, y1: float, family := "limestone", colour = -1, opts := {}) -> void:
	if ring.size() < 2 or y1 <= y0:
		return
	var W: Array = bake.WALLS[family]
	var hex: int = W[0] if (colour is int and colour < 0) else (colour if colour is int else (colour as Color).to_rgba32() >> 8)
	var wall_c := Color8((hex >> 16) & 255, (hex >> 8) & 255, hex & 255)
	var floor_h: float = opts.get("floor_h", W[1])
	var bay_w: float = opts.get("bay", W[2])
	var gl: float = opts.get("glass", W[3])
	var open: bool = opts.get("open", false)
	var solid: bool = opts.get("solid", true)
	var lab := float(label)
	var fh: float = (y1 - y0) / maxf(1.0, roundf((y1 - y0) / floor_h)) if floor_h > 0.0 else 0.0
	# The shader reads v as metres above the ground: a dark plinth and splash grime under 1.4 m, floors every fh
	# from 0, a parapet line under the top (UV2.y). A band that starts above the ground is lifted by whole floors
	# so it gets its own floor grid and no plinth; "parapet": false leaves the coping off (a band continues above).
	var v0: float = 0.0 if y0 < 0.05 else (fh if fh > 0.0 else 4.0) * 2.0
	var v1: float = v0 + (y1 - y0)
	var top: float = v1 if opts.get("parapet", true) else v1 + 100.0
	var uv2 := Vector2(float(bake.STYLE_ID[family]) + (10.0 if opts.get("storefront", false) else 0.0) + 100.0 * lab, top)
	var roof_uv2 := Vector2(0.1 * (lab + 1.0), y1)
	var inside_sign := 1.0
	if not open and ring.size() >= 3:
		var e0 := ring[1] - ring[0]
		var probe := (ring[0] + ring[1]) * 0.5 + Vector2(e0.y, -e0.x).normalized() * 0.05
		if Geometry2D.is_point_in_polygon(probe, ring):
			inside_sign = -1.0
	var tone: float = opts.get("tone", 0.5)
	var n_edges := ring.size() - 1 if open else ring.size()
	var col := Color(wall_c.r, wall_c.g, wall_c.b, 0.75 if opts.get("dark", false) else 1.0)     # dark: no rooms lit at night
	for i in n_edges:
		var p0 := ring[i]
		var p1 := ring[(i + 1) % ring.size()]
		var d := p1 - p0
		var len := d.length()
		if len < 0.01:
			continue
		var n2 := Vector2(d.y, -d.x).normalized() * inside_sign
		var n := Vector3(n2.x, 0, n2.y)
		var a := Vector3(p0.x, y0, p0.y)
		var b := Vector3(p1.x, y0, p1.y)
		var a2 := Vector3(p0.x, y1, p0.y)
		var b2 := Vector3(p1.x, y1, p1.y)
		if solid:
			collide.append_array([a, b, b2, a, b2, a2])
		var bay: float = len / maxf(1.0, roundf(len / bay_w)) if bay_w > 0.0 else 1.0
		var g: float = 0.0 if len < 2.2 else gl
		var cu := Vector4(fh if g > 0.0 else 0.0, bay, g, tone)
		bake._tri(walls, a, b, b2, n, col, Vector2(0, v0), Vector2(len, v0), Vector2(len, v1), uv2, cu)
		bake._tri(walls, a, b2, a2, n, col, Vector2(0, v0), Vector2(len, v1), Vector2(0, v1), uv2, cu)
	if open or ring.size() < 3:
		return
	var roof_hex: int = opts.get("roof", 0x5a5d62)
	var want_floor: bool = opts.get("floor", false)
	if roof_hex < 0 and not want_floor:
		return
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var a := Vector3(ring[idx[i]].x, y1, ring[idx[i]].y)
		var b := Vector3(ring[idx[i + 1]].x, y1, ring[idx[i + 1]].y)
		var c := Vector3(ring[idx[i + 2]].x, y1, ring[idx[i + 2]].y)
		if roof_hex >= 0:
			var rc := Color8((roof_hex >> 16) & 255, (roof_hex >> 8) & 255, roof_hex & 255, 0)
			bake._tri(walls, a, b, c, Vector3.UP, rc, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, roof_uv2)
			if solid:
				collide.append_array([a, b, c])
		if want_floor:
			var dn := Vector3(0, y1 - y0, 0)
			bake._tri(walls, a - dn, b - dn, c - dn, Vector3.DOWN, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, roof_uv2)
			if solid:
				collide.append_array([a - dn, b - dn, c - dn])


func sign(text: String, pos: Vector3, yaw := 0.0, height := 0.6, colour := Color("#f2efe6")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.modulate = colour
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	l.name = "Sign_" + text.validate_node_name().substr(0, 24)
	nodes.append(l)
	return l


func node(n: Node3D) -> void:
	nodes.append(n)


## The circle the chunk streams by: centre x, centre z, radius (of everything added so far).
func bounds_circle() -> Vector3:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for arr in [walls.v, prop.v, glass.v, flat.v]:
		for p in arr:
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
	for n in nodes:
		lo = lo.min(Vector2(n.position.x, n.position.z))
		hi = hi.max(Vector2(n.position.x, n.position.z))
	if lo.x == INF:
		return Vector3.ZERO
	var c := (lo + hi) * 0.5
	return Vector3(c.x, c.y, (hi - lo).length() * 0.5)


## Everything added, as nodes under `root` (the bake saves it; try.gd shows it). Returns the AABB.
## The material of lm.flat: the map's ground shader as a layer above the map's own walks and road lines, so paving
## and lawns drawn here cover what the map draws on the same spot at any distance, and take snow, rain and puddles
## as the rest of the ground does. One shared file (world/materials/dt_paving.tres).
static func paving_material() -> ShaderMaterial:
	var path := "res://world/materials/dt_paving.tres"
	if ResourceLoader.exists(path):
		return load(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	m.set_shader_parameter("layer", 4.0)
	m.set_shader_parameter("albedo", Color(1, 1, 1, 1))
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


func emit(root: Node3D, mats: Dictionary) -> AABB:
	var aabb := AABB()
	var first := true
	var cir := bounds_circle()          # the walls draw while the landmark chunk is in range, as the far city expects
	for i in walls.v.size():
		walls.sw[i * 4] = cir.x
		walls.sw[i * 4 + 1] = cir.y
		walls.sw[i * 4 + 2] = cir.z
		walls.sw[i * 4 + 3] = 1.0
	var parts := [["Walls", bake._mesh(walls, mats["facade"]), true], ["Props", null if prop.is_empty() else prop.mesh(), true],
		["Glass", null if glass.is_empty() else glass.mesh(mats.get("glass")), false], ["Flat", null if flat.is_empty() else flat.mesh(paving_material()), false]]
	for p in parts:
		if p[1] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = p[0]
		mi.mesh = p[1]
		if not p[2]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var box: AABB = mi.mesh.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	for n in nodes:
		root.add_child(n)
	return aabb
