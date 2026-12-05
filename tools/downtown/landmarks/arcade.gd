extends RefCounted
## The Arcade (Cleveland Arcade, 1890; 401 Euclid Avenue through to Superior Avenue): two tall brick office
## blocks, one on each avenue, joined by the five-storey iron-and-glass arcade under a long gabled skylight. Today
## the Hyatt Regency Cleveland at The Arcade, with shops and food on the two lower arcade levels.
## The exterior (stage 2); since stage 4 the middle pair of doors at each end is open onto the walk-in atrium. Sources: research/downtown-2026-12-04-arcade.md
##
## Verified (HABS measured drawings of 1962 and photos, listed in the research file):
##   Superior block: 180 ft front, 65 ft deep; east wing of three tall arched bays, the taller entrance tower, west
##   wing of five bays; two-storey brownstone base; the round Romanesque entrance arch (still there); giant arch
##   window in the tower; three more floors over a cornice; wings about 38 m, tower about 43.5 m (HABS sheet 11).
##   Euclid block: 132 ft front, 64 ft deep, turned 23 degrees from the arcade; three arched bays each side of the
##   tower; base refaced in polished red granite with a SQUARE two-storey opening (the arch was removed in 1939),
##   gold "THE ARCADE" over it between two round gold medallions, black awnings, oak doors under a glazed transom
##   lettered THE ARCADE 401 (HABS sheet 12; 2012, 2017, 2018 photos).
##   Middle: five-storey orange-red brick ranges each side with plain punched windows; the glass roof with a raised
##   monitor along the ridge, rounded at the Euclid end with a lantern over the rotunda (HABS sheets 13, 14; 2003
##   and 2015 photos). Dark red-brown face brick on the avenues, dark green iron window frames.
## Approximate: the plan follows the OpenStreetMap ring (it agrees with the HABS plans to about a metre); heights are
##   scaled off the HABS elevations (about +/- 1 m); window counts and sizes on the towers; the skylight's width
##   (18 m), eaves (22.6 m), monitor and ridge (29.4 m); which windows are lit; the awnings' length; the Superior
##   entrance canopy and doors (only a distant 2022 photo). The 12 ft fall from Euclid to Superior is not modelled
##   (the game's ground is flat). Shop names are left off: they were not checked for today. The skylight's
##   Superior end really curves into a recess in the back of the Superior block (HABS sheets 10, 15); here it runs
##   square into that block's rear wall. The roof under the glass is a plain dark deck until the atrium is built.
## No reference: the flanks where neighbours hide them and the rear walls facing the skylight: plain brick.
##
## For the interior stage: _superior_block(), _euclid_block() and _arcade_middle() (with _skylight()) are separate.
## The atrium's axis is p = AXIS in the (p, q) frame below, from q = 18.8 (back of the Superior block) to the
## rotunda centred near (AXIS, 91); the Euclid passage runs from there to the Euclid door, turned 23 degrees.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [126820675]

# The arcade's own frame: p east along Superior from the Superior front's west corner, q south along the arcade.
const W0 := Vector2(-1338.3, 202.0)
const E := Vector2(0.827, -0.562)
const A := Vector2(0.562, 0.827)
const E3 := Vector3(0.827, 0.0, -0.562)
const A3 := Vector3(0.562, 0.0, 0.827)
const AXIS := 31.0                       # the middle of the arcade, in p

const BRICK := 0x67372b                  # face brick of the two avenue fronts: dark red-brown
const COMMON := 0x9a4f3a                 # side and rear walls: orange-red common brick
const BROWNSTONE := 0x6c4a3f             # Superior base and arch
const GRANITE := 0x774b47                # Euclid base: polished red granite of 1939
const TRIMSTONE := 0x80574a              # cornices, sills
const IRON := 0x35493f                   # dark green iron frames and spandrels
const PANE := 0x93a2ab                   # window glass by day
const LIT := 0xe9d8ae                    # a drawn cream curtain by day, a lit room at night
const DARK := 0x191c1f
const GOLD := 0xd2ad55
const OAK := 0x9a6a3c
const ROOF := 0x3a3b3e
const SKY_GLASS := 0x9fb7c4
const SKY_FRAME := 0x566068

const Z_BASE := 9.6                      # top of the two-storey base
const Z_C1 := 26.2                       # cornice over the tall arches
const Z_C2 := 30.2                       # cornice over the seventh floor
const Z_WING := 37.6                     # wing parapets
const Z_TOWER := 43.5

var lm: LM


## A street front's frame: origin at its left end as seen from the street, s to the viewer's right along the front,
## d out towards the viewer, y up.
class Fr:
	var o: Vector2
	var n: Vector2
	var u: Vector2
	var n3: Vector3
	var u3: Vector3
	var b: Basis

	func _init(origin: Vector2, normal: Vector2) -> void:
		o = origin
		n = normal.normalized()
		n3 = Vector3(n.x, 0.0, n.y)
		u3 = Vector3.UP.cross(n3)
		u = Vector2(u3.x, u3.z)
		b = Basis(u3, Vector3.UP, n3)

	func at(s: float, d: float) -> Vector2:
		return o + u * s + n * d

	func p(s: float, d: float, y: float) -> Vector3:
		var q := o + u * s + n * d
		return Vector3(q.x, y, q.y)

	func yaw() -> float:
		return atan2(n.x, n.y)


func build(lm_: LM) -> void:
	lm = lm_
	_superior_block()
	_arcade_middle()
	_euclid_block()


# ---------------------------------------------------------------------------------------------------------------
# shared pieces

func _pq(p: float, q: float, y: float) -> Vector3:
	return Vector3(W0.x + E.x * p + A.x * q, y, W0.y + E.y * p + A.y * q)


func _ring_pq(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(W0 + E * v.x + A * v.y)
	return out


func _ring_f(f: Fr, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(f.at(v.x, v.y))
	return out


## One straight wall from a to b (world x, z) whose outside is towards `out`.
func _seg(a: Vector2, b: Vector2, out: Vector2, y0: float, y1: float, fam: String, col: int, opts: Dictionary) -> void:
	var d := b - a
	var ring := PackedVector2Array([a, b])
	if Vector2(d.y, -d.x).dot(out) < 0.0:
		ring = PackedVector2Array([b, a])
	var o := opts.duplicate()
	o["open"] = true
	lm.wall(ring, y0, y1, fam, col, o)


func _box(f: Fr, s0: float, s1: float, d0: float, d1: float, y0: float, y1: float, col: int, glow := 0.0) -> void:
	lm.prop.add_box(f.p((s0 + s1) * 0.5, (d0 + d1) * 0.5, (y0 + y1) * 0.5),
		Vector3(absf(s1 - s0) * 0.5, absf(y1 - y0) * 0.5, absf(d1 - d0) * 0.5), col, f.b, glow)


## A flat rectangle on the plane d, facing the street.
func _rect(f: Fr, s0: float, s1: float, y0: float, y1: float, d: float, col: int, glow := 0.0) -> void:
	lm.prop.add_quad(f.p(s0, d, y0), f.p(s1, d, y0), f.p(s1, d, y1), f.p(s0, d, y1), col, glow, 0.0, f.n3)


## A flat round-headed panel: centre sc, width w, from y0 to the crown y1.
func _arch(f: Fr, sc: float, w: float, y0: float, y1: float, d: float, col: int, glow := 0.0) -> void:
	var r := w * 0.5
	_rect(f, sc - r, sc + r, y0, y1 - r, d, col, glow)
	var cen := f.p(sc, d, y1 - r)
	for i in 8:
		var a0 := PI * i / 8.0
		var a1 := PI * (i + 1) / 8.0
		lm.prop.add_tri(cen, cen + f.u3 * (cos(a0) * r) + Vector3.UP * (sin(a0) * r),
			cen + f.u3 * (cos(a1) * r) + Vector3.UP * (sin(a1) * r), col, glow, 0.0, f.n3)


## As _arch from the ground, with a doorway left open in the middle: `gap` to either side of the centre, gy high.
func _arch_gap(f: Fr, sc: float, w: float, y1: float, d: float, col: int, gap: float, gy: float) -> void:
	var r := w * 0.5
	var ys := y1 - r
	var cuts := [-gap, gap]
	for i in 17:
		cuts.append(-r + w * i / 16.0)
	cuts.sort()
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.001:
			continue
		var base := gy if absf((x0 + x1) * 0.5) < gap else 0.0
		lm.prop.add_quad(f.p(sc + x0, d, base), f.p(sc + x1, d, base), f.p(sc + x1, d, ys + sqrt(maxf(0.0, r * r - x1 * x1))),
			f.p(sc + x0, d, ys + sqrt(maxf(0.0, r * r - x0 * x0))), col, 0.0, 0.0, f.n3)


func _lit(seed: int) -> bool:
	return (seed * 7919 + 13) % 11 < 4


func _pane(f: Fr, s0: float, s1: float, y0: float, y1: float, d: float, seed: int) -> void:
	if _lit(seed):
		_rect(f, s0, s1, y0, y1, d, LIT, 0.7)
	else:
		_rect(f, s0, s1, y0, y1, d, PANE)


## One of the tall arched window bays: a dark green iron frame filling the arch, `tiers` rows of `lights` windows
## with iron spandrels between, and a glazed lunette in the arch head.
func _giant_arch(f: Fr, sc: float, w: float, y0: float, y1: float, d: float, tiers: int, lights: int, seed: int) -> void:
	_arch(f, sc, w, y0, y1, d + 0.05, IRON)
	var r := w * 0.5
	var th := (y1 - r - y0) / tiers
	var lw := (w - 0.3) / lights
	for k in tiers:
		for j in lights:
			var a := sc - r + 0.15 + lw * j + 0.12
			_pane(f, a, a + lw - 0.24, y0 + th * k + th * 0.3, y0 + th * (k + 1) - 0.12, d + 0.09, seed * 31 + k * 5 + j)
	var cen := f.p(sc, d + 0.09, y1 - r + 0.12)
	var rr := r - 0.3
	for i in 6:
		var a0 := PI * i / 6.0
		var a1 := PI * (i + 1) / 6.0
		lm.prop.add_tri(cen, cen + f.u3 * (cos(a0) * rr) + Vector3.UP * (sin(a0) * rr),
			cen + f.u3 * (cos(a1) * rr) + Vector3.UP * (sin(a1) * rr), PANE, 0.0, 0.0, f.n3)


## A small window with a stone sill line: round-headed if `round`.
func _win(f: Fr, sc: float, w: float, y0: float, y1: float, d: float, round: bool, seed: int) -> void:
	var col := LIT if _lit(seed) else PANE
	var glow := 0.7 if _lit(seed) else 0.0
	if round:
		_arch(f, sc, w + 0.3, y0 - 0.12, y1 + 0.15, d + 0.04, IRON)
		_arch(f, sc, w, y0, y1, d + 0.08, col, glow)
	else:
		_rect(f, sc - w * 0.5 - 0.15, sc + w * 0.5 + 0.15, y0 - 0.12, y1 + 0.12, d + 0.04, IRON)
		_rect(f, sc - w * 0.5, sc + w * 0.5, y0, y1, d + 0.08, col, glow)


## A wing of one avenue front between s0 and s1: stone base with shop glass, `bays` tall arched bays in face
## brick, then three floors of smaller windows between cornices, with a pier at every bay line.
func _wing(f: Fr, s0: float, s1: float, bays: int, base_col: int, seed: int) -> void:
	lm.label = 2
	var a := f.at(s0, 0.0)
	var b := f.at(s1, 0.0)
	var bw := (s1 - s0) / bays
	_seg(a, b, f.n, 0.0, Z_BASE, "limestone", base_col, {"floor_h": 4.8, "bay": bw, "glass": 0.7, "storefront": true, "parapet": false})
	_seg(a, b, f.n, Z_BASE, Z_C1, "redBrick", BRICK, {"glass": 0.0, "parapet": false})
	_seg(a, b, f.n, Z_C1, Z_WING - 0.6, "redBrick", BRICK, {"floor_h": 3.6, "bay": bw * 0.5, "glass": 0.46, "parapet": false, "tone": 0.3 + 0.1 * seed})
	for i in bays:
		_giant_arch(f, s0 + bw * (i + 0.5), bw - 1.5, Z_BASE + 0.7, Z_C1 - 1.3, 0.0, 4, 2, seed * 17 + i)
	for i in bays + 1:
		var sx := s0 + bw * i
		_box(f, sx - 0.42, sx + 0.42, -0.2, 0.28, Z_C1, Z_WING + 0.7, BRICK)
	_box(f, s0, s1, -0.2, 0.35, Z_BASE - 0.45, Z_BASE, base_col)
	_box(f, s0, s1, -0.2, 0.4, Z_C1 - 0.5, Z_C1, TRIMSTONE)
	_box(f, s0, s1, -0.2, 0.34, Z_C2 - 0.35, Z_C2, TRIMSTONE)
	_box(f, s0, s1, -0.2, 0.3, Z_WING - 0.45, Z_WING, TRIMSTONE)


## The flanks, rear and roof of an avenue block whose plan is the quad c0 (front left), c1 (front right),
## c2 (rear right), c3 (rear left), all in the front's (s, d).
func _block_shell(f: Fr, c: Array) -> void:
	lm.label = 1
	var mid: Vector2 = (f.at(c[0].x, c[0].y) + f.at(c[1].x, c[1].y) + f.at(c[2].x, c[2].y) + f.at(c[3].x, c[3].y)) * 0.25
	for e in [[1, 2, 0.0], [2, 3, 0.3], [3, 0, 0.0]]:
		var a: Vector2 = f.at(c[e[0]].x, c[e[0]].y)
		var b: Vector2 = f.at(c[e[1]].x, c[e[1]].y)
		var out: Vector2 = (a + b) * 0.5 - mid
		_seg(a, b, out, 0.0, Z_WING - 0.6, "redBrick", COMMON, {"floor_h": 4.1, "bay": 2.6, "glass": e[2], "parapet": false})
	lm.wall(_ring_f(f, c), Z_WING - 0.6, Z_WING, "redBrick", BRICK, {"glass": 0.0, "roof": ROOF})


# ---------------------------------------------------------------------------------------------------------------
# the Superior Avenue block

func _superior_block() -> void:
	var f := Fr.new(Vector2(-1293.9, 171.4), -A)          # s runs west from the east corner
	var w := 53.9
	var dp := 18.8
	var t0 := 14.7                                        # the entrance tower, s
	var t1 := 29.5
	var tc := (t0 + t1) * 0.5
	_block_shell(f, [Vector2(0, 0), Vector2(w, 0), Vector2(w, -dp), Vector2(0, -dp)])
	_wing(f, 0.0, t0, 3, BROWNSTONE, 1)
	_wing(f, t1, w, 5, BROWNSTONE, 2)

	# The tower: stone base with the round entrance arch (a real recess 2.6 m deep), brick shaft, taller top.
	lm.label = 2
	var r := 4.55                                         # the arch: 9.1 m wide, crown 6.1 m
	var yc := 1.55
	var crown := yc + r
	var sa := tc - r
	var sb := tc + r
	var back := -2.6
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(sa, 0.5), Vector2(sa, back), Vector2(sb, back), Vector2(sb, 0.5),
		Vector2(t1, 0.5), Vector2(t1, -3.6), Vector2(t0, -3.6)]), 0.0, Z_BASE, "limestone", BROWNSTONE, {"glass": 0.0, "roof": -1, "parapet": false})
	_box(f, sa, sb, back, 0.5, crown, Z_BASE, BROWNSTONE)
	for i in 12:
		var a0 := PI * i / 12.0
		var a1 := PI * (i + 1) / 12.0
		var p0 := Vector2(tc + cos(a0) * r, yc + sin(a0) * r)
		var p1 := Vector2(tc + cos(a1) * r, yc + sin(a1) * r)
		# the wall between the arch and the lintel, the soffit, and the ring of voussoirs
		lm.prop.add_quad(f.p(p0.x, 0.5, p0.y), f.p(p1.x, 0.5, p1.y), f.p(p1.x, 0.5, crown), f.p(p0.x, 0.5, crown), BROWNSTONE, 0.0, 0.0, f.n3)
		var mid := (p0 + p1) * 0.5
		var down := Vector3.UP * (yc - mid.y) + f.u3 * (tc - mid.x)
		lm.prop.add_quad(f.p(p0.x, 0.5, p0.y), f.p(p1.x, 0.5, p1.y), f.p(p1.x, back, p1.y), f.p(p0.x, back, p0.y), 0x553a31, 0.0, 0.0, down.normalized())
		var q0 := Vector2(tc + cos(a0) * (r + 0.95), yc + sin(a0) * (r + 0.95))
		var q1 := Vector2(tc + cos(a1) * (r + 0.95), yc + sin(a1) * (r + 0.95))
		lm.prop.add_quad(f.p(p0.x, 0.56, p0.y), f.p(p1.x, 0.56, p1.y), f.p(q1.x, 0.56, q1.y), f.p(q0.x, 0.56, q0.y), 0x855e50, 0.0, 0.0, f.n3)
	# Inside the arch: dark glazing, three pairs of oak doors, the name. The middle pair is the way in (stage 4: the
	# walk-in atrium, tools/downtown/interiors/arcade.gd, whose own open doors stand just behind): left open here.
	_arch_gap(f, tc, r * 2.0 - 0.1, crown - 0.05, back + 0.06, DARK, 1.0, 2.5)
	for k in 6:
		if k == 2 or k == 3:
			continue
		var ds := tc - 3.0 + k * 1.0 + (0.04 if k % 2 == 0 else -0.04)
		_rect(f, ds + 0.06, ds + 0.94, 0.05, 2.45, back + 0.1, 0x4a3524)
		_rect(f, ds + 0.2, ds + 0.8, 0.9, 2.2, back + 0.13, 0x23292e)
	_rect(f, sa + 0.3, sb - 0.3, 2.6, 2.75, back + 0.1, 0x2c2f31)
	lm.sign("THE ARCADE", f.p(tc, back + 0.16, 3.5), f.yaw(), 0.55, Color("#d2ad55"))
	# The hotel's canopy over the pavement (2022 photo: a dark canopy at the arch), plain name on its edge.
	lm.label = 1
	_box(f, tc - 3.4, tc + 3.4, 0.5, 3.4, 3.55, 3.85, 0x1d1f22)
	lm.sign("HYATT REGENCY", f.p(tc, 3.43, 3.7), f.yaw(), 0.2, Color("#e8e4d8"))
	lm.label = 2
	# Shaft: a slab of face brick standing half a metre proud, carrying the giant arched window.
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(t1, 0.5), Vector2(t1, -1.0), Vector2(t0, -1.0)]), Z_BASE, Z_WING, "redBrick", BRICK, {"glass": 0.0, "roof": -1, "parapet": false})
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(t1, 0.5), Vector2(t1, -9.0), Vector2(t0, -9.0)]), Z_WING, Z_TOWER, "redBrick", BRICK, {"glass": 0.0, "roof": ROOF})
	var d := 0.5
	_rect(f, t0, t1, Z_BASE, 13.1, d + 0.02, BROWNSTONE)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.9, Z_BASE - 0.5, Z_BASE, BROWNSTONE)
	for x: float in [-5.2, -1.7, 0.0, 1.7, 5.2]:
		_win(f, tc + x, 0.95, 10.4, 12.6, d, true, int(x * 3.0) + 40)
	_giant_arch(f, tc, 7.0, 13.5, 32.3, d, 5, 3, 77)
	for k in 5:
		for sd: float in [-5.7, 5.7]:
			_win(f, tc + sd, 1.1, 14.4 + 3.55 * k, 16.6 + 3.55 * k, d, false, k * 9 + int(sd))
	for x: float in [-5.1, -1.7, 1.7, 5.1]:
		_win(f, tc + x, 1.7, 33.6, 36.3, d, true, int(x * 5.0) + 90)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.85, 36.9, 37.3, TRIMSTONE)
	# Attic: a row of small openings under a corbelled top; square piers on the corners.
	for k in 9:
		_rect(f, t0 + 1.45 + k * 1.35, t0 + 2.35 + k * 1.35, 38.4, 40.2, d + 0.05, 0x2a2523)
	_box(f, t0 - 0.15, t1 + 0.15, 0.3, 0.9, 41.2, 41.7, TRIMSTONE)
	_box(f, t0 - 0.15, t1 + 0.15, 0.3, 0.8, Z_TOWER - 0.4, Z_TOWER, TRIMSTONE)
	for sx: float in [t0 + 0.5, t1 - 0.5]:
		_box(f, sx - 0.6, sx + 0.6, -0.2, 0.75, Z_WING, Z_TOWER + 0.9, BRICK)


# ---------------------------------------------------------------------------------------------------------------
# the Euclid Avenue block

func _euclid_block() -> void:
	var f := Fr.new(Vector2(-1276.9, 290.7), Vector2(0.192, 0.980))     # s runs east from the west corner
	var w := 40.75
	var t0 := 14.5
	var t1 := 26.25
	var tc := (t0 + t1) * 0.5
	_block_shell(f, [Vector2(0, 0), Vector2(w, 0), Vector2(w, -16.1), Vector2(0, -19.9)])
	_wing(f, 0.0, t0, 3, GRANITE, 3)
	_wing(f, t1, w, 3, GRANITE, 4)
	# Black awnings over the shop fronts of both wings.
	for sp in [[0.3, t0 - 0.3], [t1 + 0.3, w - 0.3]]:
		var a: float = sp[0]
		var b: float = sp[1]
		lm.prop.add_quad(f.p(a, 0.05, 4.0), f.p(b, 0.05, 4.0), f.p(b, 1.5, 3.25), f.p(a, 1.5, 3.25), 0x18181a, 0.0, 0.0, (f.n3 * 0.45 + Vector3.UP).normalized())
		_rect(f, a, b, 2.95, 3.25, 1.5, 0x18181a)
		_box(f, a, b, 0.0, 0.2, 4.0, 4.5, 0x151516)

	# The tower base: polished granite with the square opening of 1939 (7 m wide, 7.4 m high, 2.6 m deep).
	lm.label = 2
	var sa := tc - 3.5
	var sb := tc + 3.5
	var top := 7.4
	var back := -2.6
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(sa, 0.5), Vector2(sa, back), Vector2(sb, back), Vector2(sb, 0.5),
		Vector2(t1, 0.5), Vector2(t1, -3.6), Vector2(t0, -3.6)]), 0.0, Z_BASE, "limestone", GRANITE, {"glass": 0.0, "roof": -1, "parapet": false})
	_box(f, sa, sb, back, 0.5, top, Z_BASE, GRANITE)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.85, Z_BASE - 0.45, Z_BASE, GRANITE)
	lm.sign("THE ARCADE", f.p(tc, 0.58, 8.45), f.yaw(), 0.62, Color("#d2ad55"))
	for sx: float in [sa - 0.75, sb + 0.75]:
		var cen := f.p(sx, 0.57, 8.3)
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			lm.prop.add_tri(cen, cen + f.u3 * (cos(a0) * 0.55) + Vector3.UP * (sin(a0) * 0.55),
				cen + f.u3 * (cos(a1) * 0.55) + Vector3.UP * (sin(a1) * 0.55), GOLD, 0.0, 0.0, f.n3)
		_rect(f, sx - 0.18, sx + 0.18, 6.9, 7.8, 0.57, GOLD)
	# Inside the opening: black frame, glazed transom with the name, three pairs of oak doors; the middle pair is
	# the way in (stage 4, as on Superior) and is left open here.
	_rect(f, sa + 0.05, tc - 1.0, 0.0, top - 0.05, back + 0.06, 0x101113)
	_rect(f, tc + 1.0, sb - 0.05, 0.0, top - 0.05, back + 0.06, 0x101113)
	_rect(f, tc - 1.0, tc + 1.0, 2.65, top - 0.05, back + 0.06, 0x101113)
	_rect(f, sa + 0.3, sb - 0.3, 2.9, 5.2, back + 0.1, 0x2a3238)
	_rect(f, sa + 0.15, sb - 0.15, 5.5, 6.3, back + 0.1, 0x0c0c0d)
	for k in 6:
		if k == 2 or k == 3:
			continue
		var ds := tc - 3.0 + k * 1.0
		_rect(f, ds + 0.04, ds + 0.96, 0.05, 2.6, back + 0.1, OAK)
		_rect(f, ds + 0.22, ds + 0.78, 0.75, 2.3, back + 0.13, 0x20262b)
	lm.sign("THE ARCADE", f.p(tc, back + 0.16, 3.9), f.yaw(), 0.7, Color("#d2ad55"))
	lm.sign("401", f.p(tc - 2.7, back + 0.16, 4.1), f.yaw(), 0.3, Color("#d2ad55"))
	lm.sign("401", f.p(tc + 2.7, back + 0.16, 4.1), f.yaw(), 0.3, Color("#d2ad55"))
	# Shaft and top.
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(t1, 0.5), Vector2(t1, -1.0), Vector2(t0, -1.0)]), Z_BASE, Z_WING, "redBrick", BRICK, {"glass": 0.0, "roof": -1, "parapet": false})
	lm.wall(_ring_f(f, [Vector2(t0, 0.5), Vector2(t1, 0.5), Vector2(t1, -15.0), Vector2(t0, -15.0)]), Z_WING, Z_TOWER, "redBrick", BRICK, {"glass": 0.0, "roof": ROOF})
	var d := 0.5
	for x: float in [-2.6, -1.3, 0.0, 1.3, 2.6]:
		_win(f, tc + x, 0.75, 10.5, 12.9, d, true, int(x * 4.0) + 20)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.75, 13.7, 14.0, TRIMSTONE)
	_giant_arch(f, tc, 4.6, 14.4, 24.9, d, 3, 2, 55)
	for k in 3:
		for sd: float in [-3.9, 3.9]:
			_win(f, tc + sd, 0.8, 14.9 + 2.75 * k, 16.9 + 2.75 * k, d, false, k * 7 + int(sd) + 3)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.9, Z_C1 - 0.5, Z_C1, TRIMSTONE)
	for x: float in [-4.1, -1.4, 1.4, 4.1]:
		_win(f, tc + x, 1.5, Z_C1 + 0.9, Z_C2 - 0.8, d, false, int(x * 3.0) + 60)
	_box(f, t0 - 0.1, t1 + 0.1, 0.3, 0.85, Z_C2 - 0.35, Z_C2, TRIMSTONE)
	for x: float in [-3.4, 0.0, 3.4]:
		_arch(f, tc + x, 2.3, 31.0, 40.1, d + 0.05, IRON)
		for k in 3:
			_pane(f, tc + x - 0.95, tc + x - 0.08, 31.3 + 2.55 * k, 33.3 + 2.55 * k, d + 0.09, int(x) * 5 + k + 70)
			_pane(f, tc + x + 0.08, tc + x + 0.95, 31.3 + 2.55 * k, 33.3 + 2.55 * k, d + 0.09, int(x) * 5 + k + 80)
	_box(f, t0 - 0.15, t1 + 0.15, 0.3, 0.9, 41.3, 42.0, TRIMSTONE)
	_box(f, t0 - 0.15, t1 + 0.15, 0.3, 0.8, Z_TOWER - 0.4, Z_TOWER, TRIMSTONE)
	for sx: float in [t0 + 0.5, t1 - 0.5]:
		_box(f, sx - 0.6, sx + 0.6, -0.2, 0.75, Z_WING, Z_TOWER + 0.9, BRICK)


# ---------------------------------------------------------------------------------------------------------------
# the arcade between the two blocks (the later walk-in atrium replaces the inside of this)

func _arcade_middle() -> void:
	lm.label = 1
	var top := 22.0
	# Five storeys of plain brick with punched windows: the ranges of shops and offices either side of the
	# arcade, wider on the west at the Superior end, stepping in on the east, cut on the skew at the Euclid block.
	var ring := _ring_pq([Vector2(-0.15, 18.6), Vector2(52.4, 18.6), Vector2(52.8, 56.9), Vector2(50.8, 56.9), Vector2(50.9, 61.7),
		Vector2(48.1, 61.7), Vector2(48.0, 89.6), Vector2(40.3, 106.6), Vector2(13.3, 92.0), Vector2(13.3, 43.4),
		Vector2(9.5, 43.3), Vector2(9.2, 51.0), Vector2(-0.15, 50.9)])
	lm.wall(ring, 0.0, top, "redBrick", COMMON, {"floor_h": 4.4, "bay": 2.5, "glass": 0.3, "roof": ROOF})
	_skylight(18.8, 91.0, top)


## The glass roof over the arcade from q0 (the Superior block) to q1 (the rotunda at the Euclid end, where it is
## rounded off under a lantern): low slopes, a raised monitor along the ridge.
func _skylight(q0: float, q1: float, base: float) -> void:
	lm.label = 2
	var hw := 9.0                    # half width at the eaves
	var mw := 2.2                    # half width of the monitor
	var eave := base + 0.6
	var mon := base + 5.2
	var mtop := mon + 0.9
	var ridge := base + 7.4
	# kerb
	for sx: float in [-1.0, 1.0]:
		lm.prop.add_box(_pq(AXIS + sx * hw, (q0 + q1) * 0.5, base + 0.3), Vector3(0.2, 0.3, (q1 - q0) * 0.5), SKY_FRAME, Basis(E3, Vector3.UP, -A3))
	for sx: float in [-1.0, 1.0]:
		var e0 := AXIS + sx * hw
		var m0 := AXIS + sx * mw
		var up := (E3 * (-sx * (mon - eave)) + Vector3.UP * (hw - mw)).normalized()
		if up.y < 0.0:
			up = -up
		lm.glass.add_quad(_pq(e0, q0, eave), _pq(e0, q1, eave), _pq(m0, q1, mon), _pq(m0, q0, mon), SKY_GLASS, 0.0, 0.0, up)
		# monitor wall and its glass top
		lm.prop.add_box(_pq(m0, (q0 + q1) * 0.5, (mon + mtop) * 0.5), Vector3(0.06, (mtop - mon) * 0.5, (q1 - q0) * 0.5), 0x8d979d, Basis(E3, Vector3.UP, -A3))
		var up2 := (E3 * (sx * (ridge - mtop)) + Vector3.UP * mw).normalized()
		lm.glass.add_quad(_pq(m0, q0, mtop), _pq(m0, q1, mtop), _pq(AXIS, q1, ridge), _pq(AXIS, q0, ridge), SKY_GLASS, 0.0, 0.0, up2)
		# rafters every 5.2 m and two purlins
		var slope := Vector2(hw - mw, mon - eave)
		var len := slope.length()
		var dir := (E3 * (-sx * slope.x) + Vector3.UP * slope.y) / len
		var nrm := (E3 * (sx * slope.y) + Vector3.UP * slope.x) / len
		var n := int((q1 - q0) / 5.2)
		for i in n + 1:
			var q := q0 + (q1 - q0) * i / n
			lm.prop.add_box(_pq((e0 + m0) * 0.5, q, (eave + mon) * 0.5) + nrm * 0.05, Vector3(len * 0.5, 0.07, 0.09), SKY_FRAME, Basis(dir, nrm, dir.cross(nrm)))
		for t: float in [0.34, 0.67]:
			lm.prop.add_box(_pq(lerpf(e0, m0, t), (q0 + q1) * 0.5, lerpf(eave, mon, t)) + nrm * 0.05, Vector3(0.06, 0.06, (q1 - q0) * 0.5), SKY_FRAME, Basis(E3, Vector3.UP, -A3))
	lm.prop.add_box(_pq(AXIS, (q0 + q1) * 0.5, ridge), Vector3(0.12, 0.1, (q1 - q0) * 0.5), SKY_FRAME, Basis(E3, Vector3.UP, -A3))
	# The rounded end over the rotunda: five flat glass facets, and the lantern.
	var seg := 5
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var b0 := _pq(AXIS + cos(a0) * hw, q1 + sin(a0) * hw, eave)
		var b1 := _pq(AXIS + cos(a1) * hw, q1 + sin(a1) * hw, eave)
		var t0 := _pq(AXIS + cos(a0) * mw, q1 + sin(a0) * mw, mon)
		var t1 := _pq(AXIS + cos(a1) * mw, q1 + sin(a1) * mw, mon)
		var nr := (b1 - b0).cross(t0 - b0).normalized()
		if nr.y < 0.0:
			nr = -nr
		lm.glass.add_quad(b0, b1, t1, t0, SKY_GLASS, 0.0, 0.0, nr)
		lm.prop.add_cyl(b0, t0, 0.09, 0.09, SKY_FRAME, 4)
		lm.prop.add_cyl(b0, b1, 0.14, 0.14, SKY_FRAME, 4)
	lm.prop.add_cyl(_pq(AXIS + hw * cos(PI), q1, eave), _pq(AXIS + mw * cos(PI), q1, mon), 0.09, 0.09, SKY_FRAME, 4)
	lm.prop.add_cyl(_pq(AXIS, q1, mon - 0.2), _pq(AXIS, q1, mon + 1.9), 2.6, 2.6, 0x8d979d, 8)
	lm.prop.add_cyl(_pq(AXIS, q1, mon + 0.5), _pq(AXIS, q1, mon + 1.5), 2.66, 2.66, 0x5c6a73, 8, 0.0, 0.0, false)
	lm.prop.add_cone(_pq(AXIS, q1, mon + 1.9), _pq(AXIS, q1, mon + 3.3), 2.9, 0x7f888d, 8)
