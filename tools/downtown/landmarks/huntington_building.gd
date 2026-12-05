extends RefCounted
## The Centennial, 925 Euclid Avenue (1924; built as the Union Trust Building, later the Union Commerce Building, the
## Huntington Building and The 925 Building): the 21-storey limestone block filling the corner of Euclid Avenue and
## East 9th Street through to Chester Avenue. Renamed The Centennial by its owner in 2018; the redevelopment never
## started, the last bank branch left on 1 December 2023, the property went into receivership in January 2026 and a
## court sale was under way in autumn 2026 (outcome not found). Shown as it stands in the latest photo (June 2024):
## doors shut, no name on the friezes. Whether anyone still occupies it is not confirmed by a source I opened.
## Sources and photo list: research/downtown-2026-12-04-huntington_building.md
##
## This building is inside the old campus map, whose plain 88 m box (OSM 4682394) cannot be removed, so the model
## ENCLOSES it: the ground-floor wall is 0.3 m outside the old footprint, everything above the columns is 1.6 m
## outside it, and the roof is at 88.4 m.
##
## Verified (Commons photos named in the research file; 1924 first-floor plan): the plan shape and the three street
##   fronts; height 88.09 m / 21 storeys (Wikipedia); giant fluted columns along Euclid (eight) and East 9th between
##   one-bay corner piers, under a deep plain entablature; flat pilasters on Chester; the storey above the
##   entablature closed by an ornamental belt; a plain shaft of paired windows; a belt, then two-storey windows and
##   a heavy cornice at the top; bronze door frames between the columns; the brown sign box on the Euclid and East
##   9th corner; the corner mast; friezes blank (2024 photo).
## Approximate: all storey heights (scaled from the photos to 88.4 m), the column count on East 9th (sixteen, from
##   the bay width), column and pier sizes, evenly spaced windows where the real ones are paired, where the East 9th
##   doors are, all colours (judged by eye).
## No reference: the east (rear) walls and the light courts behind them, which the old box fills anyway; the roof.
##   The window shader lights some rooms at night although the building is empty: it cannot be told otherwise.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := []

const OLD := [Vector2(-911.7, 224.5), Vector2(-920.1, 176.0), Vector2(-926.7, 166.7), Vector2(-881.5, 136.1),
	Vector2(-904.1, 102.7), Vector2(-999.8, 168.3), Vector2(-957.1, 233.3)]
const STONE := 0xb4aea1
const STONE_L := 0xbfb9ac
const STONE_D := 0xa09a8e
const BACK := 0x8d877b
const BRONZE := 0x6a5536
const ROOF := 0x6f7072

const Y_COL := 14.6          # underside of the entablature
const Y_ENT := 18.6          # top of the base cornice
const Y_BELT := 76.4         # belt under the top storeys
const Y_TOPWIN := 85.6
const Y_ROOF := 88.4
const OUT_BASE := 0.3
const OUT_UP := 1.6


func build(lm: LM) -> void:
	var old := PackedVector2Array(OLD)
	var centre := Vector2.ZERO
	for p in old:
		centre += p / old.size()
	var base: PackedVector2Array = lm.inset(old, -OUT_BASE)
	var up: PackedVector2Array = lm.inset(old, -OUT_UP)

	# Ground storeys behind the columns: tall bronze-framed windows, shop glass at the pavement.
	lm.label = 2
	lm.wall(base, 0.0, Y_COL, "limestone", BACK, {"dark": true, "floor_h": 4.87, "bay": 4.2, "glass": 0.72, "storefront": true, "parapet": false, "roof": -1})
	# Entablature (blank frieze), then the shaft: fifteen storeys of windows, the top storeys, the cornice.
	lm.wall(up, Y_COL, Y_ENT, "limestone", STONE, {"glass": 0.0, "parapet": false, "floor": true, "roof": -1})
	lm.wall(up, Y_ENT, Y_BELT, "limestone", STONE, {"dark": true, "floor_h": 3.853, "bay": 2.1, "glass": 0.55, "parapet": false, "roof": -1})
	lm.wall(up, Y_BELT, Y_TOPWIN, "limestone", STONE, {"dark": true, "floor_h": 9.2, "bay": 4.2, "glass": 0.5, "parapet": false, "roof": -1})
	lm.wall(up, Y_TOPWIN, Y_ROOF, "limestone", STONE_L, {"glass": 0.0, "roof": ROOF})
	_course(lm, up, 0.12, Y_COL + 1.0, Y_COL + 1.2, STONE_L)
	_course(lm, up, 0.55, Y_ENT - 0.7, Y_ENT, STONE_L)
	_course(lm, up, 0.3, 22.2, 22.9, STONE_D)
	_course(lm, up, 0.35, Y_BELT - 0.1, Y_BELT + 0.6, STONE_D)
	_course(lm, up, 1.0, Y_TOPWIN + 1.0, Y_TOPWIN + 1.9, STONE_L)

	# Street fronts: Chester (pilasters), East 9th and Euclid (columns), each between one-bay corner piers.
	var fronts := [[old[4], old[5], false], [old[5], old[6], true], [old[6], old[0], true]]
	for f in fronts:
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		if n.dot((a + b) * 0.5 - centre) < 0.0:
			n = -n
		var len := a.distance_to(b)
		var bays := int(round(len / 4.2))
		var bay := len / bays
		var basis := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(n.x, 0, n.y))
		for i in [0, bays - 1]:                                             # corner piers, one bay wide
			var c: Vector2 = a + d * ((i + 0.5) * bay) + n * ((OUT_BASE + OUT_UP) * 0.5)
			lm.prop.add_box(Vector3(c.x, Y_COL * 0.5, c.y), Vector3(bay * 0.5 + 0.9, Y_COL * 0.5, (OUT_UP - OUT_BASE) * 0.5 + 0.02), STONE, basis)
		for i in range(2, bays - 1):
			var c: Vector2 = a + d * (i * bay) + n * 0.87
			if f[2]:
				lm.prop.add_box(Vector3(c.x, 0.5, c.y), Vector3(0.85, 0.5, 0.72), STONE_D, basis)
				lm.prop.add_cyl(Vector3(c.x, 1.0, c.y), Vector3(c.x, Y_COL - 1.2, c.y), 0.72, 0.62, STONE_L, 10, 0.0, 0.0, false)
				lm.prop.add_box(Vector3(c.x, Y_COL - 0.6, c.y), Vector3(0.95, 0.6, 0.72), STONE_L, basis)
			else:
				var q: Vector2 = a + d * (i * bay) + n * ((OUT_BASE + OUT_UP) * 0.5)
				lm.prop.add_box(Vector3(q.x, Y_COL * 0.5, q.y), Vector3(0.7, Y_COL * 0.5, (OUT_UP - OUT_BASE) * 0.5), STONE, basis)

	# Bronze door frames between the columns: three on Euclid, two on East 9th. Doors shut.
	var e_a: Vector2 = old[6]
	var e_b: Vector2 = old[0]
	_doors(lm, e_a, e_b, centre, [4, 5, 6])
	_doors(lm, old[6], old[5], centre, [3, 4])
	var ed := (e_b - e_a).normalized()
	var en := Vector2(ed.y, -ed.x)
	if en.dot((e_a + e_b) * 0.5 - centre) < 0.0:
		en = -en
	var e_len := e_a.distance_to(e_b)
	var e_bay := e_len / int(round(e_len / 4.2))
	var sp: Vector2 = e_a + ed * (5.5 * e_bay) + en * (OUT_BASE + 0.66)
	var yaw := atan2(en.x, en.y)
	var pp: Vector2 = e_a + ed * (5.5 * e_bay) + en * (OUT_BASE + 0.3)
	lm.prop.add_box(Vector3(pp.x, 4.95, pp.y), Vector3(1.6, 0.6, 0.32), 0x2a241c, Basis(Vector3(ed.x, 0, ed.y), Vector3.UP, Vector3(en.x, 0, en.y)))   # name panel
	lm.sign("THE CENTENNIAL", Vector3(sp.x, 5.15, sp.y), yaw, 0.3, Color("#d9d2c0"))
	lm.sign("925 EUCLID AVENUE", Vector3(sp.x, 4.75, sp.y), yaw, 0.2, Color("#d9d2c0"))
	lm.sign("CLOSED", Vector3(sp.x, 2.3, sp.y), yaw, 0.22, Color("#d9d2c0"))

	# The brown sign box on the Euclid and East 9th corner (its faces are blank now) and the corner mast.
	var corner: Vector2 = up[_nearest(up, old[6])]
	var out := (corner - centre).normalized()
	var cb := Basis(Vector3.UP, atan2(out.x, out.y))
	var cp := Vector3(corner.x + out.x * 0.9, 6.6, corner.y + out.y * 0.9)
	lm.prop.add_box(cp, Vector3(0.85, 1.5, 0.85), 0x6b4a3a, cb)
	lm.prop.add_cone(cp + Vector3(0, -1.5, 0), cp + Vector3(0, -2.5, 0), 0.9, 0x6b4a3a, 6)
	lm.prop.add_cone(cp + Vector3(0, 1.5, 0), cp + Vector3(0, 2.0, 0), 0.9, 0x8a5a45, 6)
	lm.label = 1
	lm.prop.add_cyl(Vector3(corner.x - out.x * 2.5, Y_ROOF, corner.y - out.y * 2.5), Vector3(corner.x - out.x * 2.5, Y_ROOF + 13.0, corner.y - out.y * 2.5), 0.12, 0.05, 0x8a8a86, 6)


func _nearest(ring: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in ring.size():
		if ring[i].distance_to(p) < ring[best].distance_to(p):
			best = i
	return best


## A projecting course right round `ring`: `out` metres proud, from y0 to y1.
func _course(lm: LM, ring: PackedVector2Array, out: float, y0: float, y1: float, colour: int) -> void:
	var centre := Vector2.ZERO
	for p in ring:
		centre += p / ring.size()
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x)
		var probe := (a + b) * 0.5 + n * 0.05
		if Geometry2D.is_point_in_polygon(probe, ring):
			n = -n
		var c := (a + b) * 0.5 + n * (out * 0.5 - 0.1)
		lm.prop.add_box(Vector3(c.x, (y0 + y1) * 0.5, c.y), Vector3(a.distance_to(b) * 0.5 + out, (y1 - y0) * 0.5, out * 0.5 + 0.1), colour,
			Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(n.x, 0, n.y)))


## Bronze door frames in the given bays of the front from a to b (bays counted from a).
func _doors(lm: LM, a: Vector2, b: Vector2, centre: Vector2, at: Array) -> void:
	var d := (b - a).normalized()
	var n := Vector2(d.y, -d.x)
	if n.dot((a + b) * 0.5 - centre) < 0.0:
		n = -n
	var len := a.distance_to(b)
	var bay := len / int(round(len / 4.2))
	var basis := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(n.x, 0, n.y))
	for i in at:
		var c: Vector2 = a + d * ((i + 0.5) * bay) + n * (OUT_BASE + 0.3)
		lm.prop.add_box(Vector3(c.x, 2.1, c.y), Vector3(1.35, 2.1, 0.3), BRONZE, basis)
		lm.prop.add_box(Vector3(c.x, 1.3, c.y) + Vector3(n.x, 0, n.y) * 0.26, Vector3(0.85, 1.3, 0.06), 0x2a241c, basis)
