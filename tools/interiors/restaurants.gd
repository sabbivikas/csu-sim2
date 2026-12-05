extends SceneTree
## Bake one small interior for each off-campus restaurant that has a job (data/jobs.json, campus false): a storefront
## with a glass front and door, a service counter with a register, menu boards or screens in plain text, seating,
## and a kitchen behind. Jobs agent, 4 Dec 2026; dressed from photos the same day (photo pass below).
##     godot --headless --path . --script res://tools/interiors/restaurants.gd
## Writes world/chunks/in_R_<job id>.scn and world/manifest_parts/restaurants.json (kind "interior"; streamed like
## every interior: scripts/world/streamer.gd loads them near, scripts/world/interiors.gd shows them inside). Run
## tools/bake_collision.gd after it (tools/export_web.sh does, as for the other interior bakes).
##
## Placement: the storefront wall is the OSM building edge nearest the place's sign point (data/places.json "at");
## the room runs from that wall into the building, W wide (at most 9 m, less where the building or a neighbour is
## narrower) and up to 10 m deep (shrunk until the room fits inside the OSM outline).
## Photo pass (4 Dec 2026): STYLE below dresses each place from research/interiors-photos-2026-12-04.md section 10
## (Google Maps place photos with Google's photo dates, Wanderlog; hex colours are estimates read off photos).
## What was seen is built in kit boxes and flat colours; what was not seen (room size, kitchens, most seating, any
## counter not in a photo) stays plain and the zone text says so. Dunkin': three Yelp interior photos (Oct 2026), found
## in the gap search the same day.
## No logos, murals or printed graphics: plain names and generic dishes only (scripts/jobs/content.gd), never the
## real menus.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const Content := preload("res://scripts/jobs/content.gd")
const RESEARCH := "research/interiors-photos-2026-12-04.md"

const FLOOR := 0xb9b2a4          # tile (no reference)
const WALL := 0xe9e2d2
const COUNTER := 0x6b4a32        # wood-look laminate
const COUNTER_TOP := 0x2f2f30
const STEEL := 0xb8babc
const BOARD := 0x1e2220
const KITCHEN_WALL := 0xdedfdc
const BLACK_CEIL := 0x161616
const H := 3.3                   # ceiling height
const MAX_W := {"pizzahut": 7.2, "yum": 7.2}   # neighbours 8 m apart in the Langston (data/places.json)
const MENU_EXTRA := {"rascal": ["Cheese slice", "Pepperoni slice", "Whole pie", "Garlic knots", "Salad", "Soda"],
	"pizzahut": ["Large pizza", "Medium pizza", "Wings", "Breadsticks", "Pasta", "Soda"],
	"subway": ["Footlong", "6-inch", "Wrap", "Salad", "Cookies", "Chips"],
	"ahroma": ["Latte", "Cappuccino", "Americano", "Chai latte", "Pastries", "Sandwiches"],
	"yourstruly": ["Pancakes", "Omelettes", "Burgers", "Club sandwich", "Soup of the day", "Coffee"]}

## Per place: floor, walls, ceiling, counter, menu and seating as seen in the photos (research section 10).
##   counter: back (across the room in front of the kitchen), side (Subway's sandwich line along the right wall),
##   carryout (Pizza Hut: close to the door, no tables). kitchen: pass (a wall with a pass-through), wall (a wall with
##   a door only), open (no wall: the kitchen is seen behind the counter). menu: board, panels, screens (n dark lit
##   screens), none. seats: generic, window, communal, plank, twotops, diner, none.
const STYLE := {
	"subway": {"floor": "vct", "floor_col": 0x7a7670, "ceil": "lay_in", "ceil_col": 0xf0efea, "counter": "side", "front": 0xd8c8a8,
		"top": 0xb8babc, "stripe": 0x2a8a3a, "kitchen": "wall", "menu": "panels", "n": 4, "seats": "window", "accent_x0": 0x8cc63f,
		"tile_x1": 0xf4f3ef, "cooler": true, "mat": true,
		"photo": "Google Maps \"Subway service counter with menu\", Nov 2026",
		"seen": "a long sandwich line counter running back from the front along a side wall (light wood-grain front with a thin green stripe, stainless top, a glass sneeze guard over the wells), a white tile wall with stainless prep behind it, printed menu panels in a row above, a lime-green wall near the door, grey wood-look floor tile, black entry mats, white tables and grey chairs by the window, a drinks cooler",
		"approx": "the room's size and depth, the kitchen behind, which side wall the line runs along"},
	"bombay": {"floor": "wood", "floor_col": 0x4a3426, "wall": 0xc8a878, "ceil": "plain", "ceil_col": BLACK_CEIL, "counter": "back",
		"front": 0x2a2a2c, "top": 0x1a1a1a, "kitchen": "wall", "menu": "screens", "n": 4, "leaf": 0x3a6a2a, "seats": "communal",
		"dark_x0": 0x2a2a2c, "columns": 0x86693a, "bulbs": true,
		"photo": "Google Maps interior photo, Nov 2026, and Wanderlog's Google photos, undated",
		"seen": "a black ceiling with many hanging bare-bulb pendants and red cage pendants, round columns in a mottled bronze-gold leaf finish, warm tan walls, long high communal tables with black ladder-back stools, white cafe tables, the counter at the back under a row of black back-lit menu screens with a green leaf-texture panel below them, a dark wood floor. A large mural on one wall is a real artwork and is not modelled: that wall is plain dark",
		"approx": "the room's size, the counter's front and the kitchen behind"},
	"yum": {"floor": "plain", "floor_col": 0x9a8a78, "wall": 0x2a3038, "ceil": "plain", "ceil_col": BLACK_CEIL, "counter": "back",
		"front": 0x7a5a3a, "front_fin": 12.25, "top": 0x2f2f30, "kitchen": "open", "back_tile": 0xf2f0ea, "menu": "tvs", "n": 3,
		"seats": "plank", "stripes_x1": [0xe8c020, 0xb8a8d8, 0xf4f3ef], "duct": true, "cooler": true, "edison": true,
		"photo": "Google Maps interior photos, Jun 2025",
		"seen": "dark navy/charcoal walls, an exposed black ceiling with a silver spiral duct, cage Edison pendants, a counter with a reclaimed-wood front, the open kitchen behind it on a white subway-tile wall with wood shelves on black pipe brackets, wall TVs above the counter as menu screens, a glass drinks cooler, rustic plank tables with a yellow edge band and metal chairs, a polished concrete floor, yellow/lavender/white vertical stripes on one wall",
		"approx": "the room's size (7.2 m wide to fit beside Pizza Hut in the Langston's base), the kitchen's equipment"},
	"pizzahut": {"floor": "vct", "floor_col": 0x6a6a6a, "wall": 0xc0282a, "ceil": "lay_in", "ceil_col": 0xf0efea, "counter": "carryout",
		"front": 0x8a8680, "front_fin": 12.25, "top": 0x1a1a1a, "kitchen": "open", "menu": "none", "seats": "none", "cooler": true,
		"shelf": true, "ovens": true,
		"photo": "Google Maps interior photo, Apr 2025",
		"seen": "a small carry-out lobby only (no dining tables): red walls, grey square floor tile, a counter with a black top and grey wood-grain front, a register and card reader, a drinks cooler and shelving, the ovens and make-line seen behind the counter. A large printed graphic above is not modelled",
		"approx": "the room's size (7.2 m wide beside YumVillage), the kitchen's layout"},
	"sittoos": {"floor": "wood", "floor_col": 0x9a7a5a, "wall": 0xd8c0a0, "wall_fin": 4.25, "ceil": "plain", "ceil_col": 0xf0ece4,
		"counter": "back", "kitchen": "pass", "menu": "board", "seats": "twotops", "glass": "full", "columns": 0xd8c0a0, "wire": true,
		"photo": "Google Maps storefront, Jul 2026; interior photo, Mar 2024",
		"seen": "beige faux-marble walls and columns, floor-to-ceiling windows on the street, small two-top tables with navy tops, light oak cross-back bistro chairs and some dark grey upholstered chairs, a wood floor, woven/wire pendants",
		"approx": "the counter, menu board and kitchen (the counter was not in any photo), the room's size"},
	"ahroma": {"floor": "vct", "floor_col": 0x9a8a74, "wall": 0xe6dcc4, "ceil": "plain", "ceil_col": 0x2e2a28, "counter": "back", "zc": 0.55,
		"front": 0x2a2a2a, "top": 0x3a4440, "chalk": true, "kitchen": "prep", "menu": "screens", "n": 5, "seats": "generic",
		"vault": 0x2e2a28, "splash": 0xeadcb8, "vestibule": true,
		"photo": "Google Maps vestibule photo, Mar 2022; counter photo, Nov 2025",
		"seen": "a vestibule with cream walls, a wood chair rail and white-framed glass double doors with the name in big black letters (plain text here), a counter with a dark grey-green top and a dark front with a chalkboard panel, five digital menu screens in a row above it, a dark barrel-vaulted ceiling with black ribs, a warm cream tile backsplash, espresso machines, open prep behind",
		"approx": "the seating (not seen), the floor, the room's size; the stone arch outside is not modelled"},
	"rascal": {"floor": "vct", "floor_col": 0xb8a890, "ceil": "plain", "ceil_col": BLACK_CEIL, "counter": "back", "front": 0xc8a878,
		"front_fin": 12.25, "top": 0x1a1a1a, "case": true, "kitchen": "wall", "pass_col": 0xe8c040, "menu": "screens", "n": 5,
		"seats": "generic", "track": true, "mat": true,
		"photo": "Google Maps storefront and interior photos, Mar 2026 (the place is open: Google shows current photos)",
		"seen": "a mustard-yellow back wall, a long counter with a light wood-grain front and black top, a glass dessert case in the middle of the counter, five digital menu screens in a row on the back wall, a black exposed ceiling with track lights, tan square floor tile, black mats. The grey printed words on the back wall are not copied",
		"approx": "the seating (not seen), the kitchen, the room's size"},
	"yourstruly": {"floor": "terrazzo", "floor_col": 0xc8c4bc, "wall": 0x8a4a38, "wall_fin": 9.18, "ceil": "plain", "ceil_col": 0xe8e4dc,
		"counter": "back", "zc": 0.72, "front": 0xeceae4, "top": 0xf4f2ee, "kitchen": "pass", "menu": "board", "seats": "diner",
		"curtains": 0x8a8c8e, "edison": true, "tv": true,
		"photo": "Google Maps interior photos, Jan 2017 (old: the place is listed, not marked closed, on 4 Dec 2026)",
		"seen": "exposed red brick, a polished light terrazzo floor, oxblood channel-tufted booths along the wall with white tables, a long white marble-look counter with chrome swivel stools in burgundy vinyl, round white high-tops, Edison bulb clusters, tall windows with grey curtains, a wall TV",
		"approx": "everything may have changed since 2017; the room's size, the kitchen behind the pass"},
	"dunkin": {"floor": "vct", "floor_col": 0xcdb79a, "ceil": "lay_in", "ceil_col": 0xe8e8e6, "counter": "back", "front": 0xc8cbcc,
		"top": 0x3a3533, "kitchen": "wall", "pass_col": 0xe3d9c6, "pass_fin": 12.25, "menu": "screens", "n": 4, "screen_bg": 0x2a2350,
		"donut": true, "soffit": true, "pickup": true, "seats": "ledge", "cooler": true, "cooler_window": true, "cones": true, "mat": true,
		"photo": "Yelp photos of the 1750 Euclid shop, posted 9 Oct 2026 (three interior photos)",
		"seen": "large beige floor tile, a white 2x2 tile ceiling with flat LED panels and downlights, a dark red-brown soffit over the counter with an orange lit underside, a long counter with a stainless front and a dark speckled granite top, a free-standing glass donut case on a wood-grain plinth at the end nearest the door, a cream large-tile back wall with four dark lit menu screens in a row under the ceiling, a stainless column between the counter and the mobile pick-up shelf (a red hanging sign over it), a black upright drinks cooler by the street window, a dark wood window-ledge counter with tall stools (grey steel frames, light oak seats), red-orange and dark perforated cone pendants at the window, a queue post. Brand logos on the cooler and the menu artwork are not modelled",
		"approx": "the room's size and depth, the kitchen behind the back wall, how many stools there are"},
}

var K                             # the Kit of the room being built (local coordinates)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json"))
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var rings := []
	for b in world.buildings:
		rings.append([int(b.id), Geo.ring2d(b.r)])
	var entries := []
	var spots := {}
	var views := {}
	for j in jobs.jobs:
		if bool(j.campus):
			continue
		var e := _build(j, rings, spots, views)
		if not e.is_empty():
			entries.append(e)
	var f := FileAccess.open("res://world/manifest_parts/restaurants.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"about": "Off-campus restaurant interiors for jobs (tools/interiors/restaurants.gd). spots: job id -> counter (world x, y, z) where the shift task is done.",
		"chunks": entries, "spots": spots, "views": views}, "\t"))
	f.close()
	preload("res://tools/polish/restaurant_rooms.gd").bake() # polish: independent street dining rooms.
	print("restaurants: %d chunks in %d ms" % [entries.size(), Time.get_ticks_msec() - t0])
	quit()


## The building edge nearest p: [osm id, ring, edge index, distance].
func _nearest_edge(p: Vector2, rings: Array) -> Array:
	var best := [0, PackedVector2Array(), -1, INF]
	for r in rings:
		var ring: PackedVector2Array = r[1]
		if ring.size() < 3 or ring[0].distance_to(p) > 400.0:
			continue
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
			if d < best[3]:
				best = [r[0], ring, i, d]
	return best


# --- small builders (local room coordinates: x along the storefront, z into the building) ------------------------

func bx(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col, collide := false, finish := 1.0, glow := 0.0) -> void:
	K.box(Transform3D(), Vector3(minf(x0, x1), y0, minf(z0, z1)), Vector3(maxf(x0, x1), y1, maxf(z0, z1)), col, finish, glow, collide)


## A stool: seat (colour seat) on a metal post, seat height sh. Not solid (as kit chairs).
func stool(x: float, z: float, sh: float, seat: int, metal := 0x2a2a2c, ladder := false) -> void:
	bx(x - 0.18, x + 0.18, sh - 0.05, sh, z - 0.18, z + 0.18, seat)
	bx(x - 0.025, x + 0.025, 0.0, sh - 0.05, z - 0.025, z + 0.025, metal)
	bx(x - 0.17, x + 0.17, 0.0, 0.02, z - 0.17, z + 0.17, metal)
	bx(x - 0.15, x + 0.15, 0.3, 0.32, z - 0.15, z + 0.15, metal)
	if ladder:
		bx(x - 0.17, x + 0.17, sh, sh + 0.4, z + 0.16, z + 0.18, metal)
		for ly in [sh + 0.15, sh + 0.3]:
			bx(x - 0.17, x + 0.17, ly, ly + 0.03, z + 0.15, z + 0.19, metal)


## A chair facing local direction (fx, fz) (one of the axes): seat, legs, back. Not solid. back_rail: cross-back look.
func chair(x: float, z: float, fx: float, fz: float, col: int, legs := -1, cross := false) -> void:
	var lc := col if legs < 0 else legs
	bx(x - 0.21, x + 0.21, 0.43, 0.47, z - 0.21, z + 0.21, col)
	for p in [[-0.19, -0.19], [0.16, -0.19], [-0.19, 0.16], [0.16, 0.16]]:
		bx(x + p[0], x + p[0] + 0.03, 0.0, 0.43, z + p[1], z + p[1] + 0.03, lc)
	var bxs := -fx * 0.2
	var bzs := -fz * 0.2
	if absf(fx) > 0.5:
		bx(x + bxs - 0.015, x + bxs + 0.015, 0.47, 0.9, z - 0.2, z + 0.2, col if not cross else lc)
		if cross:
			bx(x + bxs - 0.02, x + bxs + 0.02, 0.62, 0.68, z - 0.18, z + 0.18, col)
			bx(x + bxs - 0.02, x + bxs + 0.02, 0.84, 0.9, z - 0.2, z + 0.2, col)
	else:
		bx(x - 0.2, x + 0.2, 0.47, 0.9, z + bzs - 0.015, z + bzs + 0.015, col if not cross else lc)
		if cross:
			bx(x - 0.18, x + 0.18, 0.62, 0.68, z + bzs - 0.02, z + bzs + 0.02, col)
			bx(x - 0.2, x + 0.2, 0.84, 0.9, z + bzs - 0.02, z + bzs + 0.02, col)


## A table w x d, top height h, top colour, on a dark pedestal (solid).
func table(x: float, z: float, w: float, d: float, h: float, top: int, leg := 0x2a2a2a) -> void:
	bx(x - w / 2, x + w / 2, h - 0.04, h, z - d / 2, z + d / 2, top, true)
	bx(x - 0.04, x + 0.04, 0.0, h - 0.04, z - 0.04, z + 0.04, leg, true)
	bx(x - 0.22, x + 0.22, 0.0, 0.03, z - 0.22, z + 0.22, leg)


## A pendant lamp hanging from the ceiling to height y: a cord, a shade (colour), a glowing bulb.
func pendant(x: float, z: float, y: float, shade: int, s := 0.12, glow := 1.8) -> void:
	bx(x - 0.006, x + 0.006, y + s, H, z - 0.006, z + 0.006, 0x1a1a1a)
	bx(x - s, x + s, y + 0.04, y + s, z - s, z + s, shade)
	bx(x - s * 0.5, x + s * 0.5, y, y + 0.04, z - s * 0.5, z + s * 0.5, 0xfff0c8, false, 1.0, glow)


## A dark, lit screen (or a printed panel) on a wall frame `at`, centred at local x, from y0 to y1, with plain text.
func screen(at: Transform3D, x: float, w: float, y0: float, y1: float, title: String, lines: Array, bg := 0x111214, tc := Color(1, 0.95, 0.8), glow := 0.5) -> void:
	K.box(at, Vector3(x - w / 2 - 0.02, y0 - 0.02, -0.004), Vector3(x + w / 2 + 0.02, y1 + 0.02, 0.03), 0x0a0a0a)
	K.panel(at, x - w / 2, y0, x + w / 2, y1, 0.032, bg, 1.0, glow)
	K.text(at, Vector3(x, y1 - 0.09, 0.036), title, minf(0.09, w / maxf(6.0, title.length()) * 1.3), tc)
	if not lines.is_empty():
		K.text(at, Vector3(x, (y0 + y1) / 2.0 - 0.06, 0.036), "\n".join(lines), 0.045, Color(0.92, 0.92, 0.9) if bg < 0x808080 else Color(0.15, 0.15, 0.15))


func _build(j: Dictionary, rings: Array, spots: Dictionary, views: Dictionary) -> Dictionary:
	var id := str(j.id)
	var at := Vector2(float(j.at[0]), float(j.at[2]))
	var ne := _nearest_edge(at, rings)
	if int(ne[2]) < 0:
		push_warning("restaurants: no building near " + id)
		return {}
	var ring: PackedVector2Array = ne[1]
	var a: Vector2 = ring[int(ne[2])]
	var b: Vector2 = ring[(int(ne[2]) + 1) % ring.size()]
	var u := (b - a).normalized()
	var mid := (a + b) * 0.5
	var inward := Vector2(-u.y, u.x)
	if not Geometry2D.is_point_in_polygon(mid + inward * 0.5, ring):
		u = -u
		var tmp := a
		a = b
		b = tmp
		inward = Vector2(-u.y, u.x)
	var el := a.distance_to(b)
	var tproj := clampf((at - a).dot(u), 0.0, el)
	var W := minf(float(MAX_W.get(id, 9.0)), el - 0.6)
	if W < 4.0:
		W = minf(9.0, maxf(4.0, el))         # a short edge (a corner): let the room run past it
	tproj = clampf(tproj, W / 2.0 + 0.3, maxf(W / 2.0 + 0.3, el - W / 2.0 - 0.3))
	var origin := a + u * tproj
	var D := 10.0
	while D > 5.0:
		var ok := true
		for q in [Vector2(-W / 2, D), Vector2(W / 2, D), Vector2(0, D), Vector2(-W / 2, D / 2), Vector2(W / 2, D / 2)]:
			var w: Vector2 = origin + u * q.x + inward * q.y
			if not Geometry2D.is_point_in_polygon(w, ring):
				ok = false
		if ok:
			break
		D -= 0.5
	var P = Parts.new(origin, atan2(-u.y, u.x))
	P.begin("Room")
	K = P.K
	var st: Dictionary = STYLE.get(id, {})
	var x0 := -W / 2.0
	var x1 := W / 2.0
	var xm := 0.0
	var zf := 0.25                 # storefront wall, just inside the OSM shell
	var diner := id == "yourstruly"
	var lay: String = st.get("counter", "back")
	var zc := D * float(st.get("zc", 0.62 if not diner else 0.72))    # counter line
	if lay == "carryout":
		zc = zf + 3.2
	var zp := D - 2.4                              # kitchen wall
	var kit: String = st.get("kitchen", "pass")
	var wall_c: int = st.get("wall", WALL)
	var wall_f: float = st.get("wall_fin", 1.0)
	var room := Parts.rect(x0, zf, x1, D)
	K.flooring(room, 0.0, st.get("floor", "vct"), st.get("floor_col", FLOOR), true, 0.35 if st.has("floor") else -1.0)
	K.ceiling(room, H, st.get("ceil", "lay_in"), st.get("ceil_col", Kit.CEILING))
	# Storefront: glass with a door near the left end (Sittoo's: floor-to-ceiling glass).
	var dx := x0 + 1.4
	var full: bool = st.get("glass", "") == "full"
	var front_open := [Kit.opening(dx - x0, 1.0, 0.0, 2.2)]
	var w0 := dx + (0.9 if not st.get("vestibule", false) else 1.2)
	var win_w := (x1 - w0) - 0.4
	var win_c := (w0 + x1 - 0.4) / 2.0
	var sill := 0.1 if full else 0.5
	var wh := (H - 0.35) if full else 2.1
	front_open.append(Kit.opening(win_c - x0, win_w, sill, wh))
	K.wall(Vector2(x0, zf), Vector2(x1, zf), 0.0, H, wall_c, front_open, true, wall_f)
	K.window(Kit.on_wall(Vector2(x0, zf), Vector2(x1, zf), win_c - x0, 0.0, Vector2(0, D)), win_w, {"sill": sill, "h": wh, "mullions": 2 if not full else 3, "frame": 0x2c2c2c})
	K.door(Kit.on_wall(Vector2(x0, zf), Vector2(x1, zf), dx - x0, 0.0, Vector2(0, D)), {"w": 1.0, "h": 2.2, "glass_door": true, "open": 90, "frame": 0x2c2c2c})
	# Side walls (accents where the photos show them), the back wall.
	if st.has("accent_x0"):
		K.wall(Vector2(x0, zf), Vector2(x0, zf + 4.5), 0.0, H, st.accent_x0)
		K.wall(Vector2(x0, zf + 4.5), Vector2(x0, D), 0.0, H, wall_c, [], true, wall_f)
	else:
		K.wall(Vector2(x0, zf), Vector2(x0, D), 0.0, H, st.get("dark_x0", wall_c), [], true, wall_f if not st.has("dark_x0") else 1.0)
	if st.has("tile_x1"):
		K.wall(Vector2(x1, zf), Vector2(x1, D), 0.0, H, st.tile_x1, [], true, Kit.FINISH.vct)
	else:
		K.wall(Vector2(x1, zf), Vector2(x1, D), 0.0, H, wall_c, [], true, wall_f)
	K.wall(Vector2(x0, D), Vector2(x1, D), 0.0, H, st.get("back_tile", KITCHEN_WALL), [], true, Kit.FINISH.vct if st.has("back_tile") else 1.0)
	if kit == "open" and lay == "carryout":
		# Pizza Hut: the kitchen walls behind the counter are plain (the red is the lobby's).
		for sx in [x0 + 0.01, x1 - 0.01]:
			var wf := Kit.on_wall(Vector2(sx, zc + 0.4), Vector2(sx, D), (D - zc - 0.4) / 2.0, 0.0, Vector2(xm, zc))
			K.panel(wf, -(D - zc - 0.4) / 2.0, 0.0, (D - zc - 0.4) / 2.0, H, 0.002, KITCHEN_WALL)
	# The kitchen wall: a pass-through (pass), a door only (wall, prep), none (open).
	var pass_c := (x0 + x1) / 2.0 - 0.6
	var pass_col: int = st.get("pass_col", wall_c)
	if kit == "pass":
		K.wall(Vector2(x0, zp), Vector2(x1, zp), 0.0, H, pass_col, [Kit.opening(pass_c - x0, 2.2, 1.05, 0.75), Kit.opening(x1 - 0.8 - x0, 0.9, 0.0, 2.1)], true, wall_f)
		# The shelf on the opening's sill and the lamp under its head, inside the opening (they ran 5 cm into the wall
		# either side: furniture check, 4 Dec 2026).
		bx(pass_c - 1.1, pass_c + 1.1, 1.05, 1.1, zp - 0.25, zp + 0.25, STEEL)
		bx(pass_c - 1.0, pass_c + 1.0, 1.75, 1.8, zp - 0.2, zp + 0.2, 0xffe9c0, false, 1.0, 1.2)   # heat lamp
	elif kit == "wall" or kit == "prep":
		K.wall(Vector2(x0, zp), Vector2(x1, zp), 0.0, H, pass_col, [Kit.opening(x1 - 0.8 - x0, 0.9, 0.0, 2.1)], true, st.get("pass_fin", wall_f if pass_col == wall_c else 1.0))
	# Kitchen behind: steel counters along the back wall, a range or oven.
	bx(x0 + 0.3, x1 - 1.6, 0, 0.92, D - 0.75, D - 0.1, STEEL, true)
	var oven := id in ["rascal", "pizzahut"]
	bx(x1 - 1.5, x1 - 0.2, 0, 1.5 if oven else 0.95, D - 1.1, D - 0.1, 0x5a5c5e if oven else 0x3a3b3c, true)
	if oven:
		bx(x1 - 1.4, x1 - 0.3, 0.7, 0.95, D - 1.12, D - 1.1, 0xff7a2a, false, 1.0, 1.5)
	if st.get("ovens", false):
		# Pizza Hut (photo): conveyor ovens stacked on a stand and the make-line, seen behind the counter.
		for oy in [0.75, 1.3]:
			bx(x0 + 0.5, x0 + 2.6, oy, oy + 0.5, D - 1.2, D - 0.15, 0x9a9c9e, true)
			bx(x0 + 0.6, x0 + 2.5, oy + 0.12, oy + 0.2, D - 1.22, D - 1.2, 0xff7a2a, false, 1.0, 1.4)
		bx(x0 + 0.5, x0 + 2.6, 0.0, 0.75, D - 1.1, D - 0.2, 0x5a5c5e, true)
		bx(x0 + 0.4, x1 - 1.0, 0.0, 0.9, zc + 1.5, zc + 2.2, STEEL, true)                    # make-line
		bx(x0 + 0.4, x1 - 1.0, 0.9, 1.05, zc + 1.95, zc + 2.2, 0x8a8c8e)
		for i in 8:
			var tx := x0 + 0.6 + i * (x1 - x0 - 1.8) / 8.0
			bx(tx, tx + 0.25, 0.9, 0.95, zc + 1.6, zc + 1.9, [0xc8402a, 0xe8d8a0, 0x4a8a3a, 0xd8a040][i % 4])
	if kit == "open" and st.has("back_tile"):
		# YumVillage (photo): wood shelves on black pipe brackets on the white subway-tile wall.
		for sy in [1.55, 2.0]:
			bx(x0 + 0.4, x1 - 1.8, sy, sy + 0.04, D - 0.32, D - 0.02, 0x8a6a48)
			for bxp in [x0 + 0.5, (x0 + x1 - 1.4) / 2.0, x1 - 1.9]:
				bx(bxp - 0.015, bxp + 0.015, sy - 0.22, sy, D - 0.3, D - 0.02, 0x1a1a1a)
	# Counter with a register.
	var reg := 0.0
	var spot := Vector3.ZERO
	var cam := Vector3(x1 - 0.5, 1.75, zf + 0.6) if lay != "carryout" else Vector3(xm + 0.6, 1.75, zf + 0.5)
	var front: int = st.get("front", COUNTER)
	var front_fin: float = st.get("front_fin", 1.0)
	var top: int = st.get("top", COUNTER_TOP)
	if lay == "side":
		# Subway (photo): the sandwich line along the right wall, from near the front to near the back; staff work
		# between it and the white tile wall with stainless prep. Register at the front end.
		var cxa := x1 - 2.3
		var cxb := x1 - 1.6
		var cz0 := zf + 2.4
		var cz1 := zp - 1.3
		bx(cxa, cxb, 0.0, 0.92, cz0, cz1, front, true, front_fin)
		bx(cxa - 0.005, cxa, 0.72, 0.77, cz0, cz1, st.stripe)
		bx(cxa - 0.03, cxb + 0.03, 0.92, 0.97, cz0 - 0.03, cz1 + 0.03, top)
		bx(cxa + 0.15, cxb - 0.1, 0.95, 0.975, cz0 + 1.2, cz1 - 0.2, 0x8a8c8e)            # ingredient wells
		for i in int((cz1 - cz0 - 1.4) / 0.45):
			var wz := cz0 + 1.3 + i * 0.45
			bx(cxa + 0.18, cxb - 0.13, 0.975, 0.985, wz, wz + 0.36, [0xc8402a, 0xe8d8a0, 0x4a8a3a, 0xf0e8c8, 0x8a5a3a][i % 5])
		bx(cxa - 0.02, cxa + 0.02, 0.97, 1.35, cz0 + 1.2, cz1 - 0.1, 0xbfd4dc)              # sneeze guard
		bx(cxa - 0.02, cxa + 0.4, 1.35, 1.37, cz0 + 1.2, cz1 - 0.1, 0xbfd4dc)
		bx(x1 - 0.65, x1 - 0.02, 0.0, 0.9, zf + 3.0, zp - 1.0, STEEL, true)                # prep along the tile wall
		reg = cz0 + 0.5
		bx(cxa + 0.2, cxa + 0.5, 0.97, 1.12, reg - 0.2, reg + 0.2, 0x1a1a1a)
		bx(cxa + 0.22, cxa + 0.26, 1.12, 1.34, reg - 0.17, reg + 0.17, 0x203040, false, 1.0, 0.6)
		spot = Vector3(x1 - 1.1, 0, reg + 0.4)
		cam = Vector3(x0 + 0.5, 1.75, zf + 1.9)
		# Printed menu panels in a row on the tile wall above the prep, facing the line.
		var mat := Kit.on_wall(Vector2(x1, zf), Vector2(x1, D), 0.0, 0.0, Vector2(xm, zf + 4.0))
		var menu: Array = MENU_EXTRA.get(id, Content.DEFAULT_MENU)
		var n: int = st.get("n", 4)
		var span := cz1 - cz0
		for i in n:
			var pz := cz0 + span * (i + 0.5) / n
			var f := Kit.on_wall(Vector2(x1, zf), Vector2(x1, D), pz - zf, 0.0, Vector2(xm, pz))
			screen(f, 0.0, span / n - 0.15, 2.0, 2.75, str(menu[i % menu.size()]) if i > 0 else str(j.place), [] if i == 0 else [str(menu[(i + 3) % menu.size()])], 0xf2efe6, Color(0.1, 0.35, 0.15), 0.25)
	else:
		var cx0 := x0 + 0.3
		var cx1 := x1 - 1.3
		if st.get("donut", false):
			# Dunkin' (photos, Oct 2026): a free-standing glass donut case at the counter's end nearest the door: a
			# wood-grain plinth, a dark granite ledge, angled glass over wire trays, a light wood top shelf.
			var dc0 := cx0
			var dc1 := cx0 + 1.8
			bx(dc0, dc1, 0.0, 0.12, zc - 0.33, zc + 0.33, 0xcdb79a, true)
			bx(dc0, dc1, 0.12, 0.45, zc - 0.35, zc + 0.35, 0x6e4a30, true, Kit.FINISH.wood_panel)
			bx(dc0 - 0.02, dc1 + 0.02, 0.45, 0.5, zc - 0.4, zc + 0.37, 0x4a4440)
			bx(dc0, dc1, 0.5, 1.35, zc - 0.05, zc + 0.35, 0xcfe0e8, true, 1.0, 0.3)
			bx(dc0, dc1, 0.5, 1.35, zc - 0.36, zc - 0.34, 0xcfe0e8, false, 1.0, 0.3)
			for ex in [dc0, dc1 - 0.04]:
				bx(ex, ex + 0.04, 0.5, 1.37, zc - 0.36, zc + 0.35, 0xb9bcbe)
			bx(dc0, dc1, 1.35, 1.39, zc - 0.36, zc + 0.35, 0xb9bcbe)
			for ty in [0.62, 0.84, 1.06]:
				bx(dc0 + 0.06, dc1 - 0.06, ty, ty + 0.015, zc - 0.28, zc + 0.3, 0x9a9c9e)
				for i in 6:
					var tx0 := dc0 + 0.1 + i * 0.27
					bx(tx0, tx0 + 0.2, ty + 0.015, ty + 0.06, zc - 0.2, zc + 0.1, [0xc8904a, 0x6a3a2a, 0xe8b8c8, 0xd8a868][(i + int(ty * 10)) % 4])
			bx(dc0 + 0.06, dc1 - 0.06, 1.18, 1.21, zc - 0.28, zc + 0.3, 0xc8a878)
			bx(dc0 - 0.06, dc0, 0.0, 1.05, zc - 0.4, zc + 0.4, 0x3a3533, true)         # the granite end panel
			cx0 = dc1 + 0.02
		bx(cx0, cx1, 0, 1.0, zc - 0.35, zc + 0.35, front, true, front_fin)
		bx(cx0 - 0.05, cx1 + 0.05, 1.0, 1.05, zc - 0.4, zc + 0.4, top)
		reg = (cx0 + cx1) / 2.0
		if st.get("pickup", false):
			# Dunkin' (photo): a stainless column, then the mobile pick-up shelf under a red hanging sign, at the far end.
			bx(cx1 + 0.08, cx1 + 0.38, 0.0, H, zc - 0.15, zc + 0.15, 0xb9bcbe, true)
			bx(cx1 + 0.4, x1 - 0.05, 0.0, 0.9, zc - 0.3, zc + 0.3, 0xb9bcbe, true)
			bx(cx1 + 0.4, x1 - 0.05, 0.9, 0.94, zc - 0.32, zc + 0.32, 0x8a8c8e)
			var pf := Transform3D(Basis(Vector3.UP, PI), Vector3((cx1 + 0.4 + x1) / 2.0, 0.0, zc - 0.31))
			K.box(pf, Vector3(-0.5, 2.15, -0.02), Vector3(0.5, 2.6, 0.0), 0xd2332e)
			K.text(pf, Vector3(0, 2.46, 0.004), "PICK UP", 0.11, Color(1, 1, 1))
			K.text(pf, Vector3(0, 2.26, 0.004), "MOBILE & DELIVERY", 0.055, Color(1, 1, 1))
			for hx in [-0.4, 0.4]:
				K.box(pf, Vector3(hx - 0.004, 2.6, -0.012), Vector3(hx + 0.004, H, -0.008), 0x1a1a1a)
		if st.get("soffit", false):
			# Dunkin' (photo): a dark red-brown soffit along the counter with an orange LED strip under it.
			bx(x0, x1, H - 0.4, H, zc - 0.75, zc - 0.55, 0x5a2a1e)
			bx(x0, x1, H - 0.42, H - 0.4, zc - 0.75, zc - 0.55, 0xf07a2a, false, 1.0, 1.6)
			bx(cx0 - 1.0, cx0 - 0.95, 0.0, 1.0, zc - 1.6, zc - 1.55, 0x1a1a1a)                # queue post
			bx(cx0 - 1.1, cx0 - 0.85, 0.0, 0.03, zc - 1.7, zc - 1.45, 0x1a1a1a)
		if st.get("case", false):
			# Rascal House (photo): a glass dessert case in the middle of the counter; the register to its right.
			bx(reg - 0.7, reg + 0.7, 1.05, 1.4, zc - 0.32, zc + 0.3, 0xcfe0e8, false, 1.0, 0.5)
			bx(reg - 0.68, reg + 0.68, 1.2, 1.22, zc - 0.3, zc + 0.28, 0xf4f3ef)
			for i in 5:
				bx(reg - 0.6 + i * 0.25, reg - 0.45 + i * 0.25, 1.06, 1.16, zc - 0.15, zc + 0.05, [0x6a3a2a, 0xe8d8b0, 0xc84a3a][i % 3])
			reg += 1.2
		if st.get("chalk", false):
			bx(reg - 0.8, reg + 0.8, 0.25, 0.85, zc - 0.36, zc - 0.355, 0x2a302c)                # chalkboard panel
		bx(reg - 0.2, reg + 0.2, 1.05, 1.2, zc - 0.15, zc + 0.15, 0x1a1a1a)
		bx(reg - 0.17, reg + 0.17, 1.2, 1.42, zc + 0.02, zc + 0.06, 0x203040, false, 1.0, 0.6)
		if lay == "carryout":
			bx(reg + 0.35, reg + 0.5, 1.05, 1.18, zc - 0.25, zc - 0.15, 0x2a2a2c)                # card reader
		if id in ["bombay", "sittoos"]:      # a glass-front food case on the counter (generic)
			bx(reg + 0.5, cx1 - 0.1, 1.05, 1.1, zc - 0.3, zc + 0.3, STEEL)
			bx(reg + 0.5, cx1 - 0.1, 1.1, 1.45, zc - 0.32, zc - 0.3, 0xbfd4dc)
		spot = Vector3(reg, 0, zc + 0.8)
	if kit == "prep":
		# Cafe Ah-Roma (photo): a cream tile backsplash and espresso machines on the back counter, open prep.
		bx(x0 + 0.3, x1 - 1.3, 0.0, 0.92, zp - 0.65, zp - 0.02, 0x2a2a2a, true)
		bx(x0 + 0.28, x1 - 1.28, 0.92, 0.96, zp - 0.67, zp - 0.02, st.top)
		var spf := Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), (x1 - 1.0 - x0) / 2.0 + 0.0, 0.0, Vector2(xm, zf))
		K.panel(spf, -(x1 - 1.6 - x0) / 2.0, 0.96, (x1 - 1.6 - x0) / 2.0, 1.75, 0.006, st.splash, Kit.FINISH.vct)
		for ex in [x0 + 1.2, x0 + 2.6]:
			bx(ex - 0.4, ex + 0.4, 0.96, 1.45, zp - 0.6, zp - 0.1, 0xb8babc)
			bx(ex - 0.35, ex + 0.35, 1.45, 1.5, zp - 0.55, zp - 0.15, 0x2a2a2a)
			bx(ex - 0.3, ex + 0.3, 1.1, 1.2, zp - 0.66, zp - 0.6, 0x1a1a1a)
	if st.has("leaf"):
		# Bombay Chaat (photo): a green leaf-texture panel on the wall behind the counter, under the screens.
		var lf := Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), (x1 - 1.0 - x0) / 2.0 + 0.0, 0.0, Vector2(xm, zf))
		K.panel(lf, -(x1 - 1.6 - x0) / 2.0, 1.0, (x1 - 1.6 - x0) / 2.0, 1.95, 0.006, st.leaf, Kit.FINISH.carpet)
	# Menu: a plain board (no photo of one), printed panels (Subway, above), dark lit screens in a row, TVs hung over
	# the counter (YumVillage), or none (Pizza Hut: a printed graphic, not modelled).
	var menu: Array = MENU_EXTRA.get(id, Content.MENUS.get(id, Content.DEFAULT_MENU))
	var mk: String = st.get("menu", "board")
	var bat := Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), (x0 + x1) / 2.0 + 0.9 - x0 - (0.0 if W > 6.5 else 0.9), 0.0, Vector2(0, zf))
	if mk == "board":
		var bw := minf(W - 2.0, 3.2)
		K.panel(bat, -bw / 2, 2.0, bw / 2, 3.0, 0.01, BOARD)
		K.text(bat, Vector3(0, 2.85, 0.02), str(j.place), 0.11, Color(1, 0.95, 0.8))
		var lines := []
		for i in menu.size():
			lines.append(str(menu[i]))
		K.text(bat, Vector3(-bw / 4, 2.45, 0.02), "\n".join(lines.slice(0, 3)), 0.06)
		K.text(bat, Vector3(bw / 4, 2.45, 0.02), "\n".join(lines.slice(3, 6)), 0.06)
	elif mk == "screens":
		var n: int = st.n
		var sx0 := x0 + 0.4
		var sx1 := x1 - 0.4
		var sw := (sx1 - sx0) / n
		var mf := Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), 0.0, 0.0, Vector2(xm, zf))
		var tc := Color(1.0, 0.45, 0.85) if id == "bombay" else Color(1, 0.95, 0.8)
		for i in n:
			var title := str(j.place) if i == (n - 1) / 2 else str(menu[i % menu.size()])
			var ln := [] if i == (n - 1) / 2 else [str(menu[(i + n) % menu.size()])]
			if id == "bombay" and i % 2 == 1:
				tc = Color(0.75, 0.5, 1.0)
			elif id == "bombay":
				tc = Color(1.0, 0.45, 0.85)
			# A frame per screen (on_wall may flip local x to face the room, so offsets go in t, not in x).
			mf = Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), sx0 + sw * (i + 0.5) - x0, 0.0, Vector2(xm, zf))
			if st.has("screen_bg"):
				# Dunkin' (photo): the screens hang high, frame to frame, just under the ceiling.
				screen(mf, 0.0, sw - 0.03, 2.35, 3.05, title, ln, st.screen_bg, tc)
			else:
				screen(mf, 0.0, sw - 0.12, 2.05, 2.6, title, ln, 0x111214, tc)
	elif mk == "tvs":
		# Wall TVs over the counter, hung from the ceiling (the kitchen behind is open).
		var n: int = st.n
		for i in n:
			var tx := x0 + 0.6 + (x1 - x0 - 2.2) * (i + 0.5) / n
			var tf := Transform3D(Basis(Vector3.UP, PI), Vector3(tx, 0.0, zc + 0.1))
			screen(tf, 0.0, 1.05, 2.15, 2.75, str(j.place) if i == 1 else str(menu[i % menu.size()]), [] if i == 1 else [str(menu[(i + 3) % menu.size()])])
			bx(tx - 0.3, tx - 0.28, 2.75, H, zc + 0.08, zc + 0.12, 0x1a1a1a)
			bx(tx + 0.28, tx + 0.3, 2.75, H, zc + 0.08, zc + 0.12, 0x1a1a1a)
	# Seating.
	var sk: String = st.get("seats", "generic" if not diner else "diner")
	var sz0 := zf + 1.2                   # seating from here to the counter queue (zc - 1.3)
	var sz1 := zc - 1.3
	match sk:
		"generic":
			var nx := maxi(1, int((W - 1.6) / 2.4))
			var tz := zf + (1.5 if not st.get("vestibule", false) else 2.9)
			for i in nx:
				var tx: float = x0 + 1.4 + i * ((W - 2.8) / maxf(1, nx - 1)) if nx > 1 else 0.0
				if absf(tx - dx) < 0.9:
					tx += 1.0
				K.place("table_round", Transform3D(Basis(), Vector3(tx, 0, tz)))
				K.place("chair_class", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(tx - 0.75, 0, tz)))
				K.place("chair_class", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(tx + 0.75, 0, tz)))
		"window":
			# Subway (photo): white tables and grey chairs by the window, more along the lime wall.
			for tp in [[w0 + 0.9, zf + 1.0], [w0 + 2.6, zf + 1.0], [x0 + 0.75, zf + 3.4], [x0 + 0.75, zf + 5.2]]:
				var vertical: bool = tp[0] < x0 + 1.0
				table(tp[0], tp[1], 0.75, 0.75, 0.75, 0xf2f2f0)
				if vertical:
					chair(tp[0], tp[1] - 0.6, 0, 1, 0x8a8c8e)
					chair(tp[0], tp[1] + 0.6, 0, -1, 0x8a8c8e)
				else:
					chair(tp[0] - 0.6, tp[1], 1, 0, 0x8a8c8e)
					chair(tp[0] + 0.6, tp[1], -1, 0, 0x8a8c8e)
		"communal":
			# Bombay Chaat (photo): a long high communal table down the middle with black ladder-back stools, a gold
			# column at each end; white cafe tables along the right wall.
			var cz0 := sz0 + 0.6
			var cz1 := sz1 - 0.4
			bx(xm - 0.45, xm + 0.45, 1.0, 1.05, cz0, cz1, 0x6a4a30, true, Kit.FINISH.wood_panel)
			for lz in [cz0 + 0.2, cz1 - 0.2]:
				bx(xm - 0.35, xm + 0.35, 0.0, 1.0, lz - 0.04, lz + 0.04, 0x1a1a1a, true)
			var z := cz0 + 0.35
			while z < cz1 - 0.2:
				stool(xm - 0.75, z, 0.75, 0x1a1a1a, 0x1a1a1a, true)
				stool(xm + 0.75, z, 0.75, 0x1a1a1a, 0x1a1a1a, true)
				z += 0.7
			# The columns (Google Maps interior photo, Nov 2026, viewed 4 Dec 2026): round, about 0.5 m across, clad in
			# a mottled bronze-gold leaf finish, fine-grained and low in contrast (it read as yellow sponge when built
			# as a square box with the terrazzo chips at full contrast). A 16-sided round column, the chips toned down.
			for cz in [cz0 - 0.55, cz1 + 0.55]:
				K.k.add_cyl(Vector3(xm, 0.0, cz), Vector3(xm, H, cz), 0.25, 0.25, st.columns, 16, 0.0, 4.14, false)
				K._box_faces(Transform3D(), Vector3(xm - 0.18, 0.0, cz - 0.18), Vector3(xm + 0.18, H, cz + 0.18))
			for tz in [sz0 + 0.8, sz0 + 2.6]:
				table(x1 - 0.75, tz, 0.7, 0.7, 0.75, 0xf2f2f0)
				bx(x1 - 1.05, x1 - 0.45, 0.751, 0.755, tz - 0.05, tz + 0.12, 0x3a8a4a)          # the green swoosh
				chair(x1 - 0.75, tz - 0.6, 0, 1, 0x1a1a1a)
				chair(x1 - 0.75, tz + 0.6, 0, -1, 0x1a1a1a)
		"plank":
			# YumVillage (photo): rustic plank tables with a yellow edge band and metal chairs.
			for tp in [[x0 + 1.2, sz0 + 0.4], [x0 + 1.2, sz0 + 2.4], [xm + 1.0, sz0 + 0.4], [xm + 1.0, sz0 + 2.4]]:
				if absf(tp[0] - dx) < 0.6 and tp[1] < zf + 1.8:
					continue
				bx(tp[0] - 0.6, tp[0] + 0.6, 0.71, 0.76, tp[1] - 0.38, tp[1] + 0.38, 0x8a6a48, true, Kit.FINISH.wood_panel)
				bx(tp[0] - 0.61, tp[0] + 0.61, 0.71, 0.74, tp[1] - 0.39, tp[1] - 0.37, 0xe8c020)
				bx(tp[0] - 0.61, tp[0] + 0.61, 0.71, 0.74, tp[1] + 0.37, tp[1] + 0.39, 0xe8c020)
				for lx in [-0.5, 0.46]:
					bx(tp[0] + lx, tp[0] + lx + 0.04, 0.0, 0.71, tp[1] - 0.3, tp[1] + 0.3, 0x1a1a1a, true)
				for cx in [-0.3, 0.3]:
					chair(tp[0] + cx, tp[1] - 0.62, 0, 1, 0x7a7c7e)
					chair(tp[0] + cx, tp[1] + 0.62, 0, -1, 0x7a7c7e)
		"twotops":
			# Sittoo's (photo): small two-tops with navy tops, light oak cross-back bistro chairs, some dark grey
			# upholstered ones.
			var k := 0
			for tz in [sz0 + 0.3, sz0 + 1.9, sz0 + 3.5]:
				for tx in [x0 + 2.6, xm + 0.6, x1 - 1.2]:
					if tz > sz1:
						continue
					table(tx, tz, 0.65, 0.65, 0.75, 0x1e2a40)
					var c := 0xb08a5a if k % 3 != 2 else 0x4a4a4c
					chair(tx - 0.55, tz, 1, 0, c, -1, c == 0xb08a5a)
					chair(tx + 0.55, tz, -1, 0, c, -1, c == 0xb08a5a)
					k += 1
		"ledge":
			# Dunkin' (photo): a dark wood ledge counter along the street window with tall stools (grey steel frames,
			# light oak seats with a slot in the back).
			bx(w0 + 0.1, x1 - 1.0, 1.0, 1.05, zf + 0.12, zf + 0.5, 0x5b3a26, true, Kit.FINISH.wood_panel)
			for lx in [w0 + 0.2, x1 - 1.1]:
				bx(lx, lx + 0.04, 0.0, 1.0, zf + 0.15, zf + 0.45, 0x5b3a26)
			var lsx := w0 + 0.55
			while lsx < x1 - 1.2:
				stool(lsx, zf + 0.8, 0.75, 0xc9ae88, 0x9a9c9e)
				bx(lsx - 0.17, lsx + 0.17, 0.75, 1.1, zf + 0.96, zf + 0.98, 0xc9ae88)
				lsx += 0.7
		"diner":
			# Yours Truly (2017 photos): oxblood channel-tufted booths along the right wall with white tables, round
			# white high-tops in the middle, chrome swivel stools in burgundy vinyl along the counter.
			var bz := zf + 0.9
			while bz + 1.9 < zc - 1.0:      # booths back to back (1.9 m each): no slot between them
				for side in [0.0, 1.0]:
					var z0b: float = bz + side * 1.4
					var back: float = z0b + (0.0 if side == 0.0 else 0.5)
					bx(x1 - 1.6, x1 - 0.02, 0.0, 0.45, z0b, z0b + 0.5, 0x6a1e28, true)
					bx(x1 - 1.6, x1 - 0.02, 0.45, 1.15, back if side == 0.0 else back - 0.12, (back + 0.12) if side == 0.0 else back, 0x6a1e28)
					for cl in 5:
						var cxl := x1 - 1.5 + cl * 0.3
						bx(cxl, cxl + 0.01, 0.5, 1.1, (back + 0.121) if side == 0.0 else back - 0.131, (back + 0.131) if side == 0.0 else back - 0.121, 0x4a1218)
				bx(x1 - 1.5, x1 - 0.02, 0.72, 0.76, bz + 0.6, bz + 1.3, 0xf2f2f0, true)
				bx(x1 - 0.9, x1 - 0.8, 0.0, 0.72, bz + 0.9, bz + 1.0, 0x2a2a2a)
				bz += 1.9
			for tp in [[xm - 0.8, zf + 2.0], [xm - 0.8, zf + 4.0]]:
				table(tp[0], tp[1], 0.75, 0.75, 1.05, 0xf2f2f0)                                        # high-top
				stool(tp[0] - 0.65, tp[1], 0.75, 0x6a1e28, 0xc8cacc)
				stool(tp[0] + 0.65, tp[1], 0.75, 0x6a1e28, 0xc8cacc)
			var sx := x0 + 0.7
			while sx < x1 - 1.6:
				stool(sx, zc - 0.75, 0.75, 0x6a1e28, 0xc8cacc)
				sx += 0.65
	# Extras from the photos.
	if st.get("cooler", false):
		var cz := zc - 1.1                # abutting the counter's front line
		if lay == "side":
			cz = zp - 1.0
		elif lay == "carryout":
			cz = zf + 0.6
		var cxs := x0 + 0.05 if lay != "carryout" else x1 - 0.85
		if st.get("cooler_window", false):
			# Dunkin' (photo): the cooler stands by the street window, a low granite-top cabinet beside it.
			cxs = x1 - 0.85
			cz = zf + 0.6
			bx(x1 - 0.9, x1 - 0.05, 0.0, 0.9, zf + 1.45, zf + 2.1, 0x7a5233, true, Kit.FINISH.wood_panel)
			bx(x1 - 0.92, x1 - 0.05, 0.9, 0.94, zf + 1.43, zf + 2.12, 0x3a3533)
		bx(cxs, cxs + 0.8, 0.0, 2.0, cz, cz + 0.75, 0x2a2a2c, true)
		var gx := cxs + 0.8 if lay != "carryout" and not st.get("cooler_window", false) else cxs
		bx(gx - 0.01, gx + 0.01, 0.1, 1.9, cz + 0.05, cz + 0.7, 0xdff0ff, false, 1.0, 0.8)
	if st.get("shelf", false):
		K.place("shelf", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0 + 0.02, 0, zf + 2.0)))
	if st.get("mat", false):
		bx(dx - 0.6, dx + 0.6, 0.0, 0.008, zf + 0.05, zf + 1.4, 0x1a1a1a)
	if st.has("stripes_x1"):
		var cols: Array = st.stripes_x1
		var sf := Kit.on_wall(Vector2(x1, zf), Vector2(x1, D), 0.0, 0.0, Vector2(xm, zf + 3.0))
		var i := 0
		var sz := 0.6
		while sz < zc - 0.8:
			var pf := Kit.on_wall(Vector2(x1, zf), Vector2(x1, D), sz - zf, 0.0, Vector2(xm, zf + 3.0))
			K.panel(pf, -0.25, 0.0, 0.25, H, 0.005, cols[i % cols.size()])
			sz += 0.5
			i += 1
	if st.has("columns") and sk == "twotops":
		bx(xm - 0.25, xm + 0.25, 0.0, H, sz0 + 2.75, sz0 + 3.25, st.columns, true, Kit.FINISH.terrazzo)
	if st.get("vestibule", false):
		# Cafe Ah-Roma (photo): a vestibule inside the door, cream with a wood chair rail, white-framed glass double
		# doors standing open, the name above them in big black letters (plain text).
		var vx := dx + 1.05
		var vz := zf + 1.8
		# Up to the vault's springing (2.45 m): taller, they stood up through the vault (furniture check, 4 Dec 2026).
		K.wall(Vector2(vx, zf), Vector2(vx, vz), 0.0, 2.45, 0xeee4cc)
		K.wall(Vector2(x0, vz), Vector2(vx, vz), 0.0, 2.45, 0xeee4cc, [Kit.opening(dx - x0, 1.6, 0.0, 2.3)])
		K.door(Kit.on_wall(Vector2(x0, vz), Vector2(vx, vz), dx - x0, 0.0, Vector2(dx, zf)), {"w": 1.6, "h": 2.3, "double": true, "glass_door": true, "open": 90, "swing_in": true, "frame": 0xf4f3ef, "leaf": 0xf4f3ef})
		var nt := Kit.on_wall(Vector2(x0, vz), Vector2(vx, vz), (vx - x0) / 2.0, 0.0, Vector2(dx, zf))
		K.text(nt, Vector3(0, 2.375, 0.012), str(j.place), 0.1, Color(0.05, 0.05, 0.05))
		K.wall_finish(Vector2(vx, zf), Vector2(vx, vz), 0.0, Vector2(dx, zf + 0.9), {"rail": 0.9, "rail_colour": 0x7a5a3a})
		K.wall_finish(Vector2(x0, zf), Vector2(x0, vz), 0.0, Vector2(dx, zf + 0.9), {"rail": 0.9, "rail_colour": 0x7a5a3a})
	if st.has("vault"):
		# Cafe Ah-Roma (photo): a dark barrel vault with black ribs (kit boxes along an arc, springing at 2.45 m).
		var ys := 2.45
		var rise := H - 0.08 - ys
		var half := (x1 - x0) / 2.0
		var nseg := 10
		var zl0 := zf
		var zl1 := zp if kit in ["pass", "wall", "prep"] else D     # to the kitchen wall, not through it
		K.note = " [vault]"           # curved on purpose: the furniture check allows its tilted boxes
		for i in nseg:
			var t0 := PI * float(i) / nseg
			var t1 := PI * float(i + 1) / nseg
			var p0 := Vector2(xm - half * cos(t0), ys + rise * sin(t0))
			var p1 := Vector2(xm - half * cos(t1), ys + rise * sin(t1))
			var len := p0.distance_to(p1)
			var ang := atan2(p1.y - p0.y, p1.x - p0.x)
			var c := (p0 + p1) / 2.0
			K.box(Transform3D(Basis(Vector3(0, 0, 1), ang), Vector3(c.x, c.y, (zl0 + zl1) / 2.0)), Vector3(-len / 2 - 0.01, -0.03, -(zl1 - zl0) / 2.0), Vector3(len / 2 + 0.01, 0.0, (zl1 - zl0) / 2.0), st.vault)
			var rz := zl0 + 0.6
			while rz < zl1:
				K.box(Transform3D(Basis(Vector3(0, 0, 1), ang), Vector3(c.x, c.y, rz)), Vector3(-len / 2 - 0.01, -0.09, -0.06), Vector3(len / 2 + 0.01, -0.02, 0.06), 0x0e0e0e)
				rz += 1.5
		K.note = ""
	if st.get("duct", false):
		bx(xm - 0.25, xm + 0.25, H - 0.6, H - 0.12, zf + 0.4, D - 0.3, 0xa8aaac)
		var dz := zf + 0.9
		while dz < D - 0.5:
			bx(xm - 0.27, xm + 0.27, H - 0.62, H - 0.1, dz - 0.03, dz + 0.03, 0x8a8c8e)
			dz += 1.2
	if st.get("tv", false):
		var tvf := Kit.on_wall(Vector2(x0, zf), Vector2(x0, D), 3.2, 0.0, Vector2(xm, zf + 3.0))
		K.box(tvf, Vector3(-0.6, 1.9, 0.0), Vector3(0.6, 2.6, 0.06), 0x101012)
		K.panel(tvf, -0.56, 1.94, 0.56, 2.56, 0.062, 0x203048, 1.0, 0.4)
	if st.has("curtains"):
		for cxp in [w0 + 0.1, x1 - 0.5]:
			bx(cxp - 0.2, cxp + 0.2, 0.3, 2.75, zf + 0.12, zf + 0.22, st.curtains)
	# Lights: as in the photos where they show them, else flat panels.
	var lights := []
	if st.get("bulbs", false):
		var z := sz0 + 0.5
		while z < sz1:
			for ox in [-0.25, 0.25]:
				pendant(xm + ox, z, 2.2 + 0.15 * float(int(z * 10) % 3), 0x2a2a2a, 0.04, 2.2)
			z += 0.6
		for pz in [zf + 1.0, zf + 2.8, zf + 4.4]:
			pendant(x1 - 0.75, pz, 2.3, 0xa01a20, 0.14, 1.6)
		lights = [zc + 0.6, D - 1.2]
	elif st.get("edison", false):
		var ats := [[x0 + 1.6, zf + 1.4], [x0 + 1.6, zf + 3.4], [xm + 1.0, zf + 1.4], [xm + 1.0, zf + 3.4]]
		if diner:
			ats = [[xm - 0.8, zf + 2.0], [xm - 0.8, zf + 4.0], [x1 - 0.8, zf + 2.1], [x1 - 0.8, zf + 4.0]]
		for p in ats:
			for ox in [-0.15, 0.0, 0.15]:
				pendant(p[0] + ox, p[1] + ox * 0.5, 2.25 + absf(ox), 0x1a1a1a, 0.05, 2.0)
		lights = [zc + 0.6, D - 1.2]
	elif st.get("wire", false):
		for p in [[x0 + 2.6, sz0 + 0.3], [x1 - 1.2, sz0 + 0.3], [x0 + 2.6, sz0 + 1.9], [x1 - 1.2, sz0 + 1.9], [xm + 0.6, sz0 + 3.5]]:
			pendant(p[0], p[1], 2.25, 0xa08a60, 0.22, 1.4)
		lights = [zc + 0.6, D - 1.2]
	elif st.get("cones", false):
		# Dunkin' (photo): red-orange and dark perforated cone pendants over the window ledge; the rest flat panels.
		var k := 0
		var px := w0 + 0.6
		while px < x1 - 1.2:
			pendant(px, zf + 0.35, 2.3, 0xc8462e if k % 2 == 0 else 0x2a2a2c, 0.1, 1.6)
			px += 1.4
			k += 1
		lights = [(zf + zc) / 2.0, zc + 0.6, D - 1.2]
	elif st.get("track", false):
		for tz in [zf + 2.0, zc - 0.8]:
			bx(x0 + 0.6, x1 - 0.6, H - 0.06, H - 0.02, tz - 0.02, tz + 0.02, 0x1a1a1a)
			var tx := x0 + 1.0
			while tx < x1 - 0.8:
				bx(tx - 0.05, tx + 0.05, H - 0.22, H - 0.06, tz - 0.05, tz + 0.05, 0x1a1a1a)
				bx(tx - 0.04, tx + 0.04, H - 0.24, H - 0.22, tz - 0.04, tz + 0.04, 0xfff0c8, false, 1.0, 2.0)
				tx += 1.1
		lights = [zc + 0.6, D - 1.2]
	else:
		lights = [zf + 1.6, (zf + zc) / 2.0 + 0.8, zc + 0.6, D - 1.2]
	for lz in lights:
		if st.has("vault"):
			pendant(xm, lz, 2.35, 0x1a1a1a, 0.16, 1.8)     # hung from the vault's crown
		else:
			bx(-0.6, 0.6, H - 0.03, H - 0.01, lz - 0.3, lz + 0.3, 0xffffff, false, 1.0, 1.6)
	K.place("bin", Transform3D(Basis(), Vector3(x1 - 0.4, 0, (zf + 0.5 if lay != "carryout" else zc - 0.7) if not st.get("cooler_window", false) else zf + 2.6)))
	preload("res://tools/polish/restaurant_counter_details.gd").add(P, id, W * 0.5, zc, zp) # polish: photo details.
	var pname := str(j.place)
	var ztxt := ""
	if st.has("seen"):
		ztxt = "%s, %s: interior from photos (%s; %s, viewed 4 Dec 2026): %s. Still approximate: %s. Storefront position from data/places.json and the OSM outline; menus list generic dishes, not the real menu; plain text, no logos." % [pname, str(j.where), st.photo, RESEARCH, st.seen, st.approx]
	else:
		ztxt = "%s, %s: interior approximate: no interior photo was found (the Google Maps gallery shows the storefront under The Edge's 1750 canopy, Oct 2026, and brand images only; %s). A generic counter shop with a kitchen pass and tables; the menu board lists generic dishes, not the real menu. Storefront position from data/places.json and the OSM outline." % [pname, str(j.where), RESEARCH]
	P.zone(room, -0.5, H + 0.5, ztxt, false)
	P.entrance(pname, Vector2(dx, zf), Vector2(0, -1), 0.6, 2.2, "")
	var spw = P.w3(spot)
	spots[id] = [snappedf(spw.x, 0.01), 0.0, snappedf(spw.z, 0.01)]
	var ce = P.w3(cam)     # a camera in a front corner looking at the counter (tours)
	var tg = P.w3(Vector3(reg - 0.5, 1.2, zc) if lay != "side" else Vector3(x1 - 2.0, 1.1, zf + 4.2))
	views[id] = [snappedf(ce.x, 0.01), 1.75, snappedf(ce.z, 0.01), snappedf(tg.x, 0.01), 1.2, snappedf(tg.z, 0.01)]
	var path := "res://world/chunks/in_R_%s.scn" % id
	var e: Dictionary = P.save("in_R_" + id, path, {"job": id, "osm": int(ne[0])}, 12.0)
	K.k.on_round = Callable() # polish: release the furniture recorder after saving this room.
	print("  %s: building %d, room %.1f x %.1f m, edge %.1f m" % [id, int(ne[0]), W, D, el])
	return e
