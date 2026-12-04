extends RefCounted
## The freestanding "CSU" letter sculpture on the McCombs Family Plaza, between the Student Center's north
## entrance and the Schwartz Library / Rhodes Tower podium (research/csu-letters-sculpture-2026-12-03.md).
## Plain modelled block letters C, S, U (lettering rule, DESIGN.md: the letters exactly as they physically stand,
## no logo artwork), on a long low concrete plinth, with a concrete walk along their front.
##
## Labels:
##   that it exists, its letters and two greens (C and S dark, U lighter), the plinth, the walk in front, and that
##   it reads from the south with the library podium behind it: verified (photos L1 Signal Cleveland "AMCSUsign",
##   L2 CSU "plaza letters", L3 CSU "McCombs sign" which shows it from behind with the Student Center's 2121
##   doors beyond; installed late 2025 per L1's caption).
##   ZONE: its spot on the plaza is APPROXIMATE (inferred from the three photos' camera directions; no source gives
##   coordinates and OSM predates the 2025 plaza rebuild): about 15 m north of the Student Center's north wall,
##   east of its north entrance block, square to that wall.
##   size (2.3 m tall letters, 0.5 m strokes, 0.5 m deep, 8 m plinth, 0.2 m high): approximate, scaled from L2
##   with a guessed 2.3 m letter height (the owner's 2-2.5 m); letter shapes: plain geometric strokes traced by eye
##   from L2, not the real typeface's exact curves. Colours sampled from L1 (overcast), approximate.
## Solid: one static trimesh body (letters + plinth) so players can walk up to it and stand on the plinth.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const CENTRE := Vector3(0.0, 0.0, -17.0)   # plinth centre, world metres (APPROXIMATE, see ZONE above)
const ROT := 0.1257          # rad about +Y: square to the Student Center's north wall, OSM 353119400 (-12.0, 1.1)->(18.0, -2.7)
const H := 2.3               # letter height
const W := 0.5               # stroke width
const DEPTH := 0.5           # letter thickness
const PLINTH := Vector3(8.0, 0.2, 1.4)     # length, height, depth
const WALK := 3.0            # the concrete walk along the front (L1, L2), width guessed
const DARK := 0x23563c       # C and S, sampled from L1 (lit faces #1f5138..#27553b)
const LIGHT := 0x6cb43e      # U, sampled from L1 (#609d34..#7cc649)
const CONCRETE := 0xc4c6c9   # plinth and walk, sampled from L1 (#c4c7ce..#cbcccf)

var tris := 0


## A stroke of width W along a centreline (letter-local x right, y up), extruded DEPTH deep around z = 0.
func _stroke(k: PropKit, pts: PackedVector2Array, colour, y0: float) -> void:
	var L := PackedVector2Array()
	var R := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var off := Vector2(-d.y, d.x)
		var s := 1.0
		if i > 0 and i < n - 1:                  # mitre: keep the stroke width constant through the bend
			var d0 := (pts[i] - pts[i - 1]).normalized()
			s = 1.0 / maxf(Vector2(-d0.y, d0.x).dot(off), 0.5)
		L.append(pts[i] + off * W * 0.5 * s)
		R.append(pts[i] - off * W * 0.5 * s)
	var z := DEPTH * 0.5
	var P := func(p: Vector2, zz: float) -> Vector3: return Vector3(p.x, p.y + y0, zz)
	for i in n - 1:
		k.add_quad(P.call(L[i], z), P.call(L[i + 1], z), P.call(R[i + 1], z), P.call(R[i], z), colour, 0.0, 0.0, Vector3.BACK)
		k.add_quad(P.call(L[i], -z), P.call(L[i + 1], -z), P.call(R[i + 1], -z), P.call(R[i], -z), colour, 0.0, 0.0, Vector3.FORWARD)
		var d := (pts[i + 1] - pts[i]).normalized()
		var nl := Vector3(-d.y, d.x, 0)
		k.add_quad(P.call(L[i], z), P.call(L[i + 1], z), P.call(L[i + 1], -z), P.call(L[i], -z), colour, 0.0, 0.0, nl)
		k.add_quad(P.call(R[i], z), P.call(R[i + 1], z), P.call(R[i + 1], -z), P.call(R[i], -z), colour, 0.0, 0.0, -nl)
		tris += 8
	for e in [[0, 1], [n - 1, n - 2]]:           # flat end caps
		var d := (pts[e[0]] - pts[e[1]]).normalized()
		var i: int = e[0]
		k.add_quad(P.call(L[i], z), P.call(R[i], z), P.call(R[i], -z), P.call(L[i], -z), colour, 0.0, 0.0, Vector3(d.x, d.y, 0))
		tris += 2


static func _arc(c: Vector2, rx: float, ry: float, a0: float, a1: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / steps))
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


func build(o) -> void:
	var k := PropKit.new()                       # local frame: x along the letters (west -> east), +z to the front (south)
	var top := PLINTH.y
	k.add_aabb(Vector3(-PLINTH.x / 2, 0, -PLINTH.z / 2), Vector3(PLINTH.x / 2, PLINTH.y, PLINTH.z / 2), CONCRETE)
	tris += 12
	var cl := H / 2.0                            # centreline radii: outer edge = centreline + W/2
	# C, centred 2.4 m west of the middle: a near-round ring open to the east, terminals at +-42 degrees (L2).
	var c := _arc(Vector2(-2.4, cl), 1.13 - W / 2, cl - W / 2, 42.0, 318.0, 22)
	_stroke(k, c, DARK, top)
	# S, in the middle, 1.95 m wide: upper bowl from its terminal (upper right) round the left to the spine, then
	# the lower bowl round the right to its terminal (lower left).
	var rx := 0.97 - W / 2
	var ry := (H - W) / 4.0
	var s := _arc(Vector2(0.02, H - W / 2 - ry), rx - 0.04, ry, 28.0, 270.0, 14)
	s.remove_at(s.size() - 1)
	s.append_array(_arc(Vector2(0.0, W / 2 + ry), rx, ry, 90.0, -152.0, 16))
	_stroke(k, s, DARK, top)
	# U, centred 2.45 m east, 2.1 m wide: a round-bottomed bowl, and the right arm runs straight to the base (L1, L2).
	var ux := 2.45
	var ur := 1.05 - W / 2
	var u := PackedVector2Array([Vector2(ux - ur, H)])
	u.append_array(_arc(Vector2(ux, W / 2 + ur), ur, ur, 180.0, 360.0, 12))
	u.append(Vector2(ux + ur, H))
	_stroke(k, u, LIGHT, top)
	_stroke(k, PackedVector2Array([Vector2(ux + ur, 0.0), Vector2(ux + ur, W / 2 + ur)]), LIGHT, top)

	var xf := Transform3D(Basis(Vector3.UP, ROT), CENTRE)
	o.geo(CENTRE, "csu_letters").add_kit(k, xf)
	# The concrete walk along the front: flat, a few centimetres up (README: markings sit above the ground layers).
	var w := PropKit.new()
	var z0 := PLINTH.z / 2
	w.add_quad(Vector3(-6.5, 0.03, z0), Vector3(6.5, 0.03, z0), Vector3(6.5, 0.03, z0 + WALK), Vector3(-6.5, 0.03, z0 + WALK),
		CONCRETE, 0.0, 0.0, Vector3.UP)
	o.geo(CENTRE, "csu_letters_walk").add_kit(w, xf)
	o.shadows("csu_letters_walk", false)
	# Keep grass and rule-scattered trees off the plinth and walk: tools/outdoor/flora.gd (built after this module)
	# reads the "keep_clear" polygons (world x, z).
	var clear := PackedVector2Array()
	for q in [Vector2(-6.5, -z0), Vector2(6.5, -z0), Vector2(6.5, z0 + WALK), Vector2(-6.5, z0 + WALK)]:
		var p3: Vector3 = xf * Vector3(q.x, 0, q.y)
		clear.append(Vector2(p3.x, p3.z))
	var kc: Array = o.get_meta("keep_clear", [])
	kc.append(clear)
	o.set_meta("keep_clear", kc)

	# Collision: the same triangles (letters and plinth), as one static trimesh at the sculpture.
	var faces := PackedVector3Array()
	var b := Basis(Vector3.UP, ROT)
	for p in k.v:
		faces.append(b * p)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.name = "csu_letters_collision"
	body.collision_mask = 0
	body.add_child(cs)
	o.node(CENTRE, body)
	print("csu_letters: %d triangles at (%.1f, %.1f), approximate spot" % [tris, CENTRE.x, CENTRE.z])
