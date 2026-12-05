extends RefCounted
## Huntington Bank Field: the Cleveland Browns' open-bowl football stadium on the lakefront (opened 1999 as Cleveland
## Browns Stadium, FirstEnergy Stadium 2013-2023, Huntington Bank Field since September 2024).
## Sources: research/downtown-2026-12-04-stadium.md
## Verified (photos viewed): the outline (OpenStreetMap 2305349) and the field's place and direction (OSM pitch); the
##   two tall sideline upper decks with white raking frames, grey sloped undersides and a white truss band and light
##   racks on the rim; the pale concrete and glass base with the taller name block in the middle of the south side;
##   the blue-green glass wall of the north side; orange seats; the open corners beside the south stand; the wide
##   scoreboards over both end stands, the east one backed by an orange box; the red stair across the south-east gap.
## Approximate: every height except the 52 m top (read off photos), the bowl's cross-section (lower bowl, club tier,
##   upper deck slopes), the frame spacing, the end stands' upper tiers, the west end's back, the banner panels on
##   the south wings (plain team-colour stripes: the real banners change and carry marks we do not copy), the brown
##   end zones and club seats, the name sign's lettering colour.
## No reference: the north-west and south-west corners up close, the roofs of the base building, service yards.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [2305349]

# OSM outline 2305349, world metres (x, z), clockwise from the middle of the north side.
const RING := [-2104.9, -481.5, -2079.6, -498.0, -2066.5, -505.0, -2052.0, -511.6, -2025.0, -522.0, -2010.1, -524.4,
	-1994.8, -523.7, -1980.2, -520.0, -1961.1, -511.2, -1964.0, -506.1, -1955.9, -501.0, -1937.2, -479.8,
	-1920.4, -455.4, -1905.6, -427.4, -1918.0, -421.3, -1914.8, -409.2, -1914.1, -397.8, -1915.4, -387.6,
	-1896.9, -382.0, -1901.8, -367.0, -1905.5, -360.3, -1909.6, -354.0, -1919.2, -342.7, -1930.0, -331.4,
	-1935.6, -326.7, -1937.4, -328.5, -1954.3, -315.0, -1978.8, -297.3, -2009.8, -280.0, -2008.9, -277.7,
	-2044.1, -263.3, -2059.9, -261.2, -2074.9, -262.1, -2074.4, -276.8, -2086.8, -279.9, -2098.5, -286.7,
	-2106.6, -293.1, -2115.4, -285.8, -2135.9, -309.6, -2152.4, -334.0, -2166.8, -360.2, -2170.1, -374.0,
	-2172.8, -373.4, -2173.0, -388.6, -2171.2, -403.5, -2166.6, -417.7, -2159.1, -430.5, -2128.2, -463.3]
const CX := -2032.4            # the field's centre (OSM pitch)
const CZ := -390.2
const YAW := 0.5919            # the field's long axis: 33.9 degrees north of east

const CONC := 0xd3d4d0         # pale concrete
const ROOF := 0x8e9193
const STEEL := 0xeceee9        # white-painted frames and trusses
const SOFFIT := 0x9da0a1       # underside of the upper decks
const SEAT := 0xe2581c         # orange seats
const SEAT_B := 0x55301d       # brown (club tier, end zones)
const DARK := 0x242c33         # suite glass, scoreboard faces
const TURF := 0x3d8a3b
const APRON := 0x2f6e35
const WHITE := 0xf1f1ec
const RED := 0xc5262c

const H_TOP := 48.5            # the upper decks' top row
const Y_UP0 := 22.5            # the upper decks' front row
const Y_LOW := 11.5            # top of the lower bowl
const Y_CLUB := 18.5           # top of the club tier

enum {SIDE, GAP, NCORNER, END}

var lm: LM
var U := Vector2(cos(YAW), -sin(YAW))     # along the field, towards the east end zone
var V := Vector2(sin(YAW), cos(YAW))      # across the field, towards the south (city) side
var ru: Array = []                        # the outline in field coordinates (u, v)


func w3(p: Vector2, y: float) -> Vector3:
	var q := Vector2(CX, CZ) + U * p.x + V * p.y
	return Vector3(q.x, y, q.y)


func w2(p: Vector2) -> Vector2:
	return Vector2(CX, CZ) + U * p.x + V * p.y


## A point of a rounded-rectangle ring (superellipse, half sizes a along the field, b across) at angle t.
func se(t: float, a: float, b: float, n := 3.0) -> Vector2:
	var c := cos(t)
	var s := sin(t)
	return Vector2(c, s) * pow(pow(absf(c) / a, n) + pow(absf(s) / b, n), -1.0 / n)


func r_field(t: float) -> Vector2: return se(t, 64.5, 35.0, 5.0)
func r_low(t: float) -> Vector2: return se(t, 95.0, 64.0)
func r_club(t: float) -> Vector2: return se(t, 104.0, 73.0)
func r_end(t: float) -> Vector2: return se(t, 113.0, 82.0)


## A quad facing `toward` (a direction), or both ways if `both`.
func fq(k, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: int, toward: Vector3, both := false) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO:
		n = (c - a).cross(d - a).normalized()
	if n.dot(toward) < 0.0:
		n = -n
	k.add_quad(a, b, c, d, col, 0.0, 0.0, n)
	if both:
		k.add_quad(a, b, c, d, col, 0.0, 0.0, -n)


## A filled polygon (fan), seen from both sides.
func fan(k, pts: Array, col: int) -> void:
	for i in range(1, pts.size() - 1):
		k.add_tri(pts[0], pts[i], pts[i + 1], col)
		k.add_tri(pts[0], pts[i + 1], pts[i], col)


## A box beam from p0 to p1, half sizes hy (in the vertical plane) and hz (sideways).
func beam(k, p0: Vector3, p1: Vector3, hy: float, hz: float, col: int) -> void:
	var x := (p1 - p0).normalized()
	var z := Vector3.UP.cross(x)
	if z.length() < 0.01:
		z = Vector3(1, 0, 0)
	z = z.normalized()
	var y := z.cross(x).normalized()
	k.add_box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1) * 0.5, hy, hz), col, Basis(x, y, z))


func sect(t: float) -> int:
	var d := fposmod(rad_to_deg(t) + 180.0, 360.0) - 180.0
	if (d > 37.37 and d < 142.26) or (d > -140.6 and d < -40.35):
		return SIDE
	if (d > 17.57 and d <= 37.37) or (d >= 142.26 and d < 162.4):
		return GAP
	if (d >= -40.35 and d < -25.5) or (d > -152.85 and d <= -140.6):
		return NCORNER
	return END


## The base building's height along outline edge e (from corner e to e + 1).
func h_edge(e: int) -> float:
	if e >= 25 and e <= 27: return 22.5          # the name block, middle of the south side
	if e >= 17 and e <= 32: return 21.0          # south wings
	if (e >= 14 and e <= 16) or (e >= 33 and e <= 35): return 8.0     # the open south corners
	if e >= 8 and e <= 13: return 24.0           # east end
	if e >= 36 and e <= 41: return 24.0          # west end
	return 22.0                                  # north side


func line(from: int, to: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i := from
	while true:
		out.append(w2(ru[i]))
		if i == to:
			break
		i = (i + 1) % ru.size()
	return out


func build(lm_: LM) -> void:
	lm = lm_
	for i in range(0, RING.size(), 2):
		var d := Vector2(RING[i] - CX, RING[i + 1] - CZ)
		ru.append(Vector2(d.dot(U), d.dot(V)))
	_walls()
	_bowl()
	_field()
	_scoreboards()
	_south_front()


func _walls() -> void:
	var no_roof := {"open": true, "roof": -1}
	# South: the name block (tall glass between piers, a blank band for the name) and the two glazed wings.
	lm.label = 2
	lm.wall(line(25, 28), 0.0, 4.4, "concrete", 0xc9cbc8, {"open": true, "roof": -1, "floor_h": 4.4, "bay": 8.7, "glass": 0.5, "parapet": false})
	lm.wall(line(25, 28), 4.4, 17.0, "curtain", 0x587886, {"open": true, "roof": -1, "floor_h": 4.2, "bay": 2.9, "glass": 0.92, "parapet": false})
	lm.wall(line(25, 28), 17.0, 22.5, "shed", 0xd6d8d5, no_roof)
	for seg in [[17, 25], [28, 33]]:
		lm.wall(line(seg[0], seg[1]), 0.0, 4.6, "concrete", 0xc3c5c2, {"open": true, "roof": -1, "glass": 0.0, "parapet": false})
		lm.wall(line(seg[0], seg[1]), 4.6, 18.0, "curtain", 0x6a9aa6, {"open": true, "roof": -1, "floor_h": 4.45, "bay": 2.4, "glass": 0.9, "parapet": false})
		lm.wall(line(seg[0], seg[1]), 18.0, 21.0, "shed", 0xd0d2cf, no_roof)
	# North: a blue-green glass wall between a concrete base and a concrete top band.
	lm.wall(line(42, 8), 0.0, 4.2, "concrete", 0xc3c5c2, {"open": true, "roof": -1, "glass": 0.0, "parapet": false})
	lm.wall(line(42, 8), 4.2, 19.0, "curtain", 0x6fa3ad, {"open": true, "roof": -1, "floor_h": 3.7, "bay": 2.4, "glass": 0.9, "parapet": false})
	lm.wall(line(42, 8), 19.0, 22.0, "shed", 0xd0d2cf, no_roof)
	# The end buildings (grey panels) and the low walls across the open south corners.
	lm.label = 1
	for seg in [[8, 14], [36, 42]]:
		lm.wall(line(seg[0], seg[1]), 0.0, 5.0, "concrete", 0xb9bbb9, {"open": true, "roof": -1, "glass": 0.0, "parapet": false})
		lm.wall(line(seg[0], seg[1]), 5.0, 24.0, "panel", 0xb4b8bb, {"open": true, "roof": -1, "floor_h": 4.75, "bay": 5.0, "glass": 0.3})
	for seg in [[14, 17], [33, 36]]:
		lm.wall(line(seg[0], seg[1]), 0.0, 8.0, "concrete", 0xc6c8c5, {"open": true, "roof": -1, "glass": 0.0})
	# Concrete piers in front of the north glass, one per outline corner and between.
	var P := lm.prop
	var i := 42
	while i != 8:
		var a: Vector2 = ru[i]
		var b: Vector2 = ru[(i + 1) % ru.size()]
		var m := maxi(1, int(round(a.distance_to(b) / 14.0)))
		for j in m:
			var p := a.lerp(b, float(j) / m)
			var o := p + p.normalized() * 0.35
			var rad := w3(p.normalized(), 0.0) - w3(Vector2.ZERO, 0.0)
			P.add_box(w3(o, 11.0), Vector3(0.7, 11.0, 0.8), CONC, Basis(rad, Vector3.UP, rad.cross(Vector3.UP)))
		i = (i + 1) % ru.size()


func _bowl() -> void:
	var P := lm.prop
	# Sample the outline: every corner and points between, each with its angle about the field's centre.
	var pu: Array = []
	var th: Array = []
	var pe: Array = []
	var last := -10.0
	for e in ru.size():
		var a: Vector2 = ru[e]
		var b: Vector2 = ru[(e + 1) % ru.size()]
		var m := maxi(1, int(ceil(a.distance_to(b) / 11.0)))
		for j in m:
			var p := a.lerp(b, float(j) / m)
			var t := atan2(p.y, p.x)
			while t < last - PI:
				t += TAU
			t = maxf(t, last + 0.0004)
			last = t
			pu.append(p)
			th.append(t)
			pe.append(e)
	var n := pu.size()
	var centre := w3(Vector2.ZERO, 0.0)
	var prev := sect((th[n - 1] + th[0] + TAU) * 0.5)
	var run := 0.0
	for i in n:
		var j := (i + 1) % n
		var ta: float = th[i]
		var tb: float = th[j] + (TAU if j == 0 else 0.0)
		var kind := sect((ta + tb) * 0.5)
		var nxt := sect((tb + th[(j + 1) % n] + (TAU if (j + 1) % n <= j else 0.0)) * 0.5) if j != 0 else sect((th[0] + th[1]) * 0.5)
		var oa: Vector2 = pu[i]
		var ob: Vector2 = pu[j]
		var h := h_edge(pe[i])
		var fa := r_field(ta)
		var fb := r_field(tb)
		var la := r_low(ta)
		var lb := r_low(tb)
		var ka := r_club(ta)
		var kb := r_club(tb)
		var mid := w3((la + lb) * 0.5, 0.0)
		var inward := (centre - mid).normalized()
		# The field wall and the lower bowl, all the way round.
		lm.flat.add_tri(w3(Vector2.ZERO, 0.05), w3(fa, 0.05), w3(fb, 0.05), APRON, 0.0, 0.0, Vector3.UP)
		fq(P, w3(fa, 0.0), w3(fb, 0.0), w3(fb, 1.4), w3(fa, 1.4), SEAT_B, inward)
		fq(P, w3(fa, 1.4), w3(fb, 1.4), w3(lb, Y_LOW), w3(la, Y_LOW), SEAT, Vector3.UP)
		if kind == GAP:
			fq(P, w3(la, Y_LOW), w3(lb, Y_LOW), w3(lb, Y_LOW + 1.1), w3(la, Y_LOW + 1.1), CONC, inward)
			fq(P, w3(la, h), w3(lb, h), w3(lb, Y_LOW + 1.1), w3(la, Y_LOW + 1.1), CONC, -inward)
			fq(P, w3(oa, h), w3(ob, h), w3(lb, h), w3(la, h), ROOF, Vector3.UP)
		elif kind == END:
			var ea := r_end(ta)
			var eb := r_end(tb)
			fq(P, w3(la, Y_LOW), w3(lb, Y_LOW), w3(lb, 15.0), w3(la, 15.0), DARK, inward)
			fq(P, w3(la, 15.0), w3(lb, 15.0), w3(eb, 26.0), w3(ea, 26.0), SEAT, Vector3.UP)
			fq(P, w3(ea, 26.0), w3(eb, 26.0), w3(eb, 27.2), w3(ea, 27.2), CONC, inward)
			fq(P, w3(ea, h), w3(eb, h), w3(eb, 27.2), w3(ea, 27.2), CONC, -inward)
			fq(P, w3(oa, h), w3(ob, h), w3(eb, h), w3(ea, h), ROOF, Vector3.UP)
		else:
			var top := Y_UP0 if kind == SIDE else h + 1.2
			fq(P, w3(la, Y_LOW), w3(lb, Y_LOW), w3(lb, 14.0), w3(la, 14.0), DARK, inward)
			fq(P, w3(la, 14.0), w3(lb, 14.0), w3(kb, Y_CLUB), w3(ka, Y_CLUB), SEAT_B, Vector3.UP)
			fq(P, w3(ka, Y_CLUB), w3(kb, Y_CLUB), w3(kb, top), w3(ka, top), DARK if kind == SIDE else CONC, inward)
			fq(P, w3(ka, h), w3(kb, h), w3(kb, top), w3(ka, top), CONC, -inward)
			fq(P, w3(oa, h), w3(ob, h), w3(kb, h), w3(ka, h), ROOF, Vector3.UP)
		if kind == SIDE:
			# The upper deck: seats on top, the grey underside the street sees, the white rim band and light racks.
			var ra := oa + oa.normalized() * 1.5
			var rb := ob + ob.normalized() * 1.5
			fq(P, w3(ka, Y_UP0), w3(kb, Y_UP0), w3(rb, H_TOP), w3(ra, H_TOP), SEAT, Vector3.UP)
			fq(P, w3(ka, Y_UP0 - 2.0), w3(kb, Y_UP0 - 2.0), w3(rb, H_TOP - 3.0), w3(ra, H_TOP - 3.0), SOFFIT, Vector3.DOWN, true)
			fq(P, w3(ka, Y_UP0 - 2.0), w3(kb, Y_UP0 - 2.0), w3(kb, Y_UP0 + 0.9), w3(ka, Y_UP0 + 0.9), WHITE, inward)
			fq(P, w3(ra, H_TOP - 3.0), w3(rb, H_TOP - 3.0), w3(rb, H_TOP + 1.0), w3(ra, H_TOP + 1.0), STEEL, -inward, true)
			fq(P, w3(ra, H_TOP + 1.6), w3(rb, H_TOP + 1.6), w3(rb, H_TOP + 3.0), w3(ra, H_TOP + 3.0), 0x9a9ea1, -inward, true)
			# An aisle band half way up the deck, as the real deck's cross-walk reads from afar.
			var a1 := ka.lerp(ra, 0.42)
			var b1 := kb.lerp(rb, 0.42)
			var a2 := ka.lerp(ra, 0.46)
			var b2 := kb.lerp(rb, 0.46)
			var y1 := lerpf(Y_UP0, H_TOP, 0.42) + 0.06
			var y2 := lerpf(Y_UP0, H_TOP, 0.46) + 0.06
			fq(P, w3(a1, y1), w3(b1, y1), w3(b2, y2), w3(a2, y2), 0xb9b7b0, Vector3.UP)
			if prev != SIDE:
				_frame(ta, oa, h, true)
				run = 0.0
			run += oa.distance_to(ob)
			if nxt != SIDE:
				_frame(tb, ob, h, true)
			elif run >= 13.5:
				_frame(tb, ob, h, false)
				run = 0.0
		prev = kind
	# The walls that close the bowl where it steps down at the open south corners and at the end stands.
	_step(17, 18, SIDE)
	_step(14, 13, END)
	_step(33, 32, SIDE)
	_step(36, 37, END)
	for c in [8, 42]:
		var p: Vector2 = ru[c]
		var t := atan2(p.y, p.x)
		fan(P, [w3(r_low(t), Y_LOW), w3(p, 22.0), w3(p, 24.0), w3(r_end(t), 27.2), w3(r_low(t), 15.0)], CONC)


## One raking frame of an upper deck at angle t: the sloped white beam under the deck, its column and strut.
func _frame(t: float, po: Vector2, h: float, end: bool) -> void:
	var P := lm.prop
	var k := r_club(t)
	var r := po + po.normalized() * 1.5
	beam(P, w3(k, Y_UP0 - 3.3), w3(r, H_TOP - 4.3), 1.3, 0.6, STEEL)
	var q := k.lerp(r, 0.72)
	var yq := lerpf(Y_UP0 - 3.3, H_TOP - 4.3, 0.72)
	beam(P, w3(q, h), w3(q, yq), 0.7, 0.7, STEEL)
	beam(P, w3(q, h + 6.0), w3(k.lerp(r, 0.97), H_TOP - 5.6), 0.5, 0.45, STEEL)
	beam(P, w3(q, h + 6.0), w3(k.lerp(r, 0.45), lerpf(Y_UP0 - 3.3, H_TOP - 4.3, 0.45)), 0.5, 0.45, STEEL)
	if end:
		fan(P, [w3(k, Y_UP0 - 2.0), w3(k, Y_UP0 + 0.9), w3(r, H_TOP + 1.0), w3(r, H_TOP - 3.0)], STEEL)


## The radial wall where a tall part of the bowl ends beside an open corner: inner outline corner c_in (on the
## corner's low wall), the tall part's outline corner c_out (same ray), and which kind the tall part is.
func _step(c_in: int, c_out: int, kind: int) -> void:
	var po: Vector2 = ru[c_out]
	var pi: Vector2 = ru[c_in]
	var t := atan2(po.y, po.x)
	var l := r_low(t)
	var h := h_edge(c_out if kind == END and c_out < c_in else (c_out if kind == SIDE and c_out > c_in else c_out - 1))
	if kind == SIDE:
		h = 21.0
		fan(lm.prop, [w3(l, 8.0), w3(pi, 8.0), w3(pi, h), w3(r_club(t), h), w3(r_club(t), Y_UP0), w3(r_club(t), Y_CLUB), w3(l, 14.0)], CONC)
	else:
		h = 24.0
		fan(lm.prop, [w3(l, 8.0), w3(pi, 8.0), w3(pi, h), w3(r_end(t), h), w3(r_end(t), 27.2), w3(r_end(t), 26.0), w3(l, 15.0)], CONC)


func _field() -> void:
	var F := lm.flat
	var hl := 54.86          # half of 120 yards
	var hw := 24.38          # half of 53.3 yards
	var up := Vector3.UP
	F.add_quad(w3(Vector2(-hl, -hw), 0.07), w3(Vector2(hl, -hw), 0.07), w3(Vector2(hl, hw), 0.07), w3(Vector2(-hl, hw), 0.07), TURF, 0.0, 0.0, up)
	for s in [-1.0, 1.0]:                       # end zones
		var x0: float = s * 45.72
		var x1: float = s * hl
		F.add_quad(w3(Vector2(x0, -hw), 0.09), w3(Vector2(x1, -hw), 0.09), w3(Vector2(x1, hw), 0.09), w3(Vector2(x0, hw), 0.09), SEAT_B, 0.0, 0.0, up)
	for i in range(-5, 6):                      # goal lines and every ten yards
		var x := i * 9.144
		F.add_quad(w3(Vector2(x - 0.16, -hw), 0.11), w3(Vector2(x + 0.16, -hw), 0.11), w3(Vector2(x + 0.16, hw), 0.11), w3(Vector2(x - 0.16, hw), 0.11), WHITE, 0.0, 0.0, up)
	for s in [-1.0, 1.0]:                       # side lines and end lines (the white border)
		var z0: float = s * hw
		var z1: float = s * (hw + 1.2)
		F.add_quad(w3(Vector2(-hl - 1.2, z0), 0.11), w3(Vector2(hl + 1.2, z0), 0.11), w3(Vector2(hl + 1.2, z1), 0.11), w3(Vector2(-hl - 1.2, z1), 0.11), WHITE, 0.0, 0.0, up)
		var e0: float = s * hl
		var e1: float = s * (hl + 1.2)
		F.add_quad(w3(Vector2(e0, -hw), 0.11), w3(Vector2(e1, -hw), 0.11), w3(Vector2(e1, hw), 0.11), w3(Vector2(e0, hw), 0.11), WHITE, 0.0, 0.0, up)
		# goal posts (yellow)
		var g: float = s * (hl + 0.6)
		lm.prop.add_cyl(w3(Vector2(g + s * 1.6, 0.0), 0.0), w3(Vector2(g, 0.0), 3.05), 0.12, 0.12, 0xe8c531, 6)
		beam(lm.prop, w3(Vector2(g, -2.82), 3.05), w3(Vector2(g, 2.82), 3.05), 0.1, 0.1, 0xe8c531)
		for z in [-2.82, 2.82]:
			lm.prop.add_cyl(w3(Vector2(g, z), 3.05), w3(Vector2(g, z), 12.0), 0.08, 0.08, 0xe8c531, 6)


func _scoreboards() -> void:
	var P := lm.prop
	var bx := Basis(Vector3(U.x, 0, U.y), Vector3.UP, Vector3(V.x, 0, V.y))
	for s in [-1.0, 1.0]:
		var back: int = 0xdc5a25 if s > 0.0 else 0xd4d6d3       # east: an orange box behind the board; west: pale
		P.add_box(w3(Vector2(s * 114.5, 0.0), 35.5), Vector3(1.2, 7.5, 36.0), DARK, bx)                  # the board
		P.add_box(w3(Vector2(s * 113.1, 0.0), 35.5), Vector3(0.3, 8.1, 36.8), 0x3a3f44, bx)             # its frame
		P.add_box(w3(Vector2(s * 119.5, 0.0), 32.0), Vector3(3.8, 7.5, 30.0), back, bx)
		P.add_box(w3(Vector2(s * 118.5, 0.0), 43.4), Vector3(5.2, 0.5, 36.8), back, bx)                 # its roof
		for z in [-30.0, -10.0, 10.0, 30.0]:
			P.add_box(w3(Vector2(s * 115.0, z), 26.0), Vector3(0.6, 2.0, 0.6), 0x3a3f44, bx)


func _south_front() -> void:
	var P := lm.prop
	var out := Vector3(V.x, 0, V.y)             # the south side's outward direction
	var along := Vector3(U.x, 0, U.y)
	var bx := Basis(along, Vector3.UP, out)
	# The name, plain text on the blank band of the middle block.
	lm.sign("HUNTINGTON BANK FIELD", w3(Vector2(0.0, 107.6), 19.7), YAW, 3.7, Color("#1c2b3a"))
	# Piers of the name block, in front of its glass.
	for i in range(0, 11):
		var u := -43.0 + i * 8.7
		var v: float = 104.2 + 2.8 * (1.0 - absf(u) / 44.0) + 0.45
		P.add_box(w3(Vector2(u, v), 8.5), Vector3(0.55, 8.5, 0.6), CONC, bx)
	# Banner panels on the wings: brown with an orange band between white bands (no marks).
	for wing in [[23, 22], [22, 21], [29, 30]]:
		var a: Vector2 = ru[wing[0]]
		var b: Vector2 = ru[wing[1]]
		var dirv := (b - a).normalized()
		var nrm := Vector2(-dirv.y, dirv.x)
		if nrm.dot(a) < 0.0:
			nrm = -nrm
		var bb := Basis(w3(dirv, 0.0) - w3(Vector2.ZERO, 0.0), Vector3.UP, w3(nrm, 0.0) - w3(Vector2.ZERO, 0.0))
		var cnt := 3 if a.distance_to(b) > 30.0 else 1
		for j in cnt:
			var p := a.lerp(b, (j + 0.5) / cnt) + nrm * 0.25
			P.add_box(w3(p, 11.3), Vector3(3.2, 6.4, 0.12), 0x3a2a26, bb)
			P.add_box(w3(p + nrm * 0.08, 11.3), Vector3(3.2, 1.0, 0.12), SEAT, bb)
			P.add_box(w3(p + nrm * 0.08, 13.2), Vector3(3.2, 0.9, 0.12), WHITE, bb)
			P.add_box(w3(p + nrm * 0.08, 9.4), Vector3(3.2, 0.9, 0.12), WHITE, bb)
	# The long red stair that crosses the open south-east corner, from the south stand's concourse down to the east.
	var top := Vector2(101.0, 76.0)
	var bot := Vector2(119.0, 45.0)
	beam(P, w3(top, 19.5), w3(bot, 4.0), 0.9, 2.2, RED)
	for f in [0.3, 0.62]:
		var q := top.lerp(bot, f)
		beam(P, w3(q, 0.0), w3(q, lerpf(19.5, 4.0, f) - 0.6), 0.5, 0.5, RED)
