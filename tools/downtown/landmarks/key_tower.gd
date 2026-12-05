extends RefCounted
## Key Tower (127 Public Square, 1991, Cesar Pelli): the 57-storey granite shaft on the north side of Public Square,
## Ohio's tallest building: 271 m to the top of the stainless pyramid, 289 m to the spire tip.
## Sources and measurements: research/downtown-2026-12-04-key_tower.md
## Verified (photos named in the research file): square shaft turned with the downtown grid; a wide flat bay in the
##   middle of each face that runs to the top; corners that step back in tiers, the two upper corner tiers ending in
##   pale glass "lantern" storeys; the big low corner blocks with a glassier tier above them; the dark red granite
##   base; warm pink-tan granite; the stepped stainless pyramid on a cross plan, floodlit pale blue-white at night
##   with a red beacon under the spire; apex 271 m and tip 289 m (Wikipedia / far photos).
## Approximate: every tier height and half-width (measured off photos against the OSM footprints, about +-5 m in
##   height and +-1.5 m in plan); the number of pyramid steps (five here); window spacing; the entrance openings;
##   the dark glass link to the Society for Savings Building (seen in a 2018 photo; its 36 m height is estimated).
## No reference: roof surfaces of the setbacks; the north, east and west ground floors (they repeat the base grid).
## Not modelled on purpose: the four illuminated key logos on the pyramid (brand marks).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [122844679]

const C := Vector2(-1554.5, 160.3)          # centre of the shaft (OSM parts 333475670..1521965452)
const U := Vector2(0.8300, -0.5577)         # the tower's "east" axis in world (x, z): the grid is turned 33.9 degrees
const V := Vector2(0.5577, 0.8300)          # its "south" axis, towards Public Square
const A := 10.0                             # half-width of the bay in the middle of each face
const GRANITE := 0xa59a8e
const GRANITE_DK := 0x9b9084
const RED_BASE := 0x8c665c
const STEEL := 0xc2ced0
const STEEL_DK := 0xa9b8bb
const ROOF := 0x77726c


func _p(u: float, v: float) -> Vector2:
	return C + U * u + V * v


func _p3(u: float, y: float, v: float) -> Vector3:
	var q := _p(u, v)
	return Vector3(q.x, y, q.y)


## A square of half-width c with a bay of half-width a on each face standing out to f (or set back, f < c).
func _cross(c: float, a: float, f: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in [[-a, -f], [a, -f], [a, -c], [c, -c], [c, -a], [f, -a], [f, a], [c, a], [c, c], [a, c], [a, f], [-a, f],
			[-a, c], [-c, c], [-c, a], [-f, a], [-f, -a], [-c, -a], [-c, -c], [-a, -c]]:
		out.append(_p(q[0], q[1]))
	return out


func _box(u0: float, v0: float, u1: float, v1: float) -> PackedVector2Array:
	return PackedVector2Array([_p(u0, v0), _p(u1, v0), _p(u1, v1), _p(u0, v1)])


## One step of the pyramid: a short upright band, then sloped metal from a cross (corner half-width t[0], bay face
## t[1]) to (t[2], t[3]), closed on top; t[4]..t[5] are its heights and t[6] the height of the upright band. The bays
## in the middle of the faces stand out as stepped ribs, as on the real crown.
func _step(lm: LM, t: Array, glow: float) -> void:
	var r0 := _cross(t[0], t[0] * 0.56, t[1])
	var r1 := _cross(t[2], t[2] * 0.56, t[3])
	var y0: float = t[4]
	var ym: float = t[4] + t[6]
	var y1: float = t[5]
	for i in r0.size():
		var j := (i + 1) % r0.size()
		lm.prop.add_quad(Vector3(r0[i].x, y0, r0[i].y), Vector3(r0[j].x, y0, r0[j].y), Vector3(r0[j].x, ym, r0[j].y),
			Vector3(r0[i].x, ym, r0[i].y), STEEL, glow, 1.0)
		lm.prop.add_quad(Vector3(r0[i].x, ym, r0[i].y), Vector3(r0[j].x, ym, r0[j].y), Vector3(r1[j].x, y1, r1[j].y),
			Vector3(r1[i].x, y1, r1[i].y), STEEL_DK, glow * 0.8, 1.0)
	var idx := Geometry2D.triangulate_polygon(r1)
	for i in range(0, idx.size(), 3):
		lm.prop.add_tri(Vector3(r1[idx[i]].x, y1, r1[idx[i]].y), Vector3(r1[idx[i + 1]].x, y1, r1[idx[i + 1]].y),
			Vector3(r1[idx[i + 2]].x, y1, r1[idx[i + 2]].y), 0x8f999c, glow * 0.3, 0.0, Vector3.UP)


func build(lm: LM) -> void:
	var shaft := {"floor_h": 4.0, "bay": 1.55, "glass": 0.5, "roof": ROOF, "parapet": false}
	var lantern := {"floor_h": 4.0, "bay": 1.55, "glass": 0.86, "roof": -1, "solid": false}

	# --- the dark red granite base: double-height openings, then a row of wide windows (Terminal Tower view, 2022)
	lm.label = 2
	var sq: PackedVector2Array = _box(-22.4, -22.4, 22.4, 22.4)
	lm.wall(sq, 0.0, 8.0, "panel", RED_BASE, {"floor_h": 8.0, "bay": 4.48, "glass": 0.5, "roof": -1, "parapet": false})
	lm.wall(sq, 8.0, 12.0, "panel", RED_BASE, {"floor_h": 4.0, "bay": 4.48, "glass": 0.62, "roof": -1, "parapet": false})

	# --- the shaft: one ring per band of storeys; [y0, y1, corner half-width, bay face]
	lm.label = 1
	for b in [[12.0, 40.0, 22.4, 21.4], [40.0, 68.0, 20.9, 21.4], [68.0, 108.0, 19.6, 21.4], [108.0, 184.0, 19.6, 20.4],
			[184.0, 200.0, 17.8, 20.4], [200.0, 228.0, 17.8, 19.5], [228.0, 232.0, 16.9, 19.5]]:
		lm.wall(_cross(b[2], A, b[3]), b[0], b[1], "panel", GRANITE, shaft)
	# The corner blocks at the foot have squarer, sparser windows; the tier above them is glassier.
	for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var u0: float = (A + 0.06) * s.x
		var v0: float = (A + 0.06) * s.y
		lm.wall(_box(u0, v0, 22.52 * s.x, 22.52 * s.y), 12.0, 40.0, "panel", GRANITE_DK,
			{"floor_h": 4.0, "bay": 2.6, "glass": 0.34, "roof": -1, "solid": false})
		lm.wall(_box(u0, v0, 21.02 * s.x, 21.02 * s.y), 40.0, 68.0, "panel", GRANITE,
			{"floor_h": 4.0, "bay": 1.9, "glass": 0.74, "roof": -1, "solid": false})
		# the glass lantern storeys that end the two upper corner tiers
		lm.wall(_box(u0, v0, 19.74 * s.x, 19.74 * s.y), 176.0, 184.0, "curtain", 0xaebdc4, lantern)
		lm.wall(_box(u0, v0, 17.94 * s.x, 17.94 * s.y), 220.0, 228.0, "curtain", 0xaebdc4, lantern)
	# The dark slots where the bays meet the corners (above the glassy tier), and the lighter finned parapets that
	# end the two lower lengths of each bay.
	for k in 4:
		var rot := Basis(Vector3.UP, 0.5917 - k * PI * 0.5)
		var e := U.rotated(k * PI * 0.5)        # this face's sideways axis
		var n := V.rotated(k * PI * 0.5)        # this face's outward axis
		for sgn in [-1.0, 1.0]:
			for z in [[68.0, 184.0, 19.6], [184.0, 228.0, 17.8]]:
				var at: Vector2 = C + e * (sgn * (A + 0.35)) + n * (z[2] + 0.02)
				lm.prop.add_box(Vector3(at.x, (z[0] + z[1]) * 0.5, at.y), Vector3(0.35, (z[1] - z[0]) * 0.5, 0.12), 0x4c4743, rot)
		for z in [[108.0, 20.9], [200.0, 19.95]]:
			var at2: Vector2 = C + n * z[1]
			lm.prop.add_box(Vector3(at2.x, z[0] + 0.7, at2.y), Vector3(A, 0.7, 0.5), 0xb9afa3, rot)
	# The Public Square entrance: a wide double-height glazed opening with a flat canopy and two side doors.
	var yaw := Basis(Vector3.UP, 0.5917)
	lm.prop.add_box(_p3(0.0, 3.9, 22.42), Vector3(4.4, 3.9, 0.1), 0x262c31, yaw)
	lm.prop.add_box(_p3(0.0, 4.1, 23.2), Vector3(4.9, 0.14, 0.9), 0x6a6d70, yaw)
	for du in [-2.2, 0.0, 2.2]:
		lm.prop.add_box(_p3(du, 3.9, 22.5), Vector3(0.07, 3.9, 0.07), 0x8d9296, yaw)
	for du in [-8.9, 8.9]:
		lm.prop.add_box(_p3(du, 1.6, 22.42), Vector3(1.3, 1.6, 0.1), 0x262c31, yaw)
		lm.prop.add_box(_p3(du, 3.4, 23.0), Vector3(1.7, 0.12, 0.7), 0x6a6d70, yaw)
	# The dark glass link to the Society for Savings Building on the west side (photo: Key Center, 2018).
	lm.wall(_box(-25.35, -2.0, -22.3, 15.0), 0.0, 36.0, "curtain", 0x30363b, {"floor_h": 4.0, "bay": 1.5, "glass": 0.92, "roof": ROOF})

	# --- the crown: a stepped stainless pyramid on the cross plan, 232 m to 271 m, floodlit at night
	var glow := 0.4
	# [corner half-width, bay face] at the foot and at the top of each step, its two heights, its upright band
	for t in [[16.3, 18.9, 13.8, 17.0, 232.0, 241.5, 4.0], [12.6, 15.6, 10.2, 12.8, 241.5, 250.5, 2.0],
			[8.8, 11.2, 6.0, 7.8, 250.5, 260.0, 2.0], [4.9, 6.4, 2.9, 3.8, 260.0, 267.0, 1.6], [2.1, 2.8, 0.8, 1.1, 267.0, 271.0, 1.0]]:
		_step(lm, t, glow)
	# the spire and its red beacon
	lm.prop.add_cyl(_p3(0, 271.0, 0), _p3(0, 273.0, 0), 0.75, 0.45, 0xb9c0c1, 8, glow)
	lm.prop.add_cyl(_p3(0, 273.0, 0), _p3(0, 289.0, 0), 0.32, 0.06, 0xd0d4d4, 6)
	lm.prop.add_sphere(_p3(0, 273.4, 0), 0.7, 0xff2a1e, 1.0, 1.0)

	# --- the paved forecourt towards Public Square (inside the OSM lot) and the name
	var q := [_p3(-22.4, 0.05, 22.4), _p3(22.4, 0.05, 22.4), _p3(22.4, 0.05, 32.0), _p3(-22.4, 0.05, 32.0)]
	lm.flat.add_quad(q[0], q[1], q[2], q[3], 0xa9a29a, 0.0, 0.0, Vector3.UP)
	lm.sign("KEY TOWER", _p3(0.0, 9.0, 22.5), 0.5917, 0.8, Color("#e9e2d4"))
