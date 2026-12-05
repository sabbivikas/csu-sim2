extends SceneTree
## The Arcade (Cleveland, 1890): the walk-in atrium. One interior chunk, in_DT_arcade.
##     godot --headless --path . --script res://tools/downtown/interiors/arcade.gd
## Writes world/chunks/in_DT_arcade.scn and world/manifest_parts/dt_in_arcade.json (kind "interior").
## Sources: research/downtown-2026-12-05-interiors.md section 1, data/downtown/interiors.json ("arcade"), the HABS
## sheets and dated photos in private/downtown/photos/interiors/arcade/ (reference only: nothing is copied from a
## photo; every surface is a flat colour or a kit pattern). Build note: research/downtown-2026-12-05-interiors-build-arcade.md
##
## Frame: the exterior's (tools/downtown/landmarks/arcade.gd): world = W0 + E * p + A * q, p east along Superior,
## q south along the arcade, the arcade axis at p = 31. Here local x = p, local z = q, and u = p - 31.
##
## THE FLAT WORLD (decided by the owner's brief, 5 Dec 2026): the game ground is flat, so level 1's floor is y = 0
## along its whole length and BOTH street doors are at y = 0. The real building has Euclid Avenue 3.66 m (12 ft,
## verified, HABS) above Superior Avenue and the Euclid door meets level 2. That rise does not exist here:
## APPROXIMATE. It is taken up by a stair of 28 risers inside the Euclid passage (NO REFERENCE: there is no such
## stair in the building), so that you still arrive from Euclid at balcony height with the well opening ahead.
##
## VERIFIED (HABS OH-2119 data pages and measured drawings of 1962; photos of 2022-11-05 and 2026-05-31):
##   atrium 71.0 m long between the two rotunda centres; level-1 hall 7.6 m wide; balconies of levels 4 and 5
##   1.5 m wide; roof arches 15.19 m span and 7.0 m rise with a louvre monitor 6.1 m wide and 3.05 m high, its top
##   30.5 m over the floor; the north stair's form (two side flights of 14 risers up to a bowed landing, one middle
##   flight back to the gallery over the entrance; installed 1930); the grand stair at the Euclid end with a passage
##   each side of it on level 1; the Euclid passage turned 23 degrees (24.8 here: it is aimed at the exterior model's
##   Euclid doorway); the signs US POSTAL SERVICE (west) and
##   FITNESS CENTER (east) on level 1; warm string lights across the well; the flag on the axis; cafe tables on
##   level 2; a clock on the bridge.
## APPROXIMATE (scaled from HABS sheets 4, 6 and 15, about +/- 0.5 m, or judged from photos): level heights
##   (4.5, 9.0, 13.4, 17.3, eaves 20.4, ridge 27.4); the widths of levels 2 and 3; the 15 bays (4.73 m here so that
##   15 make the verified 71.0 m; the research scales 4.8 m); the bridge (1.9 m wide at q 50.8); the stairs'
##   positions along the axis; rotunda radii; every colour; the shopfronts' and room fronts' divisions; lamps;
##   which bay carries the two named signs (the second from the north, by the photos); both street doors' places
##   (set on the exterior model's own entrance recesses so the two models meet).
## NO REFERENCE: what is under the north stair's landing and the middle flight today (built solid); the walls of the
##   Superior entrance hall and of the gallery over it; the level-1 room under the Euclid rotunda (its form is on
##   the 1962 plan, its fitting out is not known); the Euclid passage's walls, ceiling and stair; the side of the
##   entrance hall the hotel lobby opens from; where any other tenant on the owner's lists is (they are not named:
##   those shopfronts are plain); which units are vacant.
## SEASONAL (stage 5; key "arcade_holiday", dates in scripts/downtown/seasons.gd: the usual weeks, 27 Nov to 2 Jan,
##   approximate: no 2026 source): the holiday decorations, all under one node "Season_arcade_holiday" that is a
##   direct child of the chunk's root (scripts/downtown/downtown.gd shows it, and switches its StaticBody3D's shapes
##   on, only inside the dates). One mesh with the kit's material (lights are UV.x 2.0, like the string lights' bulbs)
##   and ready-made cylinder shapes for the tree, which tools/bake_collision.gd leaves alone (it only reworks
##   triangle meshes). Approximate (an article of 18 Dec 2023 and photos of 27 Nov and 14 Dec 2021, CC BY 2.0,
##   looked at only): green garland in shallow swags along the railing of every balcony level with a red bow at each
##   swag point (here: one a bay) and warm white mini lights; heavier garland with bows on the bridge rail either
##   side of the clock; a 15 ft (4.6 m) tree with warm white lights, gold balls, silver and champagne finials and a
##   spray of silver and gold branches on top (no star). No reference: which rotunda the tree stands in. Here: the
##   middle of the Euclid rotunda's round floor (level 2, under the glass roof). The room under it on level 1 has a
##   4.2 m ceiling, and the Superior rotunda's level-1 floor holds the 1930 stair. The string lights across the well
##   are not seasonal (see _lights). Build note: research/downtown-2026-12-05-seasons-build-interiors.md.
##   See _seasonal() at the end of this file.
## NOT BUILT: the 44 iron gryphons at the truss feet (a plain bracket stands for each); banquet tables (event days
##   only); a way up to levels 3-5 (hotel floors, not public: they are drawn to look right from below and have no
##   collision).
## Tests (5 Dec 2026): tools/test/stair_test.gd (12 flights, 48 walks) and tools/test/furniture_check.gd pass. Stair
##   landings are soft blocks under flat floors (see soft() and landing()): a solid block's riser face would be baked
##   into a 10 cm wall box that stands proud at the head of the flight below.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const ID := "in_DT_arcade"
const W0 := Vector2(-1338.3, 202.0)       # arcade.gd W0
const A := Vector2(0.562, 0.827)          # arcade.gd A (q axis); E = (0.827, -0.562)
const AX := 31.0                          # arcade.gd AXIS

# Heights over the level-1 floor (approximate, HABS sheet 15; 30.5 m top verified).
const L2 := 4.5
const L3 := 9.0
const L4 := 13.4
const L5 := 17.3
const EAVE := 20.4
const RISE := 7.0                         # verified
const MON_HW := 3.05                      # monitor half width (verified 6.1 m)
const MON_H := 3.05                       # louvre height (verified)
const TOP := 30.5                         # verified
const SLAB := 0.3

# Along the axis (q).
const QN := 20.2                          # north rotunda centre
const QS := 91.2                          # Euclid rotunda centre: QN + 71.0 (verified length)
const NBAY := 15
const BAY := 71.0 / 15.0
const HALL1 := 74.5                       # foot of the grand stair
const STAIR_HEAD := 86.0
const BRIDGE_Q := 50.8

# Across (u, half widths).
const HW1 := 3.8                          # level-1 hall (7.6 m, verified)
const W2I := 3.55                         # level-2 well edge (7.1 m well)
const W2O := 6.35                         # level-2 shopfronts (12.7 m)
const W3I := 5.55                         # level-3 void edge (11.1 m)
const W3O := 7.65                         # level-3 fronts (15.3 m)
const W4I := 7.6                          # levels 4, 5 void edge (15.2 m, verified truss span 15.19)
const W4O := 9.15                         # levels 4, 5 fronts (18.3 m)
const WOUT := 9.5                         # how far floors run behind the fronts
const R_N := 8.2                          # north rotunda: column horseshoe / wall radius
const R_BULB := 5.85                      # north rotunda: floor ring and the level-2 well round the stair (11.7 m)
const R_S := 6.35                         # Euclid rotunda wall (12.9 m outer circle, drawn on the shopfront line)
const R_SCOL := 5.35                      # Euclid rotunda inner circle (10.7 m)
const GS_HW := 2.65                       # grand stair half width (5.3 m)

# Colours (all approximate, judged from the photos of 2021-2026; data/downtown/interiors.json "colours").
const TERRAZZO := 0xcfc9bd
const TERRAZZO_DARK := 0xa9a294
const MARBLE := 0xe3ded2
const BRONZE := 0x8c6f3a
const STONE := 0x8d8478
const SIGN_PANEL := 0x2b2622
const GOLD := Color(0.79, 0.64, 0.29)
const IRON := 0x3a2f2a
const BRASS := 0xb8923e
const RAIL_TOP := 0x4a3b2c                # handrails: dark (photos of 2026)
const ENTAB := 0xbfae8c                   # the stone band over the level-1 shopfronts
const PIER := 0.14                        # half width of the bronze posts between the level-1 shopfronts
const GLOW := 0xffcf7a
const COLUMN := 0x2f2530
const OAK := 0x9a6b3c
const PANEL := 0xece6d6
const SOFFIT := 0xefe8d8
const TRUSS := 0xe9e4d6
const ROOF_GLASS := 0xcfe0ea
const CREAM := 0xe4dcc8
const SHOP_DARK := 0x3c3a38
const SHOP_LIT := 0xd8c8a4
const PANE_DARK := 0x2c3238
const PANE_LIT := 0xf0dcae
const UPPER_FLOOR := 0x8f8a80

var P                                     # Parts
var K                                     # the Kit
var pd := Vector2.ZERO                    # Euclid passage: unit direction from the rotunda centre to the door (local)
var pn := Vector2.ZERO                    # across it (towards the east wall)
var PF := Transform3D()                   # passage frame: local x across (east +), z along towards Euclid
var door_t := 0.0                         # distance from the rotunda centre to the Euclid door wall
var door_n := Vector2.ZERO                # Superior door (local): centre of the doorway
var jam_t := 0.0                          # where the passage walls leave the rotunda circle


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	P = Parts.new(W0, atan2(A.x, A.y))
	P.begin("Atrium")
	K = P.K
	_doors_from_exterior()
	_meshes()
	_level1_floor()
	_entrance_hall()
	_north_rotunda()
	_north_stair()
	_hall_shops()
	_level2()
	_bridge()
	_grand_stair()
	_south_room()
	_euclid_rotunda()
	_euclid_passage()
	_upper_levels()
	_roof()
	_lights()
	_flag()
	_furniture()
	_zones()
	var entry: Dictionary = P.save(ID, "res://world/chunks/%s.scn" % ID, {"place": "arcade", "arcade_levels": [0.0, L2, L3, L4, L5]}, 14.0)
	print("arcade: %d seasonal triangles (Season_%s)" % [_season_save("res://world/chunks/%s.scn" % ID, _seasonal()), SEASON])
	var ents := []
	for e in P.entrances:
		ents.append({"name": e.name, "x": snappedf(e.portal.x, 0.01), "y": 0.0, "z": snappedf(e.portal.y, 0.01)})
	var f := FileAccess.open("res://world/manifest_parts/dt_in_arcade.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "The Arcade atrium, walk-in interior (tools/downtown/interiors/arcade.gd). doors: the street doors (world x, y, z of the doorway's centre); hours: data/hours.json key dt_arcade (7 am to 7 pm daily, owner's page read 5 Dec 2026); both street doors are locked outside them.",
		"chunks": [entry], "doors": ents}, "\t"))
	f.close()
	print("arcade: %s in %d ms" % [ID, Time.get_ticks_msec() - t0])
	quit()


# ---------------------------------------------------------------------------------------------------------------
# small helpers (local coordinates: x = p, z = q; u = p - AX)

func v2(u: float, q: float) -> Vector2:
	return Vector2(AX + u, q)


func v3(u: float, y: float, q: float) -> Vector3:
	return Vector3(AX + u, y, q)


## A recorded level box from (u0, y0, q0) to (u1, y1, q1).
func B(u0: float, y0: float, q0: float, u1: float, y1: float, q1: float, col, collide := false, glow := 0.0, fin := 1.0) -> void:
	K.box(Transform3D(), v3(u0, y0, q0), v3(u1, y1, q1), col, fin, glow, collide)


func rect(u0: float, q0: float, u1: float, q1: float) -> PackedVector2Array:
	return PackedVector2Array([v2(u0, q0), v2(u1, q0), v2(u1, q1), v2(u0, q1)])


## Point on a circle about (0, qc): angle in degrees, 0 = east (+u), 90 = south (+q).
func arcp(qc: float, r: float, deg: float) -> Vector2:
	return v2(r * cos(deg_to_rad(deg)), qc + r * sin(deg_to_rad(deg)))


func arc(qc: float, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		out.append(arcp(qc, r, lerpf(a0, a1, float(i) / n)))
	return out


## A frame on the line a -> b at height y: +x along it, +z to the right of the walking direction.
func fr(a: Vector2, b: Vector2, y: float) -> Transform3D:
	var d := (b - a).normalized()
	var x := Vector3(d.x, 0, d.y)
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(a.x, y, a.y))


## A vertical collision sheet from a to b, y0..y1.
func coll(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	var q := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
	K.faces.append_array(PackedVector3Array([q[0], q[1], q[2], q[0], q[2], q[3]]))


## A floor with its slab's underside SLAB below (a balcony or a storey floor).
func slab(poly: PackedVector2Array, y: float, finish: String, col, collide: bool, under = SOFFIT) -> void:
	K.flooring(poly, y, finish, col, collide)
	K.ceiling(poly, y - SLAB, "plain", under)


func put(name: String, xf: Transform3D) -> void:
	K.multi[name][1].append(xf)


## A flat lit disc under a soffit (square, two triangles), facing down.
func downlight(p: Vector3, r := 0.14) -> void:
	K.k.add_quad(p + Vector3(-r, 0, -r), p + Vector3(r, 0, -r), p + Vector3(r, 0, r), p + Vector3(-r, 0, r), 0xfff0c8, 2.0, 1.0, Vector3.DOWN)


## A drawn block that is not solid (stair blocks). tools/bake_collision.gd turns every vertical face of a solid into
## a wall box 0.1 m thick; at a landing's edge that box stands 5 cm proud over the head of the flight below, a lip
## that trips the walker (tools/test/stair_test.gd: camera jerk, airborne). Sheets from coll() close the sides.
func soft(at: Transform3D, p0: Vector3, p1: Vector3, col) -> void:
	var kc: bool = K.k.collide
	K.k.collide = false
	K.box(at, p0, p1, col)
	K.k.collide = kc


## A stair landing: a soft block with a flat walkable floor 5 mm over its top.
func landing(at: Transform3D, p0: Vector3, p1: Vector3, col) -> void:
	soft(at, p0, Vector3(p1.x, p1.y - 0.005, p1.z), col)
	var poly := PackedVector2Array()
	for c in [Vector3(p0.x, 0, p0.z), Vector3(p1.x, 0, p0.z), Vector3(p1.x, 0, p1.z), Vector3(p0.x, 0, p1.z)]:
		var w: Vector3 = at * c
		poly.append(Vector2(w.x, w.z))
	K.flooring(poly, p1.y, "plain", col)


## A point of the Euclid passage: x across (east +), t along from the rotunda centre.
func pv(x: float, t: float) -> Vector2:
	return v2(0.0, QS) + pn * x + pd * t


## The two street doors, taken from the exterior model so the interior meets it: the Superior tower's arch recess
## and the Euclid tower's square recess are each 2.6 m deep and the door leaves are drawn on their back walls.
## (interiors.json gives the doors on the street faces, (-1312.7, 184.6) and (-1257.2, 286.8): approximate; these
## are the same doorways, 2.6 m in.)
func _doors_from_exterior() -> void:
	var sup_o := Vector2(-1293.9, 171.4)                 # arcade.gd _superior_block: front origin, normal -A
	var sup_u := Vector2(-0.827, 0.562)                  # along the front, to the west
	door_n = P.l2(sup_o + sup_u * 22.1 + A * 2.6)        # tower centre s = 22.1, recess back
	door_n.y += 0.12                                     # the door wall stands just behind the exterior's drawn leaves
	var eu_n := Vector2(0.192, 0.980).normalized()       # arcade.gd _euclid_block: front normal
	var eu_o := Vector2(-1276.9, 290.7)
	var eu_u := Vector2(eu_n.y, -eu_n.x)
	var d := P.l2(eu_o + eu_u * 20.375 - eu_n * 2.6) as Vector2
	var rel := d - v2(0.0, QS)
	pd = rel.normalized()
	pn = Vector2(pd.y, -pd.x)
	door_t = rel.length() - 0.12
	PF = Transform3D(Basis(Vector3(pn.x, 0, pn.y), Vector3.UP, Vector3(pd.x, 0, pd.y)), v3(0.0, 0.0, QS))
	jam_t = sqrt(R_S * R_S - 3.5 * 3.5)
	print("arcade: Superior door local (%.2f, %.2f); Euclid passage dir (%.3f, %.3f) = %.1f deg off the axis, door at t %.2f" % [
		door_n.x, door_n.y, pd.x, pd.y, rad_to_deg(atan2(-pd.x, pd.y)), door_t])


# ---------------------------------------------------------------------------------------------------------------
# meshes copied many times (MultiMesh): railing modules, columns, posts, lamps, trusses

## A flat bar in the plane z = 0 from a to b (x, y), w wide, seen from both sides.
static func bar(k, a: Vector2, b: Vector2, w: float, col) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * w * 0.5
	var p := [Vector3(a.x - n.x, a.y - n.y, 0), Vector3(b.x - n.x, b.y - n.y, 0), Vector3(b.x + n.x, b.y + n.y, 0), Vector3(a.x + n.x, a.y + n.y, 0)]
	k.add_quad(p[0], p[1], p[2], p[3], col, 0.0, 1.0, Vector3.BACK)
	k.add_quad(p[0], p[1], p[2], p[3], col, 0.0, 1.0, Vector3.FORWARD)


## Four sides of a box (no ends) along x from x0 to x1: a rail.
static func tube_x(k, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col) -> void:
	k.add_quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, 0.0, 1.0, Vector3.UP)
	k.add_quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), col, 0.0, 1.0, Vector3.DOWN)
	k.add_quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, 0.0, 1.0, Vector3.BACK)
	k.add_quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), col, 0.0, 1.0, Vector3.FORWARD)


## Four sides of an upright post.
static func tube_y(k, x: float, z: float, h: float, y0: float, y1: float, col) -> void:
	k.add_quad(Vector3(x - h, y0, z + h), Vector3(x + h, y0, z + h), Vector3(x + h, y1, z + h), Vector3(x - h, y1, z + h), col, 0.0, 1.0, Vector3.BACK)
	k.add_quad(Vector3(x - h, y0, z - h), Vector3(x + h, y0, z - h), Vector3(x + h, y1, z - h), Vector3(x - h, y1, z - h), col, 0.0, 1.0, Vector3.FORWARD)
	k.add_quad(Vector3(x + h, y0, z - h), Vector3(x + h, y0, z + h), Vector3(x + h, y1, z + h), Vector3(x + h, y1, z - h), col, 0.0, 1.0, Vector3.RIGHT)
	k.add_quad(Vector3(x - h, y0, z - h), Vector3(x - h, y0, z + h), Vector3(x - h, y1, z + h), Vector3(x - h, y1, z - h), col, 0.0, 1.0, Vector3.LEFT)


func _meshes() -> void:
	# Level-2 railing, 1.18 m (a quarter bay): scroll ironwork drawn as a lattice between two rails (approximate:
	# the real panels are cast scrolls, photos of 2022 and 2026).
	var k := PropKit.new()
	k.collide = false
	var m := BAY / 4.0
	tube_x(k, 0.0, m, 0.99, 1.05, -0.035, 0.035, RAIL_TOP)
	tube_y(k, 0.0, 0.0, 0.03, 0.0, 0.99, IRON)
	bar(k, Vector2(0, 0.10), Vector2(m, 0.10), 0.04, IRON)
	bar(k, Vector2(0, 0.32), Vector2(m, 0.32), 0.025, IRON)
	bar(k, Vector2(0, 0.78), Vector2(m, 0.78), 0.025, IRON)
	for i in 3:
		var x0 := m * i / 3.0
		var x1 := m * (i + 1) / 3.0
		bar(k, Vector2(x0, 0.32), Vector2(x1, 0.78), 0.022, IRON)
		bar(k, Vector2(x1, 0.32), Vector2(x0, 0.78), 0.022, IRON)
	for i in 4:
		var x := m * (i + 0.5) / 4.0
		bar(k, Vector2(x, 0.10), Vector2(x, 0.32), 0.02, IRON)
		bar(k, Vector2(x, 0.78), Vector2(x, 0.99), 0.02, IRON)
	K.multi["arc_rail"] = [k.mesh(Kit.material()), []]
	# Upper galleries' railing, 2.37 m (half a bay), coarser: it is only seen from below.
	k = PropKit.new()
	k.collide = false
	m = BAY / 2.0
	tube_x(k, 0.0, m, 0.99, 1.05, -0.035, 0.035, IRON)
	tube_y(k, 0.0, 0.0, 0.03, 0.0, 0.99, IRON)
	bar(k, Vector2(0, 0.10), Vector2(m, 0.10), 0.05, IRON)
	bar(k, Vector2(0, 0.55), Vector2(m, 0.55), 0.03, IRON)
	for i in 7:
		var x := m * (i + 0.5) / 7.0
		bar(k, Vector2(x, 0.10), Vector2(x, 0.99), 0.03, IRON)
	K.multi["arc_rail_far"] = [k.mesh(Kit.material()), []]
	# Stout iron column, 3.6 m (level 4; also the rotundas, scaled in height), +z towards the well: base, shaft,
	# cap and a small lantern on the well side (photos of 2026: lanterns on the gallery columns).
	k = PropKit.new()
	k.collide = false
	k.add_aabb(Vector3(-0.17, 0, -0.17), Vector3(0.17, 0.3, 0.17), COLUMN)
	k.add_cyl(Vector3(0, 0.3, 0), Vector3(0, 3.38, 0), 0.13, 0.11, COLUMN, 8, 0.0, 1.0, false)
	k.add_aabb(Vector3(-0.19, 3.38, -0.19), Vector3(0.19, 3.6, 0.19), COLUMN)
	k.add_aabb(Vector3(-0.02, 2.5, 0.1), Vector3(0.02, 2.54, 0.34), BRASS)
	k.add_aabb(Vector3(-0.07, 2.28, 0.26), Vector3(0.07, 2.5, 0.4), GLOW, 2.0, 1.0)
	K.multi["arc_col"] = [k.mesh(Kit.material()), []]
	# Slender post of level 5, 3.1 m up to the truss springing, with the bracket that carries the truss foot
	# (a plain bracket where the real ones are cast gryphons: 44 of them, verified count, not modelled).
	k = PropKit.new()
	k.collide = false
	k.add_aabb(Vector3(-0.1, 0, -0.1), Vector3(0.1, 0.25, 0.1), COLUMN)
	k.add_cyl(Vector3(0, 0.25, 0), Vector3(0, 3.0, 0), 0.06, 0.055, COLUMN, 6, 0.0, 1.0, false)
	k.add_aabb(Vector3(-0.7, 2.94, -0.05), Vector3(0.7, 3.02, 0.05), COLUMN)
	k.add_aabb(Vector3(-0.12, 3.0, -0.12), Vector3(0.12, 3.1, 0.3), COLUMN)
	for sx: float in [-1.0, 1.0]:
		var b0 := Vector3(0, 2.35, 0)
		var b1 := Vector3(sx * 0.62, 2.94, 0)
		var dir := (b1 - b0).normalized()
		k.add_box((b0 + b1) * 0.5, Vector3(b0.distance_to(b1) * 0.5, 0.025, 0.02), COLUMN, Basis(dir, Vector3.BACK.cross(dir), Vector3.BACK))
	K.multi["arc_post"] = [k.mesh(Kit.material()), []]
	# Brass lamp standard of level 2 with an amber lantern head, 3.3 m (photos of 2022 and 2026).
	k = PropKit.new()
	k.collide = false
	k.add_aabb(Vector3(-0.07, 0, -0.07), Vector3(0.07, 1.08, 0.07), IRON)
	k.add_cyl(Vector3(0, 1.08, 0), Vector3(0, 2.5, 0), 0.04, 0.03, IRON, 6, 0.0, 1.0, false)
	k.add_aabb(Vector3(-0.15, 2.5, -0.15), Vector3(0.15, 2.6, 0.15), BRONZE)
	k.add_cyl(Vector3(0, 2.6, 0), Vector3(0, 3.06, 0), 0.13, 0.17, GLOW, 6, 2.0, 1.0, false)
	k.add_cyl(Vector3(0, 3.06, 0), Vector3(0, 3.3, 0), 0.2, 0.02, IRON, 6, 0.0, 1.0, true)
	K.multi["arc_lamp"] = [k.mesh(Kit.material()), []]
	# Roof truss (three-hinge arch, 15.19 m span, 7.0 m rise: verified), local y = 0 at the springing, x across.
	k = PropKit.new()
	k.collide = false
	_half_truss(k, 1.0)
	_half_truss(k, -1.0)
	K.multi["arc_truss"] = [k.mesh(Kit.material()), []]
	# One half of it, for the ribs of the two rounded ends.
	k = PropKit.new()
	k.collide = false
	_half_truss(k, 1.0)
	K.multi["arc_rib"] = [k.mesh(Kit.material()), []]


## The lower chord of the truss: a pointed arch (one circular arc each side), y over the springing at |x|.
static func chord_y(x: float) -> float:
	var h := 4.5
	var x0 := W4I - 0.05
	var phi := deg_to_rad(22.0)
	var r := (x0 * x0 + h * h) / (2.0 * h * cos(phi) - 2.0 * x0 * sin(phi))
	var cx := -r * sin(phi)
	var cy := h - r * cos(phi)
	return cy + sqrt(maxf(r * r - (absf(x) - cx) * (absf(x) - cx), 0.0))


## A chord piece in the truss plane: a web `depth` deep on the side of n, and a flange facing -n.
static func tee(k, a: Vector2, b: Vector2, n: Vector2, depth: float, fw: float) -> void:
	var a3 := Vector3(a.x, a.y, 0)
	var b3 := Vector3(b.x, b.y, 0)
	var n3 := Vector3(n.x, n.y, 0)
	k.add_quad(a3, b3, b3 + n3 * depth, a3 + n3 * depth, TRUSS, 0.0, 1.0, Vector3.BACK)
	k.add_quad(a3, b3, b3 + n3 * depth, a3 + n3 * depth, TRUSS, 0.0, 1.0, Vector3.FORWARD)
	var z := Vector3(0, 0, fw * 0.5)
	k.add_quad(a3 - z, a3 + z, b3 + z, b3 - z, TRUSS, 0.0, 1.0, -n3)


static func _half_truss(k, s: float) -> void:
	var foot := Vector2(s * W4I, 0.0)
	var ridge := Vector2(0.0, RISE)
	var up := Vector2(s * RISE, W4I).normalized()             # out of the roof slope
	foot = foot.lerp(ridge, 0.2 * up.y / RISE)                # so that the web's lower corner is at the springing (y = 0)
	tee(k, foot, ridge, -up, 0.2, 0.12)                       # rafter: web below it, flange on its underside
	k.add_quad(Vector3(foot.x, foot.y, -0.06) - Vector3(up.x, up.y, 0) * 0.2, Vector3(foot.x, foot.y, 0.06) - Vector3(up.x, up.y, 0) * 0.2,
		Vector3(0, RISE, 0.06) - Vector3(up.x, up.y, 0) * 0.2, Vector3(0, RISE, -0.06) - Vector3(up.x, up.y, 0) * 0.2, TRUSS, 0.0, 1.0, -Vector3(up.x, up.y, 0))
	var n := 8
	var x0 := W4I - 0.05
	var pts := []
	for i in n + 1:
		var x := x0 * (1.0 - float(i) / n)
		pts.append(Vector2(s * x, chord_y(x)))
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var nn := Vector2(-d.y, d.x)
		if nn.y < 0.0:
			nn = -nn
		tee(k, a, b, nn, 0.16, 0.14)
	# lattice between the chords
	for i in range(2, n):
		var c: Vector2 = pts[i]
		var top := Vector2(c.x, RISE * (1.0 - absf(c.x) / W4I) - 0.2)
		bar(k, c, top, 0.05, TRUSS)
		var c2: Vector2 = pts[i + 1]
		bar(k, c2 + Vector2(0, 0.1), top, 0.045, TRUSS)
	bar(k, Vector2(0, chord_y(0.0)), Vector2(0, RISE), 0.08, TRUSS)                       # king post
	bar(k, Vector2(0, RISE * (1.0 - MON_HW / W4I)), Vector2(s * MON_HW, RISE * (1.0 - MON_HW / W4I)), 0.07, TRUSS)   # tie under the monitor
	k.add_aabb(Vector3(minf(s * (W4I - 0.3), s * (W4I + 0.12)), 0.0, -0.12), Vector3(maxf(s * (W4I - 0.3), s * (W4I + 0.12)), 0.32, 0.12), TRUSS)   # the foot


## Railing copies along a polyline (points already set a little in from the floor's edge), with one collision
## sheet a piece where `solid`.
func rail_run(pts: Array, y: float, name: String, solid: bool) -> void:
	var mod := BAY / 4.0 if name == "arc_rail" else BAY / 2.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		if L < 0.05:
			continue
		var n := maxi(1, roundi(L / mod))
		var f := fr(a, b, y)
		for j in n:
			put(name, Transform3D(Basis(f.basis.x * (L / n / mod), Vector3.UP, f.basis.z), f * Vector3(L * j / n, 0, 0)))
		if solid:
			coll(a, b, y, y + 1.05)


## A rail on a slope (stairs), from p0 to p1 given on the nosing line: top rail, bottom rail, balusters, end posts.
## Drawn straight into the mesh (the furniture record takes level boxes only).
func slope_rail(p0: Vector3, p1: Vector3, col = IRON, top = RAIL_TOP, balusters := true) -> void:
	var dir := (p1 - p0).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var nrm := side.cross(dir).normalized()
	var mid := (p0 + p1) * 0.5
	var hl := p0.distance_to(p1) * 0.5
	K.k.add_box(mid + Vector3.UP * 0.97, Vector3(hl, 0.03, 0.035), top, Basis(dir, nrm, side))
	if balusters:
		K.k.add_box(mid + Vector3.UP * 0.12, Vector3(hl, 0.02, 0.015), col, Basis(dir, nrm, side))
		var run := Vector2(p1.x - p0.x, p1.z - p0.z).length()
		var n := maxi(1, int(run / 0.3))
		for i in n:
			var c := p0.lerp(p1, (i + 0.5) / n)
			var h := Vector3(dir.x, 0, dir.z).normalized() * 0.015
			K.k.add_quad(c - h + Vector3.UP * 0.12, c + h + Vector3.UP * 0.12, c + h + Vector3.UP * 0.94, c - h + Vector3.UP * 0.94, col, 0.0, 1.0, side)
			K.k.add_quad(c - h + Vector3.UP * 0.12, c + h + Vector3.UP * 0.12, c + h + Vector3.UP * 0.94, c - h + Vector3.UP * 0.94, col, 0.0, 1.0, -side)
	for p in [p0, p1]:
		K.k.add_aabb(p + Vector3(-0.035, 0.0, -0.035), p + Vector3(0.035, 1.0, 0.035), col, 0.0, 1.0)


## One flight in frame F, climbing along F's +z: n risers from z_foot (the first riser) at y0. Drawn steps are
## solid blocks down to `base` (tread layer: feet only); the player walks the ramp through the nosings.
## Returns the z of the last riser (the landing's edge).
func flight(F: Transform3D, x0: float, x1: float, z_foot: float, y0: float, n: int, rise: float, tread: float, col, base := 0.0) -> float:
	K.tread = true
	for i in n - 1:
		K.box(F, Vector3(x0, base, z_foot + i * tread), Vector3(x1, y0 + (i + 1) * rise, z_foot + (i + 1) * tread), col)
		# a darker nosing line so each step reads
		K.k.add_quad(F * Vector3(x0, y0 + (i + 1) * rise + 0.002, z_foot + i * tread), F * Vector3(x1, y0 + (i + 1) * rise + 0.002, z_foot + i * tread),
			F * Vector3(x1, y0 + (i + 1) * rise + 0.002, z_foot + i * tread + 0.035), F * Vector3(x0, y0 + (i + 1) * rise + 0.002, z_foot + i * tread + 0.035), 0xb9b3a4, 0.0, 1.0, Vector3.UP)
	K.tread = false
	var zh := z_foot + (n - 1) * tread
	K.ramp(F * Vector3(x0, y0, z_foot - tread), F * Vector3(x1, y0, z_foot - tread), F * Vector3(x1, y0 + n * rise, zh), F * Vector3(x0, y0 + n * rise, zh))
	return zh


# ---------------------------------------------------------------------------------------------------------------
# level 1

func _level1_floor() -> void:
	# Level 1 is flat at y = 0 from door to door (the real floor ramps down a little to Superior: approximate).
	K.flooring(rect(-WOUT, door_n.y, WOUT, QS + R_S + 0.3), 0.0, "terrazzo", TERRAZZO)
	# The round floor ring of the north rotunda (11.7 m, approximate).
	var ring := PackedVector2Array(arc(QN, R_BULB, 0.0, 345.0, 23))
	K.flooring(ring, 0.004, "terrazzo", TERRAZZO_DARK, false)
	K.flooring(PackedVector2Array(arc(QN, R_BULB - 0.5, 0.0, 345.0, 23)), 0.008, "terrazzo", TERRAZZO, false)


## The Superior Avenue doors and the hall behind them (walls: no reference), with the gallery of level 2 over it.
func _entrance_hall() -> void:
	var cu := door_n.x - AX                   # the doorway's centre (the exterior's arch is 0.8 m east of the axis)
	var qd := door_n.y
	var u0 := cu - 5.2
	var u1 := cu + 5.2
	var qw := QN - sqrt(R_N * R_N - u0 * u0)  # where the side walls meet the rotunda's circle
	var qe := QN - sqrt(R_N * R_N - u1 * u1)
	var mid := v2(cu, qd + 5.0)
	# Door wall: three pairs of oak doors, the middle pair standing open (the hours gate in the doorway locks it
	# outside 7 am to 7 pm), a lit transom over them.
	var a := v2(u0, qd)
	var b := v2(u1, qd)
	K.wall(a, b, 0.0, L3 - SLAB, CREAM, [Kit.opening(5.2, 6.0, 0.0, 2.6)])
	for i in 3:
		var at := Kit.on_wall(a, b, 3.2 + i * 2.0, 0.0, mid)
		K.door(at, {"w": 1.9, "h": 2.5, "double": true, "open": 82.0 if i == 1 else 0.0, "leaf": OAK, "frame": BRONZE, "frame_solid": false})
	var ft := Kit.on_wall(a, b, 5.2, 0.0, mid)
	K.box(ft, Vector3(-3.05, 2.6, 0.0), Vector3(3.05, 2.72, 0.07), BRONZE)
	K.box(ft, Vector3(-3.0, 2.8, 0.0), Vector3(3.0, 3.9, 0.03), ROOF_GLASS, 1.0, 1.75)
	for mx: float in [-3.0, -1.0, 1.0, 3.0]:
		K.box(ft, Vector3(mx - 0.04, 2.72, 0.0), Vector3(mx + 0.04, 3.95, 0.06), BRONZE)
	K.box(ft, Vector3(-3.05, 3.9, 0.0), Vector3(3.05, 3.98, 0.07), BRONZE)
	K.exit_sign(Kit.on_wall(a, b, 5.2, 0.0, mid), {"y": 2.74})
	# the gallery over the hall looks out through the great arch of the Superior front (its glazing: approximate)
	var gt := Kit.on_wall(a, b, 5.2, L2, mid)
	K.box(gt, Vector3(-2.6, 0.9, 0.0), Vector3(2.6, 3.5, 0.03), ROOF_GLASS, 1.0, 1.75)
	for mx: float in [-2.6, -1.3, 0.0, 1.3, 2.6]:
		K.box(gt, Vector3(mx - 0.04, 0.85, 0.0), Vector3(mx + 0.04, 3.55, 0.06), BRONZE)
	for my: float in [0.85, 2.2, 3.5]:
		K.box(gt, Vector3(-2.64, my, 0.0), Vector3(2.64, my + 0.07, 0.06), BRONZE)
	# Side walls, both storeys, marble below a rail on level 1.
	for w in [[v2(u0, qd), v2(u0, qw)], [v2(u1, qd), v2(u1, qe)]]:
		K.wall(w[0], w[1], 0.0, L3 - SLAB, CREAM)
		K.wall_finish(w[0], w[1], 0.0, mid, {"base": 0.15, "base_colour": STONE, "rail": 1.2, "rail_colour": BRONZE, "wainscot": MARBLE})
		K.wall_finish(w[0], w[1], L2, mid, {"base": 0.12, "base_colour": STONE})
	# The hotel's lobby opens off this hall (approximate; which side: no reference): shut doors with the name.
	var ea := v2(u1, qd)
	var eb := v2(u1, qe)
	var hat := Kit.on_wall(ea, eb, 5.0, 0.0, mid)
	K.door(hat, {"w": 1.8, "h": 2.3, "double": true, "leaf": OAK, "frame": BRONZE, "vision": false})
	K.box(hat, Vector3(-1.2, 2.5, 0.0), Vector3(1.2, 2.9, 0.03), SIGN_PANEL)
	K.text(hat, Vector3(0, 2.7, 0.036), "HYATT REGENCY", 0.17, GOLD)
	var wat := Kit.on_wall(v2(u0, qd), v2(u0, qw), 5.0, 0.0, mid)
	K.door(wat, {"w": 0.95, "h": 2.2, "leaf": OAK, "frame": BRONZE, "vision": false})
	# Ceiling of the hall, floor and ceiling of the gallery over it.
	for dq: float in [2.0, 5.5, 9.0]:
		for du: float in [-2.6, 2.6]:
			downlight(v3(cu + du, L2 - SLAB - 0.005, qd + dq))
	K.ceiling(rect(u0, qd, u1, QN - 6.0), L3 - SLAB, "plain", SOFFIT)
	for dq: float in [2.5, 7.5]:
		downlight(v3(cu, L3 - SLAB - 0.005, qd + dq), 0.2)
	K.place("bench", Kit.on_wall(v2(u0, qd), v2(u0, qw), 3.0, L2, mid) * Transform3D(Basis(), Vector3(0, 0, 0.3)))
	K.place("bench", Kit.on_wall(ea, eb, 3.0, L2, mid) * Transform3D(Basis(), Vector3(0, 0, 0.3)))
	P.entrance("The Arcade, Superior Avenue door", v2(cu, qd), Vector2(0, -1), 3.1, 2.7, "dt_arcade")      # hours key: data/hours.json


## The north rotunda: a round room of radius 8.2 m (approximate) open to the entrance hall and to the hall of shops.
func _north_rotunda() -> void:
	var cu := door_n.x - AX
	var th_e := rad_to_deg(atan2(-sqrt(R_N * R_N - (cu + 5.2) * (cu + 5.2)), cu + 5.2))       # east jamb of the entrance hall
	var th_w := rad_to_deg(atan2(-sqrt(R_N * R_N - (cu - 5.2) * (cu - 5.2)), cu - 5.2)) + 360.0
	var th_h := rad_to_deg(asin(sqrt(R_N * R_N - HW1 * HW1) / R_N))                          # hall mouth, level 1
	var th_2 := rad_to_deg(asin(sqrt(R_N * R_N - W2O * W2O) / R_N))                          # level-2 shopfront line
	var c := v2(0, QN)
	# Level 1 walls: cream over a marble dado, with plain doors (no reference).
	for sp in [[th_e, th_h, 5], [180.0 - th_h, th_w, 5]]:
		var pts := arc(QN, R_N, sp[0], sp[1], sp[2])
		for i in pts.size() - 1:
			K.wall(pts[i], pts[i + 1], 0.0, L2 - SLAB, CREAM)
			K.wall_finish(pts[i], pts[i + 1], 0.0, c, {"base": 0.15, "base_colour": STONE, "rail": 1.2, "rail_colour": BRONZE, "wainscot": MARBLE})
			if i == 2:
				K.door(Kit.on_wall(pts[i], pts[i + 1], pts[i].distance_to(pts[i + 1]) * 0.5, 0.0, c), {"w": 0.95, "h": 2.2, "leaf": OAK, "frame": BRONZE, "vision": false})
	# Columns of the horseshoe (level 1), scaled from the 3.6 m column.
	for th: float in [th_e + 4.0, -8.0, 26.0, th_h - 5.0]:
		for mirror in [false, true]:
			var a := 180.0 - th if mirror else th
			var p := arcp(QN, R_N - 0.4, a)
			var inw := (c - p).normalized()
			var z := Vector3(inw.x, 0, inw.y)
			put("arc_col", Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP * ((L2 - SLAB) / 3.6), z), Vector3(p.x, 0, p.y)))
			K._box_faces(Transform3D(Basis(), Vector3(p.x, 0, p.y)), Vector3(-0.17, 0, -0.17), Vector3(0.17, 2.0, 0.17))
	# Level 2: the gallery's wall on the same circle, with arched fronts like the walkways' (approximate).
	for sp in [[th_e, th_2, 3], [180.0 - th_2, th_w, 3]]:
		var pts := arc(QN, R_N, sp[0], sp[1], sp[2])
		for i in pts.size() - 1:
			_front2(pts[i], pts[i + 1])
	# the rooms behind those fronts: a dark back wall on a wider circle, from the shops' back wall to the hall's
	var rb := 9.4
	var be := -rad_to_deg(acos((cu + 5.2) / rb))
	var bw := 180.0 + rad_to_deg(acos(-(cu - 5.2) / rb))
	for sp in [[be, 20.0, 6], [160.0, bw, 6]]:
		var bp := arc(QN, rb, sp[0], sp[1], sp[2])
		for i in bp.size() - 1:
			K.wall(bp[i], bp[i + 1], L2, L3 - SLAB, SHOP_DARK, [], false)


## The stair of 1930 in the north rotunda (form verified, HABS sheet 18 and the photo of 31 May 2026; its place
## along the axis approximate; scaled to the 4.5 m of level 2 where the sheet dimensions 4.60 m).
func _north_stair() -> void:
	var r1 := 2.31 / 14.0                     # 14 risers to the landing (verified count)
	var t := 0.283                            # 13 ft run over 14 risers
	var q0 := 17.0                            # feet of the side flights (approximate)
	var yl := 14 * r1                         # the landing: 2.31 m (sheet 18: 7 ft 9 in = 2.36 m)
	var F := Transform3D(Basis(), Vector3(AX, 0, 0))
	var ql := 0.0
	for s: float in [-1.0, 1.0]:
		ql = flight(F, minf(s * 1.22, s * 2.44), maxf(s * 1.22, s * 2.44), q0, 0.0, 14, r1, t, MARBLE)
	# The landing with its bowed front (2.44 m deep bow on the sheet; 2.0 m here), on a solid marble base.
	var bow := [v2(-2.44, ql), v2(2.44, ql), v2(2.44, ql + 1.2)]
	for i in range(1, 8):
		var a := PI * i / 8.0
		bow.append(v2(2.44 * cos(a), ql + 1.2 + 2.0 * sin(a)))
	bow.append(v2(-2.44, ql + 1.2))
	K.flooring(PackedVector2Array(bow), yl, "plain", MARBLE)
	for i in bow.size():
		var a: Vector2 = bow[i]
		var b: Vector2 = bow[(i + 1) % bow.size()]
		K.wall(a, b, 0.0, yl, MARBLE, [], i > 0)      # i 0: the back edge, the top risers of the side flights
		if i >= 2 and i <= 9:
			# plain marble with a stone base (the 1962 sheet draws a cigar stand's glass case here; today: no reference)
			var at := fr(b, a, 0.0)
			K.panel(at, 0.0, 0.0, a.distance_to(b), 0.15, 0.012, STONE)
			K.panel(at, 0.0, yl - 0.16, a.distance_to(b), yl - 0.1, 0.012, BRONZE)
	# The middle flight back towards Superior: 7 risers, a flat, 6 risers, up to the gallery (sheet 18: 4 ft, a
	# flat, 3 ft 4 in), on a solid block (the 1962 jewellery shop under it: today no reference).
	var r2 := (L2 - yl) / 13.0
	var Fb := Transform3D(Basis(Vector3.UP, PI), Vector3(AX, 0, 0))       # climbing towards -q
	var z1 := flight(Fb, -1.22, 1.22, -ql, yl, 7, r2, t, MARBLE)
	var ym := yl + 7 * r2
	var qa := -z1                             # the flat runs from qa north to qb
	var qb := qa - 0.9
	landing(Transform3D(), v3(-1.22, 0.0, qb), v3(1.22, ym, qa), MARBLE)
	var z2 := flight(Fb, -1.22, 1.22, -qb, ym, 6, r2, t, MARBLE)
	var qt := -z2                             # top riser: the gallery's tongue starts here
	# The tongue of the gallery that meets the flight.
	slab(rect(-1.22, QN - R_BULB, 1.22, qt), L2, "terrazzo", TERRAZZO, true)
	soft(Transform3D(), v3(-1.22, L2 - SLAB, qt - 0.3), v3(1.22, L2 - 0.005, qt), MARBLE)
	K.wall(v2(-1.22, qt), v2(1.22, qt), 0.0, L2 - SLAB, MARBLE)
	K.panel(fr(v2(1.22, qt), v2(-1.22, qt), 0.0), 0.72, 0.0, 1.72, 2.2, 0.012, OAK)       # a shut door in the block (no reference)
	K.panel(fr(v2(1.22, qt), v2(-1.22, qt), 0.0), 0.67, 0.0, 1.77, 2.25, 0.008, BRONZE)
	for s: float in [-1.0, 1.0]:
		coll(v2(s * 1.22, qt), v2(s * 1.22, ql), 0.0, L2 + 1.05)                # between the side and middle flights
		coll(v2(s * 2.44, q0 - t), v2(s * 2.44, ql + 1.2), 0.0, yl + 1.05)      # outer side
		# Railings: outer and inner sides of the side flight, both sides of the middle flight, the tongue.
		slope_rail(v3(s * 2.44, 0.0, q0 - t), v3(s * 2.44, yl, ql))
		slope_rail(v3(s * 2.44, yl, ql), v3(s * 2.44, yl, ql + 1.2))
		slope_rail(v3(s * 1.22, yl, ql), v3(s * 1.22, ym, qa))
		slope_rail(v3(s * 1.22, ym, qa), v3(s * 1.22, ym, qb))
		slope_rail(v3(s * 1.22, ym, qb), v3(s * 1.22, L2, qt))
		rail_run([v2(s * 1.16, qt), v2(s * 1.16, QN - R_BULB + 0.2)], L2, "arc_rail", true)
		# Lantern standards on the newels (verified: sheet 18 draws one; the photos show them).
		put("arc_lamp", Transform3D(Basis(), v3(s * 2.44, 0.0, q0 - t - 0.12)))
		put("arc_lamp", Transform3D(Basis(), v3(s * 1.22, yl, ql + 0.1)))
	# The bowed rail of the landing.
	var rp := []
	for i in range(0, 9):
		var a := PI * i / 8.0
		rp.append(v2(2.38 * cos(a), ql + 1.2 + 1.94 * sin(a)))
	rail_run(rp, yl, "arc_rail", true)


## The hall of shops, level 1: nine bays of glass fronts in bronze frames on stone bases each side, with
## recessed, splayed doorways (photos of 2022 and 2026). Two fronts carry the names the research places
## (US POSTAL SERVICE west, FITNESS CENTER east: verified signs; second bay from the north: approximate). The
## others are plain: the owner's lists give no unit for any other tenant, and which units are vacant is not known.
func _hall_shops() -> void:
	var qm := QN + sqrt(R_N * R_N - HW1 * HW1)            # the hall's mouth on the rotunda
	var h := L2 - 0.5                                     # shopfront head, under the band that carries level 2
	for s: float in [-1.0, 1.0]:
		var u := s * HW1
		# piers on the bay lines 2..11
		for i in range(2, 12):
			var q := QN + BAY * i
			B(minf(s * (HW1 - 0.06), s * (HW1 + 0.2)), 0.0, q - PIER, maxf(s * (HW1 - 0.06), s * (HW1 + 0.2)), h, q + PIER, BRONZE)
		for i in range(2, 11):
			var q0 := QN + BAY * i + PIER
			var q1 := QN + BAY * (i + 1) - PIER
			var a := v2(u, q0) if s > 0 else v2(u, q1)
			var b := v2(u, q1) if s > 0 else v2(u, q0)
			var name := ""
			if i == 3:
				name = "FITNESS CENTER" if s > 0 else "US POSTAL SERVICE"
			_shopfront1(a, b, h, name)
			# the shop behind the glass: side partitions, a ceiling light where it is lit
			K.wall(v2(u + s * 0.21, q0 - PIER), v2(u + s * 3.2, q0 - PIER), 0.0, L2 - SLAB, SHOP_DARK, [], false)      # from behind the post
			if name != "":
				for qq: float in [q0 - PIER + 0.03, q1 + PIER - 0.03]:
					K.wall(v2(u + s * 0.21, qq), v2(u + s * 3.17, qq), 0.0, L2 - SLAB, SHOP_LIT, [], false)
				K.wall(v2(u + s * 3.17, q0 - PIER + 0.03), v2(u + s * 3.17, q1 + PIER - 0.03), 0.0, L2 - SLAB, SHOP_LIT, [], false)
				K.k.add_quad(v3(u + s * 0.8, L2 - SLAB - 0.01, q0 + 0.6), v3(u + s * 2.6, L2 - SLAB - 0.01, q0 + 0.6), v3(u + s * 2.6, L2 - SLAB - 0.01, q1 - 0.6),
					v3(u + s * 0.8, L2 - SLAB - 0.01, q1 - 0.6), 0xfff2d0, 1.9, 1.0, Vector3.DOWN)
		K.wall(v2(u + s * 0.21, QN + BAY * 11), v2(u + s * 3.2, QN + BAY * 11), 0.0, L2 - SLAB, SHOP_DARK, [], false)
		K.wall(v2(u + s * 3.2, qm), v2(u + s * 3.2, STAIR_HEAD), 0.0, L2 - SLAB, SHOP_DARK, [], false)
		# plain marble walls at the two ends of the row and beside the grand stair (the passages each side of it)
		var e0 := [v2(u, qm), v2(u, QN + BAY * 2 - PIER)]
		var e1 := [v2(u, QN + BAY * 11 + PIER), v2(u, STAIR_HEAD)]
		for e in [e0, e1]:
			K.wall(e[0], e[1], 0.0, h if e == e0 else L2 - SLAB, MARBLE)
			K.wall_finish(e[0], e[1], 0.0, v2(0, 50), {"base": 0.45, "base_colour": STONE})
		coll(v2(u, qm), v2(u, STAIR_HEAD), 0.0, L2)
		# a darker border along the shopfronts (photos of 2026)
		K.flooring(rect(minf(s * (HW1 - 0.4), u), qm, maxf(s * (HW1 - 0.4), u), HALL1), 0.004, "terrazzo", TERRAZZO_DARK, false)
		# the band over the shopfronts that carries the level-2 walkway (cream with a bronze line)
		var qj := QN + sqrt(R_BULB * R_BULB - W2I * W2I)
		B(minf(s * (W2I - 0.02), s * (W2I + 0.1)), h, qj, maxf(s * (W2I - 0.02), s * (W2I + 0.1)), L2 - 0.004, qm, ENTAB)
		B(minf(s * (W2I - 0.02), u), h, qm, maxf(s * (W2I - 0.02), u), L2 - 0.004, HALL1, ENTAB)
		B(minf(s * (W2I - 0.04), s * W2I), h + 0.1, qj, maxf(s * (W2I - 0.04), s * W2I), h + 0.16, HALL1, BRONZE)


## One level-1 shopfront from a to b (the hall on the right of a -> b), head height h.
func _shopfront1(a: Vector2, b: Vector2, h: float, name: String) -> void:
	var F := fr(a, b, 0.0)
	var L := a.distance_to(b)
	var c := L / 2.0
	var rw := 0.95                    # half width of the doorway recess at the front
	var dw := 0.55                    # half width of the door
	var dz := -0.9                    # how far back the door stands
	var tr := 2.7                     # transom bar
	# stone bases and the glass over them, either side of the doorway
	for sp in [[0.0, c - rw], [c + rw, L]]:
		K.box(F, Vector3(sp[0], 0.0, -0.1), Vector3(sp[1], 0.45, 0.05), STONE)
		K.g.add_quad(F * Vector3(sp[0], 0.45, 0), F * Vector3(sp[1], 0.45, 0), F * Vector3(sp[1], tr, 0), F * Vector3(sp[0], tr, 0), Kit.GLASS, 0.0, 0.0, F.basis.z)
		K.box(F, Vector3(sp[0], 0.45, -0.03), Vector3(sp[1], 0.51, 0.03), BRONZE)
		var mx: float = (sp[0] + sp[1]) * 0.5
		K.box(F, Vector3(mx - 0.025, 0.51, -0.03), Vector3(mx + 0.025, tr, 0.03), BRONZE)
	# the splayed sides of the recess and the door (shut, glazed)
	for sd: float in [-1.0, 1.0]:
		var p0 := Vector3(c + sd * rw, 0, 0)
		var p1 := Vector3(c + sd * dw, 0, dz)
		K.g.add_quad(F * (p0 + Vector3.UP * 0.45), F * (p1 + Vector3.UP * 0.45), F * (p1 + Vector3.UP * tr), F * (p0 + Vector3.UP * tr), Kit.GLASS, 0.0, 0.0, F.basis.x * -sd)
		K.k.add_quad(F * p0, F * p1, F * (p1 + Vector3.UP * 0.45), F * (p0 + Vector3.UP * 0.45), STONE, 0.0, 1.0, F.basis.x * -sd)
		K.box(F, Vector3(c + sd * rw - 0.03, 0.0, -0.03), Vector3(c + sd * rw + 0.03, tr, 0.03), BRONZE)
		K.box(F, Vector3(c + sd * dw - 0.03, 0.0, dz - 0.03), Vector3(c + sd * dw + 0.03, tr, dz + 0.03), BRONZE)
	K.box(F, Vector3(c - dw, 0.0, dz - 0.025), Vector3(c + dw, 0.3, dz + 0.025), BRONZE)
	K.box(F, Vector3(c - dw, 2.25, dz - 0.025), Vector3(c + dw, 2.33, dz + 0.025), BRONZE)
	K.g.add_quad(F * Vector3(c - dw, 0.3, dz), F * Vector3(c + dw, 0.3, dz), F * Vector3(c + dw, tr, dz), F * Vector3(c - dw, tr, dz), Kit.GLASS, 0.0, 0.0, F.basis.z)
	K.k.add_box(F * Vector3(c + dw - 0.12, 1.175, dz + 0.0475), Vector3(0.02, 0.175, 0.0225), BRASS, F.basis)      # the pull (on the glass: not a recorded thing)
	K.k.add_quad(F * Vector3(c - rw, tr, dz), F * Vector3(c + rw, tr, dz), F * Vector3(c + rw, tr, 0), F * Vector3(c - rw, tr, 0), SOFFIT, 0.0, 1.0, Vector3.DOWN)
	# transom bar, the upper lights, the head
	K.box(F, Vector3(0.0, tr, -0.05), Vector3(L, tr + 0.12, 0.06), BRONZE)
	K.g.add_quad(F * Vector3(0, tr + 0.12, 0), F * Vector3(L, tr + 0.12, 0), F * Vector3(L, h - 0.1, 0), F * Vector3(0, h - 0.1, 0), Kit.GLASS, 0.0, 0.0, F.basis.z)
	for mx: float in [c - rw, c + rw]:
		K.box(F, Vector3(mx - 0.025, tr + 0.12, -0.03), Vector3(mx + 0.025, h - 0.1, 0.03), BRONZE)
	K.box(F, Vector3(0.0, h - 0.1, -0.05), Vector3(L, h, 0.06), BRONZE)
	if name != "":
		# the sign: a dark panel in a gold frame in the upper light, gold letters (photos of 2022 and 2026)
		K.box(F, Vector3(c - 1.25, tr + 0.22, 0.01), Vector3(c + 1.25, h - 0.22, 0.04), BRONZE)
		K.box(F, Vector3(c - 1.2, tr + 0.27, 0.04), Vector3(c + 1.2, h - 0.27, 0.05), SIGN_PANEL)
		K.text(F, Vector3(c, (tr + h) * 0.5, 0.056), name, 0.2, GOLD)


# ---------------------------------------------------------------------------------------------------------------
# level 2

func _level2() -> void:
	var qj := QN + sqrt(R_BULB * R_BULB - W2I * W2I)      # where the round well meets the straight one
	var thj := rad_to_deg(atan2(qj - QN, W2I))
	# Floors (terrazzo: approximate) with their slabs' undersides.
	slab(rect(-WOUT, door_n.y, WOUT, QN - R_BULB), L2, "terrazzo", TERRAZZO, true)                  # over the entrance hall
	for s: float in [-1.0, 1.0]:
		var poly := PackedVector2Array()
		for p in arc(QN, R_BULB, -90.0, thj, 12):
			poly.append(Vector2(AX + s * (p.x - AX), p.y))
		poly.append(v2(s * WOUT, qj))
		poly.append(v2(s * WOUT, QN - R_BULB))
		slab(poly, L2, "terrazzo", TERRAZZO, true)                                                 # round the stair
		slab(rect(minf(s * W2I, s * WOUT), qj, maxf(s * W2I, s * WOUT), HALL1), L2, "terrazzo", TERRAZZO, true)        # the walkways
		slab(rect(minf(s * GS_HW, s * WOUT), HALL1, maxf(s * GS_HW, s * WOUT), STAIR_HEAD), L2, "terrazzo", TERRAZZO, true)   # beside the grand stair
		# the slab's edge round the stair well and along the grand stair
		var ed := arc(QN, R_BULB, -78.0, thj, 12)
		for i in ed.size() - 1:
			var a := Vector2(AX + s * (ed[i].x - AX), ed[i].y)
			var b := Vector2(AX + s * (ed[i + 1].x - AX), ed[i + 1].y)
			var nr := (v2(0, QN) - (a + b) * 0.5).normalized()
			K.k.add_quad(Vector3(a.x, L2 - 0.5, a.y), Vector3(b.x, L2 - 0.5, b.y), Vector3(b.x, L2 + 0.02, b.y), Vector3(a.x, L2 + 0.02, a.y), CREAM, 0.0, 1.0, Vector3(nr.x, 0, nr.y))
		# railings (scroll ironwork, 1.05 m: approximate) and the lamp standards on the bay lines
		var rb := []
		for p in arc(QN, R_BULB + 0.06, -78.0, thj, 12):
			rb.append(Vector2(AX + s * (p.x - AX), p.y))
		rail_run(rb, L2, "arc_rail", true)
		var ur := s * (W2I + 0.06)
		rail_run([v2(ur, qj), v2(ur, BRIDGE_Q - 0.95)], L2, "arc_rail", true)
		rail_run([v2(ur, BRIDGE_Q + 0.95), v2(ur, HALL1 + 0.06), v2(s * (GS_HW + 0.06), HALL1 + 0.06), v2(s * (GS_HW + 0.06), STAIR_HEAD)], L2, "arc_rail", true)
		# the slab's edge beside the grand stair and at its foot
		K.k.add_quad(v3(s * GS_HW, L2 - 0.5, HALL1), v3(s * GS_HW, L2 - 0.5, STAIR_HEAD), v3(s * GS_HW, L2 + 0.02, STAIR_HEAD), v3(s * GS_HW, L2 + 0.02, HALL1), CREAM, 0.0, 1.0, Vector3(-s, 0, 0))
		K.k.add_quad(v3(s * GS_HW, L2 - 0.5, HALL1), v3(s * W2I, L2 - 0.5, HALL1), v3(s * W2I, L2 + 0.02, HALL1), v3(s * GS_HW, L2 + 0.02, HALL1), CREAM, 0.0, 1.0, Vector3.FORWARD)
		for i in range(2, 12):
			put("arc_lamp", Transform3D(Basis(), v3(ur, L2, QN + BAY * i)))
		put("arc_lamp", Transform3D(Basis(), v3(s * (GS_HW + 0.06), L2, STAIR_HEAD)))
		for th: float in [-40.0, 5.0]:
			var lp := arcp(QN, R_BULB + 0.06, th)
			put("arc_lamp", Transform3D(Basis(), Vector3(AX + s * (lp.x - AX), L2, lp.y)))
		# shopfronts: arched heads and dark sign bands with no names (photos of 2022; tenants' units: no reference)
		var pts := [v2(s * W2O, QN + sqrt(R_N * R_N - W2O * W2O))]
		for i in range(2, 16):
			pts.append(v2(s * W2O, QN + BAY * i))
		for i in pts.size() - 1:
			if s > 0:
				_front2(pts[i], pts[i + 1])
			else:
				_front2(pts[i + 1], pts[i])
		K.wall(v2(s * (W2O + 2.6), QN), v2(s * (W2O + 2.6), QS), L2, L3 - SLAB, SHOP_DARK, [], false)   # the shops' back wall
	slab(rect(-WOUT, STAIR_HEAD, WOUT, QS + R_S + 0.3), L2, "terrazzo", TERRAZZO, true)              # the Euclid rotunda's floor
	# a soffit line of downlights under level 3 over the walkways
	for s: float in [-1.0, 1.0]:
		for i in range(1, NBAY):
			downlight(v3(s * 5.95, L3 - SLAB - 0.005, QN + BAY * (i + 0.5)))


## One level-2 front from a to b (the walkway on the right of a -> b): piers, a glazed shopfront with a door, a
## dark sign band, an arched head.
func _front2(a: Vector2, b: Vector2) -> void:
	var F := fr(a, b, L2)
	var L := a.distance_to(b)
	var H := L3 - SLAB - L2
	var c := L / 2.0
	K.box(F, Vector3(0.0, 0.0, -0.12), Vector3(0.22, H, 0.1), CREAM)
	K.box(F, Vector3(L - 0.22, 0.0, -0.12), Vector3(L, H, 0.1), CREAM)
	K.box(F, Vector3(0.22, 0.0, -0.08), Vector3(L - 0.22, 0.5, 0.04), MARBLE)
	K.g.add_quad(F * Vector3(0.22, 0.5, 0), F * Vector3(L - 0.22, 0.5, 0), F * Vector3(L - 0.22, 2.6, 0), F * Vector3(0.22, 2.6, 0), Kit.GLASS, 0.0, 0.0, F.basis.z)
	for mx: float in [0.25, c - 0.55, c + 0.55, L - 0.25]:
		K.box(F, Vector3(mx - 0.03, 0.5, -0.03), Vector3(mx + 0.03, 2.6, 0.03), BRONZE)
	K.box(F, Vector3(c - 0.55, 0.0, -0.03), Vector3(c + 0.55, 0.5, 0.03), BRONZE)           # the door's kick plate
	K.k.add_box(F * Vector3(c + 0.4, 1.15, 0.05), Vector3(0.02, 0.15, 0.02), BRASS, F.basis)      # the door's pull (on the glass: not a recorded thing)
	K.box(F, Vector3(0.22, 2.6, -0.06), Vector3(L - 0.22, 3.1, 0.06), SIGN_PANEL)          # sign band, no name
	K.box(F, Vector3(0.22, 3.1, -0.05), Vector3(L - 0.22, 3.16, 0.07), BRONZE)
	# the arched head: a dark glazed lunette in a cream wall
	K.box(F, Vector3(0.22, 3.16, -0.08), Vector3(L - 0.22, H, 0.0), CREAM)
	var r := minf((L - 0.9) * 0.5, 0.85)
	var cen := F * Vector3(c, 3.16, 0.012)
	for i in 6:
		var a0 := PI * i / 6.0
		var a1 := PI * (i + 1) / 6.0
		K.k.add_tri(cen, cen + F.basis.x * (cos(a0) * r * 1.6) + Vector3.UP * (sin(a0) * r), cen + F.basis.x * (cos(a1) * r * 1.6) + Vector3.UP * (sin(a1) * r), PANE_DARK, 0.0, 1.0, F.basis.z)
	coll(a, b, L2, L3 - SLAB)


## The bridge across the well at mid-length (1.9 m wide: approximate) with its clock (photo of 31 May 2026).
func _bridge() -> void:
	var q0 := BRIDGE_Q - 0.95
	var q1 := BRIDGE_Q + 0.95
	K.flooring(rect(-W2I, q0, W2I, q1), L2, "terrazzo", TERRAZZO)
	B(-W2I, L2 - SLAB, q0, W2I, L2 - 0.002, q1, CREAM, true)
	for q: float in [q0 + 0.06, q1 - 0.06]:
		rail_run([v2(-W2I, q), v2(W2I, q)], L2, "arc_rail", true)
	# the clock panel on the north rail, a face to each side
	B(-0.5, L2, q0 + 0.0, 0.5, L2 + 1.75, q0 + 0.12, BRONZE)
	K.clock(Transform3D(Basis(Vector3.UP, PI), v3(0, L2, q0 - 0.001)), {"y": 1.25, "r": 0.36, "live": true})
	K.clock(Transform3D(Basis(), v3(0, L2, q0 + 0.121)), {"y": 1.25, "r": 0.36, "live": true})


## The grand stair at the Euclid end: 5.3 m wide, 11.5 m long, four flights and three landings (approximate,
## HABS sheets 4 and 6), a solid marble mass with a passage each side of it on level 1 (verified, HABS).
func _grand_stair() -> void:
	var rise := L2 / 28.0
	var tread := 0.30
	var land := (STAIR_HEAD - HALL1 - 4.0 * 6.0 * tread) / 3.0
	var F := Transform3D(Basis(), Vector3(AX, 0, 0))
	var q := HALL1
	var y := 0.0
	for k in 4:
		var zh := flight(F, -GS_HW, GS_HW, q, y, 7, rise, tread, MARBLE)
		var y1 := y + 7 * rise
		for s: float in [-1.0, 1.0]:
			slope_rail(v3(s * (GS_HW - 0.05), y, q - tread), v3(s * (GS_HW - 0.05), y1, zh))
		if k < 3:
			landing(F, Vector3(-GS_HW, 0.0, zh), Vector3(GS_HW, y1, zh + land), MARBLE)
			for s: float in [-1.0, 1.0]:
				slope_rail(v3(s * (GS_HW - 0.05), y1, zh), v3(s * (GS_HW - 0.05), y1, zh + land - tread))
			q = zh + land
		y = y1
	for s: float in [-1.0, 1.0]:
		coll(v2(s * GS_HW, HALL1 - tread), v2(s * GS_HW, STAIR_HEAD), 0.0, L2 + 1.05)
		# the stair's cheek walls: marble, seen from the side passages
		var n := 12
		for i in n:
			var qa := lerpf(HALL1, STAIR_HEAD, float(i) / n)
			var qb := lerpf(HALL1, STAIR_HEAD, float(i + 1) / n)
			var ya := L2 * float(i + 1) / n
			K.k.add_quad(v3(s * (GS_HW + 0.02), 0, qa), v3(s * (GS_HW + 0.02), 0, qb), v3(s * (GS_HW + 0.02), ya, qb), v3(s * (GS_HW + 0.02), ya, qa), MARBLE, 0.0, 1.0, Vector3(s, 0, 0))
	coll(v2(-GS_HW, STAIR_HEAD), v2(GS_HW, STAIR_HEAD), 0.0, L2 - 0.06)
	K.k.add_quad(v3(-GS_HW, L2 - rise - 0.01, STAIR_HEAD), v3(GS_HW, L2 - rise - 0.01, STAIR_HEAD), v3(GS_HW, L2, STAIR_HEAD), v3(-GS_HW, L2, STAIR_HEAD), MARBLE, 0.0, 1.0, Vector3.FORWARD)   # the top riser
	K.k.add_quad(v3(-GS_HW, 0, STAIR_HEAD), v3(GS_HW, 0, STAIR_HEAD), v3(GS_HW, L2 - SLAB, STAIR_HEAD), v3(-GS_HW, L2 - SLAB, STAIR_HEAD), MARBLE, 0.0, 1.0, Vector3.BACK)
	# a potted plant at the foot of the stair on the axis (photos of 2026)
	_plant(v3(0, 0, HALL1 - 4.2), 1.0)


## The room under the Euclid rotunda on level 1: columns and a semicircular end wall (form: HABS sheet 4, 1962;
## what it holds today: no reference, so it is a plain marble room).
func _south_room() -> void:
	var c := v2(0, QS)
	for s: float in [-1.0, 1.0]:
		K.wall(v2(s * HW1, STAIR_HEAD), v2(s * R_S, STAIR_HEAD), 0.0, L2 - SLAB, MARBLE)
		K.wall(v2(s * R_S, STAIR_HEAD), v2(s * R_S, QS), 0.0, L2 - SLAB, MARBLE)
	var pts := arc(QS, R_S, 0.0, 180.0, 6)
	for i in pts.size() - 1:
		K.wall(pts[i], pts[i + 1], 0.0, L2 - SLAB, MARBLE)
		K.wall_finish(pts[i], pts[i + 1], 0.0, c, {"base": 0.15, "base_colour": STONE, "rail": 1.2, "rail_colour": BRONZE})
		if i == 1 or i == 4:
			K.door(Kit.on_wall(pts[i], pts[i + 1], pts[i].distance_to(pts[i + 1]) * 0.5, 0.0, c), {"w": 0.95, "h": 2.2, "leaf": OAK, "frame": BRONZE, "vision": false})
	for th: float in [20.0, 55.0, 90.0, 125.0, 160.0]:
		var p := arcp(QS, R_SCOL, th)
		var inw := (c - p).normalized()
		var z := Vector3(inw.x, 0, inw.y)
		put("arc_col", Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP * ((L2 - SLAB) / 3.6), z), Vector3(p.x, 0, p.y)))
		K._box_faces(Transform3D(Basis(), Vector3(p.x, 0, p.y)), Vector3(-0.17, 0, -0.17), Vector3(0.17, 2.0, 0.17))
	for p in [v3(-3.0, 0, QS - 2.0), v3(3.0, 0, QS - 2.0), v3(0, 0, QS + 2.5)]:
		downlight(p + Vector3.UP * (L2 - SLAB - 0.005), 0.2)
	K.place("bench", Transform3D(Basis(Vector3.UP, PI), v3(0, 0, QS + 5.6)))


## The Euclid rotunda at level 2: the round floor with its 8-part pattern (approximate, HABS sheet 6), the curved
## wall with the mouth of the Euclid passage.
func _euclid_rotunda() -> void:
	var c := v2(0, QS)
	for i in 8:
		var a0 := 22.5 + 45.0 * i
		var tri := PackedVector2Array([c, arcp(QS, R_SCOL - 0.3, a0), arcp(QS, R_SCOL - 0.3, a0 + 22.5), arcp(QS, R_SCOL - 0.3, a0 + 45.0)])
		K.flooring(tri, L2 + 0.004, "terrazzo", TERRAZZO_DARK if i % 2 == 0 else 0xdcd6ca, false)
	var thp := rad_to_deg(atan2(pd.y, pd.x))
	var half := rad_to_deg(asin(3.5 / R_S))
	var east := arc(QS, R_S, 0.0, thp - half, 3)
	for i in east.size() - 1:
		_front2(east[i], east[i + 1])
	var west := arc(QS, R_S, thp + half, 180.0, 1)
	_front2(west[0], west[1])
	# the rooms behind those fronts: a dark back wall on a wider circle, closed by the passage's own walls
	var rb := 7.5
	var hb := rad_to_deg(asin(3.5 / rb))
	for sp in [[0.0, thp - hb, 5], [thp + hb, 180.0, 3]]:
		var bp := arc(QS, rb, sp[0], sp[1], sp[2])
		for i in bp.size() - 1:
			K.wall(bp[i], bp[i + 1], L2, L3 - SLAB, SHOP_DARK, [], false)
	for s: float in [-1.0, 1.0]:
		K.wall(v2(s * rb, QS), v2(s * (W2O + 2.6), QS), L2, L3 - SLAB, SHOP_DARK, [], false)
	for th: float in [28.0, 56.0, thp - half - 3.0, thp + half + 3.0]:
		var p := arcp(QS, R_SCOL + 0.25, th)
		var inw := (c - p).normalized()
		var z := Vector3(inw.x, 0, inw.y)
		put("arc_col", Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP * ((L3 - SLAB - L2) / 3.6), z), Vector3(p.x, L2, p.y)))
		K._box_faces(Transform3D(Basis(), Vector3(p.x, L2, p.y)), Vector3(-0.17, 0, -0.17), Vector3(0.17, 2.0, 0.17))


## The passage to Euclid Avenue, 7.0 m wide, turned 23 degrees (verified). In the building it is level with the
## Euclid pavement and with level 2. Here the Euclid door is at y = 0, so a stair of 28 risers inside the passage
## takes up the difference: NO REFERENCE (invented for the flat world). Walls and ceiling: no reference.
func _euclid_passage() -> void:
	var hw := 3.5
	var top := L3 - SLAB
	var rise := L2 / 28.0
	var tread := 0.30
	var land := 1.2
	var t_foot := door_t - 4.0                            # the vestibule inside the doors is 4 m deep
	var t_head := t_foot - 4.0 * 6.0 * tread - 3.0 * land
	# floor of the upper passage (the part not already on the rotunda's floor), ceiling, walls
	var up := PackedVector2Array([pv(-hw, jam_t - 0.5), pv(hw, jam_t - 0.5), pv(hw, t_head), pv(-hw, t_head)])
	for piece in Geometry2D.clip_polygons(up, rect(-WOUT, STAIR_HEAD, WOUT, QS + R_S + 0.3)):
		if not Geometry2D.is_polygon_clockwise(piece):
			slab(piece, L2, "terrazzo", TERRAZZO, true)
	K.ceiling(PackedVector2Array([pv(-hw, jam_t - 0.5), pv(hw, jam_t - 0.5), pv(hw, door_t), pv(-hw, door_t)]), top, "plain", SOFFIT)
	# level 1 here: the vestibule inside the Euclid doors and the ground the stair stands on
	var low := PackedVector2Array([pv(-hw, t_head), pv(hw, t_head), pv(hw, door_t), pv(-hw, door_t)])
	for piece in Geometry2D.clip_polygons(low, rect(-WOUT, door_n.y, WOUT, QS + R_S + 0.3)):
		if not Geometry2D.is_polygon_clockwise(piece):
			K.flooring(piece, 0.0, "terrazzo", TERRAZZO)
	var mid := pv(0, (t_head + door_t) * 0.5)
	for s: float in [-1.0, 1.0]:
		var a := pv(s * hw, jam_t)
		var b := pv(s * hw, door_t)
		K.wall(a, b, L2, top, CREAM)
		K.wall(pv(s * hw, t_head), b, 0.0, L2, CREAM)
		K.wall_finish(pv(s * hw, t_foot), b, 0.0, mid, {"base": 0.15, "base_colour": STONE, "rail": 1.2, "rail_colour": BRONZE, "wainscot": MARBLE})
		K.wall_finish(a, pv(s * hw, t_head), L2, mid, {"base": 0.15, "base_colour": STONE, "rail": 1.2, "rail_colour": BRONZE, "wainscot": MARBLE})
		# wall lights
		for t: float in [jam_t + 2.0, t_head + 3.0, t_head + 6.6, t_head + 10.0, door_t - 1.6]:
			var yb := maxf(0.0, L2 - maxf(t - t_head, 0.0) * (L2 / (t_foot - t_head))) + 2.3
			var at := Kit.on_wall(a, b, t - jam_t, yb, mid)
			K.box(at, Vector3(-0.07, 0.0, 0.0), Vector3(0.07, 0.34, 0.1), GLOW, 1.0, 2.0)
			K.box(at, Vector3(-0.09, -0.05, 0.0), Vector3(0.09, 0.0, 0.12), BRASS)
	# the stair (drawn solid down to the floor), from the vestibule up towards the rotunda
	var Fb := PF * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)       # climbing towards the rotunda: local z = -t
	var z := -t_foot
	var y := 0.0
	for k in 4:
		var zh := flight(Fb, -hw, hw, z, y, 7, rise, tread, MARBLE)
		var y1 := y + 7 * rise
		for x: float in [-hw + 0.08, -1.17, 1.17, hw - 0.08]:      # none on the centre line (a walker's line)
			var p0 := Fb * Vector3(x, y, z - tread)
			var p1 := Fb * Vector3(x, y1, zh)
			slope_rail(p0, p1, BRASS, BRASS, false)
		if k < 3:
			landing(Fb, Vector3(-hw, 0.0, zh), Vector3(hw, y1, zh + land), MARBLE)
			z = zh + land
		y = y1
	K.wall(pv(-hw, t_head), pv(hw, t_head), 0.0, L2, MARBLE, [], false)
	# the Euclid door wall: three pairs of oak doors, the middle pair standing open, a lit transom over them
	var a := pv(-hw, door_t)
	var b := pv(hw, door_t)
	K.wall(a, b, 0.0, top, CREAM, [Kit.opening(hw, 6.0, 0.0, 2.6)])
	for i in 3:
		var at := Kit.on_wall(a, b, hw - 2.0 + i * 2.0, 0.0, mid)
		K.door(at, {"w": 1.9, "h": 2.5, "double": true, "open": 82.0 if i == 1 else 0.0, "leaf": OAK, "frame": BRONZE, "frame_solid": false})
	var ft := Kit.on_wall(a, b, hw, 0.0, mid)
	K.box(ft, Vector3(-3.05, 2.6, 0.0), Vector3(3.05, 2.72, 0.07), BRONZE)
	K.box(ft, Vector3(-3.0, 2.9, 0.0), Vector3(3.0, 5.2, 0.03), ROOF_GLASS, 1.0, 1.75)
	for mx: float in [-3.0, -1.0, 1.0, 3.0]:
		K.box(ft, Vector3(mx - 0.04, 2.72, 0.0), Vector3(mx + 0.04, 5.25, 0.06), BRONZE)
	K.box(ft, Vector3(-3.05, 5.2, 0.0), Vector3(3.05, 5.28, 0.07), BRONZE)
	K.exit_sign(ft, {"y": 2.74})
	for t: float in [jam_t + 1.5, t_head + 4.0, t_head + 9.0, door_t - 2.0]:
		var p := pv(0, t)
		downlight(Vector3(p.x, top - 0.005, p.y), 0.22)
	P.entrance("The Arcade, Euclid Avenue door", pv(0, door_t), pd, 3.1, 2.7, "dt_arcade")


# ---------------------------------------------------------------------------------------------------------------
# levels 3, 4 and 5 (hotel floors: seen from below, no collision), and the eaves

## The closed line round the well at half width w: east side going south, the south apse, the west side going
## north, the north apse (42 points; the well is always on the right of the walking direction).
func loop(w: float) -> Array:
	var pts := []
	for i in NBAY + 1:
		pts.append(v2(w, QN + BAY * i))
	for i in range(1, 6):
		pts.append(arcp(QS, w, 30.0 * i))
	for i in NBAY + 1:
		pts.append(v2(-w, QS - BAY * i))
	for i in range(1, 6):
		pts.append(arcp(QN, w, 180.0 + 30.0 * i))
	return pts


## Towards the well from a point of a loop.
func inward(p: Vector2) -> Vector3:
	var c := v2(0, clampf(p.y, QN, QS))
	var d := (c - p).normalized()
	return Vector3(d.x, 0, d.y)


func _upper_levels() -> void:
	for lv in [[L3, L4 - SLAB, W3I, W3O, 0], [L4, L5 - SLAB, W4I, W4O, 1], [L5, EAVE, W4I, W4O, 2]]:
		var y: float = lv[0]
		var yt: float = lv[1]
		var inn := loop(lv[2])
		var out := loop(lv[3])
		var und := loop(WOUT if lv[4] == 0 else lv[3])
		var railp := loop(lv[2] + 0.06)
		var n := inn.size()
		for i in n:
			var j := (i + 1) % n
			K.flooring(PackedVector2Array([inn[i], inn[j], out[j], out[i]]), y, "plain", UPPER_FLOOR, false)
			K.ceiling(PackedVector2Array([inn[i], inn[j], und[j], und[i]]), y - SLAB, "plain", SOFFIT)
			# the balcony's edge: a dark iron band with a cream line
			var nr := inward((inn[i] + inn[j]) * 0.5)
			K.k.add_quad(Vector3(inn[i].x, y - SLAB - 0.12, inn[i].y), Vector3(inn[j].x, y - SLAB - 0.12, inn[j].y), Vector3(inn[j].x, y + 0.03, inn[j].y), Vector3(inn[i].x, y + 0.03, inn[i].y), COLUMN, 0.0, 1.0, nr)
			K.k.add_quad(Vector3(inn[i].x, y - 0.2, inn[i].y) + nr * 0.01, Vector3(inn[j].x, y - 0.2, inn[j].y) + nr * 0.01, Vector3(inn[j].x, y - 0.1, inn[j].y) + nr * 0.01, Vector3(inn[i].x, y - 0.1, inn[i].y) + nr * 0.01, CREAM, 0.0, 1.0, nr)
			K.wall(out[i], out[j], y, yt, OAK, [], false)
			_room_front(out[i], out[j], y, yt, i * 3 + int(lv[4]))
			rail_run([railp[i], railp[j]], y, "arc_rail_far", false)
			if lv[4] >= 1:
				downlight(Vector3((inn[i].x + out[i].x + inn[j].x + out[j].x) * 0.25, yt - 0.005, (inn[i].y + out[i].y + inn[j].y + out[j].y) * 0.25))
		if lv[4] == 0:
			continue
		# Columns at the balcony's edge on every bay line: stout on level 4, slender on level 5 up to the trusses.
		var cp := loop(lv[2] + 0.1)
		for i in n:
			var z := inward(cp[i])
			var b := Basis(Vector3.UP.cross(z), Vector3.UP, z)
			if lv[4] == 1:
				b.y = Vector3.UP * ((yt - y) / 3.6)
				put("arc_col", Transform3D(b, Vector3(cp[i].x, y, cp[i].y)))
			else:
				put("arc_post", Transform3D(b, Vector3(cp[i].x, y, cp[i].y)))
	# The flat roof over the level-5 balcony, with the eaves beam the glass roof springs from.
	var e0 := loop(W4I)
	var e1 := loop(W4O)
	for i in e0.size():
		var j := (i + 1) % e0.size()
		K.ceiling(PackedVector2Array([e0[i], e0[j], e1[j], e1[i]]), EAVE, "plain", SOFFIT)
		var nr := inward((e0[i] + e0[j]) * 0.5)
		K.k.add_quad(Vector3(e0[i].x, EAVE - 0.3, e0[i].y), Vector3(e0[j].x, EAVE - 0.3, e0[j].y), Vector3(e0[j].x, EAVE + 0.25, e0[j].y), Vector3(e0[i].x, EAVE + 0.25, e0[i].y), CREAM, 0.0, 1.0, nr)
	# the eaves beam the truss feet stand on, each side, and a corbel under each rib of the two rounded ends
	for s: float in [-1.0, 1.0]:
		B(minf(s * (W4I - 0.02), s * (W4I + 0.3)), EAVE - 0.3, QN, maxf(s * (W4I - 0.02), s * (W4I + 0.3)), EAVE, QS, CREAM)
	for qc: float in [QN, QS]:
		for i in range(1, 6):
			var th := 30.0 * i + (180.0 if qc == QN else 0.0)
			K.box(Transform3D(Basis(Vector3.UP, -deg_to_rad(th)), v3(0, EAVE, qc)), Vector3(W4I - 0.02, -0.3, -0.02), Vector3(W4I + 0.3, 0.0, 0.22), CREAM)


## One bay of the upper fronts: oak-framed windows and a door over off-white lower panels (photos of 2026;
## the divisions are approximate). Flat panels on the wall.
func _room_front(a: Vector2, b: Vector2, y: float, yt: float, seed: int) -> void:
	var F := fr(a, b, y)
	var L := a.distance_to(b)
	var k := L / BAY
	var H := yt - y
	K.panel(F, 0.0, 0.08, L, 0.92, 0.012, PANEL)
	K.panel(F, 0.0, 0.0, L, 0.08, 0.014, COLUMN)
	K.panel(F, 0.0, H - 0.5, L, H, 0.012, CREAM)
	K.panel(F, 0.6 * k, 0.0, 1.55 * k, 2.3, 0.016, 0x7d5630)              # the door
	K.panel(F, 0.72 * k, 1.2, 1.43 * k, 2.1, 0.02, PANE_DARK)
	for wi in 2:
		var x0 := (2.0 + wi * 1.4) * k
		var x1 := x0 + 1.15 * k
		var lit := ((seed + wi) * 7919 + 13) % 11 < 3
		K.panel(F, x0, 0.98, x1, 2.5, 0.018, PANE_LIT if lit else PANE_DARK, 1.0, 1.7 if lit else 0.0)
		K.panel(F, (x0 + x1) * 0.5 - 0.03, 0.98, (x0 + x1) * 0.5 + 0.03, 2.5, 0.022, OAK)
		K.panel(F, x0, 1.95, x1, 2.0, 0.022, OAK)
		K.panel(F, x0, 2.62, x1, H - 0.62, 0.018, PANE_DARK)                 # the upper lights
	K.panel(F, 0.6 * k, 2.42, 1.55 * k, H - 0.62, 0.018, PANE_DARK)          # and the light over the door


# ---------------------------------------------------------------------------------------------------------------
# the roof: 15 bays of glass on arched trusses, the louvre monitor on the ridge, a half cone of glass at each end

func _roof() -> void:
	var yb := EAVE + RISE * (1.0 - MON_HW / W4I)          # where the monitor's walls stand on the slope
	var ym := yb + MON_H                                  # top of the louvres
	for i in NBAY + 1:
		put("arc_truss", Transform3D(Basis(), v3(0, EAVE, QN + BAY * i)))
	for qc: float in [QN, QS]:
		for i in range(1, 6):
			var th := 30.0 * i + (180.0 if qc == QN else 0.0)
			put("arc_rib", Transform3D(Basis(Vector3.UP, -deg_to_rad(th)), v3(0, EAVE, qc)))
	for s: float in [-1.0, 1.0]:
		var e := v3(s * W4I, EAVE, QN)
		var mb := v3(s * MON_HW, yb, QN)
		var mt := v3(s * MON_HW, ym, QN)
		var rg := v3(0, TOP, QN)
		var run := Vector3(0, 0, QS - QN)
		var inn := -Vector3(s * RISE, W4I, 0).normalized()                 # into the room from the main slope
		var inm := -Vector3(s * (TOP - ym), MON_HW, 0).normalized()       # and from the monitor's roof
		K.g.add_quad(e, e + run, mb + run, mb, ROOF_GLASS, 0.0, 0.0, -inn)
		K.g.add_quad(mt, mt + run, rg + run, rg, ROOF_GLASS, 0.0, 0.0, -inm)
		# the louvred sides of the monitor (verified size), with slat lines
		K.k.add_quad(mb, mb + run, mt + run, mt, 0xd4cfc0, 0.0, 1.0, Vector3(-s, 0, 0))
		for f: float in [0.2, 0.4, 0.6, 0.8]:
			var p := mb.lerp(mt, f) + Vector3(-s * 0.01, 0, 0)
			K.k.add_quad(p - Vector3.UP * 0.04, p - Vector3.UP * 0.04 + run, p + Vector3.UP * 0.04 + run, p + Vector3.UP * 0.04, 0xa9a59a, 0.0, 1.0, Vector3(-s, 0, 0))
		# purlins and glazing bars under the glass: flat strips facing into the room (small panes: photos)
		var sd := (mb - e).normalized()
		var sm := (rg - mt).normalized()
		for f: float in [0.17, 0.34, 0.5, 0.67, 0.84]:
			var p := e.lerp(mb, f) + inn * 0.03
			K.k.add_quad(p - sd * 0.04, p - sd * 0.04 + run, p + sd * 0.04 + run, p + sd * 0.04, TRUSS, 0.0, 1.0, inn)
		for f: float in [0.0, 0.5, 1.0]:
			var p := mt.lerp(rg, f) + inm * 0.03
			K.k.add_quad(p - sm * 0.04, p - sm * 0.04 + run, p + sm * 0.04 + run, p + sm * 0.04, TRUSS, 0.0, 1.0, inm)
		for i in NBAY:
			for m in range(1, 8):
				var dq := Vector3(0, 0, BAY * (i + m / 8.0))
				var w := Vector3(0, 0, 0.03)
				K.k.add_quad(e + dq - w + inn * 0.03, e + dq + w + inn * 0.03, mb + dq + w + inn * 0.03, mb + dq - w + inn * 0.03, TRUSS, 0.0, 1.0, inn)
				if m % 2 == 0:
					K.k.add_quad(mt + dq - w + inm * 0.03, mt + dq + w + inm * 0.03, rg + dq + w + inm * 0.03, rg + dq - w + inm * 0.03, TRUSS, 0.0, 1.0, inm)
	# The two rounded ends: a half cone of glass from the eaves to the ridge point, and the monitor's end wall.
	for qc: float in [QN, QS]:
		var d := -1.0 if qc == QN else 1.0
		var apex := v3(0, EAVE + RISE, qc)
		var base := 180.0 if qc == QN else 0.0
		for i in 6:
			var a := arcp(qc, W4I, base + 30.0 * i)
			var b := arcp(qc, W4I, base + 30.0 * (i + 1))
			var a3 := Vector3(a.x, EAVE, a.y)
			var b3 := Vector3(b.x, EAVE, b.y)
			var nr := (b3 - a3).cross(apex - a3).normalized()
			if nr.y < 0.0:
				nr = -nr
			K.g.add_tri(a3, b3, apex, ROOF_GLASS, 0.0, 0.0, nr)
			for f: float in [0.3, 0.6]:
				var pa := a3.lerp(apex, f) - nr * 0.03
				var pb := b3.lerp(apex, f) - nr * 0.03
				var w := (apex - (a3 + b3) * 0.5).normalized() * 0.04
				K.k.add_quad(pa - w, pb - w, pb + w, pa + w, TRUSS, 0.0, 1.0, -nr)
			for f: float in [0.33, 0.67]:
				var p := a3.lerp(b3, f) - nr * 0.03
				var w := (b3 - a3).normalized() * 0.03
				K.k.add_quad(p - w, p + w, apex + w * 0.3 - nr * 0.03, apex - w * 0.3 - nr * 0.03, TRUSS, 0.0, 1.0, -nr)
		for s: float in [-1.0, 1.0]:
			K.k.add_quad(v3(s * MON_HW, yb, qc), v3(0, EAVE + RISE, qc), v3(0, TOP, qc), v3(s * MON_HW, ym, qc), 0xd4cfc0, 0.0, 1.0, Vector3(0, 0, -d))


# ---------------------------------------------------------------------------------------------------------------
# lights, the flag, furniture

## Warm bulbs on strings zigzagging across the well under level 2 (verified: photos of 5 Nov 2022 and 31 May 2026;
## the count and spacing are approximate). Hung from the band that carries the walkways.
func _lights() -> void:
	var y := L2 - 0.3
	var q := QN + BAY * 2
	var s := 1.0
	var step := BAY / 2.0
	while q + step < HALL1 - 0.5:
		var a := v3(s * (W2I - 0.03), y, q)
		var b := v3(-s * (W2I - 0.03), y, q + step)
		var prev := a
		for j in range(1, 11):
			var f := j / 10.0
			var p := a.lerp(b, f) - Vector3.UP * (0.55 * 4.0 * f * (1.0 - f))
			var side := (b - a).cross(Vector3.UP).normalized()
			K.k.add_quad(prev - Vector3.UP * 0.008, p - Vector3.UP * 0.008, p + Vector3.UP * 0.008, prev + Vector3.UP * 0.008, 0x2a2622, 0.0, 1.0, side)
			K.k.add_quad(prev - Vector3.UP * 0.008, p - Vector3.UP * 0.008, p + Vector3.UP * 0.008, prev + Vector3.UP * 0.008, 0x2a2622, 0.0, 1.0, -side)
			if j < 10:
				_bulb(p - Vector3.UP * 0.07)
			prev = p
		q += step
		s = -s


func _bulb(c: Vector3) -> void:
	var r := 0.04
	var px := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
	for i in 4:
		for t in [Vector3(0, r * 1.2, 0), Vector3(0, -r * 1.2, 0)]:
			var a: Vector3 = c + px[i]
			var b: Vector3 = c + px[(i + 1) % 4]
			var nr: Vector3 = ((a + b) * 0.5 + t * 0.5 - c).normalized()
			K.k.add_tri(a, b, c + t, 0xffe2a8, 2.0, 1.0, nr)


## The large flag hung on the axis near the Euclid end (photos of 31 May 2026; size and height approximate).
func _flag() -> void:
	var q := QN + BAY * 13 - 0.4
	var y1 := 23.0
	var y0 := 14.8
	var hw := 2.2
	for face: float in [-1.0, 1.0]:
		var nr := Vector3(0, 0, face)
		var z := q + face * 0.01
		for i in 13:
			var x0 := -hw + 2.0 * hw * i / 13.0
			var x1 := -hw + 2.0 * hw * (i + 1) / 13.0
			K.k.add_quad(v3(x0, y0, z), v3(x1, y0, z), v3(x1, y1, z), v3(x0, y1, z), 0xb22234 if i % 2 == 0 else 0xf2f0ea, 0.0, 1.0, nr)
		# the union, upper left as seen from the hall (north side)
		var cz := q + face * 0.02
		K.k.add_quad(v3(hw - 2.0 * hw * 7.0 / 13.0, y1 - 3.3, cz), v3(hw, y1 - 3.3, cz), v3(hw, y1, cz), v3(hw - 2.0 * hw * 7.0 / 13.0, y1, cz), 0x2a3466, 0.0, 1.0, nr)
	for s: float in [-1.0, 1.0]:
		var top := EAVE + chord_y(hw)
		K.k.add_quad(v3(s * hw - 0.01, y1, q), v3(s * hw + 0.01, y1, q), v3(s * hw + 0.01, top, q + 0.4), v3(s * hw - 0.01, top, q + 0.4), 0x55504a, 0.0, 1.0, Vector3.FORWARD)
		K.k.add_quad(v3(s * hw - 0.01, y1, q), v3(s * hw + 0.01, y1, q), v3(s * hw + 0.01, top, q + 0.4), v3(s * hw - 0.01, top, q + 0.4), 0x55504a, 0.0, 1.0, Vector3.BACK)
	K.k.add_quad(v3(-hw - 0.05, y1 - 0.03, q), v3(hw + 0.05, y1 - 0.03, q), v3(hw + 0.05, y1 + 0.03, q), v3(-hw - 0.05, y1 + 0.03, q), 0x55504a, 0.0, 1.0, Vector3.FORWARD)
	K.k.add_quad(v3(-hw - 0.05, y1 - 0.03, q), v3(hw + 0.05, y1 - 0.03, q), v3(hw + 0.05, y1 + 0.03, q), v3(-hw - 0.05, y1 + 0.03, q), 0x55504a, 0.0, 1.0, Vector3.BACK)


## A potted palm: a planter and a few flat fronds.
func _plant(p: Vector3, k: float) -> void:
	K.box(Transform3D(Basis(), p), Vector3(-0.28 * k, 0, -0.28 * k), Vector3(0.28 * k, 0.55 * k, 0.28 * k), 0x3a3632, 1.0, 0.0, true)
	K.box(Transform3D(Basis(), p), Vector3(-0.04, 0.55 * k, -0.04), Vector3(0.04, 1.2 * k, 0.04), 0x5a4630)
	var c := p + Vector3.UP * 1.2 * k
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var sd := d.cross(Vector3.UP) * 0.16 * k
		var tip := c + d * 0.85 * k + Vector3.UP * (0.25 if i % 2 == 0 else 0.6) * k
		K.k.add_tri(c - sd, c + sd, tip, 0x3f6a34, 0.0, 1.0, Vector3.UP)
		K.k.add_tri(c - sd, c + sd, tip, 0x35592c, 0.0, 1.0, Vector3.DOWN)


## Cafe tables and chairs on the level-2 walkways and potted palms (photos of 31 May 2026: approximate places; the
## kit's round table and chair stand for the black cafe sets).
func _furniture() -> void:
	for s: float in [-1.0, 1.0]:
		for i in [3, 5, 8, 10]:
			var q: float = QN + BAY * (i + 0.5) + (0.0 if s > 0 else BAY)
			var c := v3(s * 5.35, L2, q)
			K.place("table_round", Transform3D(Basis(), c))
			K.place("chair_class", Transform3D(Basis(Vector3.UP, 0.0), c + Vector3(0, 0, -0.75)))
			K.place("chair_class", Transform3D(Basis(Vector3.UP, PI), c + Vector3(0, 0, 0.75)))
		for i in [2, 6, 9, 12]:
			_plant(v3(s * 5.9, L2, QN + BAY * i), 0.9)


# ---------------------------------------------------------------------------------------------------------------
# zones (what the HUD says the space is built from; they also say where "inside" is)

func _zones() -> void:
	var cu := door_n.x - AX
	var txt := "The Arcade (1890): the five-level iron and glass atrium, 71 m long. Verified (HABS drawings of 1962, photos of 2022 and 2026): the length, the 7.6 m hall, the roof arches and louvre monitor, 30.5 m to the top, the two stairs' form, the two named signs, the string lights, the flag. Approximate: level heights, the bays, colours, shopfront divisions, lamps. The floor is flat here; the real Euclid door is 3.66 m higher (not modelled). Levels 3 to 5 are hotel floors and cannot be reached. Other shopfronts are plain: no reference for their tenants. Seasonal (late November to the new year; approximate, from an article of 2023 and photos of 2021: no 2026 source): garland, red bows and mini lights on every balcony railing, and a 4.6 m tree in the Euclid rotunda (which rotunda: no reference)."
	P.zone(rect(-WOUT, QN - W4O - 0.2, WOUT, QS + W4O + 0.2), -0.5, TOP + 1.0, txt, false)
	P.zone(rect(cu - 5.2, door_n.y, cu + 5.2, QN - 6.0), -0.5, L3, "The Arcade: Superior Avenue entrance hall, and the gallery over it at the head of the 1930 stair. The doors are where the exterior model has them. Walls, doors and ceiling: no reference.", false)
	P.zone(PackedVector2Array([pv(-3.5, jam_t - 0.6), pv(3.5, jam_t - 0.6), pv(3.5, door_t), pv(-3.5, door_t)]), -0.5, L3,
		"The Arcade: the passage to Euclid Avenue, 7 m wide, turned 23 degrees (verified). In the building it is level with Euclid Avenue; the stair here is invented for the flat game world (no reference). Walls and ceiling: no reference.", false)


# ---------------------------------------------------------------------------------------------------------------
# seasonal: garlands, bows, mini lights and the tree (node Season_arcade_holiday)
# Sources and labels: research/downtown-2026-12-05-holiday.md section 6; build note
# research/downtown-2026-12-05-seasons-build-interiors.md. Everything here goes into one PropKit (local metres, the
# chunk's frame), meshed with the kit's material: no collision from the mesh (collide off), ready-made shapes instead.

const SEASON := "arcade_holiday"
const TREE_H := 4.6                       # 15 ft (approximate: article of 2023), floor to the top of the spray
const TREE_R := 1.25                      # radius of the lowest branches
const S_GREEN := 0x1d4a2b                 # dark green artificial tree (photo of 27 Nov 2021: approximate)
const S_GREEN2 := 0x163d24
const S_UNDER := 0x0f2c1a
const S_GARLAND := 0x24552f
const S_GARLAND2 := 0x1c4726
const S_TRUNK := 0x3a2a1c
const S_STAND := 0x2a2a2c
const S_LIGHT := 0xffe2a8                 # warm white points, glow 2.0 (the string lights' bulbs: _bulb)
const S_GOLD := 0xc9a035
const S_SILVER := 0xd9dde0
const S_CHAMPAGNE := 0xe6d3a8
const S_RED := 0xb3202a
const S_RED2 := 0x8f1820


## The seasonal things: [PropKit, [[Shape3D, Transform3D], ...]].
func _seasonal() -> Array:
	var k := PropKit.new()
	k.collide = false
	var shapes: Array = []
	# ---- level 2 (walked): garland on the well side of every railing, a swag a bay, a bow at each swag point ----
	var y2 := L2 + 1.0
	var qj := QN + sqrt(R_BULB * R_BULB - W2I * W2I)
	var thj := rad_to_deg(atan2(qj - QN, W2I))
	var ug := W2I - 0.04                                   # the rails stand at W2I + 0.06
	for s: float in [-1.0, 1.0]:
		var west := Vector3(-s, 0, 0)                      # towards the well
		var diag := Vector3(-s, 0, -1).normalized()
		# round the north stair's well (six short swags), then along the walkway to the bridge
		var run: Array = []
		for i in 7:
			var p := arcp(QN, R_BULB - 0.04, lerpf(-78.0, thj, i / 6.0))
			var pm := Vector3(AX + s * (p.x - AX), y2, p.y)
			run.append([pm, (v3(0, y2, QN) - pm).normalized()])
		for i in range(2, 7):
			run.append([v3(s * ug, y2, QN + BAY * i), west])
		run.append([v3(s * ug, y2, BRIDGE_Q - 0.95), west])
		s_garland(k, run, 0.3, 0.09, 4, 6, 9, 0.04, true, 0.4)
		# from the bridge to the grand stair, across to its side and along it to its head
		run = [[v3(s * ug, y2, BRIDGE_Q + 0.95), west]]
		for i in range(7, 12):
			run.append([v3(s * ug, y2, QN + BAY * i), west])
		run.append([v3(s * ug, y2, HALL1 - 0.04), diag])
		run.append([v3(s * (GS_HW - 0.04), y2, HALL1 - 0.04), diag])
		for i in range(1, 4):
			run.append([v3(s * (GS_HW - 0.04), y2, lerpf(HALL1 - 0.04, STAIR_HEAD, i / 3.0)), west])
		s_garland(k, run, 0.3, 0.09, 4, 6, 9, 0.04, true, 0.4)
	# the bridge: heavier garland with larger bows on the outer side of both rails; on the north rail either side of
	# the clock (photo of 14 Dec 2021)
	var qn := BRIDGE_Q - 0.95 + 0.06 - 0.14
	var qs := BRIDGE_Q + 0.95 - 0.06 + 0.14
	for s: float in [-1.0, 1.0]:
		var run: Array = []
		for u: float in [0.62, 2.05, W2I - 0.06]:
			run.append([v3(s * u, y2, qn), Vector3(0, 0, -1)])
		s_garland(k, run, 0.34, 0.13, 4, 6, 9, 0.04, true, 0.56)
	var south: Array = []
	for i in 5:
		south.append([v3(lerpf(-(W2I - 0.06), W2I - 0.06, i / 4.0), y2, qs), Vector3(0, 0, 1)])
	s_garland(k, south, 0.34, 0.13, 4, 6, 9, 0.04, true, 0.56)
	# ---- levels 3, 4 and 5 (seen from below): the same round the whole well, lighter geometry ----
	for lv in [[L3, W3I], [L4, W4I], [L5, W4I]]:
		var run: Array = []
		for p: Vector2 in loop(float(lv[1]) - 0.05):
			run.append([Vector3(p.x, float(lv[0]) + 1.0, p.y), inward(p)])
		run.append(run[0])
		s_garland(k, run, 0.3, 0.08, 3, 5, 6, 0.038, false, 0.46, false)
	# ---- the tree: the middle of the Euclid rotunda's floor on level 2 ----
	var base := v3(0, L2 + 0.004, QS)
	var apex := TREE_H - 0.7
	s_tree(k, base, apex, TREE_R, 0.4, 8, 12, 260, 0.04, [[S_GOLD, 0.085], [S_GOLD, 0.085], [S_SILVER, 0.05, 2.4], [S_CHAMPAGNE, 0.05, 2.4]], 76, 23)
	s_spikes(k, base + Vector3.UP * (apex - 0.12), 16, 0.5, 0.82, 0.022, [S_SILVER, S_GOLD], 0.0, true, 9)
	for c in [[TREE_R - 0.05, 2.4, 1.2], [0.6, 2.2, 3.5]]:
		var cyl := CylinderShape3D.new()
		cyl.radius = c[0]
		cyl.height = c[1]
		shapes.append([cyl, Transform3D(Basis(), base + Vector3.UP * float(c[2]))])
	return [k, shapes]


## Put the seasonal node into the saved chunk: "Season_<key>" directly under the root (the rule of
## scripts/downtown/downtown.gd), in the chunk's frame, holding one mesh and one StaticBody3D with the shapes.
## lg_parts.gd's save() puts everything under "Frame", so the chunk is loaded again and saved with the node added
## (as tools/bake_collision.gd does). Returns the triangles added.
func _season_save(path: String, made: Array) -> int:
	var k = made[0]
	var root: Node3D = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	var sn := Node3D.new()
	sn.name = "Season_" + SEASON
	sn.transform = P.frame
	root.add_child(sn)
	var mi := MeshInstance3D.new()
	mi.name = "SeasonMesh"
	mi.mesh = k.mesh(Kit.material())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sn.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "SeasonSolid"
	body.collision_layer = Kit.LAYER
	body.collision_mask = 0
	for s in made[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	sn.add_child(body)
	Kit._own(sn, root)
	var ps := PackedScene.new()
	ps.pack(root)
	if ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("arcade: cannot save the seasonal node into " + path)
	root.free()
	return k.v.size() / 3


## A small glowing point: an octahedron (8 triangles). glow 2.0: it shines in its own colour (shaders/interior_kit).
func s_spark(k, c: Vector3, r: float, col, glow := 2.0) -> void:
	var ax := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
	for i in 4:
		for t: Vector3 in [Vector3(0, r, 0), Vector3(0, -r, 0)]:
			var a: Vector3 = ax[i]
			var b: Vector3 = ax[(i + 1) % 4]
			k.add_tri(c + a, c + b, c + t, col, glow, 1.0, (a + b + t).normalized())


## One tier of a tree: a cone frustum about the upright line through c, from (y0, r0) up to (y1, r1), turned by rot,
## with a darker underside.
func s_frustum(k, c: Vector3, y0: float, r0: float, y1: float, r1: float, sides: int, rot: float, col, under) -> void:
	for j in sides:
		var a0 := rot + TAU * j / sides
		var a1 := rot + TAU * (j + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var nr := ((d0 + d1).normalized() * (y1 - y0) + Vector3.UP * (r0 - r1)).normalized()
		var p0 := c + d0 * r0 + Vector3.UP * y0
		var p1 := c + d1 * r0 + Vector3.UP * y0
		if r1 > 0.001:
			k.add_quad(p0, p1, c + d1 * r1 + Vector3.UP * y1, c + d0 * r1 + Vector3.UP * y1, col, 0.0, 1.0, nr)
		else:
			k.add_tri(p0, p1, c + Vector3.UP * y1, col, 0.0, 1.0, nr)
		k.add_tri(c + Vector3.UP * y0, p0, p1, under, 0.0, 1.0, Vector3.DOWN)


## A holiday tree standing on `base`: a saw-tooth cone of `tiers` dark green tiers from `foot` over the base up to
## `apex`, r its radius at the lowest branches, on a short trunk and a stand. n_lights warm white glowing points and
## n_balls ornaments (balls: [[colour, radius, upright stretch (optional)], ...], picked by chance) are spread evenly
## over it on a golden-angle spiral.
func s_tree(k, base: Vector3, apex: float, r: float, foot: float, tiers: int, sides: int, n_lights: int, light_r: float, balls: Array, n_balls: int, seed: int) -> void:
	var H := apex - foot
	var env := func(f: float) -> float: return r * (1.0 - f) * (1.0 + 0.3 * f)       # a little fuller than a straight cone
	var surf := func(f: float) -> Vector2:                                          # the green at height fraction f: (radius, y)
		var i := mini(int(f * tiers), tiers - 1)
		var r0: float = env.call(float(i) / tiers)
		var r1: float = env.call(float(i + 1) / tiers) * 0.6
		return Vector2(lerpf(r0, r1, (f * tiers - i) / 1.35), foot + H * f)
	k.add_cyl(base, base + Vector3.UP * 0.2, r * 0.3, r * 0.3, S_STAND, 10, 0.0, 1.0)
	k.add_cyl(base + Vector3.UP * 0.2, base + Vector3.UP * (foot + H * 0.2), 0.05 + r * 0.04, 0.05 + r * 0.03, S_TRUNK, 6, 0.0, 1.0, false)
	for i in tiers:
		var f0 := float(i) / tiers
		var f1 := float(i + 1) / tiers
		var r1: float = env.call(f1) * 0.6 if i < tiers - 1 else 0.0
		s_frustum(k, base, foot + H * f0, env.call(f0), foot + H * minf(f1 + 0.35 / tiers, 1.0), r1, sides, PI / sides * (i % 2),
			S_GREEN if i % 2 == 0 else S_GREEN2, S_UNDER)
	var rng := PropKit.Rng.new(seed)
	for i in n_lights:
		var s: Vector2 = surf.call(1.0 - sqrt(1.0 - (i + 0.5) / n_lights * 0.998))
		var a := i * 2.39996 + rng.next() * 0.6
		s_spark(k, base + Vector3(cos(a), 0, sin(a)) * (s.x + light_r * 0.5) + Vector3.UP * s.y, light_r, S_LIGHT)
	for i in n_balls:
		var s: Vector2 = surf.call(1.0 - sqrt(1.0 - (i + 0.5) / n_balls * 0.985))
		var a := i * 2.39996 + 1.3 + rng.next() * 0.6
		var b: Array = balls[int(rng.next() * balls.size()) % balls.size()]
		var br: float = b[1]
		var ys: float = b[2] if b.size() > 2 else 1.0
		k.add_sphere(base + Vector3(cos(a), 0, sin(a)) * (s.x + br * 0.3) + Vector3.UP * (s.y - br * 0.3 * ys), br, b[0], 0.0, 1.0, 6, 4, Vector3(1, ys, 1))


## Thin spikes from c (three-sided, w half wide at the root, len0 to len1 long): all round (a starburst) or, with
## spray, leaning up and out (a spray of branches). cols are taken in turn.
func s_spikes(k, c: Vector3, n: int, len0: float, len1: float, w: float, cols: Array, glow: float, spray: bool, seed: int) -> void:
	var rng := PropKit.Rng.new(seed)
	for i in n:
		var a := i * 2.39996
		var d: Vector3
		if spray:
			var tilt := deg_to_rad(6.0 + 40.0 * rng.next())
			d = Vector3(sin(tilt) * cos(a), cos(tilt), sin(tilt) * sin(a))
		else:
			var z := 1.0 - 2.0 * (i + 0.5) / n
			var s := sqrt(1.0 - z * z)
			d = Vector3(s * cos(a), z, s * sin(a))
		var e1 := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		var e2 := d.cross(e1)
		var tip := c + d * lerpf(len0, len1, rng.next())
		var b := [c + e1 * w, c + (e1 * -0.5 + e2 * 0.866) * w, c + (e1 * -0.5 - e2 * 0.866) * w]
		for j in 3:
			var p0: Vector3 = b[j]
			var p1: Vector3 = b[(j + 1) % 3]
			k.add_tri(p0, p1, tip, cols[i % cols.size()], glow, 1.0, ((p0 + p1) * 0.5 - c).normalized())


## Swag points along a straight rail from a to b: [[point, the way the garland faces], ...], swags about `swag` long.
func s_run(a: Vector3, b: Vector3, out: Vector3, swag: float) -> Array:
	var n := maxi(1, roundi(a.distance_to(b) / swag))
	var pts: Array = []
	for i in n + 1:
		pts.append([a.lerp(b, float(i) / n), out])
	return pts


## Garland hung in swags between the points of pts ([[point on the rail's top, the way it faces], ...]): a green tube
## of `sides` faces and `segs` pieces a swag, sagging `sag` at most (less on a short swag), with nl warm white glowing
## points a swag (the tube's pieces are two greens in turn, so that it reads as tufts). bow > 0: a red bow that wide
## at every point, with a knot when `fine` (bow_last false: none at the last point, on a closed loop).
func s_garland(k, pts: Array, sag: float, rad: float, sides: int, segs: int, nl: int, lr: float, fine: bool, bow: float, bow_last := true) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i][0]
		var b: Vector3 = pts[i + 1][0]
		var oa: Vector3 = pts[i][1]
		var ob: Vector3 = pts[i + 1][1]
		var L := a.distance_to(b)
		if L < 0.05:
			continue
		var sg := minf(sag, L * 0.09)
		var cen := func(f: float) -> Vector3: return a.lerp(b, f) - Vector3.UP * (sg * 4.0 * f * (1.0 - f))
		var prev: Array = []
		for j in segs + 1:
			var f := float(j) / segs
			var c: Vector3 = cen.call(f)
			var o := oa.lerp(ob, f).normalized()
			var ring: Array = []
			for m in sides:
				var an := TAU * m / sides
				ring.append(c + (o * cos(an) + Vector3.UP * sin(an)) * rad)
			if j > 0:
				for m in sides:
					var m1 := (m + 1) % sides
					var nr: Vector3 = (((ring[m] as Vector3) + (ring[m1] as Vector3)) * 0.5 - c).normalized()
					k.add_quad(prev[m], ring[m], ring[m1], prev[m1], S_GARLAND if j % 2 == 1 else S_GARLAND2, 0.0, 1.0, nr)
			prev = ring
		for j in nl:
			var f := (j + 0.5) / nl
			var o := oa.lerp(ob, f).normalized()
			var an: float = deg_to_rad([55.0, -20.0, 25.0, -50.0, 5.0][j % 5])
			var c: Vector3 = cen.call(f)
			s_spark(k, c + (o * cos(an) + Vector3.UP * sin(an)) * (rad + lr * 0.4), lr, S_LIGHT)
	if bow > 0.0:
		for i in pts.size() - (0 if bow_last else 1):
			s_bow(k, (pts[i][0] as Vector3) + (pts[i][1] as Vector3) * (rad + 0.03), pts[i][1], bow, fine)


## A red bow, w wide, at c, facing o: two loops and two tails (flat, drawn on both sides), a knot when fine.
func s_bow(k, c: Vector3, o: Vector3, w: float, fine: bool) -> void:
	var r := o.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		var p1 := c + r * (s * w * 0.5) + Vector3.UP * (w * 0.24)
		var p2 := c + r * (s * w * 0.5) - Vector3.UP * (w * 0.16)
		var t1 := c + r * (s * w * 0.1) - Vector3.UP * (w * 0.62)
		var t2 := c + r * (s * w * 0.34) - Vector3.UP * (w * 0.5)
		for nn: Vector3 in [o, -o]:
			k.add_tri(c, p1, p2, S_RED, 0.0, 1.0, nn)
			k.add_tri(c, t1, t2, S_RED2, 0.0, 1.0, nn)
	if fine:
		s_spark(k, c + o * 0.02, w * 0.11, S_RED2, 0.0)
