extends SceneTree
## Bakes Lake Erie into one always-loaded chunk, world/chunks/dt_lake.scn (kind "far"):
##     godot --headless --path . --script res://tools/downtown/build_lake.gd       (or tools/downtown/bake_lake.sh)
## Run after tools/downtown/build_downtown.gd (it adds its entry to world/manifest_parts/downtown.json, which that
## bake keeps: entries with "by").
##
##   Water    the lake as one flat mesh at y = WATER_Y (tools/downtown/lake_shape.gd: the mapped shoreline with its
##            harbour basins), drawn by scripts/downtown/lake_water.gdshader.
##   Land     the endless ground plane with the lake cut out of it (500 m cells, as scripts/main.gd builds its plane).
##            Not drawn from here: scripts/downtown/lake.gd gives this mesh to main.gd's ground plane, so the ground
##            stops at the water's edge and the water can lie below it.
##   Quay     the wall from the ground down into the water all along the shore, a stone coping at its top inside the
##            walkable map, and the sides of every pier, dock and breakwater.
##   Foam     a strip of water against every wall, pier and rock (its own small shader: lapping foam, none under ice).
##   meta     "shore": a picture of how far each spot of water is from the nearest wall, pier or rock (PNG bytes;
##            lake.gd decodes it for the water shader: calmer water, greener shallows and winter ice at the edge).
##
## Labels: the shoreline, piers and breakwaters are verified as mapped (OpenStreetMap); the height of the ground
## above the water (WATER_Y), the wall and coping, pier sides and rock slopes are approximate.

const LakeShape := preload("res://tools/downtown/lake_shape.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const OUT := "res://world"
const WATER_Y := LakeShape.WATER_Y
const PLANE_Y := -0.4            # scripts/main.gd's ground plane
const HALF := 15000.0            # the ground plane's half size (scripts/main.gd)
const CELL := 500.0
const NEAR := Rect2(-2800.0, -1900.0, 2100.0, 2000.0)      # where the player can get to the water: full detail
const SHORE_C := Vector2(-1700.0, -1000.0)                 # the shore-distance picture: centre, half size, pixels
const SHORE_HALF := 1000.0
const SHORE_PX := 640
const WALL := Color("#8d8a82")       # weathered concrete and steel sheet pile
const CAP := Color("#b9b4a7")        # the concrete cap on a quay wall
const TIMBER := Color("#805d4c")     # the horizontal timber facing of the harbour basin's walls (photos 2009-2025)
const COPING := Color("#b9b4a7")
const PIER_SIDE := Color("#7f7a70")
const ROCK := Color("#77746d")
const RIPRAP := Color("#a08f7a")     # tan and grey boulders (Voinovich Park's lake side, the airport's edge)
const BREAK_ROCK := Color("#968c86") # the breakwater: quarry stone
const BREAK_TOP := WATER_Y + 2.5     # its crest (Corps of Engineers: 2.9 m at the west wall; photos: 1.5 to 3 m)
const BANK := Color("#6f6a5c")       # the far shore's edge: earth and rock, never seen close
const DECKING := Color("#aba4a1")    # floating docks: grey decking
const RUST := Color("#6b4a3c")       # steel sheet piling at the harbour lights
const BASIN := Rect2(-1935.0, -1000.0, 300.0, 440.0)       # North Coast Harbor and the East 9th Street pier: timber-faced walls
const PARK_LAKE := Rect2(-1915.0, -995.0, 140.0, 120.0)    # Voinovich Park's lake side: riprap (a judgement; no close photo found)
const BURKE_X := -1340.0             # east of this the shore is Burke Lakefront Airport's riprap bank

var world: Dictionary
var lake: PackedVector2Array
var decks: Array
var inward := 1.0                    # +1 when the lake polygon is wound so that its left normal points into the water
var extra: Dictionary                # data/downtown/lake_extra.json: the outer breakwater and the harbour lights
var breaks: Array = []               # breakwater outlines beyond the downtown extract (world.json has the ones inside)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	world = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/world.json"))
	lake = LakeShape.lake(world)
	decks = LakeShape.decks(world)
	extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/lake_extra.json"))
	var bb: Array = world.bbox
	var sw := Geo.to_world(bb[0], bb[1], Geo.Unit.LATLON)
	var ne := Geo.to_world(bb[2], bb[3], Geo.Unit.LATLON)
	var have := Rect2(sw.x, ne.z, ne.x - sw.x, sw.z - ne.z)
	for b in extra.breakwaters:
		if not b.closed or b.p.size() < 6:
			continue
		var ring := PackedVector2Array()
		var c := Vector2.ZERO
		for i in range(0, b.p.size() - 1, 2):
			ring.append(Vector2(b.p[i], b.p[i + 1]))
			c += ring[ring.size() - 1]
		if ring[0].distance_to(ring[ring.size() - 1]) < 0.01:
			ring.remove_at(ring.size() - 1)
		if not have.has_point(c / (b.p.size() / 2)):
			breaks.append(ring)
	var tri := Geometry2D.triangulate_polygon(lake)
	if tri.is_empty():
		push_error("the lake outline does not triangulate (it crosses itself?)")
		print("LAKE BAKE FAILED")
		quit(1)
		return
	var area := 0.0
	for i in lake.size():
		area += lake[i].cross(lake[(i + 1) % lake.size()])
	inward = 1.0 if area > 0.0 else -1.0

	var root := Node3D.new()
	root.name = "dt_lake"
	# --- water ---
	var wv := PackedVector3Array()
	for p in lake:
		wv.append(Vector3(p.x, 0.0, p.y))
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = _indexed(wv, _facing_up(lake, tri))
	water.position.y = WATER_Y
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://scripts/downtown/lake_water.gdshader")
	water.material_override = wmat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.custom_aabb = AABB(Vector3(-HALF, -1.0, -HALF), Vector3(2.0 * HALF, 2.0, 2.0 * HALF))
	root.add_child(water)
	# --- land (the ground plane with the lake cut out) ---
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = _land()
	land.visible = false
	root.add_child(land)
	# --- walls, pier sides, foam ---
	var kit := PropKit.new()
	kit.collide = false
	var foam := {"v": PackedVector3Array(), "c": PackedColorArray()}
	_shore_walls(kit, foam)
	_deck_sides(kit, foam)
	_breakwaters(kit)
	_lighthouses(kit, root)
	var quay := MeshInstance3D.new()
	quay.name = "Quay"
	quay.mesh = kit.mesh()
	quay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(quay)
	var fm := MeshInstance3D.new()
	fm.name = "Foam"
	var fa := []
	fa.resize(Mesh.ARRAY_MAX)
	fa[Mesh.ARRAY_VERTEX] = foam.v
	fa[Mesh.ARRAY_COLOR] = foam.c
	var fmesh := ArrayMesh.new()
	fmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
	fm.mesh = fmesh
	var fmat := ShaderMaterial.new()
	fmat.shader = load("res://scripts/downtown/lake_foam.gdshader")
	fm.material_override = fmat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fm)
	# --- the shore-distance picture ---
	var t1 := Time.get_ticks_msec()
	var png := _shore_picture()
	root.set_meta("shore", png)
	root.set_meta("shore_box", Vector3(SHORE_C.x, SHORE_C.y, SHORE_HALF))
	root.set_meta("water_y", WATER_Y)
	print("lake shore picture: %d px, %d bytes, %d ms" % [SHORE_PX, png.size(), Time.get_ticks_msec() - t1])

	for n in root.get_children():
		n.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	var path := OUT + "/chunks/dt_lake.scn"
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var part_path := OUT + "/manifest_parts/downtown.json"
	var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(part_path))
	var chunks: Array = part.chunks.filter(func(c): return c.id != "dt_lake")
	chunks.append({"id": "dt_lake", "path": path, "kind": "far", "cx": 0.0, "cz": 0.0, "r": 0.0, "top": 0.0, "by": "tools/downtown/build_lake.gd"})
	part.chunks = chunks
	var f := FileAccess.open(part_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "\t"))
	f.close()
	print("lake: %d outline points, %d water triangles, %d land triangles, %d wall triangles, %d foam triangles, %d decks, chunk %d bytes, %d ms" % [
		lake.size(), tri.size() / 3, land.mesh.get_faces().size() / 3, kit.v.size() / 3, foam.v.size() / 3, decks.size(),
		FileAccess.get_file_as_bytes(path).size(), Time.get_ticks_msec() - t0])
	quit()


## Triangle indices wound so the faces look up (Godot: clockwise seen from the front).
func _facing_up(pts: PackedVector2Array, idx: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var a := pts[idx[i]]
		var b := pts[idx[i + 1]]
		var c := pts[idx[i + 2]]
		if (b - a).cross(c - a) > 0.0:       # (b-a) x (c-a) has -y for this order: faces up
			out.append_array([idx[i], idx[i + 1], idx[i + 2]])
		else:
			out.append_array([idx[i], idx[i + 2], idx[i + 1]])
	return out


func _indexed(v: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The ground plane, lake cut out: whole 500 m cells where no water is near, clipped cells along the shore.
func _land() -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var seen := {}
	var lake_box := Rect2(lake[0], Vector2.ZERO)
	for p in lake:
		lake_box = lake_box.expand(p)
	var n := int(2.0 * HALF / CELL)
	for ix in n:
		for iz in n:
			var x0 := -HALF + ix * CELL
			var z0 := -HALF + iz * CELL
			var cell := PackedVector2Array([Vector2(x0, z0), Vector2(x0 + CELL, z0), Vector2(x0 + CELL, z0 + CELL), Vector2(x0, z0 + CELL)])
			var polys: Array = [cell]
			if lake_box.intersects(Rect2(x0, z0, CELL, CELL)):
				polys = Geometry2D.clip_polygons(cell, lake)
			for poly in polys:
				if poly.size() < 3 or Geometry2D.is_polygon_clockwise(poly) != Geometry2D.is_polygon_clockwise(cell):
					continue                 # a hole (none expected: the lake is one piece)
				var t := _facing_up(poly, Geometry2D.triangulate_polygon(poly))
				for i in t:
					var p: Vector2 = poly[i]
					var key := Vector2i(roundi(p.x * 100.0), roundi(p.y * 100.0))
					if not seen.has(key):
						seen[key] = v.size()
						v.append(Vector3(p.x, 0.0, p.y))
					idx.append(seen[key])
	return _indexed(v, idx)


## A vertical (or leaning) band a-b from y1 down to y0, facing `out`; `lean` pushes its foot outwards.
func _band(kit: PropKit, a: Vector2, b: Vector2, y0: float, y1: float, out: Vector2, colour: Color, lean := 0.0) -> void:
	var nrm := Vector3(out.x, 0.0, out.y)
	if lean > 0.0:
		nrm = Vector3(out.x * (y1 - y0), lean, out.y * (y1 - y0)).normalized()
	var o := out * lean
	kit.add_quad(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b.x + o.x, y0, b.y + o.y), Vector3(a.x + o.x, y0, a.y + o.y), colour, 0.0, 0.0, nrm)


## A strip of water surface from a wall's foot outwards: alpha 1 at the wall, 0 at its outer edge (lake_foam shader).
func _foam(foam: Dictionary, a: Vector2, b: Vector2, out: Vector2, w := 1.7) -> void:
	var y := WATER_Y + 0.03
	var a0 := Vector3(a.x, y, a.y)
	var b0 := Vector3(b.x, y, b.y)
	var a1 := a0 + Vector3(out.x, 0.0, out.y) * w
	var b1 := b0 + Vector3(out.x, 0.0, out.y) * w
	var tris := [a0, b0, b1, a0, b1, a1]
	if (b0 - a0).cross(b1 - a0).y > 0.0:      # faces down: turn it over
		tris = [a0, b1, b0, a0, a1, b1]
	foam.v.append_array(PackedVector3Array(tris))
	for p in tris:
		foam.c.append(Color(1, 1, 1, 1.0 if (p == a0 or p == b0) else 0.0))


## The shore: a wall from the ground down under the water along every mapped stretch. Inside the walkable map it
## starts at street level (y = 0): timber-faced under a concrete cap round the harbour basin and the pier, riprap on
## Voinovich Park's lake side and along the airport, plain concrete and sheet pile elsewhere. Further off it only
## closes the gap under the ground plane.
func _shore_walls(kit: PropKit, foam: Dictionary) -> void:
	var n := lake.size()
	var foot := WATER_Y - 0.9
	for i in n:
		var a := lake[i]
		var b := lake[(i + 1) % n]
		if a.y < LakeShape.FAR + 1.0 or b.y < LakeShape.FAR + 1.0 or a.distance_to(b) < 0.02:
			continue                         # the far closing edges are not shore
		var d := (b - a).normalized()
		var to_water := Vector2(-d.y, d.x) * inward
		if not (NEAR.has_point(a) and NEAR.has_point(b)):
			_band(kit, a, b, foot, PLANE_Y, to_water, BANK, 0.6)
			continue
		var rip := (PARK_LAKE.has_point(a) and PARK_LAKE.has_point(b)) or (a.x > BURKE_X and b.x > BURKE_X)
		if rip:
			var lean := 1.5 * -foot
			_band(kit, a, b, foot, 0.0, to_water, RIPRAP, lean)
			var out := to_water * (lean * (0.0 - WATER_Y) / (0.0 - foot))
			_foam(foam, a + out, b + out, to_water, 1.3)
		else:
			if BASIN.has_point(a) and BASIN.has_point(b):
				_band(kit, a, b, -0.3, 0.0, to_water, CAP)
				_band(kit, a, b, foot, -0.3, to_water, TIMBER)
			else:
				_band(kit, a, b, foot, 0.0, to_water, WALL)
			_foam(foam, a, b, to_water)
		# the coping: a metre of stone falling gently from the wall's top to the ground plane behind it (hidden
		# wherever a promenade, pier or lawn is mapped over it)
		var back := -to_water * 1.0
		kit.add_quad(Vector3(a.x, 0.012, a.y), Vector3(b.x, 0.012, b.y), Vector3(b.x + back.x, PLANE_Y, b.y + back.y), Vector3(a.x + back.x, PLANE_Y, a.y + back.y),
			RIPRAP if rip else COPING, 0.0, 0.0, Vector3(back.x * 0.4, 1.0, back.y * 0.4).normalized())


## The sides of what stands in the water: piers and docks straight down, breakwater rock sloping out. Floating
## docks are drawn whole here (the tile bake leaves them out): grey decking just above the water, a pile guide at
## each end, and the gangways down to them from the quay.
func _deck_sides(kit: PropKit, foam: Dictionary) -> void:
	var foot := WATER_Y - 0.9
	var dock_y := LakeShape.DOCK_Y
	for dk in decks:
		var ring: PackedVector2Array = dk.ring
		if dk.float:
			kit.add_quad(Vector3(ring[0].x, dock_y, ring[0].y), Vector3(ring[1].x, dock_y, ring[1].y), Vector3(ring[2].x, dock_y, ring[2].y),
				Vector3(ring[3].x, dock_y, ring[3].y), DECKING, 0.0, 0.0, Vector3.UP)
			for m in [(ring[0] + ring[3]) * 0.5, (ring[1] + ring[2]) * 0.5]:       # pile guides: black steel piles the dock rides on
				var mid: Vector2 = (ring[0] + ring[1] + ring[2] + ring[3]) * 0.25
				var at: Vector2 = m + (m - mid).normalized() * 0.25
				kit.add_cyl(Vector3(at.x, WATER_Y - 0.6, at.y), Vector3(at.x, WATER_Y + 3.0, at.y), 0.16, 0.16, Color("#26282b"), 6)
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			if a.distance_to(b) < 0.02:
				continue
			var d := (b - a).normalized()
			var out := Vector2(-d.y, d.x)
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.05, ring):
				out = -out
			if dk.span:
				_band(kit, a, b, -0.45, 0.0, out, PIER_SIDE)          # a footbridge: the edge of its slab
			elif dk.float:
				# the fingers' ends are painted yellow (photo of 2021); the long sides are grey
				_band(kit, a, b, WATER_Y - 0.25, dock_y, out, Color("#d0a21c") if i % 2 == 1 else Color("#6f6c69"))
			elif dk.rock:
				var lean := 1.25 * -foot
				_band(kit, a, b, foot, 0.0, out, ROCK, lean)
				var o := out * (lean * (0.0 - WATER_Y) / (0.0 - foot))
				_foam(foam, a + o, b + o, out, 1.3)
			else:
				_band(kit, a, b, -0.3, 0.0, out, CAP)
				_band(kit, a, b, foot, -0.3, out, TIMBER if BASIN.has_point(a) else PIER_SIDE)
				_foam(foam, a, b, out, 1.2)
	for g in LakeShape.gangways(world):
		var top: Vector2 = g.top
		var ft: Vector2 = g.foot
		var side := (ft - top).normalized().orthogonal() * (float(g.w) * 0.5)
		var t0 := Vector3(top.x - side.x, 0.02, top.y - side.y)
		var t1 := Vector3(top.x + side.x, 0.02, top.y + side.y)
		var f0 := Vector3(ft.x - side.x, dock_y + 0.02, ft.y - side.y)
		var f1 := Vector3(ft.x + side.x, dock_y + 0.02, ft.y + side.y)
		kit.add_quad(t0, t1, f1, f0, Color("#9a9c9e"), 0.0, 0.0, Vector3(0, 1, 0))
		for sd in [[t0, f0], [t1, f1]]:                 # a hand rail each side
			var up := Vector3(0, 1.0, 0)
			kit.add_cyl(sd[0] + up, sd[1] + up, 0.03, 0.03, Color("#55595c"), 4, 0.0, 0.0, false)
			for k in 4:
				var q: Vector3 = sd[0].lerp(sd[1], k / 3.0)
				kit.add_cyl(q, q + up, 0.025, 0.025, Color("#55595c"), 4, 0.0, 0.0, false)


## The outer breakwater (data/downtown/lake_extra.json: the stone wall that shelters the whole harbour, a kilometre off
## Voinovich Park) and the smaller ones beyond the downtown extract: a flat crest above the water with sloping rock
## sides. Seen only from afar: no collision.
func _breakwaters(kit: PropKit) -> void:
	for br in breaks:
		var ring: PackedVector2Array = br
		var idx := Geometry2D.triangulate_polygon(ring)
		for i in range(0, idx.size(), 3):
			kit.add_tri(Vector3(ring[idx[i]].x, BREAK_TOP, ring[idx[i]].y), Vector3(ring[idx[i + 1]].x, BREAK_TOP, ring[idx[i + 1]].y),
				Vector3(ring[idx[i + 2]].x, BREAK_TOP, ring[idx[i + 2]].y), BREAK_ROCK, 0.0, 0.0, Vector3.UP)
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			if a.distance_to(b) < 0.02:
				continue
			var d := (b - a).normalized()
			var out := Vector2(-d.y, d.x)
			if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.05, ring):
				out = -out
			_band(kit, a, b, WATER_Y - 0.9, BREAK_TOP, out, BREAK_ROCK.darkened(0.12), 5.0)


## The two lights at the harbour's main entrance, 1.7 km west of Voinovich Park (positions: OpenStreetMap; shapes and
## sizes measured from photos of 2012 to 2021, research/downtown-2026-12-05-lake.md: approximate). Small models,
## seen from afar; each lamp is its own node so that scripts/downtown/lake.gd can flash it at night (west: a red
## flash every 6 s, 19 m above the water; east: green, 3 s on and 3 s off, at 12 m).
func _lighthouses(kit: PropKit, root: Node3D) -> void:
	var white := Color("#e9e6dc")
	var dark := Color("#23252a")
	var red := Color("#7a3b3b")
	for l in extra.lights:
		var name := String(l.name)
		var west := name.contains("Main Entrance Light")
		if not west and not name.contains("East Pierhead"):
			_daymark(kit, l)
			continue
		var top := WATER_Y + (4.0 if west else 4.5)           # the pier's deck
		var o := Vector3(l.x, top, l.z)
		if west:
			# a rust sheet-pile pier with a concrete deck; the white conical tower with its two galleries, black
			# lantern and dark red roof; the white gabled fog-signal building joined on
			kit.add_aabb(Vector3(l.x - 20.0, WATER_Y - 0.9, l.z - 6.0), Vector3(l.x + 14.0, top, l.z + 6.0), RUST)
			kit.add_cyl(o, o + Vector3(0, 10.9, 0), 3.65, 2.85, white, 12)
			kit.add_cyl(o + Vector3(0, 10.9, 0), o + Vector3(0, 11.15, 0), 3.5, 3.5, dark, 12)        # main gallery
			kit.add_cyl(o + Vector3(0, 11.15, 0), o + Vector3(0, 13.4, 0), 2.1, 2.0, white, 10)       # watch room
			kit.add_cyl(o + Vector3(0, 13.4, 0), o + Vector3(0, 13.6, 0), 2.5, 2.5, dark, 10)         # lantern gallery
			kit.add_cyl(o + Vector3(0, 13.6, 0), o + Vector3(0, 15.9, 0), 1.45, 1.45, Color("#6f8a78"), 8)   # lantern: green-tinted glass (photo of 2016)
			kit.add_cone(o + Vector3(0, 15.9, 0), o + Vector3(0, 17.4, 0), 1.75, red, 8)
			var f := o + Vector3(-10.5, 0, 0)                 # the fog-signal building: 7.4 x 6 m, eaves 5.7 m, ridge 7.8 m
			kit.add_aabb(f + Vector3(-3.7, 0, -3.0), f + Vector3(3.7, 5.7, 3.0), white)
			kit.add_aabb(o + Vector3(-6.8, 0, -1.5), o + Vector3(-3.0, 3.0, 1.5), white)             # the link
			for sgn in [-1.0, 1.0]:
				kit.add_quad(f + Vector3(-4.0, 5.6, 3.3 * sgn), f + Vector3(4.0, 5.6, 3.3 * sgn), f + Vector3(4.0, 7.8, 0), f + Vector3(-4.0, 7.8, 0), red, 0.0, 0.0, Vector3(0, 0.83, 0.55 * sgn))
				kit.add_tri(f + Vector3(3.7 * sgn, 5.7, -3.0), f + Vector3(3.7 * sgn, 5.7, 3.0), f + Vector3(3.7 * sgn, 7.8, 0), white, 0.0, 0.0, Vector3(sgn, 0, 0))
		else:
			# a round rust sheet-pile cell, 30 m across; a small white conical tower with a black lantern
			kit.add_cyl(Vector3(l.x, WATER_Y - 0.9, l.z), o, 15.0, 15.0, RUST, 16)
			kit.add_cyl(o, o + Vector3(0, 6.6, 0), 1.5, 1.1, white, 10)
			kit.add_cyl(o + Vector3(0, 6.6, 0), o + Vector3(0, 6.8, 0), 1.6, 1.6, dark, 10)
			kit.add_cyl(o + Vector3(0, 6.8, 0), o + Vector3(0, 8.6, 0), 0.8, 0.8, dark, 8)
			kit.add_cone(o + Vector3(0, 8.6, 0), o + Vector3(0, 9.5, 0), 1.0, dark, 8)
			kit.add_aabb(o + Vector3(1.1, 5.2, -0.7), o + Vector3(1.2, 6.6, 0.7), Color("#2f8a4a"))    # the green dayboard
		var lamp := PropKit.new()
		lamp.collide = false
		lamp.add_sphere(Vector3.ZERO, 1.5, Color("#ff3b30") if west else Color("#3bff7a"), 2.0, 1.0, 6, 4)
		var mi := MeshInstance3D.new()
		mi.name = "LightWest" if west else "LightEast"
		mi.mesh = lamp.mesh()
		mi.position = Vector3(l.x, WATER_Y + (19.0 if west else 12.0), l.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		root.add_child(mi)


## A small harbour light: a grey post standing on the breakwater or in the water, with its daymark near the top
## (a red triangle or a green square, as its OpenStreetMap seamark tags say: verified as mapped; the post's height
## is the charted light height where given, else 6 m: approximate). Both faces painted, no lamp.
func _daymark(kit: PropKit, l: Dictionary) -> void:
	var tags: Dictionary = l.get("tags", {})
	var shape := String(tags.get("seamark:daymark:shape", ""))
	if shape == "":
		return
	var h := clampf(float(tags.get("seamark:light:height", "6")), 4.0, 9.0)
	var base := Vector3(l.x, WATER_Y - 0.9, l.z)
	var top := Vector3(l.x, WATER_Y + h, l.z)
	kit.add_cyl(base, top, 0.14, 0.11, Color("#8d9093"), 6)
	var red := String(tags.get("seamark:daymark:colour", "")).begins_with("red")
	var col := Color("#b3322c") if red else Color("#2f8a4a")
	var c := top - Vector3(0, 0.9, 0)
	for face in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:          # two boards at right angles, seen from any side
		var u: Vector3 = face * 0.7
		for sgn in [1.0, -1.0]:
			var n: Vector3 = Vector3.UP.cross(face) * sgn
			if red:
				kit.add_tri(c - u * sgn + Vector3(0, -0.6, 0), c + u * sgn + Vector3(0, -0.6, 0), c + Vector3(0, 0.75, 0), col, 0.0, 1.0, n)
			else:
				kit.add_quad(c - u * sgn + Vector3(0, -0.6, 0), c + u * sgn + Vector3(0, -0.6, 0), c + u * sgn + Vector3(0, 0.6, 0),
					c - u * sgn + Vector3(0, 0.6, 0), col, 0.0, 1.0, n)


## How far each spot of water is from the nearest wall, pier or rock, as an 8-bit picture: value = (metres + 8) / 72,
## land below 8/72. Square, SHORE_PX wide, covering SHORE_HALF either side of SHORE_C.
func _shore_picture() -> PackedByteArray:
	var px := SHORE_PX
	var cell := 2.0 * SHORE_HALF / px
	var org := SHORE_C - Vector2(SHORE_HALF, SHORE_HALF)
	var wet := PackedByteArray()
	wet.resize(px * px)
	_fill(wet, lake, org, cell, 1)
	for dk in decks:
		if not dk.span:
			_fill(wet, dk.ring, org, cell, 0)
	var dist := PackedFloat32Array()
	dist.resize(px * px)
	dist.fill(64.0)
	var reach := 64.0
	var rings: Array = [lake]
	for dk in decks:
		if not dk.span:
			rings.append(dk.ring)
	for ring in breaks:
		_fill(wet, ring, org, cell, 0)
		rings.append(ring)
	var region := Rect2(org, Vector2(2.0 * SHORE_HALF, 2.0 * SHORE_HALF)).grow(reach)
	for ring in rings:
		var n: int = ring.size()
		for i in n:
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[(i + 1) % n]
			if a.y < LakeShape.FAR + 1.0 or b.y < LakeShape.FAR + 1.0:
				continue
			if not region.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(0.01)):
				continue
			var i0 := clampi(floori((minf(a.x, b.x) - reach - org.x) / cell), 0, px - 1)
			var i1 := clampi(ceili((maxf(a.x, b.x) + reach - org.x) / cell), 0, px - 1)
			var j0 := clampi(floori((minf(a.y, b.y) - reach - org.y) / cell), 0, px - 1)
			var j1 := clampi(ceili((maxf(a.y, b.y) + reach - org.y) / cell), 0, px - 1)
			var ab := b - a
			var l2 := maxf(ab.length_squared(), 1e-6)
			for j in range(j0, j1 + 1):
				var z := org.y + (j + 0.5) * cell
				for ii in range(i0, i1 + 1):
					var p := Vector2(org.x + (ii + 0.5) * cell, z)
					var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
					var dd := p.distance_to(a + ab * t)
					var k := j * px + ii
					if dd < dist[k]:
						dist[k] = dd
	var bytes := PackedByteArray()
	bytes.resize(px * px)
	for k in px * px:
		var d := dist[k] if wet[k] == 1 else -dist[k]
		bytes[k] = clampi(roundi((d + 8.0) / 72.0 * 255.0), 0, 255)
	var img := Image.create_from_data(px, px, false, Image.FORMAT_L8, bytes)
	return img.save_png_to_buffer()


## Scan-line fill of a polygon into a square byte grid.
func _fill(grid: PackedByteArray, ring: PackedVector2Array, org: Vector2, cell: float, value: int) -> void:
	var px := SHORE_PX
	var n := ring.size()
	var zmin := INF
	var zmax := -INF
	for p in ring:
		zmin = minf(zmin, p.y)
		zmax = maxf(zmax, p.y)
	var j0 := clampi(floori((zmin - org.y) / cell), 0, px - 1)
	var j1 := clampi(ceili((zmax - org.y) / cell), 0, px - 1)
	for j in range(j0, j1 + 1):
		var z := org.y + (j + 0.5) * cell
		var xs := PackedFloat32Array()
		for i in n:
			var a := ring[i]
			var b := ring[(i + 1) % n]
			if (a.y <= z) != (b.y <= z):
				xs.append(a.x + (b.x - a.x) * (z - a.y) / (b.y - a.y))
		xs.sort()
		for s in range(0, xs.size() - 1, 2):
			var i0 := clampi(ceili((xs[s] - org.x) / cell - 0.5), 0, px)
			var i1 := clampi(floori((xs[s + 1] - org.x) / cell - 0.5), -1, px - 1)
			for i in range(i0, i1 + 1):
				grid[j * px + i] = value
