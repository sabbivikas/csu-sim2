extends SceneTree
## Tower City Center, downtown Cleveland: the Skylight Concourse (the long three-level atrium under the barrel
## glass vault) and the way in from Public Square through the Terminal Tower's base. One walk-in interior chunk.
##     godot --headless --path . --script res://tools/downtown/interiors/tower_city.gd
## Writes world/chunks/in_DT_tower_city.scn and world/manifest_parts/dt_in_tower_city.json (kind "interior").
## Research (not redone here): research/downtown-2026-12-05-interiors.md section 2 and data/downtown/interiors.json
## ("tower_city"); photos and the owner's maps in private/downtown/photos/interiors/tower_city/ (reference only:
## nothing from them is in the game; every surface is a flat colour or a kit pattern, every sign is plain text).
## Build note with the full label list: research/downtown-2026-12-05-interiors-build-tower_city.md
##
## Frame: the one of tools/downtown/landmarks/terminal_tower.gd (O, U, N). Local x = a (east along the Public
## Square front), local z = -b (south, away from Public Square). So the portico is at z = -28.9, West Prospect
## Avenue crosses at about z = 52..75 and the concourse block stands at z = 84..151.
##
## THE FLAT WORLD (decided here, approximate): the real building has three public levels and the streets meet
## different ones (Public Square: Level 2; Prospect, Huron, West 2nd, West 3rd: Level 3; the atrium floor is
## Level 1, about 9.5 m below Prospect). The game's ground is flat and the player cannot go below y = 0, so:
##   - the concourse floor (the real Level 1) is at y = 0; the two galleries (the real Levels 2 and 3) are above it
##     at y = 5.0 and y = 9.5 (storey heights judged from photos: approximate);
##   - every street door is at y = 0 and leads onto the concourse floor through a short passage. The real level
##     differences between those doors and the concourse floor do not exist here: approximate;
##   - the Public Square portico leads through the tower's base (portico hall, the lobby round the elevator core,
##     Tower Court under its round skylight) to a door on West Prospect Avenue; from there the player crosses the
##     avenue in the open to the concourse's Prospect doors. In the real building that link is Station Court, which
##     runs UNDER West Prospect Avenue; it cannot be built in a flat world without walling off the street, so it
##     is left out (Station Court and the RTA station are not built).
##
## Verified (dated source named in the research): three public levels; the fountain and "Skylight Park" removed
##   early 2026 and the floor levelled (so: an open, level floor, no fountain); the tenants and unit numbers on the
##   owner's directory read 2026-12-05 (names shown in plain text); street doors on Prospect (two) and Huron (two);
##   the look from opened photos: giant round cream columns with two gold bands, white transverse arches, a
##   grey-beige coffered vault glazed along the crown, an arched glazed lunette in every bay, an arched glass wall
##   at the north end, the double curved marble stair wrapping a round green-marble platform, railings of black
##   pickets with a timber top rail and gold lattice panels, cylindrical lantern pendants, escalators flanked by
##   stairs with lamp posts and black granite ball finials, "CASINO ENTRANCE" signs.
## Approximate: every size (void 21 m wide, 35 m between shopfronts, vault about 52 m long here, levels, column
##   spacing 7.4 m, vault springing 15 m and crown 25 m over the floor); where each unit sits (only on the owner's
##   map images); the colours (judged from photos); the shell lines (OpenStreetMap outline 5410740); The Eatery
##   squeezed into the south bay (the real food court runs further south on Level 1); the north stair: the real
##   one is a smooth curve, here each side is three straight flights turning at two small landings (the stair
##   test needs straight ramps with level landings); the street doors' places: the Prospect doors stand in the
##   OSM shell's two recesses (local x -18.0 and 17.2, z 84.2), not at the research's a = -15.5 and 10.5, b = -79,
##   which are not on the shell; the Huron doors 0.4 m out from the research's a = -14 and 11 (clear of pilasters);
##   the escalators do not move and all four lanes are stairs; the Level 2 to 3 stairs (the owner's map shows
##   stairs at the void's north corners: their form is not known).
## Not connected: West 2nd and West 3rd Street doors (their corridors are on the real Level 3 only and would cut
##   through Level 1 units here); the elevators (shut doors).
## No reference: the south end wall's glazing; the tower passage's finishes, ceiling heights and elevator core
##   (laid out from the owner's Level 2 map only); the inside of every shop; the look after the 2026 floor works
##   (only the owner's January 2026 renderings).
## Seasonal (stage 5; key "tower_city_tree", dates in scripts/downtown/seasons.gd: 28 Nov to 31 Dec 2026, verified):
##   the holiday tree and a lit garland, all under one node "Season_tower_city_tree" that is a direct child of the
##   chunk's root (scripts/downtown/downtown.gd shows it, and switches its StaticBody3D's shapes on, only inside the
##   dates). One mesh with the kit's material (lights are UV.x 2.0: they glow in their own colour like the lamps) and
##   ready-made cylinder and box shapes, which tools/bake_collision.gd leaves alone (it only reworks triangle meshes).
##   Verified: a 35 ft (10.7 m) tree in the Skylight Concourse. No reference: where it stands in 2026 (here: the top
##   of the round platform, TREE_SPOT, as in a photo of 30 Dec 2020). Approximate (photo descriptions of 2020 and
##   undated): its look (dark green artificial cone, warm white lights, gold, silver and red balls, a silver starburst
##   on top, oversized red gift boxes with white ribbon at its foot) and the lit garland on the Level 2 railing.
##   Build note: research/downtown-2026-12-05-seasons-build-interiors.md. See _seasonal() at the end of this file.
## Not built: the snow shows, WinterLand, Bruce the Spruce's Forest (Tower Court), Holiday Headquarters (portico).
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const INSTANCES := preload("res://scripts/world/instances.gd")

const ID := "in_DT_tower_city"
const RESEARCH := "research/downtown-2026-12-05-interiors.md"

# terminal_tower.gd's frame.
const O := Vector2(-1559.7, 467.7)
const U := Vector2(0.99689, 0.07879)

# Colours (research table: approximate, judged from the photos).
const CREAM := 0xe8dcc4          # columns
const GOLD := 0xc9a646           # column bands, trims
const ARCH := 0xf2efe8           # arches, fascias
const COFFER := 0xb9b1a3         # vault coffers
const COFFER_LINE := 0xd2ccc0
const MARBLE := 0xe6dccb         # floor marble, cream
const MARBLE2 := 0xddd2bf        # the darker square of the floor's checker
const BAND_GREY := 0x9a9690
const BAND_MAROON := 0x7a3b3b
const RAIL_BLACK := 0x1c1c1c
const RAIL_WOOD := 0x8a5a2b
const LATTICE := 0xc8a24a
const GREEN_MARBLE := 0x2f5a48
const GRANITE := 0x6b4b3e        # pier and column bases, brown granite
const FINIAL := 0x1f1f1f
const LANTERN := 0xffd98a
const HOARD := 0x2a2a2a          # hoardings on vacant units
const WALL := 0xece4d4           # cream marble walls
const SOFFIT := 0xf0ece2
const BRONZE := 0x6a5230         # shopfront frames (photos: bronze / brass)
const SIGNBAND := 0x2e261c       # shop sign bands
const MULLION := 0xe6e3dc        # skylight and glass wall frames
const DARKGLASS := 0x17191c
const PAPER := 0xb8a888
const STEP_DARK := 0x2c2c2e

# The concourse (local metres). XC: the vault's axis.
const XC := -1.5
const XW := -19.0                # west shopfront line
const XE := 16.0                 # east shopfront line (35 m between them)
const CW := -12.0                # west column row
const CE := 9.0                  # east column row (the void: 21 m)
const G2W := -12.85              # Level 2 gallery edges (just behind the columns)
const G2E := 9.85
const G3W := -14.0               # Level 3 gallery edges (narrower)
const G3E := 11.0
const BW := -14.7                # the west door bay's east wall (the shell steps back at a = -14.4 .. -14.5)
const BE := 13.85                # the east door bay's west wall (shell at a = 13.6)
const ZDOOR := 84.2              # the Prospect doors (just inside the OSM shell's recesses at z = 83.9 / 84.05)
const ZHALL := 87.6              # the north hall's back wall between the two door bays (shell at 86.9..87.3)
const ZN := 99.0                 # the void's north edge and the north glass wall
const ZS := 144.6                # the void's south edge
const ZEND := 150.6              # the south wall (shell at about 150.9..151.2)
const Y2 := 5.0
const Y3 := 9.5
const HT := 13.2                 # the Level 3 north gallery's ceiling
const YS := 15.0                 # springing of the arches (the columns' capitals)
const RV := 9.75                 # the transverse arches' intrados
const RSH := 10.05               # the vault shell
const AP := 10.2                 # the arcade plane (arches between the columns), from the axis
const YTOP := YS + 3.25          # where the vault shell starts over the arcade arches
const COLS_Z := [99.6, 107.0, 114.4, 121.8, 129.2, 136.6, 144.0]
const STAIR_C := Vector2(-1.5, 106.6)    # the round platform's centre
const TREE_SPOT := Vector3(-1.5, 1.2, 106.6)   # top of the round platform (where the tree stood in the 2020 photo)

var P
var K
var _own_tris := 0               # triangles in MultiMesh nodes made here (not counted by the kit)
var _own_nodes: Array = []
var _zones_txt := {}


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	P = Parts.new(O, -atan2(U.y, U.x))
	P.begin("Concourse")
	K = P.K
	_concourse()
	var n_conc: int = K.tris()
	P.begin("Tower")
	K = P.K
	_tower()
	var n_tower: int = K.tris()
	for n in _own_nodes:
		P.nodes.append(n)
	var path := "res://world/chunks/%s.scn" % ID
	var tree_w: Vector3 = P.w3(TREE_SPOT)
	var entry: Dictionary = P.save(ID, path, {"tree_spot": tree_w, "research": RESEARCH}, 20.0)
	var n_season := _season_save(path, _seasonal())
	var f := FileAccess.open("res://world/manifest_parts/dt_in_tower_city.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "Tower City Center: the Skylight Concourse and the passage from Public Square through the Terminal Tower's base (tools/downtown/interiors/tower_city.gd). tree_spot: where the seasonal tree stands (world x, y, z): node Season_tower_city_tree in the chunk, shown 28 Nov to 31 Dec.",
		"chunks": [entry], "tree_spot": [snappedf(tree_w.x, 0.01), snappedf(tree_w.y, 0.01), snappedf(tree_w.z, 0.01)]}, "\t"))
	f.close()
	print("TOWER CITY: concourse %d + tower %d + own MultiMesh %d = %d triangles, and %d seasonal (Season_%s); %d bytes; %d ms" % [n_conc, n_tower, _own_tris,
		n_conc + n_tower + _own_tris, n_season, SEASON, FileAccess.get_file_as_bytes(path).size(), Time.get_ticks_msec() - t0])
	for e in P.entrances:
		print("  entrance %s at world (%.1f, %.1f)" % [e.name, e.portal.x, e.portal.y])
	print("  tree spot world (%.1f, %.1f, %.1f); floor centre world %s" % [tree_w.x, tree_w.y, tree_w.z, str(P.w3(Vector3(XC, 0, 125.0)))])
	quit()


# --- small helpers --------------------------------------------------------------------------------------------------

## A recorded kit box (axis-aligned, local metres).
func B(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, colour, collide := false, glow := 0.0, fin := 1.0) -> void:
	K.box(Transform3D(), Vector3(x0, y0, z0), Vector3(x1, y1, z1), colour, fin, glow, collide)


## A raw box: drawn only (not recorded for the furniture check, never solid): vault parts, lamps, trims.
func RB(p0: Vector3, p1: Vector3, colour, glow := 0.0, basis := Basis()) -> void:
	var kc: bool = K.k.collide
	K.k.collide = false
	K.k.add_box((p0 + p1) * 0.5, ((p1 - p0) * 0.5).abs(), colour, basis, glow, 1.0)
	K.k.collide = kc


## A raw one-sided quad facing nrm.
func Q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour, nrm: Vector3, glow := 0.0, fin := 1.0) -> void:
	K.k.add_quad(a, b, c, d, colour, glow, fin, nrm)


func Q2(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour, nrm: Vector3, fin := 1.0) -> void:
	K.k.add_quad(a, b, c, d, colour, 0.0, fin, nrm)
	K.k.add_quad(a, b, c, d, colour, 0.0, fin, -nrm)


func T(a: Vector3, b: Vector3, c: Vector3, colour, nrm: Vector3) -> void:
	K.k.add_tri(a, b, c, colour, 0.0, 1.0, nrm)


## Collision: a quad, a wall a->b from y0 to y1, a box.
func CQ(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	K.faces.append_array(PackedVector3Array([a, b, c, a, c, d]))


func CWALL(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	CQ(Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y))


func CBOX(p0: Vector3, p1: Vector3) -> void:
	K._box_faces(Transform3D(), p0, p1)


## A copy of a mesh through the kit's MultiMesh list (recorded as a prop: it must stand upright on a floor).
func MM(name: String, mesh: ArrayMesh, xf: Transform3D) -> void:
	if not K.multi.has(name):
		K.multi[name] = [mesh, []]
	K.multi[name][1].append(xf)


## A MultiMesh node of our own (hanging lamps: not floor-standing props, so not through the kit's list).
func _mm_node(name: String, mesh: ArrayMesh, xfs: Array) -> void:
	if xfs.is_empty():
		return
	var buf := PackedFloat32Array()
	var box := AABB()
	for i in xfs.size():
		var x: Transform3D = xfs[i]
		buf.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y,
			x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
		box = x * mesh.get_aabb() if i == 0 else box.merge(x * mesh.get_aabb())
	var mmi := MultiMeshInstance3D.new()
	mmi.set_script(INSTANCES)
	mmi.name = name
	mmi.mesh = mesh
	mmi.buffer = buf
	mmi.custom_aabb = box.grow(0.5)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own_nodes.append(mmi)
	var n := 0
	for s in mesh.get_surface_count():
		n += mesh.surface_get_array_len(s) / 3
	_own_tris += n * xfs.size()


func _circle(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# --- shared meshes --------------------------------------------------------------------------------------------------

## A giant round column, floor to the capital at YS: brown granite base, cream shaft, two gold bands (photos).
func _mesh_column(h: float) -> ArrayMesh:
	var p := PropKit.new()
	p.collide = false
	p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.9, 0), 0.72, 0.72, GRANITE, 12)
	p.add_cyl(Vector3(0, 0.9, 0), Vector3(0, h - 0.7, 0), 0.6, 0.6, CREAM, 12, 0.0, 0.0, false)
	p.add_cyl(Vector3(0, h - 3.0, 0), Vector3(0, h - 2.65, 0), 0.66, 0.66, GOLD, 12)
	p.add_cyl(Vector3(0, h - 0.7, 0), Vector3(0, h - 0.35, 0), 0.67, 0.67, GOLD, 12)
	p.add_cyl(Vector3(0, h - 0.35, 0), Vector3(0, h, 0), 0.78, 0.78, ARCH, 12)
	return p.mesh(Kit.material())


## A 2 m railing module along local x: black pickets, timber top rail on a brass strip, a gold lattice panel.
func _mesh_rail() -> ArrayMesh:
	var p := PropKit.new()
	p.collide = false
	p.add_aabb(Vector3(-1, 1.02, -0.045), Vector3(1, 1.1, 0.045), RAIL_WOOD)
	p.add_aabb(Vector3(-1, 0.985, -0.03), Vector3(1, 1.02, 0.03), GOLD)
	p.add_aabb(Vector3(-1, 0.08, -0.02), Vector3(1, 0.12, 0.02), RAIL_BLACK)
	p.add_aabb(Vector3(-1.0, 0, -0.03), Vector3(-0.94, 0.985, 0.03), RAIL_BLACK)
	for i in 9:
		var x := -0.8 + i * 0.2
		if absf(x) < 0.35:
			continue
		for s in [1.0, -1.0]:
			p.add_quad(Vector3(x - 0.012, 0.12, 0), Vector3(x + 0.012, 0.12, 0), Vector3(x + 0.012, 0.985, 0), Vector3(x - 0.012, 0.985, 0),
				RAIL_BLACK, 0.0, 0.0, Vector3(0, 0, s))
	# the lattice panel: a frame and a cross
	for s in [1.0, -1.0]:
		var nz := Vector3(0, 0, s)
		for x in [-0.33, 0.33]:
			p.add_quad(Vector3(x - 0.015, 0.12, 0), Vector3(x + 0.015, 0.12, 0), Vector3(x + 0.015, 0.985, 0), Vector3(x - 0.015, 0.985, 0), LATTICE, 0.0, 0.0, nz)
		p.add_quad(Vector3(-0.33, 0.14, 0), Vector3(-0.29, 0.14, 0), Vector3(0.33, 0.96, 0), Vector3(0.29, 0.96, 0), LATTICE, 0.0, 0.0, nz)
		p.add_quad(Vector3(0.33, 0.14, 0), Vector3(0.29, 0.14, 0), Vector3(-0.33, 0.96, 0), Vector3(-0.29, 0.96, 0), LATTICE, 0.0, 0.0, nz)
	return p.mesh(Kit.material())


## An Art Deco cylindrical lantern pendant on a rod (origin: where the rod is fixed). drop: the rod's length.
func _mesh_lantern(drop: float, r: float, h: float) -> ArrayMesh:
	var p := PropKit.new()
	p.collide = false
	p.add_aabb(Vector3(-0.02, -drop, -0.02), Vector3(0.02, 0, 0.02), BRONZE)
	p.add_cyl(Vector3(0, -drop - 0.12, 0), Vector3(0, -drop, 0), r + 0.06, r + 0.06, BRONZE, 8)
	p.add_cyl(Vector3(0, -drop - 0.12 - h, 0), Vector3(0, -drop - 0.12, 0), r, r, LANTERN, 8, 1.92, 0.0, false)
	p.add_cyl(Vector3(0, -drop - 0.24 - h, 0), Vector3(0, -drop - 0.12 - h, 0), r + 0.06, r + 0.06, BRONZE, 8)
	p.add_cone(Vector3(0, -drop - 0.24 - h, 0), Vector3(0, -drop - 0.5 - h, 0), r * 0.5, BRONZE, 8)
	return p.mesh(Kit.material())


## A bowl pendant for the passages (research: "bowl pendants in the corridors"): a glowing bowl on a rod.
func _mesh_bowl(drop: float) -> ArrayMesh:
	var p := PropKit.new()
	p.collide = false
	p.add_aabb(Vector3(-0.015, -drop, -0.015), Vector3(0.015, 0, 0.015), BRONZE)
	p.add_cyl(Vector3(0, -drop - 0.28, 0), Vector3(0, -drop, 0), 0.16, 0.42, LANTERN, 10, 1.9)
	p.add_cyl(Vector3(0, -drop - 0.02, 0), Vector3(0, -drop + 0.03, 0), 0.45, 0.45, BRONZE, 10)
	return p.mesh(Kit.material())


# --- floors, edges, railings ----------------------------------------------------------------------------------------

## A marble floor: the kit floor (collision, recorded) with a two-tone checker laid on it, aligned to the building
## (the kit's own tile patterns follow the world's axes, which are 4.5 degrees off this building's).
func _marble(x0: float, z0: float, x1: float, z1: float, y: float, sx := 1.75, sz := 1.85, ox := CW, oz := 99.6) -> void:
	K.flooring(Parts.rect(x0, z0, x1, z1), y, "terrazzo", MARBLE, true, 0.07)
	var i0 := int(floor((x0 - ox) / sx))
	var i1 := int(ceil((x1 - ox) / sx))
	var j0 := int(floor((z0 - oz) / sz))
	var j1 := int(ceil((z1 - oz) / sz))
	for i in range(i0, i1):
		for j in range(j0, j1):
			if posmod(i + j, 2) != 0:
				continue
			var a := maxf(x0, ox + i * sx)
			var b := minf(x1, ox + (i + 1) * sx)
			var c := maxf(z0, oz + j * sz)
			var d := minf(z1, oz + (j + 1) * sz)
			if b - a < 0.02 or d - c < 0.02:
				continue
			Q(Vector3(a, y + 0.006, c), Vector3(b, y + 0.006, c), Vector3(b, y + 0.006, d), Vector3(a, y + 0.006, d), MARBLE2, Vector3.UP, 0.0, 4.07)


## A flat band on a floor (drawn only).
func _band(x0: float, z0: float, x1: float, z1: float, y: float, colour, lift := 0.011) -> void:
	Q(Vector3(x0, y + lift, z0), Vector3(x1, y + lift, z0), Vector3(x1, y + lift, z1), Vector3(x0, y + lift, z1), colour, Vector3.UP)


## A gallery slab: floor at y and its soffit 0.5 m under it.
func _slab(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	_marble(x0, z0, x1, z1, y, 1.75, 1.85)
	K.ceiling(Parts.rect(x0, z0, x1, z1), y - 0.5, "plain", SOFFIT)


## Railing modules along a -> b on a floor at y, 1.1 m high, solid to walk into.
func _rail(a: Vector2, b: Vector2, y: float) -> void:
	var L := a.distance_to(b)
	if L < 0.3:
		return
	var n := maxi(1, int(round(L / 2.0)))
	var seg := L / n
	var d := (b - a) / L
	var basis := Basis(Vector3(d.x, 0, d.y) * (seg / 2.0), Vector3.UP, Vector3(-d.y, 0, d.x))
	for i in n:
		var c := a + d * (i + 0.5) * seg
		MM("tc_rail", _rail_mesh, Transform3D(basis, Vector3(c.x, y, c.y)))
	CWALL(a, b, y, y + 1.1)


## A gallery edge from (x0, z0) to (x1, z1) (along x or z) at floor height y; (nx, nz): the unit normal pointing
## into the void. A white fascia with a gold line, and the railing just inside the edge.
func _edge(x0: float, z0: float, x1: float, z1: float, y: float, nx: float, nz: float, rail := true) -> void:
	var ax := minf(minf(x0, x1), minf(x0, x1) + nx * 0.15)
	var bx := maxf(maxf(x0, x1), maxf(x0, x1) + nx * 0.15)
	var az := minf(minf(z0, z1), minf(z0, z1) + nz * 0.15)
	var bz := maxf(maxf(z0, z1), maxf(z0, z1) + nz * 0.15)
	RB(Vector3(ax, y - 0.5, az), Vector3(bx, y + 0.12, bz), ARCH)
	var g := 0.012
	RB(Vector3(ax - absf(nx) * g, y - 0.02, az - absf(nz) * g), Vector3(bx + absf(nx) * g, y + 0.04, bz + absf(nz) * g), GOLD)
	if rail:
		_rail(Vector2(x0 - nx * 0.12, z0 - nz * 0.12), Vector2(x1 - nx * 0.12, z1 - nz * 0.12), y)


var _rail_mesh: ArrayMesh


# --- shop fronts ------------------------------------------------------------------------------------------------------

## A shop front on the wall a -> b (the wall is drawn here from y to y + hs), facing the point `room`.
## opts: name (plain text, "" none), kind: "shop" (lit, behind glass), "dark" (vacant: dark glass), "paper" (vacant:
## papered glass), "hoard" (vacant: a hoarding; text "NOW LEASING" if opts.leasing), "wood" (a closed panelled front
## with doors: an event room), "blank" (a plain wall); seed (which colours the shop inside gets); oh (height of the
## front). Nobody walks into a shop: the glass and the doors are shut and solid.
func _front(a: Vector2, b: Vector2, y: float, hs: float, room: Vector2, opts := {}) -> void:
	var L := a.distance_to(b)
	var kind: String = opts.get("kind", "dark")
	var oh: float = opts.get("oh", minf(hs - 0.9, 3.7))
	if kind == "blank" or L < 2.4:
		K.wall(a, b, y, y + hs, WALL)
		return
	var w := L - 1.0
	K.wall(a, b, y, y + hs, WALL, [[0.5, L - 0.5, y, y + oh]])
	var at: Transform3D = Kit.on_wall(a, b, L / 2.0, y, room)
	var yb := oh - 0.75                 # under the sign band
	var name: String = opts.get("name", "")
	# sign band and jambs (inside the opening)
	K.box(at, Vector3(-w / 2, yb, -0.06), Vector3(w / 2, oh, 0.1), SIGNBAND if kind != "hoard" else HOARD, 1.0, 0.0, false)
	K.box(at, Vector3(-w / 2, yb - 0.04, -0.02), Vector3(w / 2, yb, 0.12), BRONZE)
	K.box(at, Vector3(-w / 2, 0, -0.06), Vector3(-w / 2 + 0.1, yb, 0.09), BRONZE)
	K.box(at, Vector3(w / 2 - 0.1, 0, -0.06), Vector3(w / 2, yb, 0.09), BRONZE)
	if name != "":
		var th := minf(0.3, (w - 0.8) / (0.8 * name.length()))
		K.text(at, Vector3(0, yb + 0.375, 0.105), name, th, Color("#e9d9a8"))
	# solid across the opening whatever fills it (the bake makes glass solid; this keeps it so before the bake too)
	CQ(at * Vector3(-w / 2, 0, 0), at * Vector3(w / 2, 0, 0), at * Vector3(w / 2, yb, 0), at * Vector3(-w / 2, yb, 0))
	if kind == "hoard":
		K.box(at, Vector3(-w / 2 + 0.1, 0, -0.03), Vector3(w / 2 - 0.1, yb - 0.04, 0.04), HOARD)
		if opts.get("leasing", false):
			K.text(at, Vector3(0, yb * 0.55, 0.045), "NOW LEASING", 0.22, Color(0.92, 0.9, 0.86))
		return
	if kind == "wood":
		K.box(at, Vector3(-w / 2 + 0.1, 0, -0.03), Vector3(w / 2 - 0.1, yb - 0.04, 0.03), 0x5a3c26, Kit.FINISH.wood_panel)
		for dx in [-0.92, 0.0, 0.92]:
			K.box(at, Vector3(dx - 0.04, 0, 0.03), Vector3(dx + 0.04, 2.4, 0.07), BRONZE)
		K.box(at, Vector3(-0.96, 2.4, 0.03), Vector3(0.96, 2.48, 0.07), BRONZE)
		K.box(at, Vector3(-0.88, 0.02, 0.03), Vector3(-0.04, 2.4, 0.05), 0x3e2a1c)
		K.box(at, Vector3(0.04, 0.02, 0.03), Vector3(0.88, 2.4, 0.05), 0x3e2a1c)
		return
	# glass front: plinth, mullions, a shut double door in the middle
	var dw := 0.95
	K.box(at, Vector3(-w / 2 + 0.1, 0, -0.05), Vector3(-dw, 0.25, 0.07), GRANITE)
	K.box(at, Vector3(dw, 0, -0.05), Vector3(w / 2 - 0.1, 0.25, 0.07), GRANITE)
	for dx in [-dw, 0.0, dw]:
		K.box(at, Vector3(dx - 0.035, 0, -0.03), Vector3(dx + 0.035, 2.35 if dx != 0.0 else 2.3, 0.05), BRONZE)
	K.box(at, Vector3(-dw, 2.3, -0.03), Vector3(dw, 2.38, 0.05), BRONZE)
	for sx in [-1.0, 1.0]:
		K.box(at, Vector3(sx * 0.05 - 0.02, 0.95, 0.05), Vector3(sx * 0.05 + 0.02, 1.35, 0.09), GOLD)       # pulls, on the middle post
	var nm := int(floor((w / 2 - dw) / 2.3))
	for i in nm:
		for sx in [-1.0, 1.0]:
			var mx: float = sx * (dw + (w / 2 - dw) * float(i + 1) / float(nm + 1))
			K.panel(at, mx - 0.03, 0.25, mx + 0.03, yb - 0.04, 0.03, BRONZE)
	K._glass(at, -w / 2 + 0.1, 0.25, -dw, yb - 0.04, 0.012)
	K._glass(at, dw, 0.25, w / 2 - 0.1, yb - 0.04, 0.012)
	K._glass(at, -dw, 0.02, dw, yb - 0.04, 0.012)
	if kind == "dark":
		K.panel(at, -w / 2 + 0.1, 0.0, w / 2 - 0.1, yb - 0.04, -0.07, DARKGLASS)
		return
	if kind == "paper":
		K.panel(at, -w / 2 + 0.1, 0.0, w / 2 - 0.1, yb - 0.04, -0.07, PAPER)
		var r := PropKit.Rng.new(int(opts.get("seed", 3)) * 7 + 1)
		var x := -w / 2 + 0.1
		while x < w / 2 - 0.2:                      # the sheets' seams
			x += 0.9 + r.next() * 0.5
			if x < w / 2 - 0.2:
				K.panel(at, x - 0.01, 0.0, x + 0.01, yb - 0.04, -0.068, 0x9c8c6e)
		return
	# a lit shop: a shallow room behind the glass, a coloured back wall, a light strip, a few display blocks
	var seed := int(opts.get("seed", 1))
	var backs := [0xf1e8d6, 0xd9c9aa, 0xcbd8de, 0xe8d2c4, 0xd6dcc4, 0x4a5060, 0xe9e2d2, 0xc7b8d0]
	var bc: int = backs[seed % backs.size()]
	var dp := 2.6
	var x0 := -w / 2 + 0.1
	var x1 := w / 2 - 0.1
	var nb: Vector3 = at.basis.z
	var nxv: Vector3 = at.basis.x
	Q(at * Vector3(x0, 0, -dp), at * Vector3(x1, 0, -dp), at * Vector3(x1, yb, -dp), at * Vector3(x0, yb, -dp), bc, nb)
	Q(at * Vector3(x0, 0, -dp), at * Vector3(x0, 0, 0), at * Vector3(x0, yb, 0), at * Vector3(x0, yb, -dp), 0xe9e2d2, nxv)
	Q(at * Vector3(x1, 0, -dp), at * Vector3(x1, 0, 0), at * Vector3(x1, yb, 0), at * Vector3(x1, yb, -dp), 0xe9e2d2, -nxv)
	Q(at * Vector3(x0, 0.012, -dp), at * Vector3(x1, 0.012, -dp), at * Vector3(x1, 0.012, 0), at * Vector3(x0, 0.012, 0), 0xb9b2a4, Vector3.UP)
	Q(at * Vector3(x0, yb, -dp), at * Vector3(x1, yb, -dp), at * Vector3(x1, yb, 0), at * Vector3(x0, yb, 0), 0xf4f1ea, Vector3.DOWN)
	Q(at * Vector3(x0 + 0.5, yb - 0.01, -1.5), at * Vector3(x1 - 0.5, yb - 0.01, -1.5), at * Vector3(x1 - 0.5, yb - 0.01, -1.2), at * Vector3(x0 + 0.5, yb - 0.01, -1.2),
		0xfff4dc, Vector3.DOWN, 1.9)
	var r2 := PropKit.Rng.new(seed * 13 + 5)
	var cols := [0xc9a978, 0x8c8e90, 0xf0ece4, 0x3a3632]
	var xx := x0 + 0.8
	while xx < x1 - 1.6:
		var bw := 1.0 + r2.next() * 0.8
		var bh := 0.75 + r2.next() * 0.6
		var cz := -0.9 - r2.next() * 1.0
		if absf(xx + bw / 2) > dw + 0.3:
			RB(at * Vector3(xx, 0, cz - 0.35), at * Vector3(xx + bw, bh, cz + 0.35), cols[int(r2.next() * cols.size())], 0.0, at.basis)
		xx += bw + 0.7 + r2.next() * 0.8
	# a shelf line on the back wall
	Q(at * Vector3(x0 + 0.4, 1.5, -dp + 0.02), at * Vector3(x1 - 0.4, 1.5, -dp + 0.02), at * Vector3(x1 - 0.4, 1.62, -dp + 0.02), at * Vector3(x0 + 0.4, 1.62, -dp + 0.02), 0x8a7a5a, nb)


## A row of fronts along a wall line from p0 to p1: units [[length along the wall or 0 for "the rest", opts], ...].
func _fronts(p0: Vector2, p1: Vector2, y: float, hs: float, room_side: Vector2, units: Array) -> void:
	var L := p0.distance_to(p1)
	var d := (p1 - p0) / L
	var t := 0.0
	for i in units.size():
		var u: Array = units[i]
		var len: float = u[0]
		if len <= 0.0 or i == units.size() - 1:
			len = L - t
		var a := p0 + d * t
		var b := p0 + d * (t + len)
		_front(a, b, y, hs, (a + b) * 0.5 + room_side, u[1])
		t += len


# --- the vault ----------------------------------------------------------------------------------------------------------

func _vp(th: float, r: float, z: float) -> Vector3:
	return Vector3(XC + r * cos(th), YS + r * sin(th), z)


## The barrel vault over the void from ZN to ZEND: white transverse arches on the column pairs, grey-beige coffered
## shell with a glazed crown, the arcade arches between the columns with a side vault and a glazed lunette in every
## bay, and the two glazed end walls. Drawn only (it is 15 to 25 m up); the glass is solid like all glass.
func _vault() -> void:
	var ribs: Array = COLS_Z.duplicate()
	ribs.append(ZEND - 0.45)
	var NS := 16
	for zr: float in ribs:
		for s in NS:
			var ta := PI * s / NS
			var tb := PI * (s + 1) / NS
			var tm := (ta + tb) / 2.0
			var inw := Vector3(-cos(tm), -sin(tm), 0)
			Q(_vp(ta, RV, zr - 0.45), _vp(ta, RV, zr + 0.45), _vp(tb, RV, zr + 0.45), _vp(tb, RV, zr - 0.45), ARCH, inw)
			Q(_vp(ta, RV, zr - 0.45), _vp(tb, RV, zr - 0.45), _vp(tb, RSH, zr - 0.45), _vp(ta, RSH, zr - 0.45), ARCH, Vector3(0, 0, -1))
			Q(_vp(ta, RV, zr + 0.45), _vp(tb, RV, zr + 0.45), _vp(tb, RSH, zr + 0.45), _vp(ta, RSH, zr + 0.45), ARCH, Vector3(0, 0, 1))
			# a gold line along the middle of the soffit (photos: a thin gilt moulding)
			Q(_vp(ta, RV - 0.012, zr - 0.05), _vp(ta, RV - 0.012, zr + 0.05), _vp(tb, RV - 0.012, zr + 0.05), _vp(tb, RV - 0.012, zr - 0.05), GOLD, inw)
	# the shell between the ribs
	var th0 := asin((YTOP - YS) / RSH)
	var thg := deg_to_rad(52.0)
	var ths: Array = []
	for i in 4:
		ths.append(lerpf(th0, thg, i / 3.0))
	for i in range(1, 7):
		ths.append(lerpf(thg, PI - thg, i / 6.0))
	for i in range(1, 4):
		ths.append(lerpf(PI - thg, PI - th0, i / 3.0))
	var zb: Array = [ZN]
	for zr: float in ribs:
		zb.append(zr)
	for bi in zb.size() - 1:
		var z0: float = zb[bi] + (0.45 if bi > 0 else 0.0)
		var z1: float = zb[bi + 1] - 0.45
		if z1 - z0 < 0.05:
			continue
		for s in ths.size() - 1:
			var ta: float = ths[s]
			var tb: float = ths[s + 1]
			var tm := (ta + tb) / 2.0
			var inw := Vector3(-cos(tm), -sin(tm), 0)
			var glazed := s >= 3 and s < 9
			if glazed:
				K.g.add_quad(_vp(ta, RSH, z0), _vp(ta, RSH, z1), _vp(tb, RSH, z1), _vp(tb, RSH, z0), Kit.GLASS, 0.0, 0.0, inw)
			else:
				Q(_vp(ta, RSH, z0), _vp(ta, RSH, z1), _vp(tb, RSH, z1), _vp(tb, RSH, z0), COFFER, inw)
			# lines along the vault at every joint: glazing bars over the glass, coffer ribs elsewhere
			var dt := 0.007 if (s >= 3 and s <= 9) else 0.005
			var lc = MULLION if (s >= 3 and s <= 9) else COFFER_LINE
			if s == 3 or s == 9:
				dt = 0.016
				lc = ARCH
			if s > 0:
				Q(_vp(ta - dt, RSH - 0.03, z0), _vp(ta - dt, RSH - 0.03, z1), _vp(ta + dt, RSH - 0.03, z1), _vp(ta + dt, RSH - 0.03, z0), lc, Vector3(-cos(ta), -sin(ta), 0))
			# lines across the bay
			var nx := 3 if z1 - z0 > 3.0 else 0
			for k in nx:
				var zc := lerpf(z0, z1, float(k + 1) / float(nx + 1))
				Q(_vp(ta, RSH - 0.03, zc - 0.05), _vp(ta, RSH - 0.03, zc + 0.05), _vp(tb, RSH - 0.03, zc + 0.05), _vp(tb, RSH - 0.03, zc - 0.05),
					MULLION if glazed else COFFER_LINE, inw)
	# the arcades, side vaults and lunettes, each side
	var cz: Array = COLS_Z.duplicate()
	cz.append(ZEND + 0.2)
	var lamps: Array = []
	for sg: float in [-1.0, 1.0]:
		var xa := XC + sg * AP                  # the arcade plane
		var xi := XC + sg * (AP - 0.3)          # the arch's face, 0.3 m proud of it
		var xo := XC + sg * 17.5                # the outer wall (XW / XE)
		var nin := Vector3(-sg, 0, 0)
		var zprev := ZN                         # flat soffit from here to the next arch
		for bi in cz.size() - 1:
			var za: float = cz[bi]
			var zbb: float = cz[bi + 1]
			var zc := (za + zbb) / 2.0
			var r := (zbb - za - 1.3) / 2.0
			# flat soffit over the pier (beam from the column to the outer wall)
			Q(Vector3(xi, YS, zprev), Vector3(xo, YS, zprev), Vector3(xo, YS, zc - r), Vector3(xi, YS, zc - r), ARCH, Vector3.DOWN)
			Q(Vector3(xi, YS, zprev), Vector3(xi, YS, zc - r), Vector3(xi, YTOP, zc - r), Vector3(xi, YTOP, zprev), ARCH, nin)
			zprev = zc + r
			var NA := 8
			for k in NA:
				var fa := PI * k / NA
				var fb := PI * (k + 1) / NA
				var fm := (fa + fb) / 2.0
				var pa := Vector2(zc - r * cos(fa), YS + r * sin(fa))
				var pb := Vector2(zc - r * cos(fb), YS + r * sin(fb))
				var inw := Vector3(0, -sin(fm), cos(fm))
				# the side vault's soffit from the arch face out to the outer wall
				Q(Vector3(xi, pa.y, pa.x), Vector3(xo, pa.y, pa.x), Vector3(xo, pb.y, pb.x), Vector3(xi, pb.y, pb.x), SOFFIT, inw)
				# the spandrel over the arch, facing the hall
				Q(Vector3(xi, pa.y, pa.x), Vector3(xi, pb.y, pb.x), Vector3(xi, YTOP, pb.x), Vector3(xi, YTOP, pa.x), ARCH, nin)
				# a gold line round the arch
				var qa := Vector2(zc - (r + 0.12) * cos(fa), YS + (r + 0.12) * sin(fa))
				var qb := Vector2(zc - (r + 0.12) * cos(fb), YS + (r + 0.12) * sin(fb))
				var qa2 := Vector2(zc - (r + 0.2) * cos(fa), YS + (r + 0.2) * sin(fa))
				var qb2 := Vector2(zc - (r + 0.2) * cos(fb), YS + (r + 0.2) * sin(fb))
				Q(Vector3(xi - sg * 0.012, qa.y, qa.x), Vector3(xi - sg * 0.012, qb.y, qb.x), Vector3(xi - sg * 0.012, qb2.y, qb2.x), Vector3(xi - sg * 0.012, qa2.y, qa2.x), GOLD, nin)
				# the lunette: glass in the outer wall
				K.g.add_tri(Vector3(xo, YS, zc), Vector3(xo, pa.y, pa.x), Vector3(xo, pb.y, pb.x), Kit.GLASS, 0.0, 0.0, nin)
			# the lunette's bars: a sill and three spokes
			var xg := xo - sg * 0.03
			Q(Vector3(xg, YS, zc - r), Vector3(xg, YS, zc + r), Vector3(xg, YS + 0.12, zc + r), Vector3(xg, YS + 0.12, zc - r), MULLION, nin)
			for fa2: float in [PI * 0.25, PI * 0.5, PI * 0.75]:
				var dz := -cos(fa2)
				var dy := sin(fa2)
				var o := Vector3(xg, YS, zc)
				var side := Vector3(0, dz, -dy) * 0.05
				Q(o - side, o + side, o + Vector3(0, dy, dz) * r + side, o + Vector3(0, dy, dz) * r - side, MULLION, nin)
			for rr: float in [r * 0.55]:
				for k in NA:
					var fa := PI * k / NA
					var fb := PI * (k + 1) / NA
					Q(Vector3(xg, YS + rr * sin(fa), zc - rr * cos(fa)), Vector3(xg, YS + rr * sin(fb), zc - rr * cos(fb)),
						Vector3(xg, YS + (rr + 0.08) * sin(fb), zc - (rr + 0.08) * cos(fb)), Vector3(xg, YS + (rr + 0.08) * sin(fa), zc - (rr + 0.08) * cos(fa)), MULLION, nin)
			# the ledge between the spandrel's top and the shell's first joint
			Q(Vector3(xi, YTOP, za), Vector3(xi, YTOP, zbb), Vector3(XC + sg * RSH * cos(th0), YTOP, zbb), Vector3(XC + sg * RSH * cos(th0), YTOP, za), ARCH, Vector3.DOWN)
			if r > 2.9:
				lamps.append(Transform3D(Basis(), Vector3(xi - sg * 0.05, YS + r - 0.02, zc)))
		Q(Vector3(xi, YS, zprev), Vector3(xo, YS, zprev), Vector3(xo, YS, ZEND), Vector3(xi, YS, ZEND), ARCH, Vector3.DOWN)
	_mm_node("TC_lantern", _mesh_lantern(3.2, 0.36, 1.25), lamps)
	_end_wall(ZN, 1.0, 14.0)
	_end_wall(ZEND, -1.0, 14.0)


## A glazed end of the vault at z, facing nz (+1: it faces south). The glass starts at y0. The north one is from
## photos (verified look: an arched glass wall, the tower group shows through); the south one has no reference.
func _end_wall(z: float, nz: float, y0: float) -> void:
	var nrm := Vector3(0, 0, nz)
	var RG := RV - 0.3
	var NS := 16
	var zg := z + nz * 0.02
	K.g.add_quad(Vector3(XC - RG, y0, zg), Vector3(XC + RG, y0, zg), Vector3(XC + RG, YS, zg), Vector3(XC - RG, YS, zg), Kit.GLASS, 0.0, 0.0, nrm)
	for s in NS:
		var ta := PI * s / NS
		var tb := PI * (s + 1) / NS
		K.g.add_tri(Vector3(XC, YS, zg), _vp(ta, RG, zg), _vp(tb, RG, zg), Kit.GLASS, 0.0, 0.0, nrm)
		Q(_vp(ta, RG, z), _vp(tb, RG, z), _vp(tb, RSH + 0.4, z), _vp(ta, RSH + 0.4, z), ARCH, nrm)
	# the frame: white bars (photos)
	var zf := z + nz * 0.06
	for i in range(-4, 5):
		var d := i * 1.9
		var top := YS + sqrt(RG * RG - d * d)
		RB(Vector3(XC + d - 0.05, y0, zf - 0.05), Vector3(XC + d + 0.05, top, zf + 0.05), MULLION)
	for h: float in [0.0, 2.3, 4.6, 6.9]:
		var hl := sqrt(RG * RG - h * h)
		RB(Vector3(XC - hl, YS + h - 0.05, zf - 0.05), Vector3(XC + hl, YS + h + 0.05, zf + 0.05), MULLION)
	# the wall round the glass: piers beside it up to the springing, and the strips beside the arch
	for sg: float in [-1.0, 1.0]:
		var xa := XC + sg * RG
		var xb := XC + sg * 17.5
		Q(Vector3(xa, y0, z), Vector3(xb, y0, z), Vector3(xb, YTOP + 0.4, z), Vector3(xa, YTOP + 0.4, z), ARCH, nrm)


# --- stairs and escalators ------------------------------------------------------------------------------------------

## A straight flight of nr risers. Frame `at`: origin on the lower floor at the middle of the first riser's line,
## +z up the flight, +x across it. nr - 1 treads are drawn (the last riser steps onto the upper floor); the ramp that
## is walked runs through the treads' noses from one tread before the first riser (the rule of lg_parts.gd's stair:
## the owner's stair test walks every such ramp and wants a level landing at its foot and at its head).
func _steps(at: Transform3D, width: float, nr: int, tread: float, rise: float, colour) -> void:
	K.tread = true
	for j in nr - 1:
		var ty := (j + 1) * rise
		K.box(at, Vector3(-width / 2.0, maxf(0.0, ty - rise - 0.14), j * tread), Vector3(width / 2.0, ty, (j + 1) * tread), colour)
	K.tread = false
	var h := nr * rise
	var L := (nr - 1) * tread
	K.ramp(at * Vector3(-width / 2.0, 0, -tread), at * Vector3(width / 2.0, 0, -tread), at * Vector3(width / 2.0, h, L), at * Vector3(-width / 2.0, h, L))


## A frame for _steps: origin p (on the lower floor), climbing towards dir (flat, unit).
func _flight_at(p: Vector3, dir: Vector2) -> Transform3D:
	var zv := Vector3(dir.x, 0, dir.y)
	return Transform3D(Basis(Vector3.UP.cross(zv), Vector3.UP, zv), p)


const ST_RI := 4.9               # the north stair: inner and outer radius round the platform's centre
const ST_RO := 7.5
const ST_PHI := [179.7, 215.7, 251.7]     # where each of a side's three straight flights is (degrees; 180: due west)
const ST_NR := 10                # risers in each
const ST_TREAD := 0.3
const ST_WALL := 0.22            # the marble side walls' thickness
const ST_H := 1.1                # and their height over the steps


func _se(deg: float, m: float) -> Vector2:
	return Vector2(m * cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))


func _st(deg: float, m: float) -> Vector2:
	return Vector2(-m * sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))


## A marble side wall of the north stair along pts ([[point, height of its top], ...]), from the floor up; sgn: +1
## it thickens away from the platform's centre (the outer wall), -1 towards it. Dark green cap (photo of 2020).
func _stair_wall(pts: Array, sgn: float) -> void:
	var offs: Array = []
	for p in pts:
		var n: Vector2 = ((p[0] as Vector2) - STAIR_C).normalized() * sgn
		offs.append((p[0] as Vector2) + n * ST_WALL)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i][0]
		var b: Vector2 = pts[i + 1][0]
		var a2: Vector2 = offs[i]
		var b2: Vector2 = offs[i + 1]
		var ya: float = pts[i][1]
		var yb: float = pts[i + 1][1]
		var n2 := ((a2 - a) + (b2 - b)).normalized()
		var nv := Vector3(n2.x, 0, n2.y)
		Q(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, yb, b.y), Vector3(a.x, ya, a.y), MARBLE, -nv)
		Q(Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y), Vector3(b2.x, yb, b2.y), Vector3(a2.x, ya, a2.y), MARBLE, nv)
		Q(Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y), Vector3(b2.x, yb + 0.001, b2.y), Vector3(a2.x, ya + 0.001, a2.y), GREEN_MARBLE, Vector3.UP)
		CQ(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, yb, b.y), Vector3(a.x, ya, a.y))
		CQ(Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y), Vector3(b2.x, yb, b2.y), Vector3(a2.x, ya, a2.y))


## One side of the north stair, floor to Level 2 round the platform (m = 1: the west side, -1: the east side).
## The real stair is one smooth curve (photos of 2020 to 2023). Here each side is three straight flights of ten
## risers turning 36 degrees at two small level landings: the walked ramps must be straight with a level landing
## at each end (the stair test), and the steps drawn must be the steps walked. Approximate.
## Returns the top flight's head line: [inner end, outer end].
func _north_stair(m: float) -> Array:
	var rho := (ST_RI + ST_RO) / 2.0
	var W := ST_RO - ST_RI
	var Lf := (ST_NR - 1) * ST_TREAD
	var rise := Y2 / (3 * ST_NR)
	var inner: Array = []
	var outer: Array = []
	var feet: Array = []
	var heads: Array = []
	for k in 3:
		var e := _se(ST_PHI[k], m)
		var t := _st(ST_PHI[k], m)
		var mid := STAIR_C + e * rho
		var foot := mid - t * (Lf / 2.0)
		var head := mid + t * (Lf / 2.0)
		var y0 := k * ST_NR * rise
		var y1 := (k + 1) * ST_NR * rise
		_steps(_flight_at(Vector3(foot.x, y0, foot.y), t), W, ST_NR, ST_TREAD, rise, MARBLE)
		feet.append([foot - e * (W / 2.0), foot + e * (W / 2.0), t])
		heads.append([head - e * (W / 2.0), head + e * (W / 2.0)])
		inner.append([foot - e * (W / 2.0) - t * (ST_TREAD if k == 0 else 0.0), y0 + ST_H])
		inner.append([head - e * (W / 2.0), y1 + ST_H])
		outer.append([foot + e * (W / 2.0) - t * (ST_TREAD if k == 0 else 0.0), y0 + ST_H])
		outer.append([head + e * (W / 2.0), y1 + ST_H])
	for k in 2:                       # the two landings (they run 0.3 m in under the next flight's first step)
		var t2: Vector2 = feet[k + 1][2]
		var poly := PackedVector2Array([heads[k][0], heads[k][1], (feet[k + 1][1] as Vector2) + t2 * 0.3, (feet[k + 1][0] as Vector2) + t2 * 0.3])
		K.flooring(poly, (k + 1) * ST_NR * rise, "terrazzo", MARBLE, true, 0.07)
	_stair_wall(inner, -1.0)
	_stair_wall(outer, 1.0)
	# the walls' ends at the foot, and newels with black granite balls (photos)
	var t0: Vector2 = feet[0][2]
	for w in [[inner, -1.0], [outer, 1.0]]:
		var p: Vector2 = w[0][0][0]
		var n: Vector2 = (p - STAIR_C).normalized() * float(w[1])
		var c2 := p + n * (ST_WALL / 2.0) - t0 * 0.26
		var c := Vector3(c2.x, 0, c2.y)
		K.k.add_cyl(c, c + Vector3(0, 1.25, 0), 0.26, 0.26, MARBLE, 10)
		K.k.add_cyl(c + Vector3(0, 1.25, 0), c + Vector3(0, 1.31, 0), 0.3, 0.3, GREEN_MARBLE, 10)
		K.k.add_sphere(c + Vector3(0, 1.53, 0), 0.24, FINIAL, 0.0, 0.0, 8, 6)
		CBOX(c + Vector3(-0.26, 0, -0.26), c + Vector3(0.26, 1.7, 0.26))
	return heads[2]


## The north stair's top: the landing between the two sides' heads on Level 2 (it meets the north gallery's edge),
## on a marble pier.
func _north_stair_top(west: Array, east: Array) -> void:
	var wi: Vector2 = west[0]
	var wo: Vector2 = west[1]
	var ei: Vector2 = east[0]
	var eo: Vector2 = east[1]
	K.flooring(PackedVector2Array([wi, wo, Vector2(wo.x, ZN), Vector2(eo.x, ZN), eo, ei]), Y2, "terrazzo", MARBLE, true, 0.07)
	for seg in [[wi, ei, Vector3(0, 0, 1)], [wo, eo, Vector3(0, 0, -1)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		Q(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, Y2, b.y), Vector3(a.x, Y2, a.y), MARBLE, seg[2])
		CQ(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, Y2, b.y), Vector3(a.x, Y2, a.y))
	# the parapet across the landing's south end, between the two inner walls
	B(wi.x - 0.1, Y2, wi.y - ST_WALL, ei.x + 0.1, Y2 + ST_H, wi.y, MARBLE, true)
	RB(Vector3(wi.x - 0.12, Y2 + ST_H, wi.y - ST_WALL - 0.02), Vector3(ei.x + 0.12, Y2 + ST_H + 0.03, wi.y + 0.02), GREEN_MARBLE)


## The south escalators (photo of 2018, there at Tower Court: a pair of escalators flanked by stairs, lamp posts on
## the balustrades, black granite ball finials). Static: all four lanes are walked as stairs. Up towards the south.
func _escalators() -> void:
	var z0 := 135.2                 # where the walked ramps start (one tread before the first riser)
	var zt := 143.9                 # the Level 2 landing's edge
	var lanes := [[-4.8, -3.2, false], [-2.9, -1.7, true], [-1.3, -0.1, true], [0.2, 1.8, false]]
	var n := 30
	var rise := Y2 / n
	var tread := (zt - z0) / n
	for ln in lanes:
		var x0: float = ln[0]
		var x1: float = ln[1]
		_steps(_flight_at(Vector3((x0 + x1) / 2.0, 0, z0 + tread), Vector2(0, 1)), x1 - x0, n, tread, rise, 0x3a3b3e if ln[2] else STEP_DARK)
	# balustrades: sloped boxes along the noses; the escalators' are black with a dark rubber handrail
	var run := zt - z0
	var slope := atan2(Y2, run)
	var len := sqrt(run * run + Y2 * Y2)
	var bas := Basis(Vector3.RIGHT, -slope)
	var upv: Vector3 = bas * Vector3.UP
	var bals := [[-4.98, -4.8, MARBLE], [-3.2, -2.9, RAIL_BLACK], [-1.7, -1.3, RAIL_BLACK], [-0.1, 0.2, RAIL_BLACK], [1.8, 1.98, MARBLE]]
	for bl in bals:
		var x0: float = bl[0]
		var x1: float = bl[1]
		var black: bool = bl[2] == RAIL_BLACK
		var mid := Vector3((x0 + x1) / 2.0, Y2 / 2.0, (z0 + zt) / 2.0)
		K.k.collide = false
		K.k.add_box(mid + upv * 0.2, Vector3((x1 - x0) / 2.0, 0.7, len / 2.0), 0x3a3a3c if black else MARBLE, bas, 0.0, 1.0)
		K.k.add_box(mid + upv * 0.92, Vector3((x1 - x0) / 2.0 + 0.02, 0.025, len / 2.0), 0x141414 if black else GREEN_MARBLE, bas, 0.0, 1.0)
		if black:
			K.k.add_box(mid + upv * 0.8, Vector3((x1 - x0) / 2.0 + 0.004, 0.02, len / 2.0), GOLD, bas, 0.0, 1.0)
		K.k.collide = true
		for x in [x0, x1]:
			CQ(Vector3(x, 0, z0), Vector3(x, Y2, zt), Vector3(x, Y2 + 1.0, zt), Vector3(x, 1.0, z0))
		# lamp posts on the balustrades (photo): lit
		if black:
			for k in 2:
				var t := (k + 0.6) / 2.4
				var base := Vector3((x0 + x1) / 2.0, Y2 * t + 0.95, lerpf(z0, zt, t))
				RB(base + Vector3(-0.04, 0, -0.04), base + Vector3(0.04, 0.55, 0.04), FINIAL)
				RB(base + Vector3(-0.09, 0.55, -0.09), base + Vector3(0.09, 0.9, 0.09), LANTERN, 1.9)
				RB(base + Vector3(-0.11, 0.9, -0.11), base + Vector3(0.11, 0.94, 0.11), FINIAL)
		# newel at the foot with a black granite ball
		B(x0 - 0.03, 0, z0 - 0.42, x1 + 0.03, 1.0, z0, MARBLE, true)
		K.k.add_sphere(Vector3((x0 + x1) / 2.0, 1.2, z0 - 0.21), 0.2, FINIAL, 0.0, 0.0, 8, 6)
	# the sides under the flights, and the back under the landing
	for x: float in [-4.98, 1.98]:
		var nx := Vector3(-1 if x < 0 else 1, 0, 0)
		T(Vector3(x, 0, z0), Vector3(x, 0, zt), Vector3(x, Y2, zt), MARBLE, nx)
		K.faces.append_array(PackedVector3Array([Vector3(x, 0, z0), Vector3(x, 0, zt), Vector3(x, Y2, zt)]))
	K.wall(Vector2(-4.98, zt), Vector2(1.98, zt), 0.0, Y2 - 0.5, WALL)


# --- the concourse ------------------------------------------------------------------------------------------------------

func _concourse() -> void:
	_rail_mesh = _mesh_rail()
	var col_mesh := _mesh_column(YS)
	# ---- Level 1: the floor (open and level: the fountain and Skylight Park were removed early 2026) ----
	_marble(-22.0, ZDOOR, BW, ZHALL, 0.0)
	_marble(BE, ZDOOR, 21.0, ZHALL, 0.0)
	_marble(-22.0, ZHALL, 21.0, ZN, 0.0)
	_marble(XW, ZN, XE, ZEND, 0.0)
	# grey bands on the column lines, maroon diamonds where they cross (photos: banded marble floor)
	for x: float in [CW, CE]:
		_band(x - 0.2, ZN, x + 0.2, ZEND, 0.0, BAND_GREY)
	for z: float in COLS_Z:
		_band(XW, z - 0.2, XE, z + 0.2, 0.0, BAND_GREY, 0.012)
		for x: float in [CW + 5.25, XC, CE - 5.25]:
			var c := Vector3(x, 0.017, z)
			Q(c + Vector3(-0.45, 0, 0), c + Vector3(0, 0, -0.45), c + Vector3(0.45, 0, 0), c + Vector3(0, 0, 0.45), BAND_MAROON, Vector3.UP)
	_band(XW, ZN - 0.2, XE, ZN + 0.2, 0.0, BAND_GREY, 0.012)

	# ---- the north hall's walls (all three levels: floor to the Level 3 gallery's ceiling) ----
	var door_w := [Kit.opening(4.0, 3.2, 0.0, 3.0)]
	K.wall(Vector2(-22, ZDOOR), Vector2(BW, ZDOOR), 0.0, HT, WALL, door_w)
	K.wall(Vector2(BW, ZDOOR), Vector2(BW, ZHALL), 0.0, HT, WALL)
	K.wall(Vector2(BW, ZHALL), Vector2(BE, ZHALL), 0.0, HT, WALL)
	K.wall(Vector2(BE, ZHALL), Vector2(BE, ZDOOR), 0.0, HT, WALL)
	K.wall(Vector2(BE, ZDOOR), Vector2(21, ZDOOR), 0.0, HT, WALL, [Kit.opening(17.2 - BE, 3.2, 0.0, 3.0)])
	K.wall(Vector2(21, ZDOOR), Vector2(21, ZN), 0.0, HT, WALL)
	K.wall(Vector2(21, ZN), Vector2(XE, ZN), 0.0, HT, WALL)
	K.wall(Vector2(-22, ZN), Vector2(-22, ZDOOR), 0.0, HT, WALL)
	K.wall(Vector2(XW, ZN), Vector2(-22, ZN), 0.0, HT, WALL)
	for dx: float in [-18.0, 17.2]:
		_street_door(Vector2(dx, ZDOOR), Vector2(0, 1), 3.2, 3.0)
	# the rotunda's elevator between the two doors (owner's Level 3 map): two shut bronze doors, not in use here
	var back: Transform3D = Kit.on_wall(Vector2(BW, ZHALL), Vector2(BE, ZHALL), 14.3, 0.0, Vector2(0, 95))
	for lv: float in [0.0, Y2, Y3]:
		for dx: float in [-1.6, 1.6]:
			K.box(back, Vector3(dx - 0.75, lv, 0), Vector3(dx + 0.75, lv + 2.3, 0.05), BRONZE)
			K.box(back, Vector3(dx - 0.6, lv + 0.02, 0.05), Vector3(dx + 0.6, lv + 2.15, 0.07), 0x8a7448)
			K.box(back, Vector3(dx - 0.008, lv + 0.02, 0.07), Vector3(dx + 0.008, lv + 2.15, 0.075), 0x3a2e1c)
	# "CASINO ENTRANCE" on Level 2 (signs at Level 2 in the photos of 2018 to 2023; the casino is in the directory)
	for sx: float in [-8.0, 8.0]:
		var at: Transform3D = Kit.on_wall(Vector2(BW, ZHALL), Vector2(BE, ZHALL), 14.3 + sx, Y2, Vector2(0, 95))
		K.box(at, Vector3(-2.2, 2.3, 0), Vector3(2.2, 2.9, 0.06), 0x1c1c1e)
		K.text(at, Vector3(0, 2.6, 0.065), "CASINO ENTRANCE", 0.26, Color(0.96, 0.95, 0.92))
		# the way on (to Station Court's galleries and the casino) is not built: shut dark glass doors under the sign
		K.box(at, Vector3(-1.9, 0, 0), Vector3(1.9, 2.3, 0.04), BRONZE)
		K.box(at, Vector3(-1.8, 0.05, 0.04), Vector3(-0.03, 2.2, 0.05), DARKGLASS)
		K.box(at, Vector3(0.03, 0.05, 0.04), Vector3(1.8, 2.2, 0.05), DARKGLASS)
	# Level 3 north: the half-round glass bay to Prospect Avenue (the real street doors are up here): dark glass
	for sx: float in [-9.0, 9.0]:
		var at: Transform3D = Kit.on_wall(Vector2(BW, ZHALL), Vector2(BE, ZHALL), 14.3 + sx, Y3, Vector2(0, 95))
		K.box(at, Vector3(-2.6, 0, 0), Vector3(2.6, 2.9, 0.04), BRONZE)
		for k in 4:
			K.box(at, Vector3(-2.5 + k * 1.27, 0.05, 0.04), Vector3(-2.5 + k * 1.27 + 1.19, 2.8, 0.05), 0x27303a)

	# ---- the atrium's side walls: shop fronts on three levels ----
	var east := Vector2(3, 0)
	var west := Vector2(-3, 0)
	# Level 1, west side from north to south: 115, 116, 117 (no tenant listed), 118, 119, 120
	_fronts(Vector2(XW, ZN), Vector2(XW, ZEND), 0.0, Y2, east, [
		[8.0, {"kind": "shop", "name": "Dunkin'", "seed": 3}],
		[9.0, {"kind": "shop", "name": "Rainbow", "seed": 7}],
		[15.0, {"kind": "dark"}],
		[9.0, {"kind": "shop", "name": "360 Clothing Studios", "seed": 2}],
		[5.5, {"kind": "shop", "name": "Magic Clothier", "seed": 4}],
		[0.0, {"kind": "shop", "name": "Kelly's Cajun Grill", "seed": 1}]])
	# Level 1, east side: 137 (The English Oak Room, an event room), 135, 134, 133, 132
	_fronts(Vector2(XE, ZN), Vector2(XE, ZEND), 0.0, Y2, west, [
		[13.0, {"kind": "wood", "name": "The English Oak Room"}],
		[13.0, {"kind": "shop", "name": "The Feet Geeks", "seed": 5}],
		[10.0, {"kind": "shop", "name": "A Dollar", "seed": 0}],
		[10.5, {"kind": "shop", "name": "DTLR", "seed": 5 + 8}],
		[0.0, {"kind": "shop", "name": "Yihi Japan", "seed": 3 + 8}]])
	# Level 2: no unit round the concourse has a tenant on the 2026 directory (212, 213, 218, 219, 215): vacant
	_fronts(Vector2(XW, ZN), Vector2(XW, ZEND), Y2, Y3 - Y2, east, [
		[13.0, {"kind": "hoard", "leasing": true}],
		[15.0, {"kind": "dark"}],
		[13.0, {"kind": "paper", "seed": 2}],
		[0.0, {"kind": "hoard"}]])
	_fronts(Vector2(XE, ZN), Vector2(XE, ZEND), Y2, Y3 - Y2, west, [
		[7.0, {"kind": "dark"}],
		[11.0, {"kind": "hoard"}],
		[13.0, {"kind": "paper", "seed": 5}],
		[10.0, {"kind": "hoard", "leasing": true}],
		[0.0, {"kind": "dark"}]])
	# Level 3: 313 and the hotel's side (west), 308 and 307 Morton's The Steakhouse (east)
	_fronts(Vector2(XW, ZN), Vector2(XW, ZEND), Y3, YS - Y3, east, [
		[17.0, {"kind": "dark", "oh": 3.6}],
		[21.0, {"kind": "wood", "oh": 3.6}],
		[0.0, {"kind": "dark", "oh": 3.6}]])
	_fronts(Vector2(XE, ZN), Vector2(XE, ZEND), Y3, YS - Y3, west, [
		[25.0, {"kind": "dark", "oh": 3.6}],
		[21.4, {"kind": "shop", "name": "Morton's The Steakhouse", "seed": 5, "oh": 3.6}],
		[0.0, {"kind": "blank"}]])
	# the south wall, with the two Huron Road doors on Level 1
	K.wall(Vector2(XE, ZEND), Vector2(XW, ZEND), 0.0, 14.0, WALL, [Kit.opening(XE - 11.4, 3.2, 0.0, 3.0), Kit.opening(XE + 14.4, 3.2, 0.0, 3.0)])
	for dx: float in [-14.4, 11.4]:      # 0.4 m out from the research's a = -14 and 11, clear of the wall pilasters
		_street_door(Vector2(dx, ZEND), Vector2(0, -1), 3.2, 3.0)
	for sx: float in [CW, CE]:
		B(sx - 0.55, 0.0, ZEND - 0.35, sx + 0.55, YS, ZEND - 0.004, CREAM, true)
		B(sx - 0.62, 0.0, ZEND - 0.42, sx + 0.62, 0.9, ZEND - 0.004, GRANITE)
		B(sx - 0.6, YS - 0.7, ZEND - 0.4, sx + 0.6, YS - 0.35, ZEND - 0.004, GOLD)
	# The Eatery: the sign on the south wall (the food court itself runs further south on the real Level 1)
	var sw: Transform3D = Kit.on_wall(Vector2(XE, ZEND), Vector2(XW, ZEND), XE - XC, 0.0, Vector2(XC, 140))
	K.box(sw, Vector3(-3.2, 3.2, 0), Vector3(3.2, 4.0, 0.07), SIGNBAND)
	K.text(sw, Vector3(0, 3.6, 0.075), "THE EATERY", 0.36, Color("#e9d9a8"))
	K.box(sw, Vector3(4.2, 0, 0), Vector3(5.0, 1.9, 0.5), 0x3c4046, 1.0, 0.0, true)          # bank machine (unit 163)
	K.box(sw, Vector3(4.3, 1.0, 0.5), Vector3(4.9, 1.45, 0.51), 0x8fb4c8, 1.0, 1.4)
	K.text(sw, Vector3(4.6, 1.7, 0.505), "ATM", 0.1, Color(0.95, 0.95, 0.95))

	# ---- the galleries ----
	for lv in [[Y2, G2W, G2E], [Y3, G3W, G3E]]:
		var y: float = lv[0]
		var gw: float = lv[1]
		var ge: float = lv[2]
		_slab(XW, ZN, gw, ZS, y)
		_slab(ge, ZN, XE, ZS, y)
		_slab(XW, ZS, XE, ZEND, y)
		_slab(-22.0, ZDOOR, BW, ZHALL, y)
		_slab(BE, ZDOOR, 21.0, ZHALL, y)
		_edge(gw, ZN, gw, ZS, y, 1, 0)
		_edge(ge, ZN, ge, ZS, y, -1, 0)
		for x: float in [gw, ge]:
			_band(x - (0.0 if x < 0 else 0.5), ZN, x + (0.5 if x < 0 else 0.0), ZS, y, BAND_GREY)
	# Level 2 north gallery (over the north hall), the stair's landing, the south edge with the escalators' landing
	_slab(-22.0, ZHALL, 21.0, ZN, Y2)
	_edge(G2W, ZN, STAIR_C.x - 1.25, ZN, Y2, 0, 1)
	_edge(STAIR_C.x + 1.25, ZN, G2E, ZN, Y2, 0, 1)
	_edge(G2W, ZS, -4.98, ZS, Y2, 0, -1)
	_edge(1.98, ZS, G2E, ZS, Y2, 0, -1)
	_slab(-4.98, 143.9, 1.98, ZS, Y2)
	# Level 3 north gallery with the two stair wells, and its ceiling
	_slab(-22.0, ZHALL, 21.0, 90.0, Y3)
	_slab(-22.0, 90.0, -16.6, 92.4, Y3)
	_slab(-9.0, 90.0, 6.0, 92.4, Y3)
	_slab(13.6, 90.0, 21.0, 92.4, Y3)
	_slab(-22.0, 92.4, 21.0, ZN, Y3)
	_edge(G3W, ZN, G3E, ZN, Y3, 0, 1)
	_edge(G3W, ZS, G3E, ZS, Y3, 0, -1)
	K.ceiling(Parts.rect(-22.0, ZHALL, 21.0, ZN), HT, "plain", SOFFIT)
	K.ceiling(Parts.rect(-22.0, ZDOOR, BW, ZHALL), HT, "plain", SOFFIT)
	K.ceiling(Parts.rect(BE, ZDOOR, 21.0, ZHALL), HT, "plain", SOFFIT)
	# the beam over the Level 3 north gallery's opening, under the glass wall
	RB(Vector3(XW, HT, ZN - 0.3), Vector3(XE, 14.0, ZN + 0.25), ARCH)
	RB(Vector3(XW, HT + 0.3, ZN + 0.25), Vector3(XE, HT + 0.42, ZN + 0.27), GOLD)

	# ---- the columns, the vault, the lamps ----
	for z: float in COLS_Z:
		for x: float in [CW, CE]:
			MM("tc_column", col_mesh, Transform3D(Basis(), Vector3(x, 0, z)))
			CBOX(Vector3(x - 0.55, 0, z - 0.55), Vector3(x + 0.55, YS, z + 0.55))
	_vault()
	# lights under the galleries: flat glowing discs in the soffits (drawn only)
	var bowls: Array = []
	for lv: float in [Y2, Y3]:
		for z in range(0, 13):
			var zz := 101.5 + z * 3.7
			for x: float in [XW + 3.4, XE - 3.4] if lv == Y2 else [XW + 2.5, XE - 2.5]:
				_downlight(x, lv - 0.5, zz)
	for x: float in [-18.0, -9.0, -1.5, 6.0, 17.0]:
		for lv: float in [Y2 - 0.5, Y3 - 0.5, HT]:
			_downlight(x, lv, 93.5)
			if absf(x) > 12.0:
				_downlight(x, lv, 86.0)
	for x: float in [-15.0, -9.0, -1.5, 6.0, 12.0]:
		for lv: float in [Y2 - 0.5, Y3 - 0.5]:
			_downlight(x, lv, 147.6)

	# ---- stairs ----
	# the round platform (green marble: photos) and the double curved stair from the floor to Level 2
	K.k.add_cyl(Vector3(STAIR_C.x, 0, STAIR_C.y), Vector3(STAIR_C.x, 0.25, STAIR_C.y), 4.3, 4.3, 0x24463a, 24)
	K.k.add_cyl(Vector3(STAIR_C.x, 0.25, STAIR_C.y), Vector3(STAIR_C.x, 0.85, STAIR_C.y), 4.0, 4.0, GREEN_MARBLE, 24)
	K.k.add_cyl(Vector3(STAIR_C.x, 0.85, STAIR_C.y), Vector3(STAIR_C.x, 1.2, STAIR_C.y), 3.6, 3.6, MARBLE, 24)
	var ring := _circle(STAIR_C, 4.3, 16)
	for i in ring.size():
		CWALL(ring[i], ring[(i + 1) % ring.size()], 0.0, 1.2)
		K.faces.append_array(PackedVector3Array([Vector3(STAIR_C.x, 1.2, STAIR_C.y), Vector3(ring[i].x, 1.2, ring[i].y), Vector3(ring[(i + 1) % ring.size()].x, 1.2, ring[(i + 1) % ring.size()].y)]))
	_north_stair_top(_north_stair(1.0), _north_stair(-1.0))
	# Level 2 to Level 3: a straight flight in a walled well at each north corner of the void (owner's Level 3 map)
	for m: float in [1.0, -1.0]:
		var xb := XC - m * 7.5              # the first riser
		var xt := XC - m * 15.1             # the last: Level 3's edge
		var nr := 27
		_steps(_flight_at(Vector3(xb, Y2, 91.2), Vector2(-m, 0)), 2.36, nr, absf(xt - xb) / (nr - 1), (Y3 - Y2) / nr, MARBLE2)
		for zz: float in [90.0, 92.4]:
			K.wall(Vector2(xb, zz), Vector2(xt, zz), Y2, Y3 + 1.1, WALL)
			RB(Vector3(minf(xb, xt), Y3 + 1.1, zz - 0.06), Vector3(maxf(xb, xt), Y3 + 1.16, zz + 0.06), RAIL_WOOD)
		K.wall(Vector2(xb, 90.0), Vector2(xb, 92.4), Y3 - 0.5, Y3 + 1.1, WALL)
		K.wall(Vector2(xt, 90.0), Vector2(xt, 92.4), Y2, Y3 - 0.5, WALL)
	_escalators()

	# ---- things on the floor ----
	# kiosks: 161 Shoe MGK (north-west, by the stair); 159, 167, 168 have no tenant: covered
	B(-16.6, 0, 101.0, -14.2, 1.05, 103.4, 0x4a3524, true)
	B(-16.7, 1.05, 100.9, -14.1, 1.1, 103.5, 0x2a2a2a)
	B(-16.6, 1.1, 100.98, -14.2, 2.4, 101.1, 0x4a3524, true)
	B(-16.5, 1.75, 101.1, -14.3, 2.3, 101.14, SIGNBAND)
	K.text(Transform3D(Basis(), Vector3(-15.4, 0, 101.14)), Vector3(0, 2.02, 0.006), "Shoe MGK", 0.22, Color("#e9d9a8"))
	for kc in [Vector2(12.5, 102.2), Vector2(-15.6, 139.5), Vector2(12.6, 139.5)]:
		B(kc.x - 1.2, 0, kc.y - 1.0, kc.x + 1.2, 1.25, kc.y + 1.0, HOARD, true)
	# The Eatery's tables under the south gallery
	for i in 6:
		var tx := -10.0 + i * 3.3
		if absf(tx - XC) < 0.2:
			continue
		K.place("table_round", Transform3D(Basis(), Vector3(tx, 0, 147.6)))
		K.place("chair_class", Transform3D(Basis(Vector3.UP, PI), Vector3(tx, 0, 148.45)))
		K.place("chair_class", Transform3D(Basis(), Vector3(tx, 0, 146.75)))
	# benches and bins by the columns, planters (black bowls with greenery: photos)
	for z: float in [110.7, 125.5, 132.9]:
		K.place("bench", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(CW - 1.4, 0, z)))
		K.place("bench", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(CE + 1.4, 0, z)))
	for z: float in [103.3, 118.1, 140.3]:
		K.place("bin", Transform3D(Basis(), Vector3(CW - 1.0, 0, z)))
		K.place("bin", Transform3D(Basis(), Vector3(CE + 1.0, 0, z)))
	for pp in [Vector3(CW + 1.5, 0, 118.1), Vector3(CE - 1.5, 0, 118.1), Vector3(CW + 1.5, 0, 132.9), Vector3(CE - 1.5, 0, 132.9),
			Vector3(-9.5, Y3, ZN - 0.9), Vector3(6.5, Y3, ZN - 0.9), Vector3(-6.0, Y2, 148.5), Vector3(3.0, Y2, 148.5)]:
		_planter(pp)

	# ---- zones and entrances ----
	var outline := PackedVector2Array([Vector2(-22, ZDOOR), Vector2(BW, ZDOOR), Vector2(BW, ZHALL), Vector2(BE, ZHALL), Vector2(BE, ZDOOR),
		Vector2(21, ZDOOR), Vector2(21, ZN), Vector2(XE, ZN), Vector2(XE, ZEND), Vector2(XW, ZEND), Vector2(XW, ZN), Vector2(-22, ZN)])
	P.zone(outline, -0.5, 26.0, "Tower City Center, the Skylight Concourse (%s section 2; data/downtown/interiors.json). VERIFIED: three public levels; the fountain and Skylight Park removed early 2026 and the floor levelled; the tenants and unit numbers on the owner's directory read 2026-12-05 (plain text; units with no tenant shown vacant); the look from dated photos: giant cream columns with gold bands, white arches, a coffered vault glazed along its crown, a lunette in every bay, the arched glass wall to the north, the double curved stair round a green marble platform, picket railings with gold lattice panels, lantern pendants, escalators flanked by stairs. APPROXIMATE: every size and height; where each unit sits; colours; the levels: the game's ground is flat, so the concourse floor (the real Level 1, about 9.5 m below Prospect Avenue) is at street height here and the two galleries are above it; the street doors lead straight onto the concourse floor. NO REFERENCE: the south end wall's glazing, the inside of the shops, the floor after the 2026 works (owner's renderings only). Not built: Station Court and the RTA station (under Prospect Avenue), The Eatery beyond the south bay, the walkways to the arena, the hotels, the casino and the office towers, the December snow shows. Seasonal (28 Nov to 31 Dec 2026, verified dates): the 10.7 m holiday tree (height verified; its place on the round platform and its look approximate, from photos of 2020 and undated) and a lit garland on the Level 2 railing (approximate)." % RESEARCH, true)
	P.entrance("Tower City Center, Prospect Avenue west door", Vector2(-18.0, ZDOOR), Vector2(0, -1), 1.6, 3.0, "")
	P.entrance("Tower City Center, Prospect Avenue east door", Vector2(17.2, ZDOOR), Vector2(0, -1), 1.6, 3.0, "")
	P.entrance("Tower City Center, Huron Road west door", Vector2(-14.4, ZEND), Vector2(0, 1), 1.6, 3.0, "")
	P.entrance("Tower City Center, Huron Road east door", Vector2(11.4, ZEND), Vector2(0, 1), 1.6, 3.0, "")


## A street doorway in a wall: bronze frame, glass side lights, the doors themselves held open (no leaves drawn).
## p: the door's centre on the wall line; inward: the unit direction into the building.
func _street_door(p: Vector2, inward: Vector2, w: float, h: float) -> void:
	var side := Vector2(-inward.y, inward.x)
	var a := p - side * 6.0
	var b := p + side * 6.0
	var at: Transform3D = Kit.on_wall(a, b, 6.0, 0.0, p + inward)
	K.box(at, Vector3(-w / 2, 0, -0.1), Vector3(-w / 2 + 0.12, h, 0.1), BRONZE)
	K.box(at, Vector3(w / 2 - 0.12, 0, -0.1), Vector3(w / 2, h, 0.1), BRONZE)
	K.box(at, Vector3(-w / 2, h - 0.5, -0.1), Vector3(w / 2, h, 0.1), BRONZE)
	K.box(at, Vector3(-0.25, h - 0.4, 0.1), Vector3(0.25, h - 0.12, 0.13), 0xf2f2ee, 1.0, 1.9)
	K.text(at, Vector3(0, h - 0.26, 0.135), "EXIT", 0.13, Color(0.85, 0.1, 0.08))


## A flat round light in a soffit at height y (facing down).
func _downlight(x: float, y: float, z: float) -> void:
	var c := Vector3(x, y - 0.012, z)
	var r := 0.32
	Q(c + Vector3(-r, 0, -r), c + Vector3(r, 0, -r), c + Vector3(r, 0, r), c + Vector3(-r, 0, r), 0xfff2d2, Vector3.DOWN, 1.95)


## A black bowl planter with a round shrub.
func _planter(p: Vector3) -> void:
	K.k.add_cyl(p, p + Vector3(0, 0.75, 0), 0.38, 0.62, 0x1e1e20, 10)
	K.k.add_sphere(p + Vector3(0, 1.2, 0), 0.62, 0x3f6a3c, 0.0, 0.0, 8, 5, Vector3(1.0, 0.85, 1.0))
	CBOX(p + Vector3(-0.5, 0, -0.5), p + Vector3(0.5, 1.6, 0.5))


# --- the way in from Public Square: the Terminal Tower's base ----------------------------------------------------------

## The portico hall behind the five arches, the lobby round the tower's elevator core and Tower Court under its
## round skylight, all on one floor at y = 0 (the real Level 2), with a door on West Prospect Avenue at the south
## end (the real one is on Level 3: owner's Tower Court Level 3 map). Laid out from the owner's Level 2 map and
## the OSM building parts: approximate. Finishes: the concourse's marble and bronze; ceilings and heights: no
## reference. Tower Court's real floor is open to Level 1 in the middle (escalators down to the station): here
## the floor is whole, with a round band under the skylight where the void is.
func _tower() -> void:
	var ZP := -26.8                 # the hall's north wall, just inside the exterior's centre block (its walls: b = 27.0..28.9)
	var ZPD := -28.0                # the middle of the doorway through that block (the exterior's bronze doors: b = 28.85..29.08)
	var ZL := -15.6                 # portico hall / tower shaft
	var ZC := 15.3                  # shaft / Tower Court
	var ZT := 48.3                  # Tower Court's Prospect Avenue wall (the exterior's wall is at b = -48.5)
	var HP := 7.0                   # portico hall ceiling
	var HL := 4.6                   # lobby ceiling
	var HC := 11.5                  # Tower Court ceiling
	var DOME := Vector2(-1.3, 26.6)   # under the exterior's glass dome (terminal_tower.gd: a -1.3, b -26.6, radius 8.8)
	var DR := 8.8
	# floors
	_marble(-10.5, ZP, 10.5, ZL, 0.0, 1.75, 1.85, 0.0, ZP)
	_marble(-11.0, ZL, 11.0, ZC, 0.0, 1.75, 1.85, 0.0, ZP)
	_marble(-14.2, ZC, 14.4, ZT, 0.0, 1.75, 1.85, 0.0, ZP)
	var ringo := _circle(DOME, DR, 32)
	var ringi := _circle(DOME, DR - 0.45, 32)
	for i in 32:
		var j := (i + 1) % 32
		Q(Vector3(ringo[i].x, 0.012, ringo[i].y), Vector3(ringo[j].x, 0.012, ringo[j].y), Vector3(ringi[j].x, 0.012, ringi[j].y), Vector3(ringi[i].x, 0.012, ringi[i].y), BAND_GREY, Vector3.UP)
	var med := _circle(DOME, 2.2, 16)
	for i in 16:
		var j := (i + 1) % 16
		T(Vector3(DOME.x, 0.012, DOME.y), Vector3(med[i].x, 0.012, med[i].y), Vector3(med[j].x, 0.012, med[j].y), BAND_MAROON if i % 2 == 0 else BAND_GREY, Vector3.UP)
	# ---- the portico hall ----
	K.wall(Vector2(-10.5, ZP), Vector2(10.5, ZP), 0.0, HP, WALL, [Kit.opening(10.5, 4.0, 0.0, 3.2)])
	_street_door(Vector2(0, ZP), Vector2(0, 1), 4.0, 3.2)
	# the doorway through the exterior's centre block (2.3 m deep): floor, sides and soffit (drawn only; the
	# entrance's apron is the floor that is walked)
	Q(Vector3(-2.0, 0.012, -29.1), Vector3(2.0, 0.012, -29.1), Vector3(2.0, 0.012, ZP), Vector3(-2.0, 0.012, ZP), MARBLE, Vector3.UP, 0.0, 4.07)
	Q(Vector3(-2.0, 3.2, -29.1), Vector3(2.0, 3.2, -29.1), Vector3(2.0, 3.2, ZP), Vector3(-2.0, 3.2, ZP), BRONZE, Vector3.DOWN)
	for sx: float in [-1.0, 1.0]:
		Q(Vector3(sx * 2.0, 0, -29.1), Vector3(sx * 2.0, 0, ZP), Vector3(sx * 2.0, 3.2, ZP), Vector3(sx * 2.0, 3.2, -29.1), WALL, Vector3(-sx, 0, 0))
		CQ(Vector3(sx * 2.0, 0, -29.1), Vector3(sx * 2.0, 0, ZP), Vector3(sx * 2.0, 3.2, ZP), Vector3(sx * 2.0, 3.2, -29.1))
	var north: Transform3D = Kit.on_wall(Vector2(-10.5, ZP), Vector2(10.5, ZP), 10.5, 0.0, Vector2(0, -20))
	for dx: float in [-7.0, 7.0]:          # the next arch each side: shut bronze doors
		K.box(north, Vector3(dx - 2.1, 0, 0), Vector3(dx + 2.1, 3.2, 0.06), 0x9a7a3c)
		for k in 3:
			K.box(north, Vector3(dx - 1.08 + k * 1.05, 0, 0.06), Vector3(dx - 1.02 + k * 1.05, 3.2, 0.08), 0x4a3c20)
	for dx: float in [-7.0, 0.0, 7.0]:     # the arches' glazing above the doors (dark bronze grilles over glass)
		K.box(north, Vector3(dx - 2.2, 3.5, 0), Vector3(dx + 2.2, 6.6, 0.04), 0x3f3d36)
		for k in 3:
			K.box(north, Vector3(dx - 1.21 + k * 1.15, 3.5, 0.04), Vector3(dx - 1.09 + k * 1.15, 6.6, 0.07), 0x5c4a28)
		K.box(north, Vector3(dx - 2.2, 5.0, 0.04), Vector3(dx + 2.2, 5.1, 0.07), 0x5c4a28)
	# west wall: 231 Gateway Newstands, 229 parcel drop box and bank machine; east wall: 232 Portico Shoe Shine
	_fronts(Vector2(-10.5, ZL), Vector2(-10.5, ZP), 0.0, HP, Vector2(3, 0), [
		[5.0, {"kind": "blank"}],
		[0.0, {"kind": "shop", "name": "Gateway Newstands", "seed": 6}]])
	var wst: Transform3D = Kit.on_wall(Vector2(-10.5, ZL), Vector2(-10.5, ZP), 2.5, 0.0, Vector2(0, -21))
	K.box(wst, Vector3(-1.6, 0, 0), Vector3(-0.7, 1.35, 0.6), 0x2c4a7a, 1.0, 0.0, true)
	K.text(wst, Vector3(-1.15, 1.05, 0.605), "Parcel drop", 0.07, Color(0.95, 0.95, 0.95))
	K.box(wst, Vector3(0.5, 0, 0), Vector3(1.3, 1.9, 0.5), 0x3c4046, 1.0, 0.0, true)
	K.box(wst, Vector3(0.6, 1.0, 0.5), Vector3(1.2, 1.45, 0.51), 0x8fb4c8, 1.0, 1.4)
	K.text(wst, Vector3(0.9, 1.7, 0.505), "ATM", 0.1, Color(0.95, 0.95, 0.95))
	_fronts(Vector2(10.5, ZP), Vector2(10.5, ZL), 0.0, HP, Vector2(-3, 0), [
		[5.4, {"kind": "blank"}],
		[0.0, {"kind": "shop", "name": "Portico Shoe Shine", "seed": 1}]])
	K.ceiling(Parts.rect(-10.5, ZP, 10.5, ZL), HP, "plain", 0xe4ddce)
	# the wall between the portico hall and the lobby: two openings, one each side of the core
	K.wall(Vector2(-10.5, ZL), Vector2(10.5, ZL), 0.0, HP, WALL, [[0.3, 5.3, 0.0, 4.0], [15.7, 20.7, 0.0, 4.0]])
	# 228 United States Postal Service: in the middle of that wall (owner's map: under the portico doors)
	var usps: Transform3D = Kit.on_wall(Vector2(-10.5, ZL), Vector2(10.5, ZL), 10.5, 0.0, Vector2(0, -22))
	K.box(usps, Vector3(-4.3, 2.9, 0), Vector3(4.3, 3.6, 0.08), SIGNBAND)
	K.text(usps, Vector3(0, 3.25, 0.085), "United States Postal Service", 0.26, Color("#e9d9a8"))
	K.box(usps, Vector3(-4.2, 0, 0), Vector3(4.2, 2.9, 0.05), BRONZE)
	for k in 4:
		K.box(usps, Vector3(-4.1 + k * 2.08, 0.25, 0.05), Vector3(-4.1 + k * 2.08 + 1.96, 2.8, 0.06), 0xcbd8de if k != 1 else 0x27303a, 1.0, 1.25 if k != 1 else 0.0)
	# ---- the lobby round the elevator core ----
	K.wall(Vector2(-11, ZL), Vector2(-11, ZC), 0.0, HL, WALL)
	_fronts(Vector2(11, ZL), Vector2(11, ZC), 0.0, HL, Vector2(-3, 0), [
		[8.0, {"kind": "blank"}],
		[13.0, {"kind": "shop", "name": "Darlafoxx", "seed": 7, "oh": 3.4}],
		[0.0, {"kind": "blank"}]])
	K.wall(Vector2(-11, ZL), Vector2(-10.5, ZL), 0.0, HL, WALL)
	K.wall(Vector2(10.5, ZL), Vector2(11, ZL), 0.0, HL, WALL)
	K.ceiling(Parts.rect(-11, ZL, 11, ZC), HL, "plain", 0xe4ddce)
	# the core: a marble block with the tower's elevator doors (shut; the tower's upper floors are not built)
	var c0 := Vector2(-5.2, -11.0)
	var c1 := Vector2(5.2, 11.0)
	K.wall(Vector2(c0.x, c0.y), Vector2(c1.x, c0.y), 0.0, HL, WALL)
	K.wall(Vector2(c1.x, c0.y), Vector2(c1.x, c1.y), 0.0, HL, WALL)
	K.wall(Vector2(c1.x, c1.y), Vector2(c0.x, c1.y), 0.0, HL, WALL)
	K.wall(Vector2(c0.x, c1.y), Vector2(c0.x, c0.y), 0.0, HL, WALL)
	for sd in [[Vector2(c1.x, c0.y), Vector2(c1.x, c1.y), Vector2(9, 0)], [Vector2(c0.x, c1.y), Vector2(c0.x, c0.y), Vector2(-9, 0)]]:
		for k in 4:
			var ea: Transform3D = Kit.on_wall(sd[0], sd[1], 3.8 + k * 4.8, 0.0, sd[2])
			K.box(ea, Vector3(-0.8, 0, 0), Vector3(0.8, 2.35, 0.05), BRONZE)
			K.box(ea, Vector3(-0.62, 0.02, 0.05), Vector3(0.62, 2.2, 0.07), 0x8a7448)
			K.box(ea, Vector3(-0.008, 0.02, 0.07), Vector3(0.008, 2.2, 0.075), 0x3a2e1c)
			K.box(ea, Vector3(-0.3, 2.45, 0), Vector3(0.3, 2.62, 0.03), 0x1c1c1e)
	# 233 Milk + Honey and the bank machines 234, 235: on the core's south face, towards Tower Court
	var cs: Transform3D = Kit.on_wall(Vector2(c1.x, c1.y), Vector2(c0.x, c1.y), 5.2, 0.0, Vector2(0, 20))
	K.box(cs, Vector3(-2.6, 2.6, 0), Vector3(2.6, 3.2, 0.08), SIGNBAND)
	K.text(cs, Vector3(0, 2.9, 0.085), "Milk + Honey", 0.26, Color("#e9d9a8"))
	K.box(cs, Vector3(-2.5, 0, 0), Vector3(2.5, 1.1, 0.7), 0x5a3c26, 1.0, 0.0, true)
	K.box(cs, Vector3(-2.6, 1.1, 0), Vector3(2.6, 1.16, 0.78), 0xe9e2d2)
	K.box(cs, Vector3(-2.5, 1.16, 0), Vector3(2.5, 2.6, 0.04), 0xd9c9aa)
	for dx: float in [-4.1, 4.1]:
		K.box(cs, Vector3(dx - 0.4, 0, 0), Vector3(dx + 0.4, 1.9, 0.5), 0x3c4046, 1.0, 0.0, true)
		K.box(cs, Vector3(dx - 0.3, 1.0, 0.5), Vector3(dx + 0.3, 1.45, 0.51), 0x8fb4c8, 1.0, 1.4)
		K.text(cs, Vector3(dx, 1.7, 0.505), "ATM", 0.1, Color(0.95, 0.95, 0.95))
	# ---- Tower Court ----
	K.wall(Vector2(-11, ZC), Vector2(-14.2, ZC), 0.0, HC, WALL)
	K.wall(Vector2(11, ZC), Vector2(14.4, ZC), 0.0, HC, WALL)
	K.wall(Vector2(-11, ZC), Vector2(11, ZC), HL, HC, WALL)
	K.wall(Vector2(-14.2, ZC), Vector2(-14.2, ZT), 0.0, HC, WALL)
	K.wall(Vector2(14.4, ZT), Vector2(14.4, ZC), 0.0, HC, WALL)
	K.wall(Vector2(-14.2, ZT), Vector2(14.4, ZT), 0.0, HC, WALL, [Kit.opening(14.2, 3.2, 0.0, 3.0)])
	_street_door(Vector2(0, ZT), Vector2(0, -1), 3.2, 3.0)
	# "CASINO ENTRANCE" on the east side (the casino is east of Tower Court on the owner's maps): shut doors, not built
	var ce: Transform3D = Kit.on_wall(Vector2(14.4, ZT), Vector2(14.4, ZC), 16.5, 0.0, Vector2(0, 30))
	K.box(ce, Vector3(-2.2, 2.6, 0), Vector3(2.2, 3.2, 0.06), 0x1c1c1e)
	K.text(ce, Vector3(0, 2.9, 0.065), "CASINO ENTRANCE", 0.26, Color(0.96, 0.95, 0.92))
	K.box(ce, Vector3(-1.9, 0, 0), Vector3(1.9, 2.6, 0.04), BRONZE)
	K.box(ce, Vector3(-1.8, 0.05, 0.04), Vector3(-0.03, 2.5, 0.05), DARKGLASS)
	K.box(ce, Vector3(0.03, 0.05, 0.04), Vector3(1.8, 2.5, 0.05), DARKGLASS)
	# square marble piers on brown granite bases along both sides (photos of 2018 and 2022)
	for z: float in [20.0, 27.5, 35.0, 42.5]:
		for x: float in [-11.4, 11.6]:
			B(x - 0.6, 0.0, z - 0.6, x + 0.6, HC, z + 0.6, CREAM, true)
			B(x - 0.66, 0.0, z - 0.66, x + 0.66, 1.3, z + 0.66, GRANITE)
			B(x - 0.66, HC - 0.5, z - 0.66, x + 0.66, HC, z + 0.66, ARCH)
	# the ceiling round the skylight, and the skylight: a round glass dome with radial ribs (photo of 2019)
	var sq := DR + 0.2
	K.ceiling(Parts.rect(-14.2, ZC, 14.4, DOME.y - sq), HC, "plain", COFFER)
	K.ceiling(Parts.rect(-14.2, DOME.y + sq, 14.4, ZT), HC, "plain", COFFER)
	K.ceiling(Parts.rect(-14.2, DOME.y - sq, DOME.x - sq, DOME.y + sq), HC, "plain", COFFER)
	K.ceiling(Parts.rect(DOME.x + sq, DOME.y - sq, 14.4, DOME.y + sq), HC, "plain", COFFER)
	var NR := 32
	var apex := Vector3(DOME.x, HC + 3.2, DOME.y)
	for i in NR:
		var a0 := TAU * i / NR
		var a1 := TAU * (i + 1) / NR
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var o := Vector3(DOME.x, HC, DOME.y)
		# the square's corners round the circle (ceiling), the drum, the glass
		var e0 := o + d0 * (sq / maxf(absf(d0.x), absf(d0.z)))
		var e1 := o + d1 * (sq / maxf(absf(d1.x), absf(d1.z)))
		Q(o + d0 * DR, o + d1 * DR, e1, e0, COFFER, Vector3.DOWN)
		Q(o + d0 * DR, o + d1 * DR, o + d1 * DR + Vector3(0, 0.8, 0), o + d0 * DR + Vector3(0, 0.8, 0), ARCH, -(d0 + d1).normalized())
		var m0 := o + d0 * DR + Vector3(0, 0.8, 0)
		var m1 := o + d1 * DR + Vector3(0, 0.8, 0)
		var k0 := o + d0 * DR * 0.5 + Vector3(0, 2.4, 0)
		var k1 := o + d1 * DR * 0.5 + Vector3(0, 2.4, 0)
		K.g.add_quad(m0, m1, k1, k0, Kit.GLASS, 0.0, 0.0, Vector3.DOWN)
		K.g.add_tri(k0, k1, apex, Kit.GLASS, 0.0, 0.0, Vector3.DOWN)
		var sd := Vector3(-d0.z, 0, d0.x) * 0.04
		Q(m0 - sd - Vector3(0, 0.03, 0), m0 + sd - Vector3(0, 0.03, 0), k0 + sd - Vector3(0, 0.03, 0), k0 - sd - Vector3(0, 0.03, 0), 0x3a3c40, Vector3.DOWN)
		Q(k0 - sd - Vector3(0, 0.03, 0), k0 + sd - Vector3(0, 0.03, 0), apex + sd * 0.3 - Vector3(0, 0.03, 0), apex - sd * 0.3 - Vector3(0, 0.03, 0), 0x3a3c40, Vector3.DOWN)
		Q(k0 - Vector3(0, 0.03, 0), k1 - Vector3(0, 0.03, 0), k1 * 0.985 + apex * 0.015 - Vector3(0, 0.03, 0), k0 * 0.985 + apex * 0.015 - Vector3(0, 0.03, 0), 0x3a3c40, Vector3.DOWN)
	# lights: bowl pendants (research: "bowl pendants in the corridors"), drawn only
	var bowls_p: Array = []
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-24.0, -18.5]:
			bowls_p.append(Transform3D(Basis(), Vector3(x, HP, z)))
	_mm_node("TC_bowl_portico", _mesh_bowl(2.6), bowls_p)
	var bowls_c: Array = []
	for z: float in [20.0, 35.0, 42.5]:
		for x: float in [-7.5, 7.5]:
			if z != 20.0 or true:
				bowls_c.append(Transform3D(Basis(), Vector3(x * (1.25 if z > 30.0 else 1.0), HC, z if z != 35.0 else 39.0)))
	_mm_node("TC_bowl_court", _mesh_bowl(5.0), bowls_c)
	for z: float in [-12.5, -6.0, 0.0, 6.0, 12.5]:
		for x: float in [-8.1, 8.1]:
			_downlight(x, HL, z)
	for x: float in [-3.0, 3.0]:
		_downlight(x, HL, -13.3)
		_downlight(x, HL, 13.2)
	K.place("bench", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-13.6, 0, 31.0)))
	K.place("bench", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(13.8, 0, 38.5)))
	K.place("bin", Transform3D(Basis(), Vector3(-9.9, 0, -16.2)))
	K.place("bin", Transform3D(Basis(), Vector3(9.4, 0, 47.5)))
	# zones and entrances
	P.zone(Parts.rect(-14.2, ZC, 14.4, ZT), -0.5, HC + 4.0, "Tower City Center, Tower Court (%s section 2). VERIFIED: a court under a round glass skylight with radial ribs (photo of 2019), square marble piers on brown granite bases, a door on West Prospect Avenue (owner's Level 3 map), the casino to the east. APPROXIMATE: its size (the OSM building part, 29 by 33 m) and the skylight's (17.6 m across); it is built on one floor at street height: the real court is three levels round a void with escalators down to the station, and its Prospect door is one level above the portico. NO REFERENCE: the ceiling height, the walls. Not built: the escalators, Station Court and the RTA station (they are under Prospect Avenue), the casino." % RESEARCH, false)
	P.zone(Parts.rect(-11.0, ZL, 11.0, ZC), -0.5, HL + 0.4, "Terminal Tower, the lobby round the elevator core (%s section 2). APPROXIMATE: laid out from the owner's Level 2 map (the tower's elevators in the middle, a passage each side); tenants in plain text from the owner's directory read 2026-12-05 (Darlafoxx 226, Milk + Honey 233, bank machines 234 and 235): verified names, approximate places. NO REFERENCE: finishes and ceiling height. The elevators are shut: the tower's upper floors are not built." % RESEARCH, false)
	P.zone(Parts.rect(-10.5, ZP, 10.5, ZL), -0.5, HP + 0.4, "Tower City Center, the portico hall behind the Public Square arches (%s section 2). VERIFIED: the Public Square entrance through the arched portico; tenants from the owner's directory read 2026-12-05 in plain text (United States Postal Service 228, parcel drop box and bank machine 229, Gateway Newstands 231, Portico Shoe Shine 232). APPROXIMATE: the hall's size and where each unit sits (owner's Level 2 map). NO REFERENCE: its ceiling and finishes (no interior photo of the portico was opened)." % RESEARCH, false)
	P.entrance("Tower City Center, Public Square portico", Vector2(0, ZPD), Vector2(0, -1), 2.0, 3.2, "")
	P.entrance("Tower City Center, Tower Court door on Prospect Avenue", Vector2(0, ZT), Vector2(0, 1), 1.6, 3.0, "")


# --- seasonal: the holiday tree and the gallery garland (node Season_tower_city_tree) ---------------------------------
# Sources and labels: research/downtown-2026-12-05-holiday.md section 5; build note
# research/downtown-2026-12-05-seasons-build-interiors.md. Everything here goes into one PropKit (local metres, the
# chunk's frame), meshed with the kit's material: no collision from the mesh (collide off), ready-made shapes instead.

const SEASON := "tower_city_tree"
const TREE_H := 10.7             # 35 ft (verified), platform top to the starburst's tip
const TREE_R := 2.25             # radius of the lowest branches (4.5 m across; the platform top is 7.2 m)
const S_GREEN := 0x1d4a2b        # dark green artificial tree (approximate)
const S_GREEN2 := 0x163d24
const S_UNDER := 0x0f2c1a
const S_GARLAND := 0x24552f
const S_GARLAND2 := 0x1c4726
const S_TRUNK := 0x3a2a1c
const S_STAND := 0x2a2a2c
const S_LIGHT := 0xffe2a8        # warm white points, glow 2.0
const S_GOLD := 0xd2a63c
const S_SILVER := 0xdfe3e6
const S_RED := 0xb3202a
const S_RED2 := 0x8f1820
const S_RIBBON := 0xf4f1ea
const S_STAR := 0xeef2f6


## The seasonal things: [PropKit, [[Shape3D, Transform3D], ...]].
func _seasonal() -> Array:
	var k := PropKit.new()
	k.collide = false
	var shapes: Array = []
	# The tree on the round platform. The green cone ends 0.85 m under the full height; the starburst makes it up.
	var apex := TREE_H - 0.85
	s_tree(k, TREE_SPOT, apex, TREE_R, 0.7, 11, 16, 640, 0.055, [[S_GOLD, 0.15], [S_SILVER, 0.13], [S_RED, 0.14]], 150, 11)
	var star := TREE_SPOT + Vector3.UP * (apex + 0.1)
	k.add_sphere(star, 0.13, S_SILVER, 0.0, 1.0, 6, 4)
	s_spikes(k, star, 20, 0.4, 0.75, 0.045, [S_STAR], 1.9, false, 5)
	for c in [[TREE_R, 3.5, 1.2 + 1.75], [1.4, 3.5, 4.7 + 1.75], [0.7, 3.0, 8.2 + 1.5]]:
		var cyl := CylinderShape3D.new()
		cyl.radius = c[0]
		cyl.height = c[1]
		shapes.append([cyl, Transform3D(Basis(), Vector3(TREE_SPOT.x, c[2], TREE_SPOT.z))])
	# Oversized red gift boxes with white ribbon on the platform, round the tree's foot (most on the atrium's side).
	# [angle (degrees, 90 = south), distance from the centre, size, turn]
	for g in [[38.0, 2.8, Vector3(0.95, 0.85, 0.95), 0.5], [74.0, 2.9, Vector3(0.7, 0.55, 0.7), 0.1], [108.0, 2.75, Vector3(1.1, 0.95, 1.0), -0.35],
			[146.0, 2.9, Vector3(0.8, 0.7, 0.8), 0.7], [197.0, 2.85, Vector3(0.9, 0.6, 0.9), 0.2], [333.0, 2.85, Vector3(0.85, 0.9, 0.75), -0.6]]:
		var a := deg_to_rad(g[0])
		var c := TREE_SPOT + Vector3(cos(a), 0, sin(a)) * float(g[1])
		var sz: Vector3 = g[2]
		s_gift(k, c, sz, g[3], S_RED, S_RIBBON)
		var bx := BoxShape3D.new()
		bx.size = sz
		shapes.append([bx, Transform3D(Basis(Vector3.UP, g[3]), c + Vector3.UP * sz.y * 0.5)])
	# A lit green garland in swags along the Level 2 railing, on the side of the void (the rails stand 0.12 m in
	# from the gallery edges: see _edge). No collision.
	var y := Y2 + 1.04
	var off := 0.12 - 0.13
	for r in [[Vector3(G2W - off, y, ZN), Vector3(G2W - off, y, ZS), Vector3(1, 0, 0)],
			[Vector3(G2E + off, y, ZN), Vector3(G2E + off, y, ZS), Vector3(-1, 0, 0)],
			[Vector3(G2W, y, ZN - off), Vector3(STAIR_C.x - 1.25, y, ZN - off), Vector3(0, 0, 1)],
			[Vector3(STAIR_C.x + 1.25, y, ZN - off), Vector3(G2E, y, ZN - off), Vector3(0, 0, 1)],
			[Vector3(G2W, y, ZS + off), Vector3(-4.98, y, ZS + off), Vector3(0, 0, -1)],
			[Vector3(1.98, y, ZS + off), Vector3(G2E, y, ZS + off), Vector3(0, 0, -1)]]:
		s_garland(k, s_run(r[0], r[1], r[2], 2.5), 0.3, 0.1, 4, 5, 7, 0.05, true, 0.0)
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
		push_error("tower_city: cannot save the seasonal node into " + path)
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


## A gift box standing on c (the middle of its foot), turned by yaw: a box with a ribbon round it both ways and a bow.
func s_gift(k, c: Vector3, sz: Vector3, yaw: float, col, ribbon) -> void:
	var b := Basis(Vector3.UP, yaw)
	var mid := c + Vector3.UP * sz.y * 0.5
	k.add_box(mid, sz * 0.5, col, b, 0.0, 1.0)
	k.add_box(mid, Vector3(sz.x * 0.09, sz.y * 0.5 + 0.012, sz.z * 0.5 + 0.012), ribbon, b, 0.0, 1.0)
	k.add_box(mid, Vector3(sz.x * 0.5 + 0.012, sz.y * 0.5 + 0.012, sz.z * 0.09), ribbon, b, 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		k.add_box(c + Vector3.UP * (sz.y + 0.09) + b * Vector3(s * sz.x * 0.15, 0, 0), Vector3(sz.x * 0.15, 0.035, sz.z * 0.08), ribbon,
			b * Basis(Vector3.BACK, s * 0.55), 0.0, 1.0)
