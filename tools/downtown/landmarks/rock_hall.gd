extends RefCounted
## Rock and Roll Hall of Fame (I. M. Pei, 1995) and its 2026 expansion wing (Practice for Architecture and Urbanism,
## opened 22 November 2026), North Coast Harbor, Cleveland. Sources: research/downtown-2026-12-04-rock_hall.md
##
## Verified (photos named in the research file): the white panelled tower with one dark square opening at the top of
##   each face; the glass "tent" as two sloped glass planes leaning on the tower's east face (the big front triangle
##   with its apex at the tower's south-east corner, and a lower second plane behind it on the north side) with
##   vertical glass side walls; the white frame and square mullion grid; the theatre drum (a wide ring under a
##   narrower cylinder) on one round column south-west of the tower with its bridge to the tower; the white box wing
##   cantilevered north of the tower; the dark entrance band at the foot of the tent; the brick-paved plaza with the
##   round lawn; the plaza sign, which since autumn 2026 is white letters reading ROCK & ROLL HALL OF FAME (the red
##   LONG LIVE ROCK letters were replaced); the expansion as a low triangular wedge with a thick grey fascia whose
##   roof rises from the tent's south corner to a high overhanging far edge, glass walls to the plaza and to the
##   harbour, a tapering concrete drum (the concert hall) at the west corner and a dark granite drum (offices) at
##   the south corner; timber soffit.
## Approximate: every footprint is the OpenStreetMap ring (way 10703171 parts, way 1534054693); heights are scaled
##   off photos against the published 162 ft (49 m) tower: tent apex 39 m, second plane 33 m, drum 16 to 29.5 m on
##   a 13.5 m column, wing 16 to 29 m, wedge roof 6.5 m at the tent to 14 to 15.5 m at the far edge (OSM says 20 m);
##   the mullion spacing (3 m, counted off the 2024 front photo); the positions and radii of the two drums under the
##   wedge; the plaza outline; the sign's exact place and length. The real site drops about 6 m from the plaza to
##   the harbour walk; the game is flat, so the concrete lower storey seen from the harbour is left out.
## No reference: the inside of the tent (a dark backing with a faint night glow stands in for the atrium); the
##   wedge's roof surface colour; the west face of the tower in detail.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [10703171, 1534054693]

const WHITE := 0xe9e8e2          # the white metal panels
const WHITE_SH := 0xd9d8d2
const FRAME := 0xf2f1ec          # tent frame and mullions
const DARK := 0x202327           # openings, entrance band
const INNER := 0x0d1026          # dark backing behind the tent glass (the glass reads blue-violet by day)
const CONC := 0xbdb6a8           # concrete column, concert drum
const GRANITE := 0x303135        # office drum
const FASCIA := 0x8a837a         # weathered grey fascia of the wedge
const ROOF := 0x54575a
const WOOD := 0x9b7748           # glue-laminated fir soffit
const PAVE := 0xcdb39d           # plaza brick pavers
const GLOW := 0.22

# Tower corners (OSM part 1534393250): south-west, south-east, north-east, north-west.
const P0 := Vector2(-1720.6, -665.7)
const P1 := Vector2(-1701.3, -662.7)
const P2 := Vector2(-1698.0, -679.9)
const P3 := Vector2(-1717.2, -683.2)
# Tent base line on the plaza: south corner, north corner (OSM part 381414589).
const T1 := Vector2(-1672.2, -618.9)
const T2 := Vector2(-1656.7, -705.7)
const H_TOWER := 49.0
const H_APEX := 39.0
const H_TENT2 := 33.0
# Expansion wedge (OSM way 1534054693): A at the tent's south corner, B west (harbour side), C south (street side).
const WA := Vector2(-1672.2, -618.9)
const WB := Vector2(-1734.8, -589.1)
const WC := Vector2(-1699.1, -562.8)
const HA := 6.5
const HB := 14.0
const HC := 15.5
const SLAB := 2.6

var _lm: LM


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Height of the wedge's roof plane (top surface) over the point p.
func _roof(p: Vector2) -> float:
	var v0 := WB - WA
	var v1 := WC - WA
	var v2 := p - WA
	var den := v0.x * v1.y - v1.x * v0.y
	var b := (v2.x * v1.y - v1.x * v2.y) / den
	var c := (v0.x * v2.y - v2.x * v0.y) / den
	return HA + (HB - HA) * b + (HC - HA) * c


## Mullion lines on a flat convex polygon: two families of parallel strips (along d1 and along d2, both in the
## plane), `step` apart, `w` wide, set `back` metres behind the plane (against the outward normal nrm).
func _grid(poly: Array, d1: Vector3, d2: Vector3, step: float, w: float, nrm: Vector3, colour: int, back := 0.3) -> void:
	for fam in 2:
		var d: Vector3 = (d1 if fam == 0 else d2).normalized()
		var e: Vector3 = nrm.cross(d).normalized()
		var lo := INF
		var hi := -INF
		for p in poly:
			lo = minf(lo, (p as Vector3).dot(e))
			hi = maxf(hi, (p as Vector3).dot(e))
		var c := (floorf(lo / step) + 1.0) * step
		while c < hi - 0.05:
			var tmin := INF
			var tmax := -INF
			var pa := Vector3.ZERO
			var pb := Vector3.ZERO
			for i in poly.size():
				var a: Vector3 = poly[i]
				var b: Vector3 = poly[(i + 1) % poly.size()]
				var ea := a.dot(e) - c
				var eb := b.dot(e) - c
				if (ea < 0.0) == (eb < 0.0) or is_equal_approx(ea, eb):
					continue
				var x := a.lerp(b, ea / (ea - eb))
				var t := x.dot(d)
				if t < tmin:
					tmin = t; pa = x
				if t > tmax:
					tmax = t; pb = x
			if tmax - tmin > 0.3:
				var o := -nrm * back
				var s := e * w * 0.5
				_lm.prop.add_quad(pa - s + o, pb - s + o, pb + s + o, pa + s + o, colour, 0.0, 0.0, nrm)
			c += step


## One glazed flat face of the tent: the pane, its mullion grid and a dark backing behind them.
func _pane(poly: Array, d1: Vector3, d2: Vector3, nrm: Vector3) -> void:
	for i in range(1, poly.size() - 1):
		_lm.glass.add_tri(poly[0], poly[i], poly[i + 1], 0x9fc4d8)
		_lm.prop.add_tri(poly[0] - nrm * 0.7, poly[i] - nrm * 0.7, poly[i + 1] - nrm * 0.7, INNER, GLOW, 1.0, nrm)
	_grid(poly, d1, d2, 3.0, 0.2, nrm, FRAME)


func _tube(a: Vector3, b: Vector3, r: float, colour: int) -> void:
	_lm.prop.add_cyl(a, b, r, r, colour, 5, 0.0, 0.0, false)


## A wall along p -> q whose top follows the underside of the wedge roof (outside is on the left of p -> q).
func _under_roof_wall(p: Vector2, q: Vector2, n: int, family: String, colour: int, opts: Dictionary, base := 4.5) -> void:
	var o := opts.duplicate()
	o["open"] = true
	o["roof"] = -1
	var lower := o.duplicate()
	lower["parapet"] = false
	lower["floor_h"] = base
	_lm.wall(PackedVector2Array([p, q]), 0.0, base, family, colour, lower)
	var d := q - p
	var nrm := Vector3(d.y, 0.0, -d.x).normalized()
	for i in n:
		var a := p.lerp(q, float(i) / n)
		var b := p.lerp(q, float(i + 1) / n)
		var ha := _roof(a) - SLAB + 0.05
		var hb := _roof(b) - SLAB + 0.05
		var top := minf(ha, hb)
		if top > base + 0.2:
			var up := o.duplicate()
			up["floor_h"] = 100.0
			up["parapet"] = false
			_lm.wall(PackedVector2Array([a, b]), base, top, family, colour, up)
		top = maxf(top, base)
		if ha > hb:
			_lm.prop.add_tri(_v(a, top), _v(b, top), _v(a, ha), DARK, 0.0, 1.0, nrm)
		else:
			_lm.prop.add_tri(_v(a, top), _v(b, top), _v(b, hb), DARK, 0.0, 1.0, nrm)


## Panel joint lines on the flat faces of a white box (the real panels are about 1.5 m; drawn every 3.2 m).
func _joints(ring: PackedVector2Array, y0: float, y1: float) -> void:
	var mid := Vector2.ZERO
	for p in ring:
		mid += p / ring.size()
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		if a.distance_to(b) < 4.0:
			continue
		var d := (b - a).normalized()
		var out := Vector2(d.y, -d.x)
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		_grid([_v(a, y0), _v(b, y0), _v(b, y1), _v(a, y1)], Vector3(d.x, 0, d.y), Vector3.UP, 3.2, 0.1, Vector3(out.x, 0, out.y), 0xc3c3bd, -0.05)


func build(lm: LM) -> void:
	_lm = lm
	_pei()
	_tent()
	_wedge()
	_plaza()


func _pei() -> void:
	var lm := _lm
	lm.label = 2
	var tower := PackedVector2Array([P0, P1, P2, P3])
	lm.wall(tower, 0.0, H_TOWER, "panel", WHITE, {"glass": 0.0, "roof": 0x4a4c4f})
	_joints(tower, 0.0, H_TOWER)
	# One dark square opening at the top of each face, at the left end as seen from outside (a pinwheel).
	var c := [P0, P1, P2, P3]
	var mid := (P0 + P2) * 0.5
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var d := (b - a).normalized()
		var out := Vector2(d.y, -d.x)
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		var m := a + d * 4.2 + out * 0.06
		lm.prop.add_box(Vector3(m.x, H_TOWER - 6.0, m.y), Vector3(1.9, 1.9, 0.08), DARK, Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(out.x, 0, out.y)), 0.0, 1.0)
	# West face: the tall dark slot near its north end and a block of windows near its south end.
	var wd := (P0 - P3).normalized()
	var wout := Vector2(wd.y, -wd.x)
	if wout.dot((P3 + P0) * 0.5 - mid) < 0.0:
		wout = -wout
	var wb := Basis(Vector3(wd.x, 0, wd.y), Vector3.UP, Vector3(wout.x, 0, wout.y))
	var wm := P3 + wd * 5.0 + wout * 0.06
	lm.prop.add_box(Vector3(wm.x, 19.5, wm.y), Vector3(0.7, 8.5, 0.08), DARK, wb, 0.0, 1.0)
	wm = P0 - wd * 3.6 + wout * 0.06
	lm.prop.add_box(Vector3(wm.x, 24.5, wm.y), Vector3(1.3, 2.6, 0.08), DARK, wb, 0.0, 1.0)

	# The cantilevered box wing north of the tower (OSM part 1535041638).
	var wing := PackedVector2Array([Vector2(-1720.1, -698.2), Vector2(-1701.7, -705.8), Vector2(-1693.2, -682.9), Vector2(-1698.0, -679.9), Vector2(-1717.2, -683.2)])
	lm.wall(wing, 16.0, 29.0, "panel", WHITE, {"glass": 0.0, "floor": true, "roof": 0xdcdad3})
	_joints(wing, 16.0, 29.0)
	# The lower block the wing hangs over (set back from the wing's north end).
	lm.label = 1
	var pod := PackedVector2Array([Vector2(-1718.2, -690.0), Vector2(-1699.6, -697.2), Vector2(-1694.6, -683.6), Vector2(-1698.0, -679.9), Vector2(-1717.2, -683.2)])
	lm.wall(pod, 0.0, 13.5, "panel", WHITE_SH, {"glass": 0.0, "roof": 0xcfcdc6})
	lm.label = 2

	# The theatre drum on its column (OSM part 1534631765), and its bridge to the tower.
	var dc := Vector2(-1706.2, -634.0)
	lm.prop.add_cyl(_v(dc, 0.0), _v(dc, 13.6), 2.3, 2.3, CONC, 14)
	lm.prop.add_cyl(_v(dc, 13.5), _v(dc, 16.0), 8.6, 8.6, WHITE_SH, 24)
	lm.wall(lm.circle(dc.x, dc.y, 11.6, 28), 16.0, 21.5, "panel", WHITE, {"glass": 0.0, "floor": true, "roof": 0xdcdad3})
	lm.wall(lm.circle(dc.x - 0.3, dc.y - 1.8, 9.4, 24), 21.5, 29.5, "panel", WHITE, {"glass": 0.0, "roof": 0xdcdad3})
	var br := PackedVector2Array([Vector2(-1712.6, -644.0), Vector2(-1704.4, -644.6), Vector2(-1705.4, -663.4), Vector2(-1713.6, -664.6)])
	lm.wall(br, 16.0, 21.5, "panel", WHITE, {"glass": 0.0, "floor": true, "roof": 0xdcdad3})


func _tent() -> void:
	var lm := _lm
	lm.label = 2
	var u := (T2 - T1).normalized()                 # along the base line, south to north
	var n_in := Vector2(u.y, -u.x)                  # towards the tower (west)
	var u3 := Vector3(u.x, 0.0, u.y)
	var x_main := T1 + u * 77.0                     # where the big front triangle's north edge meets the ground
	var apex := _v(P1, H_APEX)
	var a2 := _v(P1, H_TENT2)
	var b2 := _v(P2, H_TENT2)
	var t1 := _v(T1, 0.0)
	var t2 := _v(T2, 0.0)
	var xm := _v(x_main, 0.0)
	# Front triangle.
	var up1 := (Vector3(n_in.x, 0.0, n_in.y) * 36.2 + Vector3.UP * H_APEX).normalized()
	var n1 := up1.cross(u3).normalized()
	if n1.y < 0.0:
		n1 = -n1
	_pane([t1, xm, apex], u3, up1, n1)
	# Second, lower plane behind it on the north side (only the part north of the front triangle shows).
	var up2 := (Vector3(n_in.x, 0.0, n_in.y) * 36.2 + Vector3.UP * H_TENT2).normalized()
	var n2 := up2.cross(u3).normalized()
	if n2.y < 0.0:
		n2 = -n2
	_pane([xm, t2, b2, a2], u3, up2, n2)
	# The white edge beam where the front triangle stands above the second plane.
	lm.prop.add_tri(xm, apex, a2, FRAME, 0.0, 0.0, u3)
	# Vertical glass side walls: south-west (towards the drum) and north.
	var s_dir := (Vector3(P1.x, 0, P1.y) - t1).normalized()
	var s_n := s_dir.cross(Vector3.UP).normalized()
	if s_n.dot(Vector3(u.x, 0, u.y)) > 0.0:
		s_n = -s_n
	_pane([t1, _v(P1, 0.0), apex], s_dir, Vector3.UP, s_n)
	var n_dir := (Vector3(P2.x, 0, P2.y) - t2).normalized()
	var n_n := n_dir.cross(Vector3.UP).normalized()
	if n_n.dot(Vector3(u.x, 0, u.y)) < 0.0:
		n_n = -n_n
	_pane([t2, _v(P2, 0.0), b2], n_dir, Vector3.UP, n_n)
	# Frame tubes on the edges, and the big inner triangle of trusses on the front face.
	for e in [[t1, apex], [xm, apex], [t2, b2], [a2, b2], [t1 + Vector3.UP * 0.4, t2 + Vector3.UP * 0.4]]:
		_tube(e[0], e[1], 0.45, FRAME)
	var m := [(t1 + xm) * 0.5 - n1 * 0.3, (xm + apex) * 0.5 - n1 * 0.3, (apex + t1) * 0.5 - n1 * 0.3]
	for i in 3:
		_tube(m[i], m[(i + 1) % 3], 0.3, FRAME)
	# The entrance: a dark band cut into the foot of the front triangle, with the name over the doors.
	var ec := T1 + u * 38.5 + n_in * 1.6
	var eb := Basis(u3, Vector3.UP, Vector3(-n_in.x, 0.0, -n_in.y))
	lm.prop.add_box(Vector3(ec.x, 2.2, ec.y), Vector3(13.0, 2.2, 2.4), DARK, eb, 0.0, 1.0)
	lm.prop.add_box(Vector3(ec.x, 4.6, ec.y) - Vector3(n_in.x, 0, n_in.y) * 1.0, Vector3(14.0, 0.25, 3.2), 0x17181a, eb, 0.0, 1.0)
	var yaw := atan2(-n_in.x, -n_in.y)
	var sp := T1 + u * 38.5 - n_in * 2.5
	lm.sign("ROCK & ROLL HALL OF FAME", Vector3(sp.x, 3.75, sp.y), yaw, 0.9, Color("#e23a36"))
	for k in [-1.0, 0.0, 1.0]:                       # three pairs of glass doors
		var dp: Vector2 = T1 + u * (38.5 + k * 6.0) - n_in * 0.86
		lm.prop.add_box(Vector3(dp.x, 1.3, dp.y), Vector3(1.6, 1.3, 0.05), 0x5d7078, eb, GLOW, 1.0)


func _wedge() -> void:
	var lm := _lm
	lm.label = 1
	var g := (WA + WB + WC) / 3.0
	var ro := [WA + (WA - g).normalized() * 0.5, WB + (WB - g).normalized() * 6.0, WC + (WC - g).normalized() * 6.0]
	var top: Array = []
	var bot: Array = []
	for p in ro:
		top.append(_v(p, _roof(p)))
		bot.append(_v(p, _roof(p) - SLAB))
	lm.prop.add_tri(top[0], top[1], top[2], ROOF, 0.0, 0.0, Vector3.UP)
	lm.prop.add_tri(bot[0], bot[1], bot[2], WOOD, 0.0, 1.0, Vector3.DOWN)
	for i in 3:
		var j := (i + 1) % 3
		var d: Vector3 = top[j] - top[i]
		var nrm := Vector3(d.z, 0.0, -d.x).normalized()
		if nrm.dot(top[i] - _v(g, 0.0)) < 0.0:
			nrm = -nrm
		lm.prop.add_quad(bot[i], bot[j], top[j], top[i], FASCIA, 0.0, 0.0, nrm)
	# Glass walls to the plaza (A -> C) and to the harbour (B -> A): outside on the left of travel.
	var glass := {"bay": 2.3, "glass": 0.93}
	_under_roof_wall(WA, WC, 9, "curtain", 0x2b2f33, glass)
	_under_roof_wall(WB, WA, 10, "curtain", 0x2b2f33, glass)
	_under_roof_wall(WC, WB, 6, "curtain", 0x2b2f33, glass)
	# The two drums under the far corners: dark granite offices (south), tapering concrete concert hall (west).
	var oc := Vector2(-1701.6, -574.0)
	lm.wall(lm.circle(oc.x, oc.y, 9.6, 24), 0.0, _roof(oc) - SLAB + 0.9, "panel", GRANITE, {"glass": 0.0, "roof": -1, "parapet": false})
	var cc := Vector2(-1720.4, -588.0)
	lm.prop.add_cyl(_v(cc, 0.0), _v(cc, _roof(cc) - SLAB + 0.9), 12.0, 9.0, CONC, 20)


func _plaza() -> void:
	var lm := _lm
	lm.label = 1
	var u := (T2 - T1).normalized()
	var n_out := Vector2(-u.y, u.x)                  # east, out of the tent onto the plaza
	# Brick paving: a ring round the lawn circle, the apron along the tent, and the forecourt of the wedge.
	var lc := Vector2(-1644.8, -653.5)
	var seg := 32
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		lm.flat.add_quad(_v(lc + d0 * 10.2, 0.05), _v(lc + d1 * 10.2, 0.05), _v(lc + d1 * 29.5, 0.05), _v(lc + d0 * 29.5, 0.05), PAVE, 0.0, 0.0, Vector3.UP)
		# the low seat wall round the lawn
		lm.prop.add_quad(_v(lc + d0 * 10.2, 0.0), _v(lc + d1 * 10.2, 0.0), _v(lc + d1 * 10.2, 0.5), _v(lc + d0 * 10.2, 0.5), 0xc9c3b6, 0.0, 0.0, Vector3(d0.x, 0, d0.y))
	lm.flat.add_quad(_v(T1 - u * 4.0, 0.06), _v(T2 + u * 2.0, 0.06), _v(T2 + u * 2.0 + n_out * 14.0, 0.06), _v(T1 - u * 4.0 + n_out * 14.0, 0.06), PAVE, 0.0, 0.0, Vector3.UP)
	var wn := Vector2(0.902, 0.432)                   # out of the wedge's plaza side
	lm.flat.add_quad(_v(WA, 0.07), _v(WC, 0.07), _v(WC + wn * 16.0, 0.07), _v(WA + wn * 16.0, 0.07), PAVE, 0.0, 0.0, Vector3.UP)
	# Atrium floor seen through the glass.
	lm.flat.add_quad(_v(T1, 0.08), _v(T2, 0.08), _v(P2, 0.08), _v(P1, 0.08), 0x8d8f92, 0.0, 0.0, Vector3.UP)

	# The plaza sign (white letters since autumn 2026) on its black plinth, east of the lawn, facing East 9th Street.
	lm.label = 2
	var sc := lc + n_out * 15.5
	var sb := Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(n_out.x, 0, n_out.y))
	lm.prop.add_box(Vector3(sc.x, 0.3, sc.y), Vector3(14.6, 0.3, 0.8), 0x1a1b1d, sb)
	var yaw := atan2(n_out.x, n_out.y)
	lm.sign("ROCK & ROLL HALL OF FAME", Vector3(sc.x, 1.6, sc.y) + Vector3(n_out.x, 0, n_out.y) * 0.05, yaw, 2.15, Color("#f4f3ee"))
	lm.sign("ROCK & ROLL HALL OF FAME", Vector3(sc.x, 1.6, sc.y) - Vector3(n_out.x, 0, n_out.y) * 0.05, yaw + PI, 2.15, Color("#f4f3ee"))
