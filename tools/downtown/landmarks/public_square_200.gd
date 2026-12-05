extends RefCounted
## 200 Public Square (1985, HOK; built as the Sohio / BP America Building, renamed 200 Public Square in 2005): the
## 45-storey, 201 m rose-granite slab on the east side of Public Square, bent in the middle so its two wings stand
## square to Superior and Euclid avenues, with a glass atrium between two low granite wings facing the square.
## Sources and measurements: research/downtown-2026-12-04-public_square_200.md
## Verified (photos named in the research file, plus the OSM parts they agree with): the bent slab, 31 m deep with
##   each west face about 37 m long; its ends and east corners cut back in 4 m steps, and the same steps repeated in
##   height so the top falls away in three steps to each end; the dark glazed strips either side of the crease on the
##   west face; the three rows of tall dark slots at the top; the three round windows at the foot of each end; the
##   low wings stepping up in terraces; the dark glass atrium with its stepped glass roof and the big clear arch;
##   pink-brown granite; the lit top band at night; the names on the building (photos of 2022 and 2025).
## Approximate: the heights of the top steps (10.5 m each, counted from window rows), of the terraces (24 to 38 m,
##   OSM gives 33 and 38) and of the atrium roof (26 m at the front to 52 m at the tower); the atrium's width; the
##   arch size; window spacing; ground floor openings.
## No reference: the east face (no photo viewed): it repeats the west face's window grid, without the glazed strips.
## Not modelled on purpose: the tenant logos (plain text names only).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [112985831]

const WC := Vector2(-1370.9, 269.3)         # the crease of the tower's west face (OSM part 333522137)
const N_AL := Vector2(-0.560, -0.828)       # north wing: along it, towards Superior Avenue
const N_AC := Vector2(0.829, -0.560)        # north wing: across it, towards the east
const S_AL := Vector2(0.175, 0.984)         # south wing: along it, towards Euclid Avenue
const S_AC := Vector2(0.984, -0.175)        # south wing: across it, towards the east
const T := 0.2135                           # tan of half the bend (12 degrees)
const AL := [25.5, 29.4, 33.5, 37.5]        # the 4 m steps along a wing (OSM outline, wing frame)
const AC := [17.4, 22.2, 26.4, 31.1]        # the steps across it, from the west face
const GRANITE := 0xa68c82
const GRANITE_LT := 0xb39184
const GLASS_DK := 0x2d3339
const ROOF := 0x6f6661
const YAW_N := -0.9767                      # a sign on the north wing's west face
const YAW_S := -1.3948                      # a sign on the south wing's west face


## A point in a wing's frame: wing 0 north, 1 south; metres along the wing from the crease, metres across from the
## west face (negative: out towards Public Square).
func _w(wing: int, along: float, across: float) -> Vector2:
	if wing == 0:
		return WC + N_AL * along + N_AC * across
	return WC + S_AL * along + S_AC * across


func _w3(wing: int, along: float, across: float, y: float) -> Vector3:
	var q := _w(wing, along, across)
	return Vector3(q.x, y, q.y)


## The point on the crease (the line both wings share) at a distance across.
func _crease(across: float) -> Vector2:
	return _w(0, -across * T, across)


## Half of tower tier k (0 the full footprint .. 3 the top) as (along, across) pairs from the west crease round the
## end to the east crease. The corners are cut in steps; tier k is one step smaller than tier k - 1.
func _half(k: int) -> Array:
	var imax := 3 - k
	var out: Array = []
	if k <= 2:
		out.append_array([[AL[2 - k], 0.0], [AL[2 - k], 3.9], [AL[imax], 3.9]])
	else:
		out.append([AL[0], 3.9])
	out.append([AL[imax], AC[0]])
	for m in range(1, imax + 1):
		out.append([AL[imax - m], AC[m - 1]])
		out.append([AL[imax - m], AC[m]])
	return out


func _tier(k: int) -> PackedVector2Array:
	var h := _half(k)
	var ring := PackedVector2Array()
	ring.append(_crease(0.0 if k <= 2 else 3.9))
	for q in h:
		ring.append(_w(0, q[0], q[1]))
	ring.append(_crease(AC[3 - k]))
	for i in range(h.size() - 1, -1, -1):
		ring.append(_w(1, h[i][0], h[i][1]))
	return ring


## Where the atrium ends and a low wing begins, in metres along, at a distance across.
func _g(across: float) -> float:
	return 16.0 - T * across


## One arm of a terrace of the low building: out to `a` along the street side and `f` towards the square.
func _arm(wing: int, a: float, f: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	if _g(-f) < a:
		ring.append(_w(wing, _g(-f), -f))
		ring.append(_w(wing, a, -f))
	else:
		ring.append(_w(wing, a, -(a - 16.0) / T))
	ring.append(_w(wing, a, 0.3))
	ring.append(_w(wing, _g(0.3), 0.3))
	return ring


func build(lm: LM) -> void:
	# --- the tower: four nested tiers, each one 4 m step shorter and narrower than the one below
	lm.label = 2
	var office := {"floor_h": 4.24, "bay": 3.0, "glass": 0.42, "roof": ROOF, "parapet": false}
	var t0: PackedVector2Array = _tier(0)
	lm.wall(t0, 0.0, 12.6, "panel", GRANITE, {"floor_h": 6.3, "bay": 4.1, "glass": 0.5, "roof": -1, "parapet": false})
	lm.wall(t0, 12.6, 169.5, "panel", GRANITE, office)
	lm.label = 1
	var tops := [169.5, 180.0, 190.5, 201.0]
	for k in [1, 2, 3]:
		lm.wall(_tier(k), tops[k - 1], tops[k], "panel", GRANITE, {"floor_h": 3.5, "bay": 3.0, "glass": 0.36, "roof": ROOF})
	# On the west face: the glazed strips either side of the crease, the rows of tall dark slots in the top three
	# tiers, and the pale top band that is lit at night.
	for wing in 2:
		# (an open wall faces the left of its direction, so the south wing's runs are given end first)
		var strip := PackedVector2Array([_w(wing, 1.2, -0.06), _w(wing, 15.2, -0.06)])
		if wing == 1:
			strip.reverse()
		lm.wall(strip, 54.0, 169.5, "panel", GRANITE, {"floor_h": 4.24, "bay": 2.8, "glass": 0.84, "open": true, "solid": false, "parapet": false})
		for k in [1, 2, 3]:
			var ac := -0.06 if k < 3 else 3.84
			var slots := PackedVector2Array([_w(wing, 2.0, ac), _w(wing, 17.6 if k < 3 else 15.0, ac)])
			if wing == 1:
				slots.reverse()
			lm.wall(slots, tops[k - 1] + 1.6, tops[k] - (1.6 if k < 3 else 4.2), "panel", GRANITE,
				{"floor_h": 12.0, "bay": 2.6, "glass": 0.56, "open": true, "solid": false, "parapet": false})
		var band := [_w3(wing, 0.4, 3.82, 197.6), _w3(wing, 25.2, 3.82, 197.6), _w3(wing, 25.2, 3.82, 200.6), _w3(wing, 0.4, 3.82, 200.6)]
		if wing == 0:
			band.reverse()
		lm.prop.add_quad(band[0], band[1], band[2], band[3], 0xc7ae9f, 0.5, 1.0)
		# three round windows at the foot of each end (photo from the Mall, 2025)
		for i in 3:
			var at := _w3(wing, 37.5, 6.6 + i * 4.0, 15.5)
			var out := _w3(wing, 37.68, 6.6 + i * 4.0, 15.5)
			lm.prop.add_cyl(at, out, 1.25, 1.25, 0x242a30, 14)

	# --- the low building towards the square: granite wings stepping up in four terraces
	lm.label = 1
	var steps := [[37.5, 59.5, 24.0], [33.6, 55.0, 28.5], [29.6, 50.5, 33.0], [25.2, 46.4, 38.0]]
	for wing in 2:
		for i in steps.size():
			var s: Array = steps[i]
			var y0: float = 0.0 if i == 0 else steps[i - 1][2]
			var o := {"floor_h": 4.8, "bay": 4.5, "glass": 0.5, "roof": ROOF, "storefront": true} if i == 0 \
				else {"floor_h": 4.5, "bay": 3.0, "glass": 0.34, "roof": ROOF}
			lm.wall(_arm(wing, s[0], s[1]), y0, s[2], "panel", GRANITE, o)

	# --- the atrium between them: a dark glass front with a clear arch, and a stepped glass roof up to the tower
	var front := PackedVector2Array([_w(1, _g(-57.5) - 0.1, -57.5), _crease(-57.5), _w(0, _g(-57.5) - 0.1, -57.5)])
	lm.wall(front, 0.0, 26.0, "curtain", GLASS_DK, {"floor_h": 3.25, "bay": 2.2, "glass": 0.9, "open": true, "roof": -1})
	var cs := [-57.5, -43.0, -28.5, -14.0, 0.25]
	var h := 26.0
	for j in 4:
		var c0: float = cs[j]
		var c1: float = cs[j + 1]
		var h1 := h + 5.0
		for wing in 2:
			var a0 := _w3(wing, -c0 * T, c0, h)
			var b0 := _w3(wing, _g(c0) - 0.1, c0, h)
			var a1 := _w3(wing, -c1 * T, c1, h1)
			var b1 := _w3(wing, _g(c1) - 0.1, c1, h1)
			if wing == 1:
				lm.prop.add_quad(a0, b0, b1, a1, GLASS_DK if j % 2 == 0 else 0x353c43, 0.0, 0.0)
			else:
				lm.prop.add_quad(b0, a0, a1, b1, GLASS_DK if j % 2 == 0 else 0x353c43, 0.0, 0.0)
			# the side of the atrium above the terraces
			var g0 := Vector3(b0.x, 20.0, b0.z)
			var g1 := Vector3(b1.x, 20.0, b1.z)
			if wing == 1:
				lm.prop.add_quad(b0, g0, g1, b1, 0x30373d)
			else:
				lm.prop.add_quad(g0, b0, b1, g1, 0x30373d)
			if j < 3:                                    # the upright glass between two slopes of the roof
				var a2 := a1 + Vector3(0, 2.0, 0)
				var b2 := b1 + Vector3(0, 2.0, 0)
				if wing == 1:
					lm.prop.add_quad(a1, b1, b2, a2, 0x3b434a)
				else:
					lm.prop.add_quad(b1, a1, a2, b2, 0x3b434a)
		h = h1 + 2.0
	# the clear arch in the glass front: upright strips of paler glass under a flat arc, 13.5 m either side of the crease
	for wing in 2:
		var a_c: float = 57.5 * T          # the crease, in metres along, at the front
		for i in 9:
			var d0 := i * 1.5
			var d1 := d0 + 1.5
			var y0a := 17.0 * sqrt(maxf(0.0, 1.0 - pow(d0 / 13.6, 2.0)))
			var y1a := 17.0 * sqrt(maxf(0.0, 1.0 - pow(d1 / 13.6, 2.0)))
			var p0 := _w3(wing, a_c + d0, -57.62, 0.0)
			var p1 := _w3(wing, a_c + d1, -57.62, 0.0)
			var q0 := Vector3(p0.x, y0a, p0.z)
			var q1 := Vector3(p1.x, y1a, p1.z)
			if wing == 0:
				lm.prop.add_quad(p1, p0, q0, q1, 0x6c8493)
			else:
				lm.prop.add_quad(p0, p1, q1, q0, 0x6c8493)

	# --- names, as plain text (photos of 2022 and 2025 show these tenants' signs; no logos)
	lm.sign("Huntington", _w3(0, 13.0, 3.7, 199.1), YAW_N, 2.6, Color("#f4f4f0"))
	lm.sign("200 PUBLIC SQUARE", _w3(0, 57.5 * T + 5.5, -57.8, 5.2), YAW_N, 0.7, Color("#efe9df"))
	lm.sign("Huntington", _w3(0, 33.2, -59.7, 20.5), YAW_N, 1.3, Color("#f4f4f0"))
	lm.sign("CLIFFS", _w3(1, 33.2, -59.7, 20.5), YAW_S, 1.3, Color("#f4f4f0"))
