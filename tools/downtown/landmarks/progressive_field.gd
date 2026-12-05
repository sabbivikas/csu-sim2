extends RefCounted
## Progressive Field: the Cleveland Guardians' ballpark (HOK Sport, 1994; Jacobs Field until 2008), 2401 Ontario
## Street, between Ontario (south-west), Carnegie (south-east), East 9th (north-east) and Eagle Avenue / Larry Doby
## Way (north-west). Home plate is at the south point (Ontario and Carnegie); centre field points north.
## Sources: research/downtown-2026-12-04-progressive_field.md
##
## It stands INSIDE the old campus map, whose plain 19 m box (OSM way 3421281) cannot be removed, so this model
## ENCLOSES that box: every street wall is 0.4 m outside the old ring and at least 19.8 m high, and the whole top is
## covered at 19.6 m or higher. The price: the playing field is a deck 19.6 m up (the real one is 5.5 m BELOW the
## street), the bowl is a shallow dish, and the two low open sides (left field along Eagle, the centre-field gate
## plaza) are 20-23 m walls where the real park is low and open.
##
## Verified (photos viewed, listed in the research file): white exposed steel frame on a pale banded stone base at the
##   home-plate entrance, curved about home plate; concrete canopy over the gates; tan brick stair towers with glass
##   lanterns at both ends of that curve; the upper deck's sloping underside and tilted roof canopy; 19 white
##   "toothbrush" light towers, 61 m, in groups of 6 (third base), 6 (first base), 4 (right field) and 3 (behind the
##   scoreboard); the white scoreboard box in left field; the tan brick tower with the name at the left-field corner;
##   the truss bridge over the left-field gate; brick office blocks along East 9th; the name PROGRESSIVE FIELD and
##   the gate words INFIELD DISTRICT and LEFT FIELD DISTRICT.
## Approximate: every height except the light towers' 61 m (rim 32.5 m, canopy 37 m, brick towers 28-33 m: read off
##   photos); the plan inside the OSM ring (where the upper deck ends, depth of the office blocks, tower spacing);
##   the vaulted office pavilion on Ontario; the field layout (OSM pitch outline, standard infield).
## No reference: the wall treatment of the forced 20-23 m walls on Eagle Avenue and at the centre-field gate; the
##   words RIGHT FIELD GATE (the gate is called that in text sources, the sign itself was not seen).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := []            # inside the old campus map: nothing can be cleared, the model encloses the old box

const WHITE := 0xe9e7e0
const STONE := 0xcdbf9d
const BRICK := 0xb9905f
const SEAT := 0x27473f
const SEAT2 := 0x2d5046
const SOFFIT := 0xa59c88
const GREEN := 0x1f3b33
const BLUE := 0x1b5aa6
const FIELD_Y := 19.6
const DECK_Y := 20.0            # top of the street walls of the main stand; the old box is 19.0
const RIM := 32.5
const TOWER_TOP := 61.0         # 200 ft above the street (Wikipedia, viewed 2026-12-04)
const LIGHTS_ON := 0.0          # 0: the lamp banks are dark (no game). 0.9 for a game night.
const C := Vector2(-843.0, 712.0)        # middle of the field: "inwards" is towards here
const HOME := Vector2(-841.0, 773.0)
const ARC_C := Vector2(-840.9, 770.4)    # the home-plate curve of the old ring is a circle about home plate
const ARC_R := 74.0

var lm: LM
var OUT := PackedVector2Array()          # the old ring pushed out 0.4 m; same corner numbers as OLD
var deck := PackedVector2Array()         # the back rim of the upper deck, left-field end round to right-field end
var deck_street: Array = []              # per deck point: true where the stand's back is the street wall
var bo_p := PackedVector2Array()         # the bowl's outer edge (closed) and its height at each point
var bo_h := PackedFloat32Array()

var OLD := PackedVector2Array([Vector2(-826.8, 608.5), Vector2(-926.3, 674.8), Vector2(-932.7, 684.7), Vector2(-953.2, 722.7),
	Vector2(-959.7, 719.6), Vector2(-989.6, 773.7), Vector2(-936.7, 802.8), Vector2(-900.7, 823.6), Vector2(-896.8, 817.8),
	Vector2(-875.4, 835.0), Vector2(-847.7, 843.3), Vector2(-818.6, 840.1), Vector2(-792.8, 825.7), Vector2(-786.9, 830.9),
	Vector2(-770.7, 812.4), Vector2(-727.1, 744.7), Vector2(-732.4, 741.3), Vector2(-701.3, 701.6), Vector2(-689.6, 691.5),
	Vector2(-750.5, 602.7), Vector2(-774.6, 619.8), Vector2(-786.2, 621.2), Vector2(-811.5, 609.9)])
# The playing field as OpenStreetMap draws it (way 245219318), home plate at the south.
var PITCH := PackedVector2Array([Vector2(-849, 645), Vector2(-794, 666), Vector2(-770, 701), Vector2(-783, 714), Vector2(-825, 781),
	Vector2(-828, 784), Vector2(-832, 787), Vector2(-835, 788), Vector2(-839, 789), Vector2(-843, 789), Vector2(-846, 788),
	Vector2(-850, 787), Vector2(-853, 784), Vector2(-856, 781), Vector2(-901, 713), Vector2(-912, 702), Vector2(-901, 680)])


func build(lm_: LM) -> void:
	lm = lm_
	OUT = _offset(OLD, 0.4)
	_outline()
	_field()
	_bowl()
	_blocks()
	_street_walls()
	_deck_back()
	_light_towers()
	_scoreboard()
	_signs()


# ---------------------------------------------------------------------------------------------- small helpers
func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _out_dir(p: Vector2) -> Vector2:
	return (p - C).normalized()


## A polygon pushed outwards by d (mitred), corner for corner.
func _offset(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := p.size()
	var area := 0.0
	for i in n:
		area += p[i].cross(p[(i + 1) % n])
	var s := 1.0 if area > 0.0 else -1.0
	var out := PackedVector2Array()
	for i in n:
		var d1 := (p[i] - p[(i - 1 + n) % n]).normalized()
		var d2 := (p[(i + 1) % n] - p[i]).normalized()
		var n1 := Vector2(d1.y, -d1.x) * s
		var n2 := Vector2(d2.y, -d2.x) * s
		var m := (n1 + n2).normalized()
		out.append(p[i] + m * (d / maxf(0.3, m.dot(n1))))
	return out


## A quad whose front faces the point `toward`.
func _face(kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: int, toward: Vector3, glow := 0.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-9:
		n = (c - a).cross(d - a)
	if n.length_squared() < 1e-9:
		return
	n = n.normalized()
	if n.dot(toward - (a + c) * 0.5) < 0.0:
		n = -n
	kit.add_quad(a, b, c, d, colour, glow, 0.0, n)


func _both(kit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: int, colour2 := -1) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-9:
		n = (c - a).cross(d - a)
	if n.length_squared() < 1e-9:
		return
	n = n.normalized()
	kit.add_quad(a, b, c, d, colour, 0.0, 0.0, n)
	kit.add_quad(a, b, c, d, colour if colour2 < 0 else colour2, 0.0, 0.0, -n)


## A square steel member between two points (not solid: these are braces high on the frame).
func _tube(a: Vector3, b: Vector3, r: float, colour := WHITE) -> void:
	var was: bool = lm.prop.collide
	lm.prop.collide = false
	lm.prop.add_cyl(a, b, r, r, colour, 4, 0.0, 0.0, false)
	lm.prop.collide = was


## An upright box turned to face along `dir` (x, z): half sizes are (along the wall, up, through the wall).
func _box(p: Vector2, y0: float, y1: float, half_along: float, half_thru: float, dir: Vector2, colour: int, glow := 0.0) -> void:
	var z3 := Vector3(dir.x, 0, dir.y).normalized()
	var x3 := Vector3.UP.cross(z3).normalized()
	lm.prop.add_box(Vector3(p.x, (y0 + y1) * 0.5, p.y), Vector3(half_along, (y1 - y0) * 0.5, half_thru), colour, Basis(x3, Vector3.UP, z3), glow)


## An open run of wall, turned so that its face looks away from the field.
func _wall(pts: PackedVector2Array, y0: float, y1: float, family: String, colour: int, opts := {}) -> void:
	var p := pts.duplicate()
	var d := p[1] - p[0]
	var mid := (p[0] + p[1]) * 0.5
	if (Vector2(d.y, -d.x).normalized()).dot(mid - C) < 0.0:
		p.reverse()
	var o := {"open": true, "roof": -1}
	o.merge(opts, true)
	lm.wall(p, y0, y1, family, colour, o)


func _subdiv(a: Vector2, b: Vector2, step: float, include_end := false) -> PackedVector2Array:
	var n := maxi(1, int(round(a.distance_to(b) / step)))
	var out := PackedVector2Array()
	for i in n + (1 if include_end else 0):
		out.append(a.lerp(b, float(i) / n))
	return out


func _hit(poly: PackedVector2Array, from: Vector2, dir: Vector2) -> Vector2:
	var best := from + dir * 20.0
	var bd := INF
	for i in poly.size():
		var r = Geometry2D.segment_intersects_segment(from, from + dir * 600.0, poly[i], poly[(i + 1) % poly.size()])
		if r != null and from.distance_to(r) < bd:
			bd = from.distance_to(r)
			best = r
	return best


func _yaw(dir: Vector2) -> float:
	return atan2(dir.x, dir.y)


## The point s metres north along East 9th from the east corner, on the line 14 m in from the street: the back of the
## brick office blocks, where the right-field stands begin.
func _k(s: float) -> Vector2:
	var d := (OUT[19] - OUT[18]).normalized()
	var nin := Vector2(d.y, -d.x)
	if nin.dot(C - OUT[18]) < 0.0:
		nin = -nin
	return OUT[18] + d * s + nin * 14.0


func _sign_tower_at() -> Vector2:
	return OUT[4].lerp(OUT[5], 0.3)


# ------------------------------------------------------------------------------------------------- the plan
func _outline() -> void:
	var T := _sign_tower_at()
	var arc := PackedVector2Array()
	for i in 13:
		var a := deg_to_rad(lerpf(139.6, 49.0, i / 12.0))
		arc.append(ARC_C + Vector2(cos(a), sin(a)) * ARC_R)
	# the upper deck's back rim
	for p in _subdiv(T, arc[0], 9.5):
		deck.append(p); deck_street.append(false)
	for p in arc:
		deck.append(p); deck_street.append(true)
	var chord := _subdiv(arc[12], OUT[14], 9.0)
	for i in range(1, chord.size()):
		deck.append(chord[i]); deck_street.append(false)
	for seg in [[OUT[14], OUT[15]], [OUT[15], OUT[16]], [OUT[16], OUT[17]]]:
		for p in _subdiv(seg[0], seg[1], 9.0):
			deck.append(p); deck_street.append(true)
	deck.append(OUT[17]); deck_street.append(true)
	var turn := _subdiv(OUT[17], _k(8.0), 12.0)
	for i in range(1, turn.size()):
		deck.append(turn[i]); deck_street.append(false)
	for p in _subdiv(_k(8.0), _k(60.0), 8.7, true):
		deck.append(p); deck_street.append(false)
	# the bowl's outer edge, all the way round, with the height of its top
	for p in deck:
		bo_p.append(p); bo_h.append(RIM)
	_bo_run([_k(60.0), _k(92.0)], 23.0)
	_bo_run([_k(92.0), OUT[20], OUT[21], OUT[22], OUT[0]], 20.4)
	_bo_run([OUT[0], OUT[1]], 23.0)
	_bo_run([OUT[1], OUT[2], OUT[3], OUT[4]], 20.6)
	_bo_run([OUT[4], T], 24.0)


func _bo_run(pts: Array, h: float) -> void:
	for i in pts.size() - 1:
		for p in _subdiv(pts[i], pts[i + 1], 11.0):
			bo_p.append(p); bo_h.append(h)
	bo_p.append(pts[pts.size() - 1]); bo_h.append(h)


# ---------------------------------------------------------------------------------------- field and seating
func _field() -> void:
	var k = lm.flat
	_poly(k, PITCH, FIELD_Y, 0x8d6b48)                                   # warning track
	_poly(k, lm.inset(PITCH, 4.6), FIELD_Y + 0.15, 0x3d7a3a)             # grass
	var cf := Vector2(-0.017, -1.0).normalized()
	var u1 := Vector2(0.695, -0.719)
	var u3 := Vector2(-0.719, -0.695)
	var mound := HOME + cf * 18.4
	var dirt := PackedVector2Array([HOME - cf * 3.0, HOME + u1 * 41.0])
	for i in 9:
		var a := lerpf(-0.62, -PI + 0.62 + 0.035, i / 8.0)          # round the back of the infield, first to third
		dirt.append(mound + Vector2(cos(a), sin(a)).rotated(0.017) * 29.0)
	dirt.append(HOME + u3 * 41.0)
	_poly(k, dirt, FIELD_Y + 0.3, 0x7a5a3c)                              # the skinned infield: the dark diamond
	var q := 27.4
	var mid := HOME + cf * (q * 0.7071)
	var sq := PackedVector2Array()
	for b in [HOME, HOME + u1 * q, HOME + u1 * q + u3 * q, HOME + u3 * q]:
		sq.append(mid + (b - mid) * 0.84)
	_poly(k, sq, FIELD_Y + 0.45, 0x3d7a3a)
	_poly(k, lm.circle(mound.x, mound.y, 2.8, 10), FIELD_Y + 0.6, 0x7a5a3c)
	_poly(k, lm.circle(HOME.x, HOME.y, 4.0, 10), FIELD_Y + 0.6, 0x7a5a3c)
	k.add_ribbon(PackedVector2Array([HOME, HOME + u1 * 99.0]), 0.4, FIELD_Y + 0.7, 0xf2f2ee)
	k.add_ribbon(PackedVector2Array([HOME, HOME + u3 * 99.0]), 0.4, FIELD_Y + 0.7, 0xf2f2ee)
	# foul poles (yellow, verified in the interior photo)
	for u in [u1, u3]:
		var fp: Vector2 = HOME + u * 99.5
		lm.prop.add_cyl(_v3(fp, FIELD_Y), _v3(fp, FIELD_Y + 16.0), 0.25, 0.25, 0xe8c832, 5)


func _poly(kit, ring: PackedVector2Array, y: float, colour: int) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		kit.add_tri(_v3(ring[idx[i]], y), _v3(ring[idx[i + 1]], y), _v3(ring[idx[i + 2]], y), colour, 0.0, 0.0, Vector3.UP)


## The seating section from the bowl's outer edge (o, height h) down to the field.
func _profile(o: Vector2, h: float) -> Array:
	var p := _hit(PITCH, C, (o - C).normalized())
	var f := (h - 20.4) / (RIM - 20.4)
	var y := func(v: float) -> float: return 20.4 + f * (v - 20.4)
	return [_v3(o, h), _v3(o.lerp(p, 0.40), y.call(25.6)), _v3(o.lerp(p, 0.40), y.call(24.1)), _v3(o.lerp(p, 0.53), y.call(23.2)),
		_v3(o.lerp(p, 0.53), y.call(22.3)), _v3(p, 20.4), _v3(p, FIELD_Y)]


func _bowl() -> void:
	var up := Vector3(C.x, 600.0, C.y)
	var cols := [SEAT, 0xd9d5c8, SEAT2, 0x2a3138, SEAT, 0x1c3a2f]
	var n := bo_p.size()
	for i in n:
		var j := (i + 1) % n
		var a := _profile(bo_p[i], bo_h[i])
		var b := _profile(bo_p[j], bo_h[j])
		if bo_p[i].distance_to(bo_p[j]) < 0.5:
			if absf(bo_h[i] - bo_h[j]) > 0.1:                     # where a deck stops: its end wall
				for s in 6:
					_both(lm.prop, a[s], a[s + 1], b[s + 1], b[s], 0xd3cfc3)
			continue
		for s in 6:
			_face(lm.prop, a[s], a[s + 1], b[s + 1], b[s], cols[s], up)


# ------------------------------------------------------------------------- the lower blocks inside the ring
func _blocks() -> void:
	var T := _sign_tower_at()
	lm.label = 1
	var brick := {"floor_h": 3.96, "bay": 3.4, "glass": 0.36, "roof": 0x6f6e6a}
	# west: the offices between the third-base stand and Ontario Street
	lm.wall(PackedVector2Array([T, OUT[5], OUT[6], OUT[7], deck[deck_street.find(true)]]), 0.0, 19.8, "tanBrick", BRICK, brick)
	# south-east: the brick block beside the first-base stair tower
	lm.wall(PackedVector2Array([deck[deck_street.find(true) + 12], OUT[13], OUT[14]]), 0.0, 19.8, "tanBrick", BRICK, brick)
	# north-east: offices and the team shop along East 9th
	var e9 := brick.duplicate()
	e9["storefront"] = true
	lm.wall(PackedVector2Array([OUT[17], OUT[18], OUT[19], OUT[20], _k(92.0), _k(8.0)]), 0.0, 19.8, "tanBrick", BRICK, e9)
	_wall(PackedVector2Array([_k(60.0), _k(92.0)]), 19.8, 23.0, "panel", WHITE, {"glass": 0.0})
	_wall(PackedVector2Array([_k(92.0), OUT[20]]), 19.8, 20.4, "panel", WHITE, {"glass": 0.0})
	# the vaulted pavilion on the Ontario side of the west block (approximate: seen from above only)
	var d := (OUT[6] - OUT[5]).normalized()
	var nin := -_out_dir((OUT[5] + OUT[6]) * 0.5)
	var a0 := OUT[5] + d * 16.0 + nin * 11.0
	var a1 := OUT[5] + d * 58.0 + nin * 11.0
	var prev0 := Vector3.ZERO
	var prev1 := Vector3.ZERO
	for i in 8:
		var t := PI * i / 7.0
		var off := -nin * cos(t) * 8.0
		var p0 := _v3(a0 + off, 19.8 + sin(t) * 6.0)
		var p1 := _v3(a1 + off, 19.8 + sin(t) * 6.0)
		if i > 0:
			_face(lm.prop, prev0, prev1, p1, p0, 0xb4c1c6, _v3((a0 + a1) * 0.5, 80.0))
			lm.prop.add_tri(_v3(a0, 19.8), prev0, p0, 0xcfd4d4, 0.0, 0.0, Vector3(-d.x, 0, -d.y))
			lm.prop.add_tri(_v3(a1, 19.8), prev1, p1, 0xcfd4d4, 0.0, 0.0, Vector3(d.x, 0, d.y))
		prev0 = p0
		prev1 = p1
	# tan brick stair towers with glass lanterns at the two ends of the home-plate curve (verified), and the taller
	# one with the name at the left-field corner (verified)
	lm.label = 2
	var e6 := (OUT[7] - OUT[6]).normalized()
	var e14 := (OUT[14] - OUT[15]).normalized()
	_brick_tower((OUT[7] + OUT[8]) * 0.5 - e6 * 3.0, e6, 11.0, 27.5)
	_brick_tower((OUT[13] + OUT[12]) * 0.5 - e14 * 1.0 + _out_dir(OUT[13]) * 1.5, e14, 11.0, 27.5)
	var e4 := (OUT[5] - OUT[4]).normalized()
	_brick_tower(T - _out_dir(T) * 4.5, e4, 12.0, 33.0)


func _brick_tower(c: Vector2, along: Vector2, w: float, h: float) -> void:
	var yaw := -atan2(along.y, along.x)
	var r: PackedVector2Array = lm.rect(c.x, c.y, w, w, yaw)
	lm.wall(r, 0.0, h, "tanBrick", BRICK, {"floor_h": h / 6.0, "bay": w / 2.0, "glass": 0.16, "roof": 0x77756f})
	lm.wall(lm.inset(r, 1.3), h, h + 3.6, "curtain", 0x8fa3ad, {"floor_h": 3.6, "bay": 2.3, "roof": -1, "solid": false})
	var cap: PackedVector2Array = lm.inset(r, 0.5)
	lm.wall(cap, h + 3.6, h + 4.1, "panel", WHITE, {"glass": 0.0, "roof": 0xdddbd3, "floor": true, "solid": false})


# ------------------------------------------------------------------------------------ walls the street sees
func _street_walls() -> void:
	var T := _sign_tower_at()
	var first := deck_street.find(true)
	var arc := deck.slice(first, first + 13)
	var carnegie := PackedVector2Array([OUT[14], OUT[15], OUT[16], OUT[17]])
	lm.label = 2
	for run in [arc, carnegie]:
		_wall(run, 0.0, 6.2, "limestone", STONE, {"floor_h": 6.2, "bay": 4.6, "glass": 0.62, "parapet": false})
		_wall(run, 6.2, 18.5, "concrete", 0xc2b69d, {"floor_h": 6.15, "bay": 4.6, "glass": 0.5, "parapet": false})
		_wall(run, 18.5, DECK_Y, "panel", WHITE, {"glass": 0.0, "parapet": false})
	# the concrete canopy over the home-plate gates
	for i in arc.size() - 1:
		var a: Vector2 = arc[i]
		var b: Vector2 = arc[i + 1]
		var a2 := a + _out_dir(a) * 4.2
		var b2 := b + _out_dir(b) * 4.2
		var far := _v3(a2 + _out_dir(a) * 500.0, 6.5)
		lm.prop.add_quad(_v3(a, 6.9), _v3(b, 6.9), _v3(b2, 6.9), _v3(a2, 6.9), 0xd9d3c5, 0.0, 0.0, Vector3.UP)
		lm.prop.add_quad(_v3(a, 6.2), _v3(b, 6.2), _v3(b2, 6.2), _v3(a2, 6.2), 0xbdb7a9, 0.0, 0.0, Vector3.DOWN)
		_face(lm.prop, _v3(a2, 6.2), _v3(b2, 6.2), _v3(b2, 6.9), _v3(a2, 6.9), 0xe3ddcf, far)
	# left field on Eagle Avenue: the back of the bleachers (a forced 23 m wall; approximate)
	lm.label = 1
	var lf := PackedVector2Array([OUT[0], OUT[1]])
	_wall(lf, 0.0, 6.0, "concrete", 0xc9c2b2, {"floor_h": 6.0, "bay": 8.0, "glass": 0.5, "parapet": false})
	_wall(lf, 6.0, 23.0, "panel", WHITE, {"floor_h": 5.67, "bay": 8.0, "glass": 0.6})
	# the left-field gate under its truss bridge, and the glass club beside it
	var gate := PackedVector2Array([OUT[1], OUT[2], OUT[3], OUT[4]])
	_gate_wall(gate, 20.6)
	_wall(PackedVector2Array([OUT[4], T]), 0.0, 24.0, "curtain", 0x7f95a4, {"floor_h": 4.0, "bay": 2.4})
	# the centre-field gate plaza (the "right field gate", formerly Gate C): a forced 21 m wall, painted as the
	# dark green batter's eye that stands just inside it
	_gate_wall(PackedVector2Array([OUT[20], OUT[21], OUT[22], OUT[0]]), 21.0)
	_bridge(OUT[2], OUT[3])


## Iron gates between white posts, a white beam, and a dark green screen above.
func _gate_wall(run: PackedVector2Array, top: float) -> void:
	_wall(run, 0.0, 5.4, "panel", 0xd8d6cf, {"floor_h": 5.4, "bay": 5.0, "glass": 0.82, "parapet": false})
	_wall(run, 5.4, 7.0, "panel", WHITE, {"glass": 0.0, "parapet": false})
	_wall(run, 7.0, top, "shed", GREEN, {})
	for i in run.size() - 1:
		for p in _subdiv(run[i], run[i + 1], 10.0, true):
			var o := _out_dir(p)
			_box(p + o * 0.35, 0.0, top + 0.4, 0.3, 0.3, o, WHITE)


## The white truss footbridge across the left-field gate (verified: photos of 2016, 2019 and 2021).
func _bridge(a: Vector2, b: Vector2) -> void:
	var o := _out_dir((a + b) * 0.5)
	var a1 := a + o * 1.2
	var b1 := b + o * 1.2
	var a2 := a + o * 4.6
	var b2 := b + o * 4.6
	lm.prop.add_quad(_v3(a1, 9.6), _v3(b1, 9.6), _v3(b2, 9.6), _v3(a2, 9.6), 0xd6d2c6, 0.0, 0.0, Vector3.UP)
	lm.prop.add_quad(_v3(a1, 7.2), _v3(b1, 7.2), _v3(b2, 7.2), _v3(a2, 7.2), 0xc4c0b4, 0.0, 0.0, Vector3.DOWN)
	var n := 5
	for side in [[a1, b1], [a2, b2]]:
		var p0: Vector2 = side[0]
		var p1: Vector2 = side[1]
		_tube(_v3(p0, 7.3), _v3(p1, 7.3), 0.28)
		_tube(_v3(p0, 9.6), _v3(p1, 9.6), 0.28)
		_tube(_v3(p0, 10.7), _v3(p1, 10.7), 0.08)
		for i in n:
			var q0 := p0.lerp(p1, float(i) / n)
			var q1 := p0.lerp(p1, float(i + 1) / n)
			var qm := (q0 + q1) * 0.5
			_tube(_v3(q0, 7.3), _v3(qm, 9.6), 0.14)
			_tube(_v3(qm, 9.6), _v3(q1, 7.3), 0.14)
			lm.prop.add_cyl(_v3(q0, 0.0), _v3(q0, 9.6), 0.38, 0.38, WHITE, 6)
		lm.prop.add_cyl(_v3(p1, 0.0), _v3(p1, 9.6), 0.38, 0.38, WHITE, 6)


# ------------------------------------------------------------------------- the back of the upper deck
func _deck_back() -> void:
	lm.label = 2
	_wall(deck, 28.5, RIM, "panel", WHITE, {"floor_h": 4.0, "bay": 4.6, "glass": 0.5})
	var n := deck.size()
	var nrm: Array = []
	for i in n:
		var t := (deck[mini(i + 1, n - 1)] - deck[maxi(i - 1, 0)]).normalized()
		var o := Vector2(t.y, -t.x)
		if o.dot(deck[i] - C) < 0.0:
			o = -o
		nrm.append(o)
	for i in n:
		var p: Vector2 = deck[i]
		var o: Vector2 = nrm[i]
		var street: bool = deck_street[i]
		# column, and a stone pier under it on the street
		_box(p + o * 0.75, 6.9 if street else DECK_Y, 33.8, 0.45, 0.45, o, WHITE)
		if street:
			_box(p + o * 0.6, 0.0, 6.2, 1.0, 0.7, o, STONE)
			_box(p + o * 0.62, 2.6, 3.1, 1.02, 0.72, o, 0xa8997a)
		# roof canopy: tilted up towards the field, on a rafter
		_tube(_v3(p + o * 0.75, 33.4), _v3(p - o * 8.5, 36.3), 0.3)
		_tube(_v3(p + o * 0.75, 33.8), _v3(p - o * 5.0, 38.4), 0.12)
		_tube(_v3(p - o * 5.0, 38.4), _v3(p - o * 8.5, 36.5), 0.12)
		if i == n - 1:
			# the open right-field end of the deck: close the triangle under the seats
			_both(lm.prop, _v3(p, DECK_Y), _v3(p, 28.5), _v3(p - o * 5.0, DECK_Y), _v3(p - o * 5.0, DECK_Y), SOFFIT)
			continue
		var q: Vector2 = deck[i + 1]
		var oq: Vector2 = nrm[i + 1]
		var far := _v3(p + o * 400.0, 0.0)
		# the sloping underside of the upper deck, and the walkway under it
		_face(lm.prop, _v3(p - o * 5.0, DECK_Y), _v3(q - oq * 5.0, DECK_Y), _v3(q, 28.5), _v3(p, 28.5), SOFFIT, far)
		lm.prop.add_quad(_v3(p, DECK_Y), _v3(q, DECK_Y), _v3(q - oq * 5.0, DECK_Y), _v3(p - o * 5.0, DECK_Y), 0xbdb8aa, 0.0, 0.0, Vector3.UP)
		_both(lm.prop, _v3(p + o * 1.6, 33.5), _v3(q + oq * 1.6, 33.5), _v3(q - oq * 8.5, 36.5), _v3(p - o * 8.5, 36.5), 0xdfddd6, 0xb9b6ad)
		# bracing between the columns
		var c0 := p + o * 0.75
		var c1 := q + oq * 0.75
		_tube(_v3(c0, 28.7), _v3((c0 + c1) * 0.5, 32.3), 0.13)
		_tube(_v3((c0 + c1) * 0.5, 32.3), _v3(c1, 28.7), 0.13)
		_tube(_v3(c0, 33.6), _v3(c1, 33.6), 0.22)
		if street and deck_street[i + 1]:
			_tube(_v3(c0, 7.0), _v3(c1, 12.4), 0.11)
			_tube(_v3(c0, 12.4), _v3(c1, 7.0), 0.11)
			_tube(_v3(c0, 12.8), _v3(c1, 12.8), 0.36)
			_tube(_v3(c0, 13.2), _v3((c0 + c1) * 0.5, 18.4), 0.13)
			_tube(_v3((c0 + c1) * 0.5, 18.4), _v3(c1, 13.2), 0.13)
			_tube(_v3(c0, 19.9), _v3(c1, 19.9), 0.3)


# ------------------------------------------------------------------------------------------ light towers
## One "toothbrush": twin white columns with a ladder between and a tall bank of lamps at the top, tipped towards
## the field. base: where it stands; y0: the height it rises from.
func _light_tower(base: Vector2, y0: float) -> void:
	var f := (C - base).normalized()
	var t := Vector2(-f.y, f.x)
	var top := TOWER_TOP
	for s in [-1.0, 1.0]:
		var p: Vector2 = base + t * (1.5 * s)
		lm.prop.add_cyl(_v3(p, y0), _v3(p, top - 1.5), 0.55, 0.42, WHITE, 6, 0.0, 0.0, false)
	var y := y0 + 3.0
	var k := 0
	while y < top - 14.0:
		var a := base + t * (1.5 if k % 2 == 0 else -1.5)
		var b := base + t * (-1.5 if k % 2 == 0 else 1.5)
		_tube(_v3(a, y), _v3(b, y + 4.5), 0.1)
		_tube(_v3(base - t * 1.5, y + 4.5), _v3(base + t * 1.5, y + 4.5), 0.1)
		y += 4.5
		k += 1
	# the lamp bank: 5.2 m wide, 12.5 m tall, leaning 5 degrees over the field
	var x3 := Vector3(t.x, 0, t.y)
	var y3 := (Vector3.UP + Vector3(f.x, 0, f.y) * 0.09).normalized()
	var z3 := x3.cross(y3).normalized()
	var bas := Basis(x3, y3, z3)
	var mid := _v3(base + f * 1.5, top - 6.6)
	lm.prop.add_box(mid, Vector3(2.6, 6.25, 0.35), 0xc9ccca, bas)
	var front := mid + Vector3(f.x, 0, f.y) * 0.4
	lm.prop.add_box(front, Vector3(2.45, 6.1, 0.06), 0xf1f0e8, bas, LIGHTS_ON)
	for i in 4:
		lm.prop.add_box(front + y3 * (-4.9 + i * 3.25) + Vector3(f.x, 0, f.y) * 0.05, Vector3(2.5, 0.16, 0.05), 0x8f9494, bas)
	# the service platform behind the bank
	lm.prop.add_box(_v3(base - f * 0.4, top - 13.4), Vector3(2.9, 0.12, 1.3), 0xd5d5d0, Basis(x3, Vector3.UP, x3.cross(Vector3.UP)))


func _light_towers() -> void:
	var T := _sign_tower_at()
	var first := deck_street.find(true)
	var a0: Vector2 = deck[first]
	# six behind third base, on the roof of the west block just behind the rim
	for i in 6:
		var p := T.lerp(a0, 0.2 + 0.125 * i)
		_light_tower(p + _out_dir(p) * 2.6, 19.8)
	# six behind first base, rising through the roof canopy on Carnegie
	var run := OUT[14].distance_to(OUT[15])
	var d := (OUT[15] - OUT[14]).normalized()
	for i in 6:
		var s := 20.0 + 15.5 * i
		var p: Vector2 = OUT[14] + d * s if s < run else OUT[16] + (OUT[17] - OUT[16]).normalized() * (s - run)
		_light_tower(p - _out_dir(p) * 2.8, 30.0)
	# four in right field
	for i in 4:
		var p := _k(15.0 + 13.0 * i)
		_light_tower(p + _out_dir(p) * 2.6, 19.8)


# -------------------------------------------------------------------------------------------- scoreboard
func _scoreboard() -> void:
	lm.label = 2
	var d := (OUT[0] - OUT[1]).normalized()
	var mid := OUT[1] + d * 52.0
	var inw := -_out_dir(mid)
	var nin := Vector2(d.y, -d.x)
	if nin.dot(inw) < 0.0:
		nin = -nin
	var c := mid + nin * 3.1
	var x3 := Vector3(d.x, 0, d.y)
	var z3 := Vector3(nin.x, 0, nin.y)
	var bas := Basis(x3, Vector3.UP, z3)
	lm.prop.add_box(_v3(c, 30.5), Vector3(33.5, 7.5, 2.8), 0xe4e2da, bas)                       # the white box
	lm.prop.add_box(_v3(c + nin * 2.9, 30.3), Vector3(32.0, 6.3, 0.15), 0x0f141a, bas)          # the screen
	lm.prop.add_box(_v3(c, 38.9), Vector3(33.5, 0.9, 0.5), 0xe4e2da, bas)                       # sign rail on top
	for i in 7:                                                                                # small windows on the back
		lm.prop.add_box(_v3(mid + d * (-27.0 + 9.0 * i) - nin * 0.02, 33.0), Vector3(0.9, 0.7, 0.1), 0x39424a, bas)
	# its three light towers, on the street side, tied together by a frame
	var bases: Array = []
	for i in 3:
		var p := mid + d * (-17.0 + 17.0 * i) - nin * 1.3
		bases.append(p)
		_light_tower(p, 0.0)
	_tube(_v3(bases[0], 44.0), _v3(bases[2], 44.0), 0.35)
	_tube(_v3(bases[0], 47.0), _v3(bases[2], 47.0), 0.25)
	for i in 2:
		_tube(_v3(bases[i], 44.0), _v3(bases[i + 1], 47.0), 0.14)
		_tube(_v3(bases[i], 47.0), _v3(bases[i + 1], 44.0), 0.14)


# ------------------------------------------------------------------------------------------------ signs
func _board(p: Vector2, y: float, face: Vector2, half_w: float, half_h: float, text: String, text_h: float, colour := BLUE) -> void:
	_box(p + face * 0.3, y - half_h, y + half_h, half_w, 0.25, face, colour)
	lm.sign(text, _v3(p + face * 0.62, y), _yaw(face), text_h)


func _signs() -> void:
	# the name over the home-plate gates, facing the corner of Ontario and Carnegie (verified; the real sign is a
	# shield with crossed bats and the team's script: only the plain words are used here)
	var first := deck_street.find(true)
	var apex: Vector2 = deck[first + 6]
	var o := _out_dir(apex)
	o = (apex - ARC_C).normalized()
	_board(apex + o * 1.6, 15.6, o, 9.6, 3.9, "PROGRESSIVE\nFIELD", 2.5)
	for i in [3, 9]:
		var p: Vector2 = (deck[first + i] + deck[first + i + 1]) * 0.5
		var oo := (p - ARC_C).normalized()
		_board(p + oo * 4.3, 5.3, oo, 4.6, 0.55, "INFIELD DISTRICT", 0.62, 0x1c2330)
	# the left-field gate
	var g := (OUT[2] + OUT[3]) * 0.5
	var go := _out_dir(g)
	var gd := (OUT[3] - OUT[2]).normalized()
	go = Vector2(gd.y, -gd.x) if Vector2(gd.y, -gd.x).dot(go) > 0.0 else Vector2(-gd.y, gd.x)
	_board(g + go * 4.7, 8.4, go, 7.0, 0.8, "LEFT FIELD DISTRICT", 0.85, 0x1c2330)
	# the left-field corner tower, towards Gateway Plaza
	var T := _sign_tower_at()
	var e4 := (OUT[5] - OUT[4]).normalized()
	var to := Vector2(e4.y, -e4.x)
	if to.dot(_out_dir(T)) < 0.0:
		to = -to
	var tc := T - _out_dir(T) * 4.5
	_board(tc + to * 6.05, 26.5, to, 4.6, 2.3, "PROGRESSIVE\nFIELD", 1.25)
	_board(tc - e4 * 6.05, 26.5, -e4, 4.6, 2.3, "PROGRESSIVE\nFIELD", 1.25)
	# the gate on the East 9th and Eagle plaza
	var r := (OUT[21] + OUT[22]) * 0.5
	var rd := (OUT[22] - OUT[21]).normalized()
	var ro := Vector2(rd.y, -rd.x)
	if ro.dot(_out_dir(r)) < 0.0:
		ro = -ro
	_board(r + ro * 0.5, 6.2, ro, 6.4, 0.75, "RIGHT FIELD GATE", 0.85, 0x1c2330)
