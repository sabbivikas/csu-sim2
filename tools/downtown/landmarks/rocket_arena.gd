extends RefCounted
## Rocket Arena: the Cleveland Cavaliers' arena (Ellerbe Becket, 1994, as Gund Arena; Quicken Loans Arena 2005;
## Rocket Mortgage FieldHouse 2019; Rocket Arena since 18 February 2025), 1 Center Court, between Huron Road (north-
## west), East 6th Street (east) and Ontario Street (south-west). Sources: research/downtown-2026-12-04-rocket_arena.md
##
## It stands INSIDE the old campus map, whose box (OSM way 25312465: 19 m walls and a dome to 23.5 m) cannot be
## removed, so this model ENCLOSES it: walls 0.3 m outside the old ring, a flat roof at 24 m over all of it, and the
## real roof forms above that. The OSM ring is taken as the building itself, glass front included: its long straight
## north-west edge is the 2019 glass wall on Huron Road, and its 63 degree west tip the end of that glass hall.
##
## Verified (photos viewed, listed in the research file): the sheer glass curtain wall along all of Huron Road with
##   a thin dark cap (2019); the round beige drum with a lower, recessed white roof; the big white roof "visor" that
##   covers the far (south-east) side of the drum, curves down to both ends, ends in a point at the north corner and
##   overhangs as a sharp eave at the south-east; beige precast walls with a darker base; the squared wing with the
##   name on Ontario; the wine-red panel field on the roof.
## Approximate: all heights (podium 24 m is forced by the old dome; glass 27 m, visor 28-34 m: read off photos); the
##   drum's centre and radius (fitted to the curved parts of the OSM ring); the visor's inner edge; entrance canopies;
##   where the new ROCKET ARENA letters sit (photos are from 2019-2022, when the signs read Rocket Mortgage
##   FieldHouse; the name is from the 2025 announcement).
## No reference: the roof plant boxes; the blank banner panels (the real ones carry pictures of players).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := []            # inside the old campus map: nothing can be cleared, the model encloses the old box

const PRECAST := 0xcdbe9f
const GLASS := 0x33465a
const ROOF := 0xdcdcd8
const FASCIA := 0x8a9095
const WINE := 0x6a2038
const POD := 24.0               # the old dome tops out at 23.5
const GLASS_TOP := 27.0
const DC := Vector2(-1071.0, 659.0)      # centre of the drum
const DR := 57.0
const AX := Vector2(0.829, -0.56)        # along Huron Road, towards the north corner
const SE := Vector2(0.56, 0.829)         # away from Huron Road

var lm: LM
var OUT := PackedVector2Array()

var OLD := PackedVector2Array([Vector2(-1081.2, 551.3), Vector2(-1075.8, 547.5), Vector2(-1056.2, 575.9), Vector2(-1060.1, 579.3),
	Vector2(-1032.4, 619.2), Vector2(-1027.5, 623.2), Vector2(-1018.3, 633.8), Vector2(-1012.5, 646.9), Vector2(-1011.6, 652.1),
	Vector2(-1004.9, 661.1), Vector2(-1009.3, 665.8), Vector2(-1013.9, 684.0), Vector2(-1019.5, 694.7), Vector2(-1026.9, 705.1),
	Vector2(-1037.4, 714.1), Vector2(-1051.5, 738.6), Vector2(-1103.0, 709.1), Vector2(-1107.7, 708.4), Vector2(-1115.4, 705.0),
	Vector2(-1123.3, 699.4), Vector2(-1126.0, 696.0), Vector2(-1178.2, 665.8), Vector2(-1180.0, 668.8), Vector2(-1220.0, 645.4)])


func build(lm_: LM) -> void:
	lm = lm_
	OUT = _offset(OLD, 0.3)
	_podium()
	_atrium()
	_drum()
	_visor()
	_details()


func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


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
		out.append(p[i] + m * (d / maxf(0.35, m.dot(n1))))
	return out


func _out_n(a: Vector2, b: Vector2) -> Vector2:
	var d := (b - a).normalized()
	var n := Vector2(d.y, -d.x)
	return n if n.dot((a + b) * 0.5 - DC) > 0.0 else -n


## An open run of wall, turned so that its face looks away from the middle of the building.
func _wall(pts: PackedVector2Array, y0: float, y1: float, family: String, colour: int, opts := {}) -> void:
	var p := pts.duplicate()
	var d := p[1] - p[0]
	if Vector2(d.y, -d.x).dot((p[0] + p[1]) * 0.5 - DC) < 0.0:
		p.reverse()
	var o := {"open": true, "roof": -1}
	o.merge(opts, true)
	lm.wall(p, y0, y1, family, colour, o)


func _box(p: Vector2, y0: float, y1: float, half_along: float, half_thru: float, dir: Vector2, colour: int, kit = null) -> void:
	var z3 := Vector3(dir.x, 0, dir.y).normalized()
	var x3 := Vector3.UP.cross(z3).normalized()
	(kit if kit != null else lm.prop).add_box(Vector3(p.x, (y0 + y1) * 0.5, p.y), Vector3(half_along, (y1 - y0) * 0.5, half_thru), colour, Basis(x3, Vector3.UP, z3))


func _poly(kit, ring: PackedVector2Array, y: float, colour: int, up := true) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		kit.add_tri(_v3(ring[idx[i]], y), _v3(ring[idx[i + 1]], y), _v3(ring[idx[i + 2]], y), colour, 0.0, 0.0, Vector3.UP if up else Vector3.DOWN)


func _yaw(dir: Vector2) -> float:
	return atan2(dir.x, dir.y)


func _dense(p: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out


# ------------------------------------------------------------------------------------------------ podium
## Where the glass hall's end wall stops on the Ontario side, 17 m from the west tip.
func _hall_end() -> Vector2:
	return OUT[23] + (OUT[22] - OUT[23]).normalized() * 17.0


func _podium() -> void:
	lm.label = 1
	# a flat roof over the whole old box (its dome reaches 23.5 m)
	lm.wall(lm.inset(OUT, 0.15), POD - 0.4, POD, "precast", PRECAST, {"glass": 0.0, "roof": 0xbcb8ae})
	# beige precast on East 6th and Ontario: a darker base with shop glass, then tall blank storeys
	var east := PackedVector2Array()
	for i in range(0, 23):
		east.append(OUT[i])
	east.append(_hall_end())
	lm.label = 2
	_wall(east, 0.0, 5.6, "precast", 0xb3a488, {"floor_h": 5.6, "bay": 5.2, "glass": 0.55, "storefront": true, "parapet": false})
	_wall(east, 5.6, POD, "precast", PRECAST, {"floor_h": 6.0, "bay": 7.5, "glass": 0.2, "parapet": false})


# ------------------------------------------------------------------------------------------- glass front
func _atrium() -> void:
	lm.label = 2
	var a := OUT[23]
	var b := OUT[0]
	# the tip's short end wall and the long front: sheer glass, a thin dark cap
	var a2 := _hall_end()
	var hall := PackedVector2Array([a2, a, b])
	_wall(hall, 0.0, GLASS_TOP - 0.7, "curtain", GLASS, {"floor_h": 4.5, "bay": 1.9, "glass": 0.95, "parapet": false})
	_wall(hall, GLASS_TOP - 0.7, GLASS_TOP, "shed", 0x2c3238, {})
	# its roof, 16 m deep, and the wall behind that drops to the podium roof
	var back_b := b + SE * 16.0
	_poly(lm.prop, PackedVector2Array([a2, a, b, back_b]), GLASS_TOP, 0xc9c7c0)
	lm.wall(PackedVector2Array([a2, back_b]), POD, GLASS_TOP, "panel", 0xcfcdc6, {"open": true, "roof": -1, "glass": 0.0})
	lm.wall(PackedVector2Array([back_b, a2]), POD, GLASS_TOP, "panel", 0xcfcdc6, {"open": true, "roof": -1, "glass": 0.0})
	lm.wall(PackedVector2Array([b, back_b]), POD, GLASS_TOP, "curtain", GLASS, {"open": true, "roof": -1, "floor_h": 3.0, "bay": 1.9})
	lm.wall(PackedVector2Array([back_b, b]), POD, GLASS_TOP, "curtain", GLASS, {"open": true, "roof": -1, "floor_h": 3.0, "bay": 1.9})
	# white steel behind the glass at the west end (verified), suggested by a few columns outside the end wall
	# entrance canopies on Huron Road (approximate)
	var n := _out_n(a, b)
	for t in [0.3, 0.72]:
		var p := a.lerp(b, t)
		_box(p + n * 2.2, 4.4, 4.75, 9.0, 2.2, n, 0x3a4047)
	lm.sign("ROCKET ARENA", _v3(a.lerp(b, 0.36) + n * 0.4, 18.5), _yaw(n), 3.4)


# -------------------------------------------------------------------------------------------------- drum
func _drum() -> void:
	lm.label = 1
	var ring: PackedVector2Array = lm.circle(DC.x, DC.y, DR, 40)
	lm.wall(ring, POD, 27.6, "precast", PRECAST, {"floor_h": 3.6, "bay": 4.5, "glass": 0.18, "roof": 0xeceae4})
	# the kerb round the recessed white roof inside the parapet
	var inner: PackedVector2Array = lm.circle(DC.x, DC.y, DR - 6.5, 40)
	for i in inner.size():
		var p := inner[i]
		var q := inner[(i + 1) % inner.size()]
		lm.prop.add_quad(_v3(p, 27.6), _v3(q, 27.6), _v3(q, 28.3), _v3(p, 28.3), 0xd8d5cc, 0.0, 0.0, Vector3(DC.x - p.x, 0, DC.y - p.y).normalized())
		lm.prop.add_quad(_v3(p, 27.6), _v3(q, 27.6), _v3(q, 28.3), _v3(p, 28.3), 0xd8d5cc, 0.0, 0.0, Vector3(p.x - DC.x, 0, p.y - DC.y).normalized())


# ------------------------------------------------------------------------------------------------- visor
func _visor_y(p: Vector2) -> float:
	var u := (p - DC).dot(AX)
	return 28.2 + 6.0 * maxf(0.0, 1.0 - (u / 96.0) * (u / 96.0))


func _visor() -> void:
	lm.label = 2
	var off := _offset(OLD, 4.2)
	# the outer edge follows the walls from the north corner round the east and south to the end of the Ontario curve
	var outline := PackedVector2Array()
	for i in range(0, 21):
		outline.append(off[i])
	# the inner edge: in to the drum, round the far side of a circle about the drum's centre, out to the north point
	var r_in := 31.0
	outline.append(DC - AX * r_in)
	for k in range(1, 12):
		var t := PI * k / 12.0
		outline.append(DC - AX * cos(t) * r_in + SE * sin(t) * r_in)
	outline.append(DC + AX * r_in)
	var dense := _dense(outline, 7.0)
	# the top and the underside, cut into strips across the curve
	var lo := INF
	var hi := -INF
	for p in dense:
		lo = minf(lo, (p - DC).dot(AX))
		hi = maxf(hi, (p - DC).dot(AX))
	var strips := 18
	for s in strips:
		var u0 := lerpf(lo - 0.5, hi + 0.5, float(s) / strips)
		var u1 := lerpf(lo - 0.5, hi + 0.5, float(s + 1) / strips)
		var strip := PackedVector2Array([DC + AX * u0 - SE * 300.0, DC + AX * u1 - SE * 300.0, DC + AX * u1 + SE * 300.0, DC + AX * u0 + SE * 300.0])
		for piece in Geometry2D.intersect_polygons(dense, strip):
			var idx := Geometry2D.triangulate_polygon(piece)
			for i in range(0, idx.size(), 3):
				var a: Vector2 = piece[idx[i]]
				var b: Vector2 = piece[idx[i + 1]]
				var c: Vector2 = piece[idx[i + 2]]
				var mid := (a + b + c) / 3.0
				var col := ROOF
				var ya := _visor_y(a)
				var yb := _visor_y(b)
				var yc := _visor_y(c)
				var nn := (_v3(b, yb) - _v3(a, ya)).cross(_v3(c, yc) - _v3(a, ya)).normalized()
				if nn.y < 0.0:
					nn = -nn
				lm.prop.add_tri(_v3(a, ya), _v3(b, yb), _v3(c, yc), col, 0.0, 0.0, nn)
				lm.prop.add_tri(_v3(a, ya - 2.0), _v3(b, yb - 2.0), _v3(c, yc - 2.0), 0x777c80, 0.0, 0.0, -nn)
	# the wine-red panel field near the front edge (the real one spells the sponsor's name: left plain)
	for k in range(-5, 5):
		var q0 := DC + AX * (k * 8.8) + SE * 36.0
		var q1 := DC + AX * ((k + 1) * 8.8) + SE * 36.0
		var q2 := q1 + SE * 13.0
		var q3 := q0 + SE * 13.0
		lm.prop.add_quad(_v3(q0, _visor_y(q0) + 0.2), _v3(q1, _visor_y(q1) + 0.2), _v3(q2, _visor_y(q2) + 0.2), _v3(q3, _visor_y(q3) + 0.2), WINE, 0.0, 0.0, Vector3.UP)
	# the grey edge all round
	var centre := Vector2.ZERO
	for p in dense:
		centre += p / dense.size()
	for i in dense.size():
		var p := dense[i]
		var q := dense[(i + 1) % dense.size()]
		var d := (q - p).normalized()
		var n := Vector3(d.y, 0, -d.x)
		var a := _v3(p, _visor_y(p))
		var b := _v3(q, _visor_y(q))
		lm.prop.add_quad(a, b, b - Vector3(0, 2.0, 0), a - Vector3(0, 2.0, 0), FASCIA, 0.0, 0.0, n)
		lm.prop.add_quad(a, b, b - Vector3(0, 2.0, 0), a - Vector3(0, 2.0, 0), FASCIA, 0.0, 0.0, -n)
	# the walls carry on up to the roof's underside where it sits on them
	lm.label = 1
	var wall_line := PackedVector2Array()
	for i in 20:
		var nseg := maxi(1, int(ceil(OUT[i].distance_to(OUT[i + 1]) / 9.0)))
		for k in nseg:
			wall_line.append(OUT[i].lerp(OUT[i + 1], float(k) / nseg))
	wall_line.append(OUT[20])
	for i in wall_line.size() - 1:
		var p := wall_line[i]
		var q := wall_line[i + 1]
		var top := minf(_visor_y(p), _visor_y(q)) - 2.0
		if p.distance_to(q) > 0.5 and top > POD + 0.3:
			_wall(PackedVector2Array([p, q]), POD, top, "precast", PRECAST, {"glass": 0.0, "parapet": false})
	# and the drum's wall behind the open side rises to it
	var back: PackedVector2Array = lm.circle(DC.x, DC.y, 30.0, 24)
	for i in back.size():
		var p := back[i]
		var q := back[(i + 1) % back.size()]
		if (((p + q) * 0.5) - DC).dot(SE) < 2.0:
			continue
		var top := minf(_visor_y(p), _visor_y(q)) - 2.0
		lm.wall(PackedVector2Array([q, p]), 27.6, top, "panel", 0xcfcdc6, {"open": true, "roof": -1, "glass": 0.0, "solid": false})
		lm.wall(PackedVector2Array([p, q]), 27.6, top, "panel", 0xcfcdc6, {"open": true, "roof": -1, "glass": 0.0, "solid": false})


# ----------------------------------------------------------------------------------------------- details
func _details() -> void:
	lm.label = 1
	# the squared wing on Ontario with the name (verified as a place for the name; the letters are the 2025 name)
	var a := OUT[22]
	var b := OUT[23]
	var n := _out_n(a, b)
	var d := (b - a).normalized()
	_box(a + d * 14.0 + n * 0.5, 0.0, POD + 2.2, 12.0, 0.8, n, PRECAST)
	lm.sign("ROCKET ARENA", _v3(a + d * 14.0 + n * 1.45, 21.5), _yaw(n), 2.2, Color("#2b2622"))
	# the name over the south-east entrance, on the drum (verified place)
	var e0 := OUT[14]
	var e1 := OUT[15]
	var en := _out_n(e0, e1)
	lm.sign("ROCKET ARENA", _v3((e0 + e1) * 0.5 + en * 0.25, 21.0), _yaw(en), 2.0, Color("#2b2622"))
	_box((e0 + e1) * 0.5 + en * 2.4, 4.6, 4.95, 10.0, 2.4, en, 0x3a4047)
	var s0 := OUT[15]
	var s1 := OUT[16]
	var sn := _out_n(s0, s1)
	lm.sign("ROCKET ARENA", _v3(s0.lerp(s1, 0.3) + sn * 0.25, 21.0), _yaw(sn), 2.0, Color("#2b2622"))
	_box(s0.lerp(s1, 0.3) + sn * 2.4, 4.6, 4.95, 9.0, 2.4, sn, 0x3a4047)
	# blank banner panels where the real walls carry pictures of players (no reference for the plain colour)
	lm.label = 0
	for spec in [[OUT[15], OUT[16], 0.68, 9.0], [OUT[11], OUT[12], 0.5, 5.0], [OUT[20], OUT[21], 0.3, 9.0]]:
		var p: Vector2 = (spec[0] as Vector2).lerp(spec[1], spec[2])
		var pn := _out_n(spec[0], spec[1])
		_box(p + pn * 0.2, 8.5, 18.5, spec[3], 0.12, pn, WINE)
	# plant on the podium roof behind the glass hall (no reference for the individual boxes)
	for i in 5:
		var p := OUT[23].lerp(OUT[0], 0.3 + 0.12 * i) + SE * (24.0 + 3.0 * (i % 2))
		_box(p, POD, POD + 2.4, 3.5, 2.0, AX, 0xb9b7b0)
