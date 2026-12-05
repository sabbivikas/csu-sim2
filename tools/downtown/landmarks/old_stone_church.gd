extends RefCounted
## Old Stone Church (First Presbyterian Church, 91 Public Square; built 1855): the dark sandstone Romanesque church
## on the north-west corner of Public Square, at Ontario Street. Sources: research/downtown-2026-12-04-old_stone_church.md
##
## Verified (photos viewed, listed in the research file): the two-tower front; the taller east tower (Ontario Street
##   corner) with stepped corner buttresses, louvred belfry openings, white clock faces on all four sides, four stone
##   corner pinnacles and the slate-blue octagonal spire with a gablet on each main face and a cross (restored 1999);
##   the shorter west tower with louvred belfry and green copper pyramid roof; the gabled centre between them with
##   the arcaded corbel band under the rake, the three stained-glass windows (the middle one taller), the arched
##   centre door up a flight of steps, a small arched window each side of it and a cross on the apex; arched doors in
##   both tower bases; the east wall on Ontario Street with five tall arched windows between buttresses; grey-brown
##   sandstone; clock faces lit at night; no big name sign on the front today.
## Approximate: every dimension. The plan is the OpenStreetMap ring (front 24.2 m, depth 32.4 m). No height was found
##   in any written source, so heights are scaled from the 1965 HABS front photograph (which has upright verticals)
##   against the 24.2 m front, and the spire from a long-lens 2019 photo: east tower stone top 28.3 m, pinnacles
##   31.6 m, spire tip 54 m, cross 55.5 m; west tower roof eaves 23.5 m, apex 28.7 m; centre gable 15.4 m at the
##   shoulders and 18.3 m at the apex; side eaves 12.3 m, ridge 18 m. Window sizes and levels are read off the same
##   photos. The sign board by the door is real (2022 night photo) but its wording was not readable: plain name only.
## No reference: the west side (hidden by 75 Public Square) and the north (rear) wall: plain, mirrored from the east.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [333522113]

const O := Vector2(-1621.05, 244.15)     # the middle of the front line (OSM corners (-1631.1,250.9), (-1611.0,237.4))
const U := Vector2(0.830, -0.558)        # along the front, towards the east (Ontario Street)
const D := Vector2(-0.558, -0.830)       # into the building, away from the square
const U3 := Vector3(0.830, 0.0, -0.558)
const D3 := Vector3(-0.558, 0.0, -0.830)

const STONE := 0x6d6860
const STONE_D := 0x56524c                # string courses, corbels, caps: a shade darker (weathered)
const STONE_L := 0x7f7a71                # window and door surrounds
const GLASS := 0x27303c                  # stained glass seen from outside by day
const LOUVRE := 0xc9c6ba
const WOOD := 0x4b3122
const SLATE := 0x687ea6                  # the 1999 spire
const TRIM := 0xc3ccd6
const COPPER := 0x6fae99                 # the west tower roof
const ROOF := 0x3d3f43

var lm: LM
var _b := Basis(U3, Vector3.UP, -D3)


## Local (s along the front, east positive; t into the building; y up) to world.
func _p(s: float, t: float, y: float) -> Vector3:
	return Vector3(O.x + U.x * s + D.x * t, y, O.y + U.y * s + D.y * t)


func _ring(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(O + U * q.x + D * q.y)
	return out


func _n3(n: Vector2) -> Vector3:
	return U3 * n.x + D3 * n.y


func _box(s0: float, s1: float, t0: float, t1: float, y0: float, y1: float, col: int, glow := 0.0) -> void:
	lm.prop.add_box(_p((s0 + s1) * 0.5, (t0 + t1) * 0.5, (y0 + y1) * 0.5),
		Vector3(absf(s1 - s0) * 0.5, absf(y1 - y0) * 0.5, absf(t1 - t0) * 0.5), col, _b, glow)


## A flat rectangle on a wall. c = (s, t) of its middle on the wall plane, n = the wall's outward normal in (s, t).
func _panel(c: Vector2, n: Vector2, y0: float, y1: float, w: float, col: int, off := 0.05, glow := 0.0) -> void:
	var n3 := _n3(n)
	var t3 := Vector3.UP.cross(n3)
	var base := _p(c.x, c.y, 0.0) + n3 * off
	var a := base - t3 * (w * 0.5)
	var b := base + t3 * (w * 0.5)
	lm.prop.add_quad(a + Vector3.UP * y0, b + Vector3.UP * y0, b + Vector3.UP * y1, a + Vector3.UP * y1, col, glow, 0.0, n3)


## A flat round-arched panel (window, door, surround): a rectangle with a half disc on top, crown at y1.
func _arch(c: Vector2, n: Vector2, y0: float, y1: float, w: float, col: int, off := 0.05, glow := 0.0) -> void:
	var r := w * 0.5
	_panel(c, n, y0, y1 - r, w, col, off, glow)
	var n3 := _n3(n)
	var t3 := Vector3.UP.cross(n3)
	var cen := _p(c.x, c.y, y1 - r) + n3 * off
	for i in 6:
		var a0 := PI * i / 6.0
		var a1 := PI * (i + 1) / 6.0
		lm.prop.add_tri(cen, cen + t3 * (cos(a0) * r) + Vector3.UP * (sin(a0) * r),
			cen + t3 * (cos(a1) * r) + Vector3.UP * (sin(a1) * r), col, glow, 0.0, n3)


func _disc(c: Vector2, n: Vector2, y: float, r: float, col: int, off := 0.05, glow := 0.0) -> void:
	var n3 := _n3(n)
	var t3 := Vector3.UP.cross(n3)
	var cen := _p(c.x, c.y, y) + n3 * off
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		lm.prop.add_tri(cen, cen + t3 * (cos(a0) * r) + Vector3.UP * (sin(a0) * r),
			cen + t3 * (cos(a1) * r) + Vector3.UP * (sin(a1) * r), col, glow, 0.0, n3)


## A stone-framed arched window: surround, then glass.
func _window(c: Vector2, n: Vector2, y0: float, y1: float, w: float, glass := GLASS) -> void:
	_arch(c, n, y0 - 0.15, y1 + 0.28, w + 0.56, STONE_L, 0.04)
	_arch(c, n, y0, y1, w, glass, 0.08)


## A louvred belfry opening: pale louvre boards with dark gaps.
func _louvre(c: Vector2, n: Vector2, y0: float, y1: float, w: float) -> void:
	_arch(c, n, y0 - 0.15, y1 + 0.3, w + 0.6, STONE_L, 0.04)
	_arch(c, n, y0, y1, w, LOUVRE, 0.08)
	var k := 0
	var y := y0 + 0.45
	while y < y1 - w * 0.5 and k < 8:
		_panel(c, n, y, y + 0.13, w, 0x3a3a3a, 0.1)
		y += 0.62
		k += 1


## A pyramid or spire: flat faces from a ring of points up to the apex.
func _pyr(pts: Array, apex: Vector3, col: int) -> void:
	var mid := Vector3.ZERO
	for q in pts:
		mid += q
	mid /= pts.size()
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		var nrm := (b - a).cross(apex - a).normalized()
		if nrm.dot((a + b) * 0.5 - mid) < 0.0:
			nrm = -nrm
		lm.prop.add_tri(a, b, apex, col, 0.0, 0.0, nrm)


## A band round a tower shaft (s0..s1, t0..t1) sticking out `out`, with corbel blocks hanging under it if teeth > 0.
func _band(s0: float, s1: float, t0: float, t1: float, y0: float, y1: float, out: float, col: int, teeth := 0) -> void:
	_box(s0 - out, s1 + out, t0 - out, t1 + out, y0, y1, col)
	if teeth <= 0:
		return
	var o2 := out * 0.6
	for i in teeth:
		var fs := s0 + (s1 - s0) * (i + 0.5) / teeth
		var ft := t0 + (t1 - t0) * (i + 0.5) / teeth
		_box(fs - 0.17, fs + 0.17, t0 - o2, t0, y0 - 0.5, y0, col)            # front
		_box(fs - 0.17, fs + 0.17, t1, t1 + o2, y0 - 0.5, y0, col)            # back
		_box(s0 - o2, s0, ft - 0.17, ft + 0.17, y0 - 0.5, y0, col)            # west
		_box(s1, s1 + o2, ft - 0.17, ft + 0.17, y0 - 0.5, y0, col)            # east


## What both towers share up to the belfry floor (18 m): shaft, corner buttresses, bands, doors and windows.
## out_n is the outward side normal ((1,0) for the east tower, (-1,0) for the west).
func _tower_base(s0: float, s1: float, t1: float, top: float, out_n: Vector2) -> void:
	var sc := (s0 + s1) * 0.5
	lm.wall(_ring([Vector2(s0, 0), Vector2(s1, 0), Vector2(s1, t1), Vector2(s0, t1)]), 0.0, top, "limestone", STONE,
		{"glass": 0.0, "roof": ROOF})
	# Corner buttresses: stout to the belfry floor with a sloped cap, then slim strips to the top.
	for cs in [s0, s1]:
		for ct in [0.0, t1]:
			_box(cs - 0.62, cs + 0.62, ct - 0.62, ct + 0.62, 0.0, 6.0, STONE)
			_box(cs - 0.55, cs + 0.55, ct - 0.55, ct + 0.55, 6.0, 17.3, STONE)
			_pyr([_p(cs - 0.55, ct - 0.55, 17.3), _p(cs + 0.55, ct - 0.55, 17.3), _p(cs + 0.55, ct + 0.55, 17.3),
				_p(cs - 0.55, ct + 0.55, 17.3)], _p(cs, ct, 18.5), STONE_D)
			_box(cs - 0.36, cs + 0.36, ct - 0.36, ct + 0.36, 17.3, top, STONE)
	_band(s0, s1, 0.0, t1, 5.85, 6.1, 0.1, STONE_D)
	_band(s0, s1, 0.0, t1, 15.7, 16.0, 0.12, STONE_D, 7)
	_band(s0, s1, 0.0, t1, 17.75, 18.0, 0.14, STONE_D)
	# Front: the tower door (three steps up), then a tall window and a smaller one above it.
	var f := Vector2(sc, 0.0)
	var fn := Vector2(0, -1)
	_arch(f, fn, 0.0, 4.55, 2.7, STONE_L, 0.04)
	_arch(f, fn, 0.55, 4.15, 1.9, 0x2c2622, 0.07)
	_panel(f, fn, 0.55, 3.2, 1.55, WOOD, 0.1)
	for k in 3:
		_box(sc - 1.5, sc + 1.5, -1.45 + 0.35 * k, -0.2, 0.0, 0.18 * (k + 1), 0x8c887f)
	_window(f, fn, 6.9, 10.4, 1.7)
	_window(f, fn, 12.0, 14.6, 1.25)
	# The street side: the same two windows and a small one near the ground.
	var side := Vector2(s1 if out_n.x > 0.0 else s0, t1 * 0.5)
	_window(side, out_n, 1.9, 3.8, 0.9)
	_window(side, out_n, 6.9, 10.4, 1.7)
	_window(side, out_n, 12.0, 14.6, 1.25)


func build(lm_: LM) -> void:
	lm = lm_
	lm.label = 1
	_nave()
	_front()
	_east_tower()
	_west_tower()
	_grounds()


## The nave: side walls with tall arched windows between buttresses, a low-pitched dark roof.
func _nave() -> void:
	var w := -10.9
	var e := 11.5
	var t0 := 1.3
	var t1 := 32.4
	var eave := 12.3
	var ridge_s := 0.3
	var ridge := 18.0
	lm.label = 1
	lm.wall(_ring([Vector2(e, t1), Vector2(e, t0)]), 0.0, eave, "limestone", STONE, {"glass": 0.0, "open": true, "parapet": false})
	lm.label = 0
	lm.wall(_ring([Vector2(w, t0), Vector2(w, t1), Vector2(e, t1)]), 0.0, eave, "limestone", STONE, {"glass": 0.0, "open": true, "parapet": false})
	lm.label = 1
	# Roof slopes (0.35 m eaves) and the rear gable.
	var ov := 0.35
	lm.prop.add_quad(_p(w - ov, t0, eave - 0.15), _p(w - ov, t1 + ov, eave - 0.15), _p(ridge_s, t1 + ov, ridge), _p(ridge_s, t0, ridge), ROOF)
	lm.prop.add_quad(_p(e + ov, t1 + ov, eave - 0.15), _p(e + ov, t0, eave - 0.15), _p(ridge_s, t0, ridge), _p(ridge_s, t1 + ov, ridge), ROOF)
	lm.prop.add_tri(_p(w, t1, eave), _p(e, t1, eave), _p(ridge_s, t1, ridge - 0.1), STONE, 0.0, 0.0, D3)
	lm.prop.add_tri(_p(w, t0, eave), _p(e, t0, eave), _p(ridge_s, t0, ridge - 0.1), STONE, 0.0, 0.0, -D3)
	# Eaves corbel bands.
	_box(e, e + 0.22, 5.7, t1, eave - 0.75, eave - 0.2, STONE_D)
	_box(w - 0.22, w, 5.0, t1, eave - 0.75, eave - 0.2, STONE_D)
	# Five bays each side: a buttress at every division, a tall arched window in every bay.
	for side in [1.0, -1.0]:
		var x: float = e if side > 0.0 else w
		var from: float = 5.7 if side > 0.0 else 5.0
		var bay: float = (t1 - from) / 5.0
		var n := Vector2(side, 0)
		for i in 5:
			var tb := from + bay * (i + 1)
			var b0 := tb - 0.9 if i == 4 else tb - 0.45
			_box(x - 0.1 * side, x + 0.85 * side, b0, b0 + 0.9, 0.0, 9.6, STONE)
			_box(x - 0.1 * side, x + 0.55 * side, b0, b0 + 0.9, 9.6, 10.6, STONE_D)
			_window(Vector2(x, from + bay * (i + 0.5) - (0.0 if i < 4 else 0.2)), n, 2.3, 7.9, 1.8)
	# A chimney at the rear on the east slope (HABS 1965 and 2023 photos).
	_box(8.6, 9.6, 30.2, 31.2, 12.0, 16.6, 0x6a4a3c)


## The centre of the front: gabled wall between the towers, centre door up a flight of steps, three windows.
func _front() -> void:
	var w := -6.9
	var e := 6.4
	var c := -0.25
	var t := 1.3
	var sh := 15.4
	var apex := 18.3
	var n := Vector2(0, -1)
	lm.wall(_ring([Vector2(e, t), Vector2(w, t)]), 0.0, sh, "limestone", STONE, {"glass": 0.0, "open": true, "parapet": false})
	lm.prop.add_tri(_p(w, t, sh), _p(e, t, sh), _p(c, t, apex), STONE, 0.0, 0.0, -D3)
	lm.prop.add_tri(_p(w, t + 0.5, sh), _p(e, t + 0.5, sh), _p(c, t + 0.5, apex), STONE, 0.0, 0.0, D3)
	# Coping along the rake, and the arcaded corbel band stepping down under it.
	for side in [-1.0, 1.0]:
		var x1: float = w if side < 0.0 else e
		var run := absf(x1 - c)
		var rise := apex - sh
		var len := sqrt(run * run + rise * rise)
		var ang := atan2(rise, run) * (1.0 if side < 0.0 else -1.0)
		var mid := _p((x1 + c) * 0.5, t + 0.1, (sh + apex) * 0.5 + 0.12)
		lm.prop.add_box(mid, Vector3(len * 0.5 + 0.1, 0.16, 0.42), STONE_D, _b * Basis(Vector3(0, 0, 1), ang))
		for i in 9:
			var f := (i + 0.5) / 9.0
			var xs := lerpf(x1, c, f)
			var yt := lerpf(sh, apex, f) - 0.75
			_box(xs - 0.2, xs + 0.2, t - 0.16, t, yt - 0.85, yt, STONE_D)
		var mid2 := _p((x1 + c) * 0.5, t - 0.07, (sh + apex) * 0.5 - 0.62)
		lm.prop.add_box(mid2, Vector3(len * 0.5, 0.11, 0.09), STONE_D, _b * Basis(Vector3(0, 0, 1), ang))
	# The cross on the apex.
	_box(c - 0.13, c + 0.13, t - 0.05, t + 0.25, apex, apex + 1.9, STONE_D)
	_box(c - 0.6, c + 0.6, t - 0.05, t + 0.25, apex + 1.05, apex + 1.32, STONE_D)
	_box(-6.9, 6.4, t - 0.1, t, 5.85, 6.1, STONE_D)
	# Three stained-glass windows, the middle one taller.
	_window(Vector2(c, t), n, 6.8, 12.2, 1.7, 0x2c3a52)
	_window(Vector2(c - 2.45, t), n, 6.8, 11.2, 0.95, 0x2c3a52)
	_window(Vector2(c + 2.45, t), n, 6.8, 11.2, 0.95, 0x2c3a52)
	# The centre door: stone arch, dark recess, a pair of shut wooden doors; a small window each side.
	_arch(Vector2(c, t), n, 0.95, 5.4, 4.0, STONE_L, 0.04)
	_arch(Vector2(c, t), n, 0.95, 4.9, 3.0, 0x2a2420, 0.07)
	_panel(Vector2(c - 0.63, t), n, 0.95, 3.5, 1.2, WOOD, 0.1)
	_panel(Vector2(c + 0.63, t), n, 0.95, 3.5, 1.2, WOOD, 0.1)
	_window(Vector2(c - 4.1, t), n, 2.0, 4.2, 1.1)
	_window(Vector2(c + 4.1, t), n, 2.0, 4.2, 1.1)
	# Five steps up to a landing between the towers.
	for k in 5:
		_box(c - 3.3, c + 3.3, -2.3 + 0.4 * k, t, 0.0, 0.19 * (k + 1), 0x8c887f)
	# The sign board by the door (2022 night photo shows one; wording not readable there).
	_box(c - 5.0, c - 3.4, t - 0.14, t - 0.06, 1.0, 2.0, 0x23211f)
	lm.sign("OLD STONE CHURCH", _p(c - 4.2, t - 0.16, 1.68), atan2(-D.x, -D.y), 0.15)
	lm.sign("First Presbyterian", _p(c - 4.2, t - 0.16, 1.4), atan2(-D.x, -D.y), 0.11)


## The east tower (Ontario Street corner): belfry, clock stage, four pinnacles and the 1999 spire.
func _east_tower() -> void:
	var s0 := 6.4
	var s1 := 12.1
	var t1 := 5.7
	var top := 28.3
	var sc := (s0 + s1) * 0.5
	var tc := t1 * 0.5
	_tower_base(s0, s1, t1, top, Vector2(1, 0))
	_band(s0, s1, 0.0, t1, 23.85, 24.1, 0.1, STONE_D)
	_band(s0, s1, 0.0, t1, 27.25, 27.6, 0.14, STONE_D, 7)
	_band(s0, s1, 0.0, t1, 27.95, 28.3, 0.22, STONE_D)
	var faces := [[Vector2(sc, 0.0), Vector2(0, -1)], [Vector2(s1, tc), Vector2(1, 0)], [Vector2(sc, t1), Vector2(0, 1)], [Vector2(s0, tc), Vector2(-1, 0)]]
	for f in faces:
		_louvre(f[0], f[1], 18.7, 23.3, 2.1)
		_disc(f[0], f[1], 22.3, 0.62, STONE_L, 0.1)                 # the rosette in the head of the opening
		_disc(f[0], f[1], 22.3, 0.4, 0x3a3a3a, 0.12)
		_disc(f[0], f[1], 25.75, 1.05, 0x2b2b2b, 0.06)              # the clock: lit at night
		_disc(f[0], f[1], 25.75, 0.9, 0xf2eee2, 0.09, 0.9)
		_panel(f[0], f[1], 25.75, 26.4, 0.07, 0x151515, 0.11)
		var n3 := _n3(f[1])
		var t3 := Vector3.UP.cross(n3)
		var cc := _p(f[0].x, f[0].y, 25.75) + n3 * 0.11
		lm.prop.add_quad(cc - Vector3.UP * 0.035, cc + t3 * 0.5 - Vector3.UP * 0.035, cc + t3 * 0.5 + Vector3.UP * 0.035,
			cc + Vector3.UP * 0.035, 0x151515, 0.0, 0.0, n3)
	# Pinnacles on the corners.
	for cs in [s0 + 0.25, s1 - 0.25]:
		for ct in [0.25, t1 - 0.25]:
			lm.prop.add_cyl(_p(cs, ct, top), _p(cs, ct, top + 1.7), 0.62, 0.58, STONE, 8)
			lm.prop.add_cyl(_p(cs, ct, top + 1.7), _p(cs, ct, top + 1.85), 0.72, 0.72, STONE_D, 8)
			lm.prop.add_cyl(_p(cs, ct, top + 1.85), _p(cs, ct, top + 2.95), 0.6, 0.14, STONE_D, 8)
			lm.prop.add_sphere(_p(cs, ct, top + 3.1), 0.2, STONE_D, 0.0, 0.0, 6, 4)
	# The spire: eight flat slate faces, one square to each tower face, with a gablet at the foot of the four main faces.
	var r := 2.45
	var tip_y := 54.0
	var pts: Array = []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		pts.append(_p(sc + cos(a) * r, tc + sin(a) * r, top))
	_pyr(pts, _p(sc, tc, tip_y), SLATE)
	var flat := r * cos(PI / 8.0)
	for f in faces:
		var n: Vector2 = f[1]
		var n3 := _n3(n)
		var t3 := Vector3.UP.cross(n3)
		var foot := _p(sc, tc, top) + n3 * (flat + 0.12)
		var gh := 4.9
		var gw := 1.25
		var peak := foot + Vector3.UP * gh
		var back := _p(sc, tc, top + gh) + n3 * (flat * (1.0 - gh / (tip_y - top)) - 0.05)
		lm.prop.add_tri(foot - t3 * gw, foot + t3 * gw, peak, TRIM, 0.0, 0.0, n3)
		lm.prop.add_tri(foot - t3 * gw, peak, back, SLATE, 0.0, 0.0, (-t3 + Vector3.UP * 0.3).normalized())
		lm.prop.add_tri(foot + t3 * gw, peak, back, SLATE, 0.0, 0.0, (t3 + Vector3.UP * 0.3).normalized())
		var inner := foot + n3 * 0.03
		lm.prop.add_tri(inner - t3 * (gw - 0.3) + Vector3.UP * 0.25, inner + t3 * (gw - 0.3) + Vector3.UP * 0.25, inner + Vector3.UP * (gh - 0.9), SLATE, 0.0, 0.0, n3)
		# the louvred lancet in the gablet
		var c2 := Vector2(sc, tc) + n * (flat + 0.12)
		_arch(c2, n, top + 0.45, top + 2.3, 0.7, LOUVRE, 0.06)
		# a small lucarne half way up the spire on the main faces
		var hy := top + (tip_y - top) * 0.52
		var hr := flat * 0.48
		lm.prop.add_box(_p(sc, tc, hy) + n3 * (hr + 0.05), Vector3(0.22, 0.42, 0.3), TRIM, Basis(t3, Vector3.UP, n3))
	# Finial and cross.
	lm.prop.add_sphere(_p(sc, tc, tip_y + 0.1), 0.24, 0xb9bdc4, 0.0, 0.0, 6, 4)
	_box(sc - 0.06, sc + 0.06, tc - 0.06, tc + 0.06, tip_y + 0.2, tip_y + 1.55, 0xb9bdc4)
	_box(sc - 0.42, sc + 0.42, tc - 0.06, tc + 0.06, tip_y + 0.98, tip_y + 1.1, 0xb9bdc4)


## The west tower: shorter, louvred belfry, green copper pyramid roof.
func _west_tower() -> void:
	var s0 := -12.1
	var s1 := -6.9
	var t1 := 5.0
	var top := 23.5
	var sc := (s0 + s1) * 0.5
	var tc := t1 * 0.5
	_tower_base(s0, s1, t1, top, Vector2(-1, 0))
	_band(s0, s1, 0.0, t1, 22.75, 23.05, 0.14, STONE_D, 7)
	_band(s0, s1, 0.0, t1, 23.2, 23.5, 0.24, STONE_D)
	for f in [[Vector2(sc, 0.0), Vector2(0, -1)], [Vector2(s1, tc), Vector2(1, 0)], [Vector2(sc, t1), Vector2(0, 1)], [Vector2(s0, tc), Vector2(-1, 0)]]:
		_louvre(f[0], f[1], 18.8, 22.2, 2.0)
	var o := 0.45
	_pyr([_p(s0 - o, -o, top), _p(s1 + o, -o, top), _p(s1 + o, t1 + o, top), _p(s0 - o, t1 + o, top)], _p(sc, tc, 28.7), COPPER)
	lm.prop.add_cyl(_p(sc, tc, 28.5), _p(sc, tc, 29.3), 0.07, 0.03, 0x4a6a5e, 5)


## Paving at the foot of the front, and the old bell shown on the pavement in front (2022 night photo).
func _grounds() -> void:
	lm.flat.add_quad(_p(-12.6, -3.2, 0.05), _p(12.6, -3.2, 0.05), _p(12.6, 0.0, 0.05), _p(-12.6, 0.0, 0.05), 0x9a958b, 0.0, 0.0, Vector3.UP)
	# The bell on its frame, west of the steps.
	_box(-5.6, -3.9, -3.0, -2.0, 0.0, 0.3, 0x6e6a63)
	lm.prop.add_cyl(_p(-4.75, -2.5, 0.45), _p(-4.75, -2.5, 1.25), 0.5, 0.22, 0x3a3630, 10)
	_box(-5.5, -5.38, -2.56, -2.44, 0.3, 1.6, 0x26221f)
	_box(-4.12, -4.0, -2.56, -2.44, 0.3, 1.6, 0x26221f)
	_box(-5.5, -4.0, -2.56, -2.44, 1.5, 1.62, 0x26221f)
