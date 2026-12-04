extends SceneTree
## Bake one small interior for each off-campus restaurant that has a job (data/jobs.json, campus false): a storefront
## with a glass front and door, a dining area with tables, a service counter with a register, a menu board in plain
## text, and a kitchen behind a pass-through (the "kitchen pass"). Jobs agent, 4 Dec 2026.
##     godot --headless --path . --script res://tools/interiors/restaurants.gd
## Writes world/chunks/in_R_<job id>.scn and world/manifest_parts/restaurants.json (kind "interior"; streamed like
## every interior: scripts/world/streamer.gd loads them near, scripts/world/interiors.gd shows them inside). Run
## tools/bake_collision.gd after it (tools/export_web.sh does, as for the other interior bakes).
##
## Placement: the storefront wall is the OSM building edge nearest the place's sign point (data/places.json "at");
## the room runs from that wall into the building, W wide (at most 9 m, less where the building or a neighbour is
## narrower) and up to 10 m deep (shrunk until the room fits inside the OSM outline).
## Labels (zone text, shown with ?labels): every interior is **no reference**: no interior photo or plan was viewed;
## it is a generic counter restaurant (Yours Truly: a sit-down diner with more tables, research S30 says table service).
## The menu boards list generic dishes from scripts/jobs/content.gd, not the restaurants' real menus; no logos.
const Parts := preload("res://tools/interiors/lg_parts.gd")
const Kit := preload("res://tools/interiors/kit.gd")
const Content := preload("res://scripts/jobs/content.gd")

const FLOOR := 0xb9b2a4          # tile (no reference)
const WALL := 0xe9e2d2
const COUNTER := 0x6b4a32        # wood-look laminate
const COUNTER_TOP := 0x2f2f30
const STEEL := 0xb8babc
const BOARD := 0x1e2220
const KITCHEN_WALL := 0xdedfdc
const H := 3.3                   # ceiling height
const MAX_W := {"pizzahut": 7.2, "yum": 7.2}   # neighbours 8 m apart in the Langston (data/places.json)
const MENU_EXTRA := {"rascal": ["Cheese slice", "Pepperoni slice", "Whole pie", "Garlic knots", "Salad", "Soda"],
	"pizzahut": ["Large pizza", "Medium pizza", "Wings", "Breadsticks", "Pasta", "Soda"],
	"subway": ["Footlong", "6-inch", "Wrap", "Salad", "Cookies", "Chips"],
	"ahroma": ["Latte", "Cappuccino", "Americano", "Chai latte", "Pastries", "Sandwiches"],
	"yourstruly": ["Pancakes", "Omelettes", "Burgers", "Club sandwich", "Soup of the day", "Coffee"]}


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
	var K = P.K
	var x0 := -W / 2.0
	var x1 := W / 2.0
	var zf := 0.25                 # storefront wall, just inside the OSM shell
	var diner := id == "yourstruly"
	var zc := D * (0.62 if not diner else 0.72)    # counter line
	var zp := D - 2.4                              # kitchen pass wall
	var room := Parts.rect(x0, zf, x1, D)
	K.flooring(room, 0.0, "vct", FLOOR)
	K.ceiling(room, H, "lay_in", Kit.CEILING)
	# Storefront: glass with a door near the left end.
	var dx := x0 + 1.4
	var front_open := [Kit.opening(dx - x0, 1.0, 0.0, 2.2)]
	var win_w := (x1 - (dx + 0.9)) - 0.4
	var win_c := (dx + 0.9 + x1 - 0.4) / 2.0
	front_open.append(Kit.opening(win_c - x0, win_w, 0.5, 2.1))
	K.wall(Vector2(x0, zf), Vector2(x1, zf), 0.0, H, WALL, front_open)
	K.window(Kit.on_wall(Vector2(x0, zf), Vector2(x1, zf), win_c - x0, 0.0, Vector2(0, D)), win_w, {"sill": 0.5, "h": 2.1, "mullions": 2, "frame": 0x2c2c2c})
	K.door(Kit.on_wall(Vector2(x0, zf), Vector2(x1, zf), dx - x0, 0.0, Vector2(0, D)), {"w": 1.0, "h": 2.2, "glass_door": true, "open": 90, "frame": 0x2c2c2c})
	K.wall(Vector2(x0, zf), Vector2(x0, D), 0.0, H, WALL)
	K.wall(Vector2(x1, zf), Vector2(x1, D), 0.0, H, WALL)
	K.wall(Vector2(x0, D), Vector2(x1, D), 0.0, H, KITCHEN_WALL)
	# Kitchen pass: a wall with a pass-through window over a stainless shelf, and a doorway at the right end.
	var pass_c := (x0 + x1) / 2.0 - 0.6
	K.wall(Vector2(x0, zp), Vector2(x1, zp), 0.0, H, WALL, [Kit.opening(pass_c - x0, 2.2, 1.05, 0.75), Kit.opening(x1 - 0.8 - x0, 0.9, 0.0, 2.1)])
	K.box(Transform3D(), Vector3(pass_c - 1.15, 1.0, zp - 0.25), Vector3(pass_c + 1.15, 1.05, zp + 0.25), STEEL)
	K.box(Transform3D(), Vector3(pass_c - 1.0, 1.85, zp - 0.2), Vector3(pass_c + 1.0, 1.9, zp + 0.2), 0xffe9c0, 1.0, 1.2)   # heat lamp
	# Kitchen behind: steel counters along the back wall, a range or oven.
	K.box(Transform3D(), Vector3(x0 + 0.3, 0, D - 0.75), Vector3(x1 - 1.6, 0.92, D - 0.1), STEEL, 1.0, 0.0, true)
	var oven := id in ["rascal", "pizzahut"]
	K.box(Transform3D(), Vector3(x1 - 1.5, 0, D - 1.1), Vector3(x1 - 0.2, 1.5 if oven else 0.95, D - 0.1), 0x5a5c5e if oven else 0x3a3b3c, 1.0, 0.0, true)
	if oven:
		K.box(Transform3D(), Vector3(x1 - 1.4, 0.7, D - 1.12), Vector3(x1 - 0.3, 0.95, D - 1.1), 0xff7a2a, 1.0, 1.5)
	# Counter with a register, a gap at the right end for staff.
	var cx1 := x1 - 1.3
	K.box(Transform3D(), Vector3(x0 + 0.3, 0, zc - 0.35), Vector3(cx1, 1.0, zc + 0.35), COUNTER, 1.0, 0.0, true)
	K.box(Transform3D(), Vector3(x0 + 0.25, 1.0, zc - 0.4), Vector3(cx1 + 0.05, 1.05, zc + 0.4), COUNTER_TOP)
	var reg := (x0 + cx1) / 2.0
	K.box(Transform3D(), Vector3(reg - 0.2, 1.05, zc - 0.15), Vector3(reg + 0.2, 1.2, zc + 0.15), 0x1a1a1a)
	K.box(Transform3D(), Vector3(reg - 0.17, 1.2, zc + 0.02), Vector3(reg + 0.17, 1.42, zc + 0.06), 0x203040, 1.0, 0.6)
	if id in ["subway", "bombay", "sittoos", "yum"]:      # a glass-front food bar on the counter
		K.box(Transform3D(), Vector3(reg + 0.5, 1.05, zc - 0.3), Vector3(cx1 - 0.1, 1.1, zc + 0.3), STEEL)
		K.box(Transform3D(), Vector3(reg + 0.5, 1.1, zc - 0.32), Vector3(cx1 - 0.1, 1.45, zc - 0.3), 0xbfd4dc)
	# Menu board on the pass wall, plain text.
	var menu: Array = MENU_EXTRA.get(id, Content.MENUS.get(id, Content.DEFAULT_MENU))
	var bw := minf(W - 2.0, 3.2)
	var bat := Kit.on_wall(Vector2(x0, zp), Vector2(x1, zp), (x0 + x1) / 2.0 + 0.9 - x0 - (0.0 if W > 6.5 else 0.9), 0.0, Vector2(0, zf))
	K.panel(bat, -bw / 2, 2.0, bw / 2, 3.0, 0.01, BOARD)
	K.text(bat, Vector3(0, 2.85, 0.02), str(j.place), 0.11, Color(1, 0.95, 0.8))
	var lines := []
	for i in menu.size():
		lines.append(str(menu[i]))
	K.text(bat, Vector3(-bw / 4, 2.45, 0.02), "\n".join(lines.slice(0, 3)), 0.06)
	K.text(bat, Vector3(bw / 4, 2.45, 0.02), "\n".join(lines.slice(3, 6)), 0.06)
	# Tables in front of the counter (a diner gets two rows and booths along the side wall).
	var rows := 2 if diner else 1
	var nx := maxi(1, int((W - 1.6) / 2.4))
	for r in rows:
		var tz := zf + 1.5 + r * 2.2
		if tz > zc - 1.3:
			continue
		for i in nx:
			var tx: float = x0 + 1.4 + i * ((W - 2.8) / maxf(1, nx - 1)) if nx > 1 else 0.0
			if absf(tx - dx) < 0.9 and r == 0:
				tx += 1.0
			K.place("table_round" if not diner else "table", Transform3D(Basis(), Vector3(tx, 0, tz)))
			K.place("chair_class", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(tx - 0.75, 0, tz)))
			K.place("chair_class", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(tx + 0.75, 0, tz)))
	K.place("bin", Transform3D(Basis(), Vector3(x1 - 0.4, 0, zf + 0.5)))
	# Lights.
	for lz in [zf + 1.6, (zf + zc) / 2.0 + 0.8, zc + 0.6, D - 1.2]:
		K.box(Transform3D(), Vector3(-0.6, H - 0.03, lz - 0.3), Vector3(0.6, H - 0.01, lz + 0.3), 0xffffff, 1.0, 1.6)
	var pname := str(j.place)
	P.zone(room, -0.5, H + 0.5, "%s, %s: interior no reference (no interior photo or plan viewed): a generic %s with a counter, kitchen pass and tables; the menu board lists generic dishes, not the real menu. Storefront position from data/places.json and the OSM outline." % [pname, str(j.where), "sit-down diner" if diner else "counter restaurant"], false)
	P.entrance(pname, Vector2(dx, zf), Vector2(0, -1), 0.6, 2.2, "")
	var spot = P.w3(Vector3(reg, 0, zc + 0.8))
	spots[id] = [snappedf(spot.x, 0.01), 0.0, snappedf(spot.z, 0.01)]
	var ce = P.w3(Vector3(x1 - 0.5, 1.75, zf + 0.6))     # a camera in the front corner looking at the counter (tours)
	var tg = P.w3(Vector3(reg - 0.5, 1.2, zc))
	views[id] = [snappedf(ce.x, 0.01), 1.75, snappedf(ce.z, 0.01), snappedf(tg.x, 0.01), 1.2, snappedf(tg.z, 0.01)]
	var path := "res://world/chunks/in_R_%s.scn" % id
	var e: Dictionary = P.save("in_R_" + id, path, {"job": id, "osm": int(ne[0])}, 12.0)
	print("  %s: building %d, room %.1f x %.1f m, edge %.1f m" % [id, int(ne[0]), W, D, el])
	return e
