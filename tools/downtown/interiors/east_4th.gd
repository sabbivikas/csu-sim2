extends SceneTree
## Bake the two walk-in restaurant interiors on East 4th Street, downtown Cleveland:
##   in_DT_butcher_brewer   Butcher and the Brewer, 2043 East 4th Street (east side)
##   in_DT_cordelia         Cordelia, 2058 East 4th Street (west side)
##     godot --headless --path . --script res://tools/downtown/interiors/east_4th.gd
## Writes world/chunks/in_DT_butcher_brewer.scn, world/chunks/in_DT_cordelia.scn and the manifest part
## world/manifest_parts/dt_in_east_4th.json (kind "interior": streamed by scripts/world/streamer.gd, walked into
## through scripts/world/interiors.gd). Run tools/bake_collision.gd after it, as for every interior bake.
## Places to walk into only: no jobs, no shift spots.
##
## Sources: research/downtown-2026-12-05-interiors.md and data/downtown/interiors.json (figures labelled verified /
## approximate / no_reference there); the reference photos in private/downtown/photos/interiors/ were looked at and
## are NOT used as textures: everything here is kit boxes, flat colours and the kit's procedural finishes.
## Plain text only: no logos, no real people's names, no menu text from the real menus (beer styles and dishes are
## generic words). Framed pictures and screens are plain panels.
##
## Each room is built in a local frame: origin at the street door on the building line, +x along the street,
## +z into the building, floor at y 0.
##   Butcher and the Brewer: +x north (towards Euclid), +z east.   Cordelia: +x south (towards Prospect), +z west.
##
## What is verified / approximate / no reference is said beside each part below and in each zone's text.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const RESEARCH := "research/downtown-2026-12-05-interiors.md"
const PART := "res://world/manifest_parts/dt_in_east_4th.json"

const BLACK := 0x1c1c1e
const IRON := 0x1d1d1d
const STEEL := 0xb8babc
const WHITE_TILE := 0xeeeeea
const TILE_FIN := 9.22            # the kit's block coursing as wall tile (running bond)

var P                             # Parts (frame, zones, entrances) of the room being built
var K                             # its Kit
var _props := {}                  # name -> ArrayMesh (stools and chairs: MultiMesh copies)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var views := {}
	var entries := [_butcher(views), _cordelia(views)]
	var f := FileAccess.open(PART, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"about": "Downtown restaurant interiors on East 4th Street (tools/downtown/interiors/east_4th.gd): places to walk into, no jobs. views: chunk id -> cameras [x, y, z, target x, y, z] for tours and screenshots. hours_proposed: entries for data/hours.json \"places\" under the keys the entrances carry (this tool does not write data/hours.json; until the entries exist the doors count as open).",
		"chunks": entries, "views": views,
		"hours_proposed": {
			"dt_cordelia": {"name": "Cordelia", "kind": "dining", "where": "2058 East 4th Street", "status": "verified",
				"quote": "Tue to Sat 4pm to 10pm, Sun brunch 11am to 3pm, closed Monday (own site, read 2026-12-05)",
				"week": {"mon": "closed", "tue-sat": "16:00-22:00", "sun": "11:00-15:00"}},
			"dt_butcher_brewer": {"name": "Butcher and the Brewer", "kind": "dining", "where": "2043 East 4th Street", "status": "approximate",
				"quote": "hours not verified: OSM gives Tue to Thu 4pm to 10pm, Fri and Sat 4pm to midnight; the restaurant's own page shows another line beside template text",
				"week": {"daily": "11:00-23:00"},
				"notes": "Not verified. Ordinary restaurant hours as an approximate rule until a source is found."}}}, "\t"))
	f.close()
	print("east_4th interiors: %d chunks in %d ms" % [entries.size(), Time.get_ticks_msec() - t0])
	quit()


# --- small builders (local room coordinates) ------------------------------------------------------------------------

## A box that is only looked at: never solid (lamps, trim, things on shelves, anything overhead).
func B(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col, fin := 1.0, glow := 0.0) -> void:
	var was: bool = K.k.collide
	K.k.collide = false
	K.box(Transform3D(), Vector3(minf(x0, x1), y0, minf(z0, z1)), Vector3(maxf(x0, x1), y1, maxf(z0, z1)), col, fin, glow, false)
	K.k.collide = was


## A solid box (counters, tables, columns, platforms).
func BX(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col, fin := 1.0, glow := 0.0) -> void:
	K.box(Transform3D(), Vector3(minf(x0, x1), y0, minf(z0, z1)), Vector3(maxf(x0, x1), y1, maxf(z0, z1)), col, fin, glow, true)


## A cylinder (round things; also the only way to draw something tilted). Solid only if asked.
func R(a: Vector3, b: Vector3, r0: float, r1: float, col, sides := 8, glow := 0.0, solid := false, caps := true) -> void:
	var was: bool = K.k.collide
	K.k.collide = solid
	K.k.add_cyl(a, b, r0, r1, col, sides, glow, 1.0, caps)
	K.k.collide = was


## A flat patch on the floor (a tile inset, a border line): drawn only, y a few mm up.
func F(x0: float, z0: float, x1: float, z1: float, y: float, col, fin := 1.0) -> void:
	K.k.add_quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, 0.0, fin, Vector3.UP)


## A flat patch on a wall. face: "x+" (the wall plane x = w, seen from +x), "x-", "z+", "z-"; a0..a1 along the wall.
func WP(face: String, w: float, a0: float, a1: float, y0: float, y1: float, col, fin := 1.0, off := 0.006, glow := 0.0) -> void:
	var s := 1.0 if face.ends_with("+") else -1.0
	var q: Array
	var n: Vector3
	if face.begins_with("x"):
		n = Vector3(s, 0, 0)
		q = [Vector3(w + s * off, y0, a0), Vector3(w + s * off, y0, a1), Vector3(w + s * off, y1, a1), Vector3(w + s * off, y1, a0)]
	else:
		n = Vector3(0, 0, s)
		q = [Vector3(a0, y0, w + s * off), Vector3(a1, y0, w + s * off), Vector3(a1, y1, w + s * off), Vector3(a0, y1, w + s * off)]
	K.k.add_quad(q[0], q[1], q[2], q[3], col, glow, fin, n)


## Plain text at a point, facing the direction yaw turns +z to (0: into the building, PI: towards the street).
func T(x: float, y: float, z: float, yaw: float, s: String, h: float, col := Color(1, 1, 1)) -> void:
	K.text(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z)), Vector3.ZERO, s, h, col)


## An unseen wall for the player (window openings before the collision bake makes the glass solid, railings).
func _block(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
	var p := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
	K.faces.append_array(PackedVector3Array([p[0], p[1], p[2], p[0], p[2], p[3]]))


## A stool or chair mesh, built once (never solid: people sit on them), drawn as MultiMesh copies.
func _mesh(name: String, build: Callable) -> ArrayMesh:
	if not _props.has(name):
		var p := PropKit.new()
		p.collide = false
		build.call(p)
		var m: ArrayMesh = p.mesh(Kit.material())
		m.set_meta("kit_prop", name)
		_props[name] = m
	return _props[name]


## A copy of a seat at (x, z), floor height y, the sitter facing where yaw turns +z to.
func put(name: String, x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	if not K.multi.has(name):
		K.multi[name] = [_props[name], []]
	K.multi[name][1].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z)))


## A lamp on a cord from the ceiling (or whatever is at y_top): a cone or drum shade lit from inside.
func _pendant(x: float, z: float, y: float, y_top: float, shade, r := 0.14, h := 0.18, lit := 0xfff0c8) -> void:
	B(x - 0.006, x + 0.006, y + h, y_top, z - 0.006, z + 0.006, IRON)
	R(Vector3(x, y, z), Vector3(x, y + h, z), r, r * 0.35, shade, 8, 0.0, false, false)
	R(Vector3(x, y + 0.01, z), Vector3(x, y + 0.03, z), r * 0.8, r * 0.8, lit, 8, 1.9)


## An exposed round duct along x or z with ribs, under the ceiling (named for the furniture check: a duct may run on
## through a partition).
func _duct(a: Vector3, b: Vector3, r: float, col := 0xa9acae) -> void:
	R(a, b, r, r, col, 10, 0.0, false, true)
	var n := int(a.distance_to(b) / 1.5)
	var d := (b - a).normalized()
	for i in n:
		var p: Vector3 = a + d * (0.75 + i * 1.5)
		R(p - d * 0.02, p + d * 0.02, r + 0.015, r + 0.015, 0x8e9193, 10, 0.0, false, false)


## Ceiling beams (named for the furniture check: structure runs on over partitions).
func _structure(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col, fin := 1.0) -> void:
	B(x0, x1, y0, y1, z0, z1, col, fin)


# --- Butcher and the Brewer -----------------------------------------------------------------------------------------
# Local frame: +x north, +z east (into the building). The research frame's x is this z, its y is minus this x.
# Verified (architect's page and photos): the parts of the room and their order from the street: bar on the north
#   side, open kitchen beyond it, communal tables, brewhouse closing the view; the finishes named below.
# Approximate: every size. Frontage 11.6 m (OSM way 366390728); hall depth 36 m, ceiling 4.4 m, bar 15 m with about
#   22 stools, brewhouse platform 0.6 m (all judged from the photos by the research). Column rows: the research
#   judged them 2 m either side of the centre line; the photos show the north row behind the bar counter in the
#   back-bar line and the south row behind the high tables, so they are placed there (approximate either way).
# No reference: the true depth, the stair's place (a closed timber enclosure on the south wall stands for it), the
#   butcher shop and cocktail lounge (not modelled), the basement (not modelled: ground floor only).
# Footprint: OSM way 366390728 is 19.5 m deep; the hall's rear 16.5 m (z 19.5 to 36) lies under the OSM footprint
#   behind it (way 129436677, whose rear wing wraps behind 2043). The task's depth (36 m) is kept: see the build note.

func _butcher(views: Dictionary) -> Dictionary:
	const W2 := 5.55              # half the room's width (frontage 11.6 m less the shell)
	const ZF := 0.25              # the storefront wall, just inside the OSM shell
	const ZH := 30.0              # the hall's end: the brewhouse platform's front
	const ZB := 36.0              # the brewhouse's back wall
	const AX0 := -3.6             # the brewhouse alcove, x from .. to
	const AX1 := 4.0
	const H := 4.4                # ceiling (approximate)
	const NCX := 5.25             # north column row (engaged in the back-bar wall), centre x
	const SCX := -3.4             # south column row, centre x
	const COLS := [6.75, 12.25, 17.75, 23.25, 28.75]    # 5.5 m apart (approximate)
	const WALLC := 0xe6e0d2
	const WOOD := 0x5b3a29
	const GREEN := 0x3f8f3a
	const GREEN_FIN := 9.3
	P = Parts.new(Vector2(-1242.3, 371.0), atan2(0.9793, -0.2026))
	P.begin("Room")
	K = P.K
	var hall := Parts.rect(-W2, ZF, W2, ZH)
	var alcove := Parts.rect(AX0, ZH, AX1, ZB)
	var cen := Vector2(0, 15)
	K.flooring(hall, 0.0, "wood", 0x6b4a32, true, 0.42)        # reclaimed timber boards (photos)
	K.ceiling(hall, H, "plain", WALLC)
	K.ceiling(alcove, H, "plain", 0xdad6ca)

	# Storefront (photos): black steel-and-glass window walls between piers, a double door at the centre. The real
	# door stands in a recessed bay: not modelled (the door is on the building line here).
	var fa := Vector2(-W2, ZF)
	var fb := Vector2(W2, ZF)
	K.wall(fa, fb, 0.0, H, 0xd9d3c6, [Kit.opening(W2, 1.8, 0.0, 2.5), Kit.opening(W2, 1.8, 2.62, 0.88),
		Kit.opening(W2 + 3.3, 3.9, 0.35, 3.15), Kit.opening(W2 - 3.3, 3.9, 0.35, 3.15)])
	K.door(Kit.on_wall(fa, fb, W2, 0.0, cen), {"w": 1.8, "h": 2.5, "double": true, "glass_door": true, "open": 90, "frame": BLACK, "leaf": BLACK})
	K.window(Kit.on_wall(fa, fb, W2, 0.0, cen), 1.8, {"sill": 2.62, "h": 0.88, "mullions": 1, "frame": BLACK, "reveal": BLACK, "ledge": false})
	for sx: float in [-3.3, 3.3]:
		K.window(Kit.on_wall(fa, fb, W2 + sx, 0.0, cen), 3.9, {"sill": 0.35, "h": 3.15, "mullions": 3, "transom": 2.25, "frame": BLACK, "reveal": BLACK, "ledge": false})
		_block(Vector2(sx - 1.95, ZF), Vector2(sx + 1.95, ZF), 0.3, 3.5)
	# The name, plain text on a dark grey panel over the door (the street sign's colours: photos).
	B(-1.7, 1.7, 3.62, 4.08, ZF, ZF + 0.04, 0x4b4a48)
	T(0.0, 3.85, ZF + 0.05, 0.0, "BUTCHER AND THE BREWER", 0.17, Color(0.91, 0.89, 0.81))
	K.exit_sign(Kit.on_wall(fa, fb, W2 + 1.125, 0.0, cen), {"y": 2.62})
	# Growler jugs on black steel shelves in the north window (photos: the shelf bays are left of the door from the street).
	for ux: float in [1.42, 2.66, 3.94, 5.18]:
		B(ux - 0.02, ux + 0.02, 0.0, 3.4, ZF + 0.07, ZF + 0.37, IRON)
	for i in 6:
		var sy := 0.55 + i * 0.5
		B(1.42, 5.18, sy, sy + 0.03, ZF + 0.07, ZF + 0.37, IRON)
		if i < 5:
			for j in 12:
				var jx := 1.62 + j * 0.305
				B(jx - 0.07, jx + 0.07, sy + 0.03, sy + 0.29, ZF + 0.15, ZF + 0.29, 0x5a3a22 if (i + j) % 4 != 0 else 0x6b4a2c)

	# Walls: cream plaster; white subway tile behind the bar and in the kitchen; green tile round the brewhouse.
	K.wall(Vector2(W2, ZF), Vector2(W2, ZH), 0.0, H, WALLC)
	K.wall(Vector2(-W2, ZH), Vector2(-W2, ZF), 0.0, H, WALLC)
	K.wall(Vector2(-W2, ZH), Vector2(AX0, ZH), 0.0, H, WALLC, [Kit.opening(0.95, 0.91, 0.0, 2.13)])
	K.door(Kit.on_wall(Vector2(-W2, ZH), Vector2(AX0, ZH), 0.95, 0.0, cen), {"leaf": 0x4a3424, "vision": false})   # back of house (no reference)
	K.wall(Vector2(AX1, ZH), Vector2(W2, ZH), 0.0, H, WHITE_TILE, [], true, TILE_FIN)
	K.wall(Vector2(AX0, ZH), Vector2(AX0, ZB), 0.0, H, GREEN, [], true, GREEN_FIN)
	K.wall(Vector2(AX1, ZH), Vector2(AX1, ZB), 0.0, H, GREEN, [], true, GREEN_FIN)
	K.wall(Vector2(AX0, ZB), Vector2(AX1, ZB), 0.0, H, GREEN, [], true, GREEN_FIN)
	WP("x-", W2, 4.0, 19.3, 0.9, 2.78, WHITE_TILE, TILE_FIN)
	WP("x-", W2, 19.3, ZH, 0.0, 2.3, WHITE_TILE, TILE_FIN)

	# Structure: square raw concrete columns with plain white caps, beams over the rows and across (approximate).
	for cz: float in COLS:
		for cx: float in [NCX, SCX]:
			BX(cx - 0.3, cx + 0.3, 0.0, H - 0.45, cz - 0.3, cz + 0.3, 0xb9b2a3, 12.1)
			B(cx - 0.4, minf(cx + 0.4, W2), H - 0.45, H - 0.3, cz - 0.4, cz + 0.4, 0xf1eee6)
		_structure(-W2, W2, H - 0.24, H, cz - 0.2, cz + 0.2, WALLC)
	_structure(NCX - 0.35, W2, H - 0.3, H, ZF, ZH, WALLC)
	_structure(SCX - 0.3, SCX + 0.3, H - 0.3, H, ZF, ZH, WALLC)

	# The bar (photos): one straight bar on the north side, dark metal top and dark front, about 22 stools of bare
	# steel with dark timber seats and low backs. Length 15 m: approximate.
	BX(2.6, 3.3, 0.0, 1.05, 4.0, 19.0, 0x2a2625)
	BX(2.5, 3.42, 1.05, 1.1, 3.9, 19.1, 0x2e2c2b)
	B(2.55, 2.6, 0.2, 0.24, 4.0, 19.0, 0x8c8c8c)                                    # foot rail
	_mesh("bb_barstool", func(p: PropKit) -> void:
		p.add_aabb(Vector3(-0.2, 0.74, -0.19), Vector3(0.2, 0.78, 0.19), 0x3d2a1e)
		p.add_aabb(Vector3(-0.2, 0.98, -0.21), Vector3(0.2, 1.1, -0.18), 0x3d2a1e)
		for sx: float in [-1.0, 1.0]:
			p.add_aabb(Vector3(sx * 0.2 - 0.015, 0.78, -0.21), Vector3(sx * 0.2 + 0.015, 0.98, -0.18), 0x8c8c8c)
			for sz: float in [-1.0, 1.0]:
				p.add_aabb(Vector3(sx * 0.19 - 0.013, 0.0, sz * 0.18 - 0.013), Vector3(sx * 0.19 + 0.013, 0.74, sz * 0.18 + 0.013), 0x8c8c8c)
		p.add_aabb(Vector3(-0.2, 0.28, 0.165), Vector3(0.2, 0.31, 0.195), 0x8c8c8c))
	for i in 22:
		put("bb_barstool", 2.15, 4.5 + i * 0.6667, PI / 2.0)
	# Behind the bar: a stainless back counter between the columns, tap fonts on steel rails, ribbed-glass pendants,
	# a wall rack of glass mugs at the street end, open shelves of bottles at the kitchen end (photos).
	BX(4.9, 5.53, 0.0, 0.92, 4.0, 19.25, 0x9a9c9e)
	B(4.88, 5.53, 0.92, 0.95, 4.0, 19.25, STEEL)
	for z0: float in [7.5, 9.9]:
		B(5.2, 5.28, 1.4, 1.48, z0, z0 + 1.7, 0xc9ccd0)
		for pz: float in [z0 + 0.25, z0 + 1.45]:
			B(5.2, 5.28, 0.95, 1.4, pz - 0.04, pz + 0.04, 0xc9ccd0)
		for j in 11:
			var hz := z0 + 0.15 + j * 0.14
			B(5.21, 5.25, 1.48, 1.7, hz - 0.02, hz + 0.02, 0x2a2a2a)
	for fz: float in [8.35, 10.75]:     # two framed pictures on the tile: plain grey panels (the real photographs are not copied)
		B(5.51, W2, 1.75, 2.55, fz - 0.85, fz + 0.85, IRON)
		WP("x-", 5.51, fz - 0.8, fz + 0.8, 1.8, 2.5, 0x8a8a86, 1.0, 0.002)
	B(5.3, W2, 0.95, 2.74, 4.05, 4.09, IRON)                                        # the mug rack
	for i in 9:
		var rz := 4.38 + i * 0.25
		B(5.3, W2, 0.95, 2.74, rz - 0.01, rz + 0.01, IRON)
	for i in 7:
		var ry := 1.0 + i * 0.28
		B(5.3, W2, ry, ry + 0.02, 4.05, 6.4, IRON)
		if i < 6:
			B(5.36, 5.5, ry + 0.02, ry + 0.17, 4.1, 6.36, 0xc4d0d4)
	for i in 3:                                                                        # bottle shelves
		var by := 1.45 + i * 0.45
		B(5.25, W2, by, by + 0.03, 12.6, 17.4, WOOD)
		for j in 16:
			var bz := 12.8 + j * 0.29
			B(5.36, 5.43, by + 0.03, by + 0.27 + 0.04 * ((i + j) % 3), bz - 0.035, bz + 0.035, [0x6a3a1c, 0x2f4a2a, 0xc8b88a, 0x3a2a22, 0xb86a2a][(i * 3 + j) % 5])
	# The rusted steel beam on the columns with small chalkboard beer signs (generic styles, not the real list) and
	# the row of dark screens over it (photos: five screens).
	B(4.83, 4.95, 2.78, 3.1, 3.7, 19.3, 0x5a4335)
	B(4.76, 4.95, 2.75, 2.78, 3.7, 19.3, 0x5a4335)
	B(4.76, 4.95, 3.1, 3.13, 3.7, 19.3, 0x5a4335)
	var beers := ["PALE ALE", "WHEAT", "STOUT", "RED ALE", "LAGER", "PORTER"]
	for i in beers.size():
		var sz := 8.0 + i * 0.62
		B(4.8, 4.83, 2.81, 3.07, sz - 0.26, sz + 0.26, 0x2f3331)
		T(4.795, 2.94, sz, -PI / 2.0, beers[i], 0.07, Color(0.93, 0.93, 0.9))
	for s in [[4.15, 6.3], [7.2, 9.4], [9.7, 11.9], [12.6, 14.9], [15.2, 17.4]]:
		B(4.93, 5.01, 3.14, 4.08, s[0], s[1], 0x0b0c0e)
	for pz: float in [7.3, 8.9, 10.5, 12.1, 13.9, 15.7]:
		_pendant(4.86, pz, 2.4, 2.75, 0xe9e2cf, 0.15, 0.2)

	# The open kitchen (photos): straight after the bar on the same side, open across a white-tiled pass, stainless
	# hoods, white tile. Its equipment is generic (approximate).
	K.wall(Vector2(3.9, 19.3), Vector2(W2, 19.3), 0.0, H, WHITE_TILE, [], true, TILE_FIN)
	F(2.0, 19.3, W2, ZH, 0.004, 0x8a8478, 3.1)
	BX(2.0, 2.6, 0.0, 1.12, 19.9, 29.2, WHITE_TILE, TILE_FIN)
	BX(1.95, 2.65, 1.12, 1.16, 19.85, 29.25, STEEL)
	for pz: float in [20.6, 23.2, 25.8, 28.4]:
		B(2.28, 2.32, 1.16, 1.58, pz - 0.02, pz + 0.02, STEEL)
	B(2.12, 2.48, 1.58, 1.62, 20.4, 28.6, STEEL)                                   # pass shelf
	B(2.2, 2.4, 1.555, 1.58, 20.6, 28.4, 0xffe9c0, 1.0, 1.9)                       # heat lamps
	BX(4.7, 5.53, 0.0, 0.92, 19.9, 28.6, 0x9a9c9e)                                 # the cook line
	for j in 6:
		var ez := 20.2 + j * 1.42
		WP("x-", 4.7, ez, ez + 1.2, 0.12, 0.8, 0x3a3b3c, 1.0, 0.003)
		B(4.85, 5.4, 0.92, 0.96, ez + 0.1, ez + 1.1, 0x2a2a2c)
	B(4.3, W2, 2.1, 2.9, 19.7, 28.9, 0xc9ccd0)                                     # hoods
	B(4.3, 4.34, 2.05, 2.1, 19.7, 28.9, 0xa9acae)
	BX(3.25, 3.95, 0.0, 0.92, 21.0, 27.6, STEEL)                                   # prep table
	for j in 7:
		var tz := 21.3 + j * 0.9
		B(3.4, 3.8, 0.92, 0.99, tz, tz + 0.5, [0xd8d8d2, 0x8a5a3a, 0xc8402a, 0x4a8a3a][j % 4])
	for lz: float in [21.5, 24.5, 27.5]:
		B(3.0, 4.2, H - 0.03, H, lz - 0.3, lz + 0.3, 0xffffff, 1.0, 2.0)

	# South side of the aisle (photos): long high communal tables of reclaimed timber on dark trestle legs, round
	# stools with grey-green legs and pale timber seats.
	_mesh("bb_stool", func(p: PropKit) -> void:
		p.add_cyl(Vector3(0, 0.72, 0), Vector3(0, 0.76, 0), 0.19, 0.19, 0xd9a25e, 6)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				p.add_aabb(Vector3(sx * 0.14 - 0.015, 0.0, sz * 0.14 - 0.015), Vector3(sx * 0.14 + 0.015, 0.72, sz * 0.14 + 0.015), 0x7d8f7c)
		p.add_aabb(Vector3(-0.15, 0.26, -0.15), Vector3(0.15, 0.28, 0.15), 0x7d8f7c))
	for z0: float in [4.9, 9.6, 14.3]:
		BX(-2.4, -1.5, 1.0, 1.06, z0, z0 + 3.6, WOOD, 8.4)
		for lz: float in [z0 + 0.4, z0 + 3.2]:
			BX(-2.3, -1.6, 0.0, 1.0, lz - 0.04, lz + 0.04, IRON)
		B(-1.98, -1.92, 0.25, 0.33, z0 + 0.4, z0 + 3.2, IRON)
		for i in 5:
			put("bb_stool", -1.05, z0 + 0.4 + i * 0.7)
			put("bb_stool", -2.85, z0 + 0.4 + i * 0.7)
	# Front south corner (photos): two high tables at right angles to the south wall under a wall-size chalkboard,
	# a timber-plank dado below it.
	for zc: float in [2.2, 4.3]:
		BX(-5.35, -2.4, 1.0, 1.06, zc - 0.45, zc + 0.45, WOOD, 8.4)
		for lx: float in [-5.0, -2.75]:
			BX(lx - 0.04, lx + 0.04, 0.0, 1.0, zc - 0.35, zc + 0.35, IRON)
		B(-5.0, -2.75, 0.25, 0.33, zc - 0.03, zc + 0.03, IRON)
		for i in 4:
			put("bb_stool", -4.9 + i * 0.75, zc - 0.72)
			put("bb_stool", -4.9 + i * 0.75, zc + 0.72)
	B(-W2, -5.5, 0.0, 1.2, 0.35, 6.25, 0x5a4030, 12.3)
	B(-W2, -5.47, 1.2, 1.24, 0.35, 6.25, WOOD)
	_chalkboard(-W2, 0.9, 5.5, 1.3, 3.7)
	for zc: float in [2.2, 4.3]:
		_pendant(-3.9, zc, 2.3, H, IRON, 0.12, 0.22)

	# The stair (research: an original carved timber stair on the south side, exact place not found; no reference):
	# a closed timber-panelled enclosure with a shut door stands for it. Ground floor only.
	K.wall(Vector2(-4.3, 6.3), Vector2(-4.3, 10.8), 0.0, H, 0x6a4a34, [], true, 12.25)
	K.wall(Vector2(-W2, 6.3), Vector2(-4.3, 6.3), 0.0, H, 0x6a4a34, [Kit.opening(0.62, 0.86, 0.0, 2.1)], true, 12.25)
	K.wall(Vector2(-W2, 10.8), Vector2(-4.3, 10.8), 0.0, H, 0x6a4a34, [], true, 12.25)
	K.door(Kit.on_wall(Vector2(-W2, 6.3), Vector2(-4.3, 6.3), 0.62, 0.0, Vector2(-4.9, 3.0)), {"w": 0.86, "h": 2.1, "leaf": 0x4a3424, "vision": false})

	# Dining area opposite the kitchen (photos): grey tufted leather booths behind a timber-capped half wall, long
	# dark communal tables with cross-back timber chairs, a white ribbed soffit over it. Positions approximate.
	BX(-0.7, -0.55, 0.0, 1.15, 20.0, 28.9, 0x4a3a2e, 12.25)
	B(-0.74, -0.51, 1.15, 1.19, 19.96, 28.94, WOOD)
	for i in 4:
		var z0 := 20.3 + i * 2.1
		for s in [[z0, z0 + 0.55, z0, z0 + 0.12], [z0 + 1.25, z0 + 1.8, z0 + 1.68, z0 + 1.8]]:
			BX(-2.2, -0.74, 0.0, 0.45, s[0], s[1], 0x5f5d57)
			BX(-2.2, -0.74, 0.45, 1.12, s[2], s[3], 0x5f5d57)
		BX(-2.1, -0.78, 0.72, 0.76, z0 + 0.6, z0 + 1.2, 0x6a3f2a, 8.35)
		BX(-1.5, -1.4, 0.0, 0.72, z0 + 0.85, z0 + 0.95, IRON)
	_mesh("bb_chair", func(p: PropKit) -> void:
		p.add_aabb(Vector3(-0.21, 0.43, -0.21), Vector3(0.21, 0.47, 0.21), 0x4a3020)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				p.add_aabb(Vector3(sx * 0.18 - 0.016, 0.0, sz * 0.18 - 0.016), Vector3(sx * 0.18 + 0.016, 0.43, sz * 0.18 + 0.016), 0x3a2418)
			p.add_aabb(Vector3(sx * 0.19 - 0.016, 0.47, -0.215), Vector3(sx * 0.19 + 0.016, 0.9, -0.185), 0x3a2418)
		p.add_aabb(Vector3(-0.2, 0.84, -0.22), Vector3(0.2, 0.9, -0.18), 0x3a2418)
		p.add_aabb(Vector3(-0.18, 0.62, -0.215), Vector3(0.18, 0.67, -0.185), 0x3a2418))
	for z0: float in [20.2, 24.7]:
		BX(-5.15, -4.3, 0.72, 0.77, z0, z0 + 3.6, 0x2a2522)
		for lz: float in [z0 + 0.35, z0 + 3.25]:
			BX(-5.05, -4.4, 0.0, 0.72, lz - 0.04, lz + 0.04, 0x2a2522)
		for i in 4:
			put("bb_chair", -5.31, z0 + 0.45 + i * 0.9, PI / 2.0)
			put("bb_chair", -4.0, z0 + 0.45 + i * 0.9, -PI / 2.0)
	B(-W2, -0.6, 3.7, 3.76, 19.8, 29.6, 0xf1eee6)
	B(-0.66, -0.6, 3.76, H, 19.8, 29.6, 0xf1eee6)
	for ez: float in [19.8, 29.54]:
		B(-W2, -0.66, 3.76, H, ez, ez + 0.06, 0xf1eee6)
	for i in 16:
		B(-W2, -0.6, 3.66, 3.7, 20.0 + i * 0.62, 20.06 + i * 0.62, 0xe4e0d6)

	# The brewhouse (photos): stainless vessels on a raised platform behind a black iron railing, the walls in
	# glossy green tile, two timber barrels as stand-up tables in front. Platform 0.6 m: approximate. The vessels'
	# number, size and pipework are generic.
	BX(AX0, AX1, 0.0, 0.6, ZH, ZB, 0x77736b)
	WP("z-", ZH, AX0, AX1, 0.0, 0.6, 0x4a3a2e, 12.25)
	for i in 7:
		var px := AX0 + 0.1 + i * (AX1 - AX0 - 0.2) / 6.0
		B(px - 0.025, px + 0.025, 0.6, 1.65, ZH + 0.05, ZH + 0.1, IRON)
	for ry: float in [0.95, 1.28, 1.62]:
		B(AX0, AX1, ry, ry + 0.05, ZH + 0.04, ZH + 0.11, IRON)
	_block(Vector2(AX0, ZH + 0.02), Vector2(AX1, ZH + 0.02), 0.0, 2.8)
	_tank(-1.75, 33.4, 0.95, 1.5, true)
	_tank(1.05, 33.4, 0.95, 1.8, true)
	_tank(3.05, 34.9, 0.7, 2.3, false)
	_tank(-2.8, 35.05, 0.6, 2.5, false)
	B(-0.8, 0.1, 1.9, 1.95, 32.9, 34.2, 0x8a8c8e)                                  # a deck between the two big vessels
	for dz: float in [32.9, 34.15]:
		B(-0.8, 0.1, 2.85, 2.9, dz, dz + 0.05, 0x8a8c8e)
		for dx: float in [-0.8, 0.05]:
			B(dx, dx + 0.05, 1.95, 2.85, dz, dz + 0.05, 0x8a8c8e)
	R(Vector3(-1.75, 3.2, 33.4), Vector3(1.05, 3.2, 33.4), 0.05, 0.05, 0xc9ccd0, 6)
	R(Vector3(1.05, 3.0, 34.2), Vector3(3.05, 3.0, 34.9), 0.05, 0.05, 0xc9ccd0, 6)
	for lz: float in [31.6, 34.4]:
		B(-2.0, 2.4, H - 0.03, H, lz - 0.12, lz + 0.12, 0xffffff, 1.0, 2.0)
	for bp in [Vector2(-1.1, 28.5), Vector2(1.2, 28.8)]:
		R(Vector3(bp.x, 0.0, bp.y), Vector3(bp.x, 0.95, bp.y), 0.33, 0.33, 0x6a4a30, 10, 0.0, true)
		for hy: float in [0.12, 0.46, 0.8]:
			R(Vector3(bp.x, hy, bp.y), Vector3(bp.x, hy + 0.04, bp.y), 0.342, 0.342, IRON, 10, 0.0, false, false)

	# Ceiling fittings (photos): ring chandeliers with cream shades on chains, large wire-cage ceiling fans, exposed
	# pipes. Their count and spacing are approximate.
	for cz: float in [6.0, 12.0, 18.0, 24.5]:
		_chandelier(0.5, cz, H)
	for fz: float in [3.0, 9.0, 15.0, 21.2]:
		_cage_fan(0.5, fz, H)
	R(Vector3(-0.9, H - 0.12, ZF + 0.01), Vector3(-0.9, H - 0.12, ZH - 0.01), 0.03, 0.03, 0xd9d3c6, 6)
	R(Vector3(1.7, H - 0.1, ZF + 0.01), Vector3(1.7, H - 0.1, 19.2), 0.02, 0.02, 0xd9d3c6, 6)

	var room := PackedVector2Array([Vector2(-W2, ZF), Vector2(W2, ZF), Vector2(W2, ZH), Vector2(AX1, ZH), Vector2(AX1, ZB),
		Vector2(AX0, ZB), Vector2(AX0, ZH), Vector2(-W2, ZH)])
	P.zone(room, -0.5, H + 0.5, "Butcher and the Brewer, 2043 East 4th Street: ground floor. Verified (architect's project page and its photos, undated, page of 2018; %s): one long hall with the bar on the north side, the open kitchen beyond it, long high communal tables of reclaimed timber, a dining area with grey leather booths, and the green-tiled brewhouse with its stainless vessels closing the view; timber floor, raw concrete columns, white subway tile, a rusted steel beam with a row of dark screens over the bar, ring chandeliers and wire-cage fans, a chalkboard wall in the front south corner. Approximate: every size (frontage 11.6 m from OpenStreetMap; depth 36 m, ceiling 4.4 m, bar 15 m with 22 stools, platform 0.6 m and the column rows are judged from the photos); the rear of the hall lies under the neighbouring OpenStreetMap outline. No reference: the true depth, the stair's place (the timber enclosure on the south wall stands for it), the butcher shop, the cocktail lounge and the basement (not modelled). Hours are not verified (OpenStreetMap: Tue to Thu 4pm to 10pm, Fri and Sat 4pm to midnight; the restaurant's own page differs): the door follows ordinary restaurant hours as an approximate rule. Plain text and generic beer styles only; the chalkboard drawing and the framed pictures are plain stand-ins." % RESEARCH,
		false, {"hours": "dt_butcher_brewer"})
	# Hours: not verified (research). Key "dt_butcher_brewer": see hours_proposed in the manifest part.
	P.entrance("Butcher and the Brewer", Vector2(0.0, ZF), Vector2(0, -1), 0.9, 2.5, "dt_butcher_brewer")
	views["in_DT_butcher_brewer"] = [_view(Vector3(0.6, 1.7, 1.6), Vector3(0.4, 1.5, 30.0)), _view(Vector3(-0.3, 1.7, 20.0), Vector3(4.6, 1.7, 9.0)),
		_view(Vector3(0.2, 1.7, 24.5), Vector3(0.2, 1.6, 34.0))]
	return P.save("in_DT_butcher_brewer", "res://world/chunks/in_DT_butcher_brewer.scn",
		{"place": "butcher_brewer", "osm": 366390728, "layout": "approximate", "hours_key": "dt_butcher_brewer"}, 12.0)


func _view(eye: Vector3, target: Vector3) -> Array:
	var e: Vector3 = P.w3(eye)
	var t: Vector3 = P.w3(target)
	return [snappedf(e.x, 0.01), snappedf(e.y, 0.01), snappedf(e.z, 0.01), snappedf(t.x, 0.01), snappedf(t.y, 0.01), snappedf(t.z, 0.01)]


## The chalkboard on the south wall (plane x = xw, z0..z1): a beer list on a timber board (generic styles) and a
## plain white line diagram of brewing in four steps. The real drawing is an artwork: not copied.
func _chalkboard(xw: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var chalk := 0xe8e8e2
	B(xw, xw + 0.03, y0, y1, z0, z1, 0x2f3331)
	B(xw + 0.03, xw + 0.06, 1.55, 3.4, z1 - 1.05, z1 - 0.1, 0x6a4a34, 12.3)
	T(xw + 0.07, 3.22, z1 - 0.575, PI / 2.0, "ON TAP", 0.085, Color(0.95, 0.95, 0.9))
	T(xw + 0.07, 2.4, z1 - 0.575, PI / 2.0, "Pale Ale\nWheat\nStout\nRed Ale\nLager\nPorter\nSaison\nCider", 0.062, Color(0.95, 0.95, 0.9))
	var xs := xw + 0.03
	var names := ["MILL", "MASH", "BOIL", "FERMENT"]
	for i in 4:
		# Seen from the room the wall reads left to right towards -z: step 0 is at the high-z end.
		var zc := z1 - 1.75 - i * 0.82
		var w := 0.26 if i != 3 else 0.2
		var ya := 2.25 if i != 3 else 2.05
		var yb := 2.85 if i != 3 else 3.05
		B(xs, xs + 0.006, ya, ya + 0.015, zc - w, zc + w, chalk)
		B(xs, xs + 0.006, yb, yb + 0.015, zc - w, zc + w, chalk)
		B(xs, xs + 0.006, ya, yb, zc - w, zc - w + 0.015, chalk)
		B(xs, xs + 0.006, ya, yb, zc + w - 0.015, zc + w, chalk)
		for lz: float in [zc - w * 0.7, zc + w * 0.7]:
			B(xs, xs + 0.006, ya - 0.22, ya, lz - 0.008, lz + 0.008, chalk)           # legs
		if i < 3:
			B(xs, xs + 0.006, 2.5, 2.515, zc - 0.82 + 0.3, zc - w - 0.05, chalk)      # pipe to the next vessel
		T(xs + 0.012, 1.82, zc, PI / 2.0, names[i], 0.07, Color(0.92, 0.92, 0.88))
	B(xs, xs + 0.006, 3.3, 3.315, z0 + 0.4, z1 - 1.4, chalk)
	T(xs + 0.012, 3.47, (z0 + z1 - 1.0) / 2.0, PI / 2.0, "FROM GRAIN TO GLASS", 0.1, Color(0.92, 0.92, 0.88))


## A stainless brewing vessel on legs on the platform (y 0.6): r, body height; a stack up to the ceiling if asked.
func _tank(x: float, z: float, r: float, body: float, stack: bool) -> void:
	var y0 := 1.15
	var col := 0xc9ccd0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B(x + sx * r * 0.6 - 0.04, x + sx * r * 0.6 + 0.04, 0.6, y0 + 0.02, z + sz * r * 0.6 - 0.04, z + sz * r * 0.6 + 0.04, 0xa9acae)
	R(Vector3(x, y0, z), Vector3(x, y0 + body, z), r, r, col, 14, 0.0, true)
	R(Vector3(x, y0 + body, z), Vector3(x, y0 + body + 0.35, z), r, 0.12, col, 14)
	R(Vector3(x, y0 + body * 0.5, z - r - 0.03), Vector3(x, y0 + body * 0.5, z - r + 0.02), 0.22, 0.22, 0x9a9da0, 10)     # manway, towards the hall
	R(Vector3(x, y0 + body * 0.25, z), Vector3(x, y0 + body * 0.25 + 0.05, z), r + 0.012, r + 0.012, 0xa9acae, 14, 0.0, false, false)
	R(Vector3(x, y0 + body * 0.85, z), Vector3(x, y0 + body * 0.85 + 0.05, z), r + 0.012, r + 0.012, 0xa9acae, 14, 0.0, false, false)
	if stack:
		R(Vector3(x, y0 + body + 0.33, z), Vector3(x, 4.4, z), 0.11, 0.11, col, 8)


## A ring chandelier (photos): a shallow iron drum about 1.2 m across with a cream glass underside, on three chains.
func _chandelier(x: float, z: float, ceil: float) -> void:
	var y := 3.0
	R(Vector3(x, y, z), Vector3(x, y + 0.09, z), 0.6, 0.6, IRON, 12)
	R(Vector3(x, y - 0.012, z), Vector3(x, y, z), 0.56, 0.56, 0xf1e3b8, 12, 1.92)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		R(Vector3(x + cos(a) * 0.52, y + 0.08, z + sin(a) * 0.52), Vector3(x, y + 0.75, z), 0.012, 0.012, IRON, 4, 0.0, false, false)
	B(x - 0.012, x + 0.012, y + 0.73, ceil, z - 0.012, z + 0.012, IRON)
	for i in 6:
		var a := TAU * i / 6.0
		B(x + cos(a) * 0.4 - 0.03, x + cos(a) * 0.4 + 0.03, y + 0.09, y + 0.17, z + sin(a) * 0.4 - 0.03, z + sin(a) * 0.4 + 0.03, 0xfff0c8, 1.0, 1.95)


## A wire-cage ceiling fan (photos): a flat round cage of grey wire with dark blades inside.
func _cage_fan(x: float, z: float, ceil: float) -> void:
	var y := 3.72
	var grey := 0xb5b5b5
	B(x - 0.02, x + 0.02, y, ceil, z - 0.02, z + 0.02, IRON)
	B(x - 0.1, x + 0.1, y - 0.16, y, z - 0.1, z + 0.1, 0x3a3a3c)
	for yy: float in [y - 0.2, y + 0.02]:
		R(Vector3(x, yy, z), Vector3(x, yy + 0.02, z), 0.8, 0.8, grey, 16, 0.0, false, false)
		R(Vector3(x, yy, z), Vector3(x, yy + 0.02, z), 0.45, 0.45, grey, 12, 0.0, false, false)
	var was: bool = K.k.collide
	K.k.collide = false
	for i in 8:
		var at := Transform3D(Basis(Vector3.UP, TAU * i / 8.0), Vector3(x, 0, z))
		K.box(at, Vector3(0.08, y + 0.02, -0.006), Vector3(0.8, y + 0.032, 0.006), grey)
		K.box(at, Vector3(0.08, y - 0.2, -0.006), Vector3(0.8, y - 0.188, 0.006), grey)
		K.box(at, Vector3(0.79, y - 0.2, -0.006), Vector3(0.802, y + 0.03, 0.006), grey)
		if i % 2 == 0:
			K.box(at, Vector3(0.1, y - 0.1, -0.07), Vector3(0.7, y - 0.085, 0.07), 0x2a2a2c)
	K.k.collide = was


# --- Cordelia -----------------------------------------------------------------------------------------------------
# Local frame: +x south (towards Prospect), +z west (into the building). The research frame's x is this z, its y is
# this x.
# Verified (two first-look articles of July 2022 with photos, the restaurant's own site): a 20-stool wraparound
#   bar with a penny-tile mosaic floor at its base, exposed original brick and open shelving behind the bar, a
#   12-seat communal table in the bar, original terrazzo at the entrance, a dining room with a 15 ft (4.57 m)
#   coffered ceiling painted white and banquettes on a slightly raised platform round the room, an open kitchen
#   with a 12-seat counter, garage-door windows to the street in the bar and in a dining room; the finishes below.
#   Hours: Tue to Sat 4pm to 10pm, Sun 11am to 3pm, closed Monday (own site, read 2026-12-05).
# Approximate: the footprint 18.2 x 22.3 m (OSM way 366381010), the bar's length (about 9 m with a return), the
#   platform's height (0.15 m), all colours (read off the 2022 photos).
# No reference, LAYOUT APPROXIMATE: no floor plan was found. The research suggested the bar at the north end; one
#   source says that facing the back bar the street is on the left, and the front photo shows the wide garage-door
#   window south of the door, so here the bar room is at the SOUTH end with its back bar on the south party wall,
#   the dining room at the north, the kitchen and its counter across the back of the dining room. Any of this may
#   be wrong. The basement stair (exists; place not found) is not modelled.

func _cordelia(views: Dictionary) -> Dictionary:
	const X0 := -10.75            # north wall
	const X1 := 6.6               # south wall (the back bar's brick)
	const XP := -1.3              # the partition between the dining room (north) and the bar room (south)
	const ZF := 0.25              # the storefront wall
	const ZR := 13.6              # the bar room's back wall
	const ZK := 16.0              # the kitchen counter's line
	const ZB := 21.95             # the back wall
	const H := 4.57               # the dining room's ceiling: verified (15 ft)
	const PL := 0.15              # banquette platform: approximate
	const SAGE := 0xb9c7b1
	const WHITE := 0xf4f3ee
	const NAVY := 0x1f2a44
	const WALNUT := 0x5a3b28
	const BRASS := 0xb9954a
	const DTILE := 0x2d3436
	const PLASTER := 0xc9a24f
	const CONC := 0xa9a498
	P = Parts.new(Vector2(-1247.5, 408.9), atan2(-0.9793, 0.2026))
	P.begin("Room")
	K = P.K
	var room := PackedVector2Array([Vector2(X0, ZF), Vector2(X1, ZF), Vector2(X1, ZR), Vector2(XP, ZR), Vector2(XP, ZB), Vector2(X0, ZB)])
	K.flooring(room, 0.0, "wood", 0x8a6240, true, 0.3)
	K.ceiling(Parts.rect(X0, ZF, XP, ZK), H, "plain", WHITE)
	K.ceiling(Parts.rect(X0, ZK, XP, ZB), H, "plain", 0x161616)
	K.ceiling(Parts.rect(XP, ZF, X1, ZR), H, "plain", 0xb9a268)
	F(XP, ZF, 2.95, 4.6, 0.003, 0x8b8b84, 4.3)                  # the original terrazzo at the entrance (verified; its extent is not)

	# Storefront: white-painted brick, the door "2058", a wide dark garage-door window with raw timber jambs to the
	# bar (front photo) and a second one to the dining room (text source; its place is approximate).
	var fa := Vector2(X0, ZF)
	var fb := Vector2(X1, ZF)
	var cen := Vector2(-3.0, 8.0)
	K.wall(fa, fb, 0.0, H, 0xe9e7e1, [Kit.opening(-X0, 1.7, 0.0, 2.4), Kit.opening(-X0, 1.7, 2.52, 0.8),
		Kit.opening(3.8 - X0, 4.6, 0.3, 3.1), Kit.opening(-6.0 - X0, 5.0, 0.3, 3.1)], true, 9.1)
	K.door(Kit.on_wall(fa, fb, -X0, 0.0, cen), {"w": 1.7, "h": 2.4, "double": true, "glass_door": true, "open": 90, "frame": BLACK, "leaf": BLACK})
	K.window(Kit.on_wall(fa, fb, -X0, 0.0, cen), 1.7, {"sill": 2.52, "h": 0.8, "mullions": 1, "frame": BLACK, "reveal": BLACK, "ledge": false})
	K.exit_sign(Kit.on_wall(fa, fb, -X0 + 1.175, 0.0, cen), {"y": 2.55})
	for g in [[3.8, 4.6], [-6.0, 5.0]]:
		var gx: float = g[0]
		var gw: float = g[1]
		K.window(Kit.on_wall(fa, fb, gx - X0, 0.0, cen), gw, {"sill": 0.3, "h": 3.1, "mullions": 3, "transom": 1.55, "frame": BLACK, "reveal": 0x9a7446, "ledge": false})
		for by: float in [0.3 + 0.775, 0.3 + 2.325]:
			B(gx - gw / 2.0 + 0.04, gx + gw / 2.0 - 0.04, by - 0.022, by + 0.022, ZF - 0.026, ZF + 0.034, BLACK)
		for s: float in [-1.0, 1.0]:
			B(gx + s * gw / 2.0, gx + s * (gw / 2.0 + 0.18), 0.0, 3.4, ZF, ZF + 0.1, 0xa07a4a, 12.2)
		B(gx - gw / 2.0 - 0.18, gx + gw / 2.0 + 0.18, 3.4, 3.58, ZF, ZF + 0.1, 0xa07a4a, 12.2)
		_block(Vector2(gx - gw / 2.0, ZF), Vector2(gx + gw / 2.0, ZF), 0.25, 3.45)

	# Walls. Dining room: sage wallpaper with white blossom (the real paper is a printed design: here a plain sage
	# wall with scattered pale squares), white above. Kitchen: dark square tile. Bar: rough brick and ochre plaster.
	K.wall(Vector2(X0, ZK), Vector2(X0, ZF), 0.0, H, SAGE)
	K.wall(Vector2(X0, ZB), Vector2(X0, ZK), 0.0, H, DTILE, [], true, 9.25)
	K.wall(Vector2(X0, ZB), Vector2(XP, ZB), 0.0, H, DTILE, [], true, 9.25)
	K.wall(Vector2(XP, ZK), Vector2(XP, ZB), 0.0, H, DTILE, [], true, 9.25)
	K.wall(Vector2(XP, ZR), Vector2(XP, ZK), 0.0, H, SAGE)
	K.wall(Vector2(XP, ZF), Vector2(XP, ZR), 0.0, H, 0xc4b08a, [Kit.opening(3.45, 3.0, 0.0, 3.0), Kit.opening(9.25, 3.0, 0.0, 3.0)])
	K.wall(Vector2(XP, ZR), Vector2(X1, ZR), 0.0, H, 0xc4b08a, [Kit.opening(4.3, 0.91, 0.0, 2.13)])
	K.door(Kit.on_wall(Vector2(XP, ZR), Vector2(X1, ZR), 4.3, 0.0, Vector2(2.0, 5.0)), {"leaf": 0x3a2a20, "vision": false})   # back of house (no reference)
	K.wall(Vector2(X1, ZF), Vector2(X1, ZR), 0.0, H, 0xb7a591, [], true, 9.32)
	# Dining side of the partition: wallpaper on the solid spans and over the two wide openings.
	for s in [[ZF, 2.2, 0.0], [2.2, 5.2, 3.0], [5.2, 8.0, 0.0], [8.0, 11.0, 3.0], [11.0, ZR, 0.0]]:
		WP("x-", XP, s[0], s[1], s[2], 3.72, SAGE)
	for w in [["x+", X0, ZF, ZK], ["x-", XP, ZF, ZK], ["z+", ZF, X0, XP]]:
		WP(w[0], w[1], w[2], w[3], 3.72, H, WHITE, 1.0, 0.008)
	WP("z+", ZF, X0, -8.68, 0.0, 3.72, SAGE)
	WP("z+", ZF, -3.32, XP, 0.0, 3.72, SAGE)
	WP("z+", ZF, -8.68, -3.32, 3.58, 3.72, SAGE)
	B(X0, X0 + 0.07, 3.68, 3.78, ZF, ZK, WHITE)                                        # picture rail
	B(XP - 0.07, XP, 3.68, 3.78, ZF, ZK, WHITE)
	_blossoms("x+", X0, 0.5, ZK - 0.3, 1.75, 3.55, 46, 11)
	_blossoms("x-", XP, 5.4, 7.8, 1.75, 3.55, 8, 23)
	_blossoms("x-", XP, 11.2, 15.6, 1.75, 3.55, 13, 31)
	_blossoms("x-", XP, 0.5, 2.0, 0.6, 3.55, 6, 37)
	# Bar room walls: ochre plaster left on the brick in patches (photos), concrete piers on the back-bar wall.
	for p in [[0.6, 2.4, 2.6, 4.2], [3.6, 5.0, 3.1, 4.57], [5.6, 8.2, 3.3, 4.2], [8.9, 11.6, 3.0, 4.4], [12.3, 13.5, 1.2, 3.9], [5.7, 7.9, 0.95, 1.4], [0.3, 1.0, 0.0, 1.5]]:
		WP("x-", X1, p[0], p[1], p[2], p[3], PLASTER, 1.0, 0.004)
	for pz: float in [5.2, 8.6, 12.0]:
		BX(X1 - 0.3, X1, 0.0, H, pz - 0.3, pz + 0.3, CONC)
	for pz: float in [2.2, 5.2, 8.0, 11.0]:                                             # piers at the openings, bar side
		B(XP, XP + 0.12, 0.0, 3.0, pz - 0.2, pz + 0.2, CONC)

	_cordelia_dining(X0, XP, ZF, ZK, H, PL)
	_cordelia_kitchen(X0, XP, ZK, ZB, H)
	_cordelia_bar(XP, X1, ZF, ZR, H)

	P.zone(room, -0.5, H + 0.5, "Cordelia, 2058 East 4th Street: ground floor. LAYOUT APPROXIMATE: no floor plan was found, so where the rooms sit is a guess (the bar room at the south end behind the wide garage-door window, the dining room at the north, the open kitchen across the back). Verified (first-look articles and photos of July 2022; %s): a 20-stool wraparound bar on a black-and-white penny-tile floor with a key border, exposed brick, ochre plaster and open shelves behind it, a 12-seat communal table in the bar, original terrazzo at the entrance, a dining room with a 4.57 m (15 ft) white coffered ceiling and navy banquettes on a slightly raised platform, cane-back chairs and black tables, an open kitchen with a 12-seat counter under milk-glass pendants, a stainless hood and dark wall tile. Hours (own site, read 2026-12-05): Tue to Sat 4pm to 10pm, Sun 11am to 3pm, closed Monday. Approximate: the outline 18.2 x 22.3 m (OpenStreetMap), the bar's length, the platform's height, every colour. No reference: the basement stair, back of house. The wallpaper, the screen over the bar and the letter board are plain stand-ins; plain text only." % RESEARCH,
		false, {"hours": "dt_cordelia"})
	# Hours: verified (own site). Key "dt_cordelia": see hours_proposed in the manifest part.
	P.entrance("Cordelia", Vector2(0.0, ZF), Vector2(0, -1), 0.85, 2.4, "dt_cordelia")
	views["in_DT_cordelia"] = [_view(Vector3(-0.4, 1.7, 1.4), Vector3(4.8, 1.4, 9.5)), _view(Vector3(-5.6, 1.7, 1.5), Vector3(-6.4, 1.6, 16.0)),
		_view(Vector3(-5.5, 1.7, 11.5), Vector3(-6.5, 1.5, 17.5))]
	return P.save("in_DT_cordelia", "res://world/chunks/in_DT_cordelia.scn",
		{"place": "cordelia", "osm": 366381010, "layout": "approximate", "hours_key": "dt_cordelia"}, 12.0)


## Scattered pale blossom and leaf squares on a wall face: a stand-in for the floral wallpaper (not a copy of it).
func _blossoms(face: String, w: float, a0: float, a1: float, y0: float, y1: float, n: int, seed: int) -> void:
	var r := PropKit.Rng.new(seed)
	for i in n:
		var a := lerpf(a0, a1, (i + 0.15 + r.next() * 0.7) / n)
		var y := lerpf(y0, y1, r.next())
		for j in 4:
			var da := (r.next() - 0.5) * 0.3
			var dy := (r.next() - 0.5) * 0.3
			var s := 0.035 + r.next() * 0.03
			WP(face, w, a + da - s, a + da + s, y + dy - s, y + dy + s, 0xf1efe6 if j < 3 else 0x7d9a7a, 1.0, 0.009)
		WP(face, w, a - 0.008, a + 0.008, y - 0.55, y - 0.1, 0x8aa086, 1.0, 0.009)


## A banquette along the wall x = xw, facing dir (+1: +x): navy, channel-tufted, a walnut cap, on a floor at y.
func _banquette(xw: float, dir: float, z0: float, z1: float, y: float) -> void:
	BX(xw, xw + dir * 0.6, y, y + 0.45, z0, z1, 0x1f2a44)
	BX(xw, xw + dir * 0.14, y + 0.45, y + 1.35, z0, z1, 0x1f2a44)
	B(xw, xw + dir * 0.16, y + 1.35, y + 1.39, z0, z1, 0x5a3b28)
	var z := z0 + 0.16
	while z < z1 - 0.05:
		WP("x+" if dir > 0.0 else "x-", xw + dir * 0.14, z - 0.007, z + 0.007, y + 0.5, y + 1.33, 0x121a2e, 1.0, 0.003)
		z += 0.16


## A black table on a pedestal: centre, size along x and z, floor height.
func _table(x: float, z: float, w: float, d: float, y := 0.0, top := 0x1b1b1b) -> void:
	BX(x - w / 2.0, x + w / 2.0, y + 0.72, y + 0.76, z - d / 2.0, z + d / 2.0, top)
	BX(x - 0.04, x + 0.04, y, y + 0.72, z - 0.04, z + 0.04, 0x1b1b1b)
	B(x - 0.2, x + 0.2, y, y + 0.03, z - 0.2, z + 0.2, 0x1b1b1b)


func _cordelia_seats() -> void:
	_mesh("co_chair", func(p: PropKit) -> void:            # cane-back timber chair (photos)
		p.add_aabb(Vector3(-0.23, 0.42, -0.22), Vector3(0.23, 0.48, 0.22), 0xc9b89a)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				p.add_aabb(Vector3(sx * 0.2 - 0.018, 0.0, sz * 0.19 - 0.018), Vector3(sx * 0.2 + 0.018, 0.42, sz * 0.19 + 0.018), 0x5a3b28)
			p.add_aabb(Vector3(sx * 0.21 - 0.02, 0.48, -0.24), Vector3(sx * 0.21 + 0.02, 0.95, -0.2), 0x5a3b28)
		p.add_aabb(Vector3(-0.23, 0.9, -0.24), Vector3(0.23, 0.97, -0.2), 0x5a3b28)
		p.add_aabb(Vector3(-0.19, 0.52, -0.225), Vector3(0.19, 0.9, -0.215), 0xc8a66a))
	for st in [["co_barstool", 0x2f7fb0, 0x2a1c16], ["co_counterstool", 0x9cc3d6, 0x5a3b28]]:
		var seat: int = st[1]
		var leg: int = st[2]
		_mesh(st[0], func(p: PropKit) -> void:              # tufted stool on dark legs with brass tips (photos)
			p.add_aabb(Vector3(-0.22, 0.72, -0.2), Vector3(0.22, 0.82, 0.22), seat)
			p.add_aabb(Vector3(-0.22, 0.82, -0.24), Vector3(0.22, 1.12, -0.16), seat)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					p.add_aabb(Vector3(sx * 0.17 - 0.015, 0.08, sz * 0.16 - 0.015), Vector3(sx * 0.17 + 0.015, 0.72, sz * 0.16 + 0.015), leg)
					p.add_aabb(Vector3(sx * 0.17 - 0.016, 0.0, sz * 0.16 - 0.016), Vector3(sx * 0.17 + 0.016, 0.08, sz * 0.16 + 0.016), 0xb9954a)
			p.add_aabb(Vector3(-0.185, 0.3, 0.145), Vector3(0.185, 0.32, 0.175), 0xb9954a))


## The dining room: coffered white ceiling (4.57 m, verified), navy banquettes on a raised platform along the walls,
## black tables, cane-back chairs, globe pendants, exposed spiral ducts (photos). Table count and places approximate.
func _cordelia_dining(x0: float, xp: float, zf: float, zk: float, h: float, pl: float) -> void:
	_cordelia_seats()
	# Coffers: beams 0.26 m wide and 0.3 m deep on a grid of about 2.4 x 2.6 m (the grid's size is approximate).
	for i in 5:
		var bx := lerpf(x0, xp, i / 4.0)
		_structure(maxf(x0, bx - 0.13), minf(xp, bx + 0.13), h - 0.3, h, zf, zk, 0xf4f3ee)
	for j in 7:
		var bz := lerpf(zf, zk, j / 6.0)
		_structure(x0, xp, h - 0.29, h, maxf(zf, bz - 0.13), minf(zk, bz + 0.13), 0xf4f3ee)
	# North wall: the long banquette on its platform, four-top tables, two chairs each.
	BX(x0, x0 + 2.0, 0.0, pl, zf, 14.4, 0x6e4c30, 8.3)
	_banquette(x0, 1.0, zf + 0.05, 14.3, pl)
	for i in 8:
		var tz := 1.5 + i * 1.7
		_table(x0 + 1.08, tz, 0.75, 1.2, pl)
		for dz: float in [-0.3, 0.3]:
			put("co_chair", x0 + 1.72, tz + dz, -PI / 2.0, pl)
	# The partition side: banquettes between the two wide openings and beyond them.
	for s in [[5.35, 7.85, [6.6]], [11.15, 14.4, [12.0, 13.55]]]:
		BX(xp - 2.0, xp, 0.0, pl, s[0], s[1], 0x6e4c30, 8.3)
		_banquette(xp, -1.0, s[0] + 0.05, s[1] - 0.05, pl)
		for tz: float in s[2]:
			_table(xp - 1.08, tz, 0.75, 1.2, pl)
			for dz: float in [-0.3, 0.3]:
				put("co_chair", xp - 1.72, tz + dz, PI / 2.0, pl)
	# Free-standing tables down the middle, four chairs each.
	for tz: float in [4.3, 8.0, 11.7]:
		_table(-6.0, tz, 0.9, 0.9)
		put("co_chair", -6.0 - 0.74, tz, PI / 2.0)
		put("co_chair", -6.0 + 0.74, tz, -PI / 2.0)
		put("co_chair", -6.0, tz - 0.74, 0.0)
		put("co_chair", -6.0, tz + 0.74, PI)
	# Globe pendants on long cords (photos).
	for g in [[-6.0, 4.3], [-6.0, 8.0], [-6.0, 11.7], [-9.3, 3.2], [-9.3, 8.3], [-9.3, 13.0], [-2.6, 6.6], [-2.6, 12.8]]:
		K.k.add_sphere(Vector3(g[0], 2.75, g[1]), 0.17, 0xf6f1e3, 1.93, 1.0, 8, 6)
		B(g[0] - 0.006, g[0] + 0.006, 2.9, h, g[1] - 0.006, g[1] + 0.006, 0x1c1c1e)
	_duct(Vector3(-7.6, 3.98, zf + 0.012), Vector3(-7.6, 3.98, zk - 0.4), 0.2)
	_duct(Vector3(-4.3, 3.98, zf + 0.012), Vector3(-4.3, 3.98, zk - 0.4), 0.2)


## The open kitchen with its 12-seat counter (photos): a black top on dark oak panelling, light-blue tufted stools,
## four milk-glass schoolhouse pendants on long cords, a stainless hood with a spiral duct, dark square wall tile,
## a shelf of dishes. The equipment is generic; the counter's length follows 12 stools.
func _cordelia_kitchen(x0: float, xp: float, zk: float, zb: float, h: float) -> void:
	BX(-9.85, -2.35, 0.0, 1.02, zk - 0.1, zk + 0.42, 0x3e2c20, 12.3)
	BX(-9.95, -2.25, 1.02, 1.08, zk - 0.25, zk + 0.45, 0x1b1b1b)
	for i in 12:
		put("co_counterstool", -9.5 + i * 0.618, zk - 0.6, 0.0)
	BX(-9.85, -2.35, 0.0, 0.9, zk + 0.45, zk + 1.0, STEEL)                           # the cooks' side: a prep counter
	for it in [[-9.2, 0.3, 0xd8c8a0], [-7.6, 0.5, 0xc9a86a], [-6.2, 0.3, 0xe8e6de], [-4.8, 0.5, 0xc9a86a], [-3.3, 0.3, 0xd8c8a0]]:
		B(it[0], it[0] + it[1], 0.9, 0.94, zk + 0.55, zk + 0.9, it[2])
	for px: float in [-8.6, -2.9]:                                                    # small potted plants (photos)
		B(px - 0.07, px + 0.07, 1.08, 1.2, zk + 0.2, zk + 0.34, 0xb86a4a)
		B(px - 0.11, px + 0.11, 1.2, 1.42, zk + 0.16, zk + 0.38, 0x4f7f45)
	for px in [[x0, x0 + 0.5], [xp - 0.5, xp]]:                                       # concrete piers at the counter's ends
		BX(px[0], px[1], 0.0, h, zk - 0.25, zk + 0.25, 0xa9a498)
	B(x0 + 0.5, xp - 0.5, 3.6, h, zk - 0.2, zk + 0.16, 0xf4f3ee)                      # the white soffit over the counter
	for i in 4:
		var lx := -8.6 + i * 1.67
		K.k.add_sphere(Vector3(lx, 2.42, zk + 0.02), 0.2, 0xf6f1e3, 1.93, 1.0, 8, 6, Vector3(1, 0.78, 1))
		R(Vector3(lx, 2.56, zk + 0.02), Vector3(lx, 2.64, zk + 0.02), 0.07, 0.05, 0xb9954a, 8)
		B(lx - 0.006, lx + 0.006, 2.62, 3.6, zk + 0.014, zk + 0.026, 0x1c1c1e)
	BX(-9.4, -3.6, 0.0, 0.92, zk + 1.9, zk + 2.8, 0x9a9c9e)                           # the cook line under the hood
	for j in 5:
		var ex := -9.25 + j * 1.14
		WP("z-", zk + 1.9, ex, ex + 0.98, 0.12, 0.8, 0x3a3b3c, 1.0, 0.003)
		B(ex + 0.1, ex + 0.9, 0.92, 0.96, zk + 2.05, zk + 2.65, 0x2a2a2c)
	B(-9.6, -3.4, 2.2, 3.0, zk + 1.7, zk + 3.1, 0xbfc3c6)                             # the hood
	B(-9.6, -3.4, 2.14, 2.2, zk + 1.7, zk + 1.74, 0x9fa3a6)
	for rx: float in [-8.4, -4.6]:
		R(Vector3(rx, 3.0, zk + 2.5), Vector3(rx, h, zk + 2.5), 0.24, 0.24, 0xa9acae, 10)
	_duct(Vector3(-9.6, 3.25, zk + 1.47), Vector3(-3.4, 3.25, zk + 1.47), 0.22)
	BX(-10.2, -1.9, 0.0, 0.92, zb - 0.65, zb - 0.02, STEEL)                           # back counter, shelf of dishes over it
	B(-9.8, -2.4, 1.5, 1.54, zb - 0.3, zb, 0x5a3b28)
	for j in 14:
		var dx := -9.6 + j * 0.52
		B(dx, dx + 0.26, 1.54, 1.6 + 0.05 * (j % 3), zb - 0.26, zb - 0.04, 0xeeeae0 if j % 4 != 3 else 0xb86a4a)
	for j in 3:
		R(Vector3(-4.2 + j * 0.5, 2.25, zb - 0.05), Vector3(-4.2 + j * 0.5, 2.25, zb - 0.012), 0.17, 0.17, 0x8a5a3a if j == 0 else 0x2a2a2c, 10)
	for lx: float in [-8.0, -4.0]:
		B(lx - 0.5, lx + 0.5, h - 0.03, h, zb - 2.0, zb - 1.7, 0xfff4dc, 1.0, 1.9)


## The bar room: the wraparound bar with 20 stools (verified count), the mosaic floor at its base, the back bar on
## rough brick with open shelves, a framed screen in a gold frame (a plain lit panel with the name), a 12-seat
## communal table (verified count; its place is approximate).
func _cordelia_bar(xp: float, x1: float, zf: float, zr: float, h: float) -> void:
	# Mosaic at the bar's base: pale penny tile (the kit's stud finish) with a black key border (approximated).
	F(2.95, 1.4, 4.25, 12.5, 0.004, 0xd9d7d0, 7.22)
	F(4.25, 1.4, x1, 2.6, 0.004, 0xd9d7d0, 7.22)
	var kb := 0x1a1a1a
	for l: float in [3.06, 3.3]:
		F(l, 1.51 + (l - 3.06), l + 0.03, 12.5, 0.007, kb)
		F(l, 1.51 + (l - 3.06), x1, 1.54 + (l - 3.06), 0.007, kb)
	var i := 0
	var kz := 1.9
	while kz < 12.4:
		F(3.09 if i % 2 == 0 else 3.2, kz, 3.19 if i % 2 == 0 else 3.3, kz + 0.1, 0.007, kb)
		kz += 0.2
		i += 1
	var kx := 3.5
	while kx < x1 - 0.1:
		F(kx, 1.54 if i % 2 == 0 else 1.65, kx + 0.1, 1.64 if i % 2 == 0 else 1.75, 0.007, kb)
		kx += 0.2
		i += 1
	# The bar: black top, dark panelled front, a brass foot rail; long side 9.6 m with a 2.4 m return at the street
	# end (approximate). 16 stools on the long side and 4 on the return: 20 (verified count).
	BX(4.25, 4.85, 0.0, 1.07, 2.6, 12.2, 0x241f1c, 12.2)
	BX(4.85, x1, 0.0, 1.07, 2.6, 3.2, 0x241f1c, 12.2)
	BX(4.15, 4.95, 1.07, 1.12, 2.5, 12.3, 0x1b1b1b)
	BX(4.95, x1, 1.07, 1.12, 2.5, 3.3, 0x1b1b1b)
	B(4.2, 4.25, 0.2, 0.24, 2.6, 12.2, 0xb9954a)
	B(4.25, x1, 0.2, 0.24, 2.55, 2.6, 0xb9954a)
	for j in 16:
		put("co_barstool", 3.8, 3.75 + j * 0.55, PI / 2.0)
	for j in 4:
		put("co_barstool", 4.55 + j * 0.58, 2.1, 0.0)
	# The back bar: a counter along the brick, open timber shelves between the piers with bottles (generic), glasses.
	BX(6.0, x1 - 0.02, 0.0, 0.92, 3.3, 12.4, 0x2a2420)
	B(5.98, x1, 0.92, 0.96, 3.3, 12.4, 0x1b1b1b)
	var cols := [0x6a3a1c, 0x2f4a2a, 0xc8b88a, 0x3a2a22, 0xb86a2a, 0xd8d2c0, 0x7a2a22]
	var n := 0
	for bay in [[3.35, 4.9], [5.5, 8.3], [8.9, 11.7]]:
		for r in 4:
			var sy := 1.5 + r * 0.46
			B(x1 - 0.3, x1, sy, sy + 0.035, bay[0], bay[1], 0x5a3b28)
			var bz: float = bay[0] + 0.15
			while bz < bay[1] - 0.1:
				n += 1
				var on_screen: bool = bay[0] > 5.0 and bay[0] < 6.0 and bz > 6.0 and bz < 7.8 and r >= 1 and r <= 2
				if not on_screen and n % 7 != 0:
					B(x1 - 0.2, x1 - 0.13, sy + 0.035, sy + 0.27 + 0.04 * (n % 3), bz - 0.035, bz + 0.035, cols[(n * 5 + r) % cols.size()])
				bz += 0.21
	for j in 9:                                                                         # rows of glasses on the back counter
		B(6.2, 6.5, 0.96, 1.1, 3.6 + j * 1.0, 4.1 + j * 1.0, 0xc4d0d4)
	B(6.25, 6.45, 0.96, 1.5, 7.9, 8.2, 0x1b1b1b)                                       # tap tower
	for j in 6:
		B(6.2, 6.25, 1.3, 1.46, 7.93 + j * 0.045, 7.955 + j * 0.045, 0xc9ccd0)
	# The screen in a gold frame (photos): a plain lit panel with the name, not the real picture.
	B(x1 - 0.36, x1 - 0.3, 1.92, 2.98, 6.02, 7.78, 0xb9954a)
	B(x1 - 0.3, x1, 2.0, 2.9, 6.5, 7.3, 0x2a2420)
	WP("x-", x1 - 0.36, 6.1, 7.7, 2.0, 2.9, 0x3f6f96, 1.0, 0.002, 1.75)
	T(x1 - 0.375, 2.5, 6.9, -PI / 2.0, "CORDELIA", 0.2, Color(0.97, 0.95, 0.88))
	T(x1 - 0.375, 2.2, 6.9, -PI / 2.0, "FOOD  &  SPIRITS", 0.075, Color(0.97, 0.95, 0.88))
	# A letter board in an oak frame on the brick near the street (photos): two plain dark panels, no words.
	B(x1 - 0.05, x1, 1.55, 2.45, 0.7, 2.3, 0xa07a4a)
	WP("x-", x1 - 0.05, 0.76, 1.47, 1.61, 2.39, 0x26282a, 1.0, 0.002)
	WP("x-", x1 - 0.05, 1.53, 2.24, 1.61, 2.39, 0x26282a, 1.0, 0.002)
	# The 12-seat communal table: five chairs a side and one at each end.
	BX(0.75, 1.85, 0.72, 0.77, 6.0, 10.2, 0x1b1b1b)
	for lz: float in [6.5, 9.7]:
		BX(0.95, 1.65, 0.0, 0.72, lz - 0.05, lz + 0.05, 0x1b1b1b)
	for j in 5:
		put("co_chair", 0.42, 6.5 + j * 0.8, PI / 2.0)
		put("co_chair", 2.18, 6.5 + j * 0.8, -PI / 2.0)
	put("co_chair", 1.3, 5.68, 0.0)
	put("co_chair", 1.3, 10.52, PI)
	BX(0.9, 1.5, 0.0, 1.1, 2.0, 2.45, 0x5a3b28, 12.2)                                 # host stand (no reference)
	# Overhead: dark beams under the rough ceiling, a spiral duct, track spots on the back bar (photos).
	for bz: float in [2.9, 6.0, 9.1, 12.2]:
		_structure(xp, x1, h - 0.32, h, bz - 0.14, bz + 0.14, 0x5a4a3a)
	_duct(Vector3(0.2, 3.95, zf + 0.012), Vector3(0.2, 3.95, zr - 0.012), 0.2)
	B(5.3, 5.34, h - 0.36, h - 0.32, 2.9, 12.2, 0x1c1c1e)
	for j in 8:
		var tz := 3.5 + j * 1.15
		B(5.27, 5.37, h - 0.5, h - 0.36, tz - 0.05, tz + 0.05, 0xf2f2ee)
		B(5.29, 5.35, h - 0.52, h - 0.5, tz - 0.03, tz + 0.03, 0xfff0c8, 1.0, 1.95)
	for g in [[1.3, 7.0], [1.3, 9.2], [1.2, 2.25]]:
		_pendant(g[0], g[1], 2.5, h, 0x1c1c1e, 0.16, 0.2)
