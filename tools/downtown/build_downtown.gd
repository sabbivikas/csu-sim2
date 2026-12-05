extends "res://tools/build_world.gd"
## The downtown and lakefront bake: Public Square, Tower City, the Gateway district and the Lake Erie shore, west and
## north of the campus map. Run after the campus bake (it uses the campus bake's shared materials and meshes):
##     python3 tools/downtown/build_data.py          # data/downtown/*.json from the OSM extract
##     godot --headless --path . --script res://tools/downtown/build_downtown.gd
##
## Same pipeline as campus (this script extends tools/build_world.gd): OSM footprints with their heights, streets,
## paths, areas and trees baked into 200 m tiles that stream by distance, plus one always-loaded far copy of the
## buildings. Writes only its own files:
##   world/chunks/dt_<i>_<j>.scn       one tile (collision included: walls, roofs, ground, solid props)
##   world/chunks/dt_far_city.scn      the far copy of every downtown building
##   world/chunks/dt_lm_<name>.scn     landmark models (tools/downtown/landmarks/*.gd)
##   world/manifest_parts/downtown.json   the chunk list and the named buildings (scripts/world/manifest.gd merges it)
## The campus tiles (t_*) are never touched. A tile key the campus map also uses (its west and north edge) gets a
## second chunk, dt_<i>_<j>, with only what the campus map does not have.
##
## Differences from the campus builder, all for downtown's towers:
##   - OSM building parts (Simple 3D Buildings) are drawn: a part may start above the ground ("y0"), and every part
##     of one building shares that building's wall family and tint.
##   - roof:shape pyramidal / hipped / dome / onion with roof:height.
##   - areas: plazas, piers, breakwaters, rail beds.

const DT := "res://data/downtown"
const DT_MODULES := ["streets", "dt_lamps", "dt_flora", "dt_rail", "dt_shops"]      # tools/outdoor/streets.gd, tools/downtown/outdoor/*.gd
const LandmarkList := "res://tools/downtown/landmarks/index.json"
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const LakeShape := preload("res://tools/downtown/lake_shape.gd")
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

var parent := {}          # OSM id -> {"h": tallest part, "n": name}
var chunks_out := []
var dark_ids := {}          # closed or vacant buildings (data/downtown/building_refs.json status): no rooms lit at night
var skip_ids := {}        # OSM ids a landmark model replaces (index.json "replaces")
var box := Rect2()
var massing := {}         # data/downtown/massing.json: OSM id -> {drop, base_h, parts, crown}
var lake := PackedVector2Array()      # Lake Erie's outline (tools/downtown/lake_shape.gd): no ground to stand on inside it
var lake_box := Rect2()


func _bake() -> void:
	var t0 := Time.get_ticks_msec()
	parent = {}
	chunks_out = []
	skip_ids = {}
	world = JSON.parse_string(FileAccess.get_file_as_string(DT + "/world.json"))
	var keep := {}          # chunks other downtown tools made (their manifest entries carry "by"): not this bake's to delete
	for c in _json_or_empty(OUT + "/manifest_parts/downtown.json").get("chunks", []):
		if String(c.get("by", "")) != "":
			keep[String(c.path).get_file()] = true
	for f in DirAccess.get_files_at(OUT + "/chunks"):
		if f.begins_with("dt_") and not keep.has(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + "/chunks/" + f))
	for n in ["facade", "area", "road", "walk", "facade_far"]:
		mats[n] = load("%s/materials/%s.res" % [OUT, n])
		assert(mats[n] != null, "run the campus bake first: missing world/materials/%s.res" % n)
	labels = _json_or_empty(DT + "/building_labels.json")
	osm_tags = _json_or_empty(DT + "/osm_building_tags.json")
	height_refs = _json_or_empty(DT + "/height_refs.json")
	massing = _json_or_empty(DT + "/massing.json")       # simple far-city shapes where the map's own are wrong from afar
	STYLE_OVERRIDES = {}
	var refs: Dictionary = _json_or_empty(DT + "/building_refs.json")
	var ref_names := {}       # id -> the current name from a source viewed (renames, unnamed in OSM), with its state
	for id in refs:
		if not (refs[id] is Dictionary):       # "_note"
			continue
		var r: Dictionary = refs[id]
		if WALLS.has(r.get("style", "")):
			STYLE_OVERRIDES[int(id)] = [r.style, (Color(String(r.tone)).to_rgba32() >> 8) if String(r.get("tone", "")).begins_with("#") else -1]
		var rn := String(r.get("name", ""))
		if rn != "":
			if rn.contains(" ("):
				rn = rn.substr(0, rn.find(" ("))
			var st := String(r.get("status", ""))
			if st.begins_with("vacant"):
				rn += " (vacant)"
			elif st.begins_with("under conversion"):
				rn += " (closed for conversion)"
			ref_names[int(id)] = rn
		if String(r.get("status", "")).begins_with("vacant") or String(r.get("status", "")).begins_with("under conversion") or String(r.get("status", "")).begins_with("closed"):
			dark_ids[int(id)] = true
	var named := {}
	for n in world.names:
		named[int(n.id)] = true
		if ref_names.has(int(n.id)):
			n.n = ref_names[int(n.id)]
	for b in world.buildings:               # a sourced name for an outline OSM leaves unnamed
		if ref_names.has(int(b.id)) and not named.has(int(b.id)) and not b.has("of"):
			named[int(b.id)] = true
			world.names.append({"n": ref_names[int(b.id)], "id": int(b.id), "r": b.r})
	# Landmark models (tools/downtown/landmarks/<name>.gd, listed in index.json): each is one streamed chunk, and the
	# OSM buildings it replaces stay only in the far city, switching by the landmark chunk's circle.
	mats["glass"] = load("%s/materials/skybridges_glass.tres" % OUT)
	# index.json lists footprints to clear ahead of a model ({"name": {"replaces": [ids]}}); a module names its own
	# in `const REPLACES`. A listed footprint with no module yet is an empty lot near and its OSM shape from afar.
	var lm_index: Dictionary = _json_or_empty(LandmarkList)
	for name in lm_index.keys():
		if not (lm_index[name] is Dictionary):       # "_note"
			lm_index.erase(name)
			continue
		for id in lm_index[name].get("replaces", []):
			skip_ids[int(id)] = null
	var n_lm := 0
	var lm_files := Array(DirAccess.get_files_at("res://tools/downtown/landmarks"))
	lm_files.sort()
	for file in lm_files:
		if not file.ends_with(".gd") or file.begins_with("_") or file in ["lm.gd", "try.gd"]:
			continue
		var name: String = file.get_basename()
		var t1 := Time.get_ticks_msec()
		var script: GDScript = load("res://tools/downtown/landmarks/" + file)
		var lm = LM.new(self, name)
		script.new().build(lm)
		var cir := _save_dt_landmark(lm)
		var ids: Array = Array(script.get_script_constant_map().get("REPLACES", [])).duplicate()     # a constant array is read-only
		ids.append_array(lm_index.get(name, {}).get("replaces", []))
		for id in ids:
			skip_ids[int(id)] = cir
		n_lm += 1
		print("landmark %s: %d ms" % [name, Time.get_ticks_msec() - t1])
	# The box this bake owns: every tile in it gets ground to stand on, built on or not.
	var bb: Array = world.bbox
	var sw := Geo.to_world(bb[0], bb[1], Geo.Unit.LATLON)
	var ne := Geo.to_world(bb[2], bb[3], Geo.Unit.LATLON)
	box = Rect2(sw.x, ne.z, ne.x - sw.x, sw.z - ne.z)

	far = _new_arrays(true)
	for b in world.buildings:
		var pid := int(b.get("of", b.id))
		if not parent.has(pid):
			parent[pid] = {"h": 0.0, "n": ""}
		var hr: Dictionary = height_refs.get(str(int(b.id)), {})      # a sourced height where OSM has none
		parent[pid].h = maxf(parent[pid].h, float(hr.get("h", b.h)))
	for n in world.names:
		if parent.has(int(n.id)):
			parent[int(n.id)].n = n.n
	var n_b := 0
	for b in world.buildings:
		# A building a landmark model replaces (tools/downtown/landmarks/index.json) keeps only its far-city copy,
		# which the facade shader shows beyond the landmark chunk's own radius (kind 1, look_far_switch_lm).
		var replaced: bool = skip_ids.has(int(b.id)) or skip_ids.has(int(b.get("of", -1)))
		var ms: Dictionary = massing.get(str(int(b.get("of", b.id))), {})
		if ms.has("drop") and (ms.drop is bool or (ms.drop as Array).has(float(b.id))):
			continue                          # massing.json draws this one itself
		if ms.has("base_h") and not b.has("of"):
			b.h = float(ms.base_h)            # the mapped outline is the podium
			height_refs.erase(str(int(b.id)))
		for part in _parts(b):
			_add_dt_building(part, replaced)
		n_b += 1
	var fake := -1
	for id in massing:
		if not (massing[id] is Dictionary):
			continue
		for pt in massing[id].get("parts", []):
			var ring := PackedVector2Array()
			for q in pt.ring:
				ring.append(Vector2(q[0], q[1]))
			var part := {"id": fake, "of": int(id), "ring": ring, "h": float(pt.h), "y0": float(pt.get("y0", 0.0))}
			for k in ["col", "style", "roof", "rh"]:
				if pt.has(k):
					part[k] = pt[k]
			fake -= 1
			_add_dt_building(part, skip_ids.has(int(id)))
	for r in world.roads:
		_add_dt_road(r)
	for a in world.areas:
		_add_dt_area(a)
	for r in world.rails:
		_add_rail(r)
	# The lake: a tile's ground stops at the shore (_save_tile), and what stands in the water is solid on top.
	lake = LakeShape.lake(world)
	lake_box = Rect2(lake[0], Vector2.ZERO)
	for p in lake:
		lake_box = lake_box.expand(p)
	for dk in LakeShape.decks(world):
		var ring: PackedVector2Array = dk.ring
		var idx := Geometry2D.triangulate_polygon(ring)
		var c := Vector2.ZERO
		for p in ring:
			c += p
		c /= ring.size()
		var tile := _tile_at(Vector3(c.x, 0, c.y))
		var dy: float = LakeShape.DOCK_Y if dk.float else 0.0        # floating docks ride low on the water
		for i in idx:
			tile.collide.append(Vector3(ring[i].x, dy, ring[i].y))
	for g in LakeShape.gangways(world):        # the ramps down to the floating docks
		var top: Vector2 = g.top
		var foot: Vector2 = g.foot
		var side := (foot - top).normalized().orthogonal() * (float(g.w) * 0.5)
		var back := (top - foot).normalized() * 0.6             # a little onto the quay, so there is no lip
		var tile := _tile_at(Vector3(top.x, 0, top.y))
		var q := [Vector3(top.x + back.x - side.x, 0.0, top.y + back.y - side.y), Vector3(top.x + back.x + side.x, 0.0, top.y + back.y + side.y),
			Vector3(top.x + side.x, 0.0, top.y + side.y), Vector3(top.x - side.x, 0.0, top.y - side.y),
			Vector3(foot.x + side.x, LakeShape.DOCK_Y, foot.y + side.y), Vector3(foot.x - side.x, LakeShape.DOCK_Y, foot.y - side.y)]
		tile.collide.append_array([q[0], q[1], q[2], q[0], q[2], q[3], q[3], q[2], q[4], q[3], q[4], q[5]])

	# The campus modules this bake reuses save their shared materials and meshes again as they run. Those files
	# belong to the campus bake: keep their bytes exactly as they were (only dt_* files are this bake's to write).
	var shared_before := {}
	for dir in [OUT + "/materials", OUT + "/meshes"]:
		for file in DirAccess.get_files_at(dir):
			if not file.begins_with("dt_"):
				shared_before[dir + "/" + file] = FileAccess.get_file_as_bytes(dir + "/" + file)
	outdoor = Outdoor.new(world)
	outdoor.streets = _json_or_empty(DT + "/streets.json")
	outdoor.places = {}
	for m in DT_MODULES:
		var t1 := Time.get_ticks_msec()
		var path := "res://tools/downtown/outdoor/%s.gd" % m
		if not FileAccess.file_exists(path):
			path = "res://tools/outdoor/%s.gd" % m
		var mod = load(path).new()
		if m == "streets":
			mod.REACH = 1.0e9          # the campus module, without its 760 m limit
		mod.build(outdoor)
		print("outdoor %s: %d ms" % [m, Time.get_ticks_msec() - t1])
	for key in outdoor.tile_keys():
		_tile_at(Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE))
	for ix in range(floori(box.position.x / TILE), floori((box.end.x - 0.01) / TILE) + 1):
		for iz in range(floori(box.position.y / TILE), floori((box.end.y - 0.01) / TILE) + 1):
			var c := Vector2((ix + 0.5) * TILE, (iz + 0.5) * TILE)
			if not _campus_owns(c):
				_tile_at(Vector3(c.x, 0, c.y))

	var n_tiles := 0
	for key in tiles:
		_save_tile(key, tiles[key])
		n_tiles += 1
	_save_dt_far()
	for path in shared_before:
		if FileAccess.get_file_as_bytes(path) != shared_before[path]:
			var fw := FileAccess.open(path, FileAccess.WRITE)
			fw.store_buffer(shared_before[path])
			fw.close()
	var names := []
	for n in world.names:
		var ring := Geo.ring2d(n.r)
		var c := Vector2.ZERO
		for p in ring:
			c += p
		c /= ring.size()
		names.append({"n": n.n, "x": snappedf(c.x, 0.1), "z": snappedf(c.y, 0.1), "campus": 0,
			"ring": Array(ring).map(func(p): return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)])})
	# Chunks other downtown bakes add (landmarks, the lake): keep their entries.
	var part_path := OUT + "/manifest_parts/downtown.json"
	var old: Dictionary = _json_or_empty(part_path)
	for c in old.get("chunks", []):
		if String(c.get("by", "")) != "" and FileAccess.file_exists(String(c.path)):
			chunks_out.append(c)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/manifest_parts"))
	var f := FileAccess.open(part_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"chunks": chunks_out, "names": names}, "\t"))
	f.close()
	print("downtown: %d buildings into %d tiles, %d landmarks, %d names, in %d ms" % [n_b, n_tiles, n_lm, names.size(), Time.get_ticks_msec() - t0])
	quit()


## The campus map's own box: tiles wholly inside it already have ground from the campus bake.
func _campus_owns(c: Vector2) -> bool:
	var cb: Array = world.campus_bbox
	var sw := Geo.to_world(cb[0], cb[1], Geo.Unit.LATLON)
	var ne := Geo.to_world(cb[2], cb[3], Geo.Unit.LATLON)
	return c.x - TILE * 0.5 >= sw.x and c.x + TILE * 0.5 <= ne.x and c.y - TILE * 0.5 >= ne.z and c.y + TILE * 0.5 <= sw.z


func _tags(id) -> Dictionary:
	return osm_tags.get(str(int(id)), {})


## One building or building part: walls from y0 (0 unless a part starts higher) to its eaves, and its roof.
func _add_dt_building(b: Dictionary, far_only := false) -> void:
	var ring: PackedVector2Array = b.ring if b.has("ring") else Geo.ring2d(b.r)      # "ring": a massing.json part
	if ring.size() < 3:
		return
	var h: float = b.h
	var y0: float = float(b.get("y0", 0.0))
	var t := _tags(b.id)
	var shape := String(b.get("roof", t.get("roof:shape", "flat")))
	if shape in ["pyramidal", "onion", "cone"]:
		shape = "hipped" if shape != "onion" else "dome"
	var rh := float(String(b.get("rh", t.get("roof:height", "-1"))))
	if shape in ["dome", "hipped"] and rh > 0.0:
		h = maxf(y0 + 0.5, h - rh)             # OSM height is to the top of the roof
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var tile := _tile_at(Vector3(c.x, 0, c.y))
	var inside_sign := 1.0
	var e0 := ring[1] - ring[0]
	var probe := (ring[0] + ring[1]) * 0.5 + Vector2(e0.y, -e0.x).normalized() * 0.05
	if Geometry2D.is_point_in_polygon(probe, ring):
		inside_sign = -1.0
	# Style: the whole building's (every part of a tower in one family and tint), then the part's own colour tags.
	var pid := int(b.get("of", b.id))
	var sb := {"id": pid, "h": parent[pid].h if parent.has(pid) else h, "n": parent[pid].n if parent.has(pid) else b.get("n", ""), "c": 0}
	var st := _wall_style(sb)
	if t.has("building:colour") and not STYLE_OVERRIDES.has(pid):     # a colour from a photo viewed beats the map's tag
		st.wall = Color.from_string(String(t["building:colour"]), st.wall)
		if st.wall.s > 0.5:              # a named colour ("blue") is the pure hue: keep the hue, not the glare
			st.wall = Color.from_hsv(st.wall.h, 0.42, minf(st.wall.v, 0.72))
	if t.has("roof:colour"):
		st.roof = Color.from_string(String(t["roof:colour"]), st.roof)
	if b.has("col"):                      # a massing.json part's own wall colour
		st.wall = Color(String(b.col))
	_sw = Vector4(c.x, c.y, 0.0, 0.0)
	if far_only:
		var cir = skip_ids.get(int(b.id), skip_ids.get(int(b.get("of", -1))))
		_sw = Vector4(cir.x, cir.y, cir.z, 1.0) if cir != null else Vector4(c.x, c.y, 0.0, 1.0)
	var dst: Dictionary = _new_arrays(true) if far_only else tile.walls
	var solid: PackedVector3Array = PackedVector3Array()
	var start: int = dst.v.size()
	var wall_col := Color(st.wall.r, st.wall.g, st.wall.b, 0.75 if dark_ids.has(pid) else 1.0)     # 0.75: no rooms lit at night
	var roof_col := Color(st.roof.r, st.roof.g, st.roof.b, 0.0)
	var lab := _label(pid)
	var uv2 := Vector2(st.id + 100.0 * lab, h)
	var roof_uv2 := Vector2(0.1 * (lab + 1.0), h)
	var fh: float = h / maxf(1.0, roundf(h / st.floor_h)) if st.floor_h > 0.0 else 0.0
	for i in ring.size():
		var p0 := ring[i]
		var p1 := ring[(i + 1) % ring.size()]
		var d := p1 - p0
		var len := d.length()
		if len < 0.01:
			continue
		var n2 := Vector2(d.y, -d.x).normalized() * inside_sign
		var n := Vector3(n2.x, 0, n2.y)
		var a := Vector3(p0.x, y0, p0.y)
		var bb := Vector3(p1.x, y0, p1.y)
		var a2 := Vector3(p0.x, h, p0.y)
		var b2 := Vector3(p1.x, h, p1.y)
		solid.append_array([a, bb, b2, a, b2, a2])
		var bay: float = len / maxf(1.0, roundf(len / st.bay)) if st.bay > 0.0 else 1.0
		var g: float = 0.0 if len < 2.2 else st.glass
		var cu := Vector4(fh if g > 0.0 else 0.0, bay, g, st.tone)
		_tri(dst, a, bb, b2, n, wall_col, Vector2(0, y0), Vector2(len, y0), Vector2(len, h), uv2, cu)
		_tri(dst, a, b2, a2, n, wall_col, Vector2(0, y0), Vector2(len, h), Vector2(0, h), uv2, cu)
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var a := Vector3(ring[idx[i]].x, h, ring[idx[i]].y)
		var bb := Vector3(ring[idx[i + 1]].x, h, ring[idx[i + 1]].y)
		var cc := Vector3(ring[idx[i + 2]].x, h, ring[idx[i + 2]].y)
		solid.append_array([a, bb, cc])
		if not (shape in ["dome", "hipped"]):
			_tri(dst, a, bb, cc, Vector3.UP, roof_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, roof_uv2)
		if y0 > 0.3:                         # the underside of a part that starts above the ground
			var d0 := Vector3(0, h - y0, 0)
			_tri(dst, a - d0, bb - d0, cc - d0, Vector3.DOWN, wall_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, roof_uv2)
			solid.append_array([a - d0, bb - d0, cc - d0])
	if shape in ["dome", "hipped"]:
		_shaped_roof(dst, ring, c, h, shape, rh, roof_col, roof_uv2)
	if not far_only:
		tile.collide.append_array(solid)
	for k in ["v", "n", "c", "uv", "uv2"]:      # the same triangles again in the far city
		far[k].append_array(dst[k].slice(start))
	far.cu.append_array(dst.cu.slice(start * 4))
	far.sw.append_array(dst.sw.slice(start * 4))


const PIER := Color("#b4ad9d")
const ROCK := Color("#8a8780")
const BALLAST := Color("#7d786e")


func _add_dt_road(r: Dictionary) -> void:
	if not r.has("pier"):
		_add_road(r)
		return
	if LakeShape.floats(r):
		return            # a floating dock: low on the water, drawn by tools/downtown/build_lake.gd
	# A pier or breakwater mapped as a line: a strip of deck or rock in the area layer.
	var pts: Array = r.p
	var w: float = r.w
	var col: Color = PIER if r.pier == "pier" else ROCK
	for i in range(0, pts.size() - 2, 2):
		var a := Geo.to_world(pts[i], pts[i + 1])
		var b := Geo.to_world(pts[i + 2], pts[i + 3])
		if a.distance_to(b) < 0.01:
			continue
		var dir := (b - a).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * (w * 0.5)
		var ext := dir * (w * 0.5)
		var tile := _tile_at((a + b) * 0.5)
		_tri(tile.area, a - ext - side, b + ext - side, b + ext + side, Vector3.UP, col)
		_tri(tile.area, a - ext - side, b + ext + side, a - ext + side, Vector3.UP, col)


func _add_dt_area(a: Dictionary) -> void:
	if a.k in ["grass", "wood", "pitch", "parking", "water", "sand"]:
		_add_area(a)
		return
	var ring := Geo.ring2d(a.r)
	if ring.size() < 3:
		return
	var col: Color = {"plaza": Palette.PAVING, "pier": PIER, "rock": ROCK, "rail": BALLAST}.get(a.k, Palette.PAVING)
	var idx := Geometry2D.triangulate_polygon(ring)
	if idx.is_empty():
		return
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var tile := _tile_at(Vector3(c.x, 0, c.y))
	for i in range(0, idx.size(), 3):
		var p0 := ring[idx[i]]
		var p1 := ring[idx[i + 1]]
		var p2 := ring[idx[i + 2]]
		_tri(tile.area, Vector3(p0.x, 0, p0.y), Vector3(p1.x, 0, p1.y), Vector3(p2.x, 0, p2.y), Vector3.UP, col)


## A track at ground level: a strip of ballast (tunnels are not drawn). Rails and trains come with the transit stage.
func _add_rail(r: Dictionary) -> void:
	if r.has("tu"):
		return
	var pts: Array = r.p
	for i in range(0, pts.size() - 2, 2):
		var a := Geo.to_world(pts[i], pts[i + 1])
		var b := Geo.to_world(pts[i + 2], pts[i + 3])
		if a.distance_to(b) < 0.01 or not box.grow(40.0).has_point(Vector2((a.x + b.x) * 0.5, (a.z + b.z) * 0.5)):
			continue
		var dir := (b - a).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * 1.7
		var tile := _tile_at((a + b) * 0.5)
		_tri(tile.area, a - side, b - side, b + side, Vector3.UP, BALLAST)
		_tri(tile.area, a - side, b + side, a + side, Vector3.UP, BALLAST)


func _save_tile(key: Vector2i, t: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "dt_%d_%d" % [key.x, key.y]
	var aabb := AABB()
	var first := true
	for part in [["Buildings", t.walls, "facade"], ["Areas", t.area, "area"], ["Walks", t.walk, "walk"], ["Roads", t.road, "road"]]:
		var m := _mesh(part[1], mats[part[2]])
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = m
		if part[0] != "Buildings":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		aabb = m.get_aabb() if first else aabb.merge(m.get_aabb())
		first = false
	var ob := outdoor.emit(key, root)
	if ob.size != Vector3.ZERO:
		aabb = ob if first else aabb.merge(ob)
		first = false
	# Collision, complete here (tools/bake_collision.gd handles only the campus tiles): walls and roofs, the tile's
	# square of ground, and what the prop builders marked solid.
	var faces: PackedVector3Array = t.collide
	var x0 := key.x * TILE
	var z0 := key.y * TILE
	var cell := PackedVector2Array([Vector2(x0, z0), Vector2(x0 + TILE, z0), Vector2(x0 + TILE, z0 + TILE), Vector2(x0, z0 + TILE)])
	var ground: Array = [cell]
	if lake_box.intersects(Rect2(x0, z0, TILE, TILE)):       # the ground stops at the lake's edge
		ground = Geometry2D.clip_polygons(cell, lake)
	for poly in ground:
		if poly.size() < 3 or Geometry2D.is_polygon_clockwise(poly) != Geometry2D.is_polygon_clockwise(cell):
			continue
		for i in Geometry2D.triangulate_polygon(poly):
			faces.append(Vector3(poly[i].x, 0.0, poly[i].y))
	root.add_child(_body("Collision", faces))
	_add_solids(root)
	root.set_meta("collision_pass", true)
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	chunks_out.append({"id": root.name, "path": path, "kind": "tile", "cx": (key.x + 0.5) * TILE, "cz": (key.y + 0.5) * TILE,
		"r": TILE * 0.7072, "top": aabb.end.y if not first else 0.0})
	root.free()


## What the prop builders marked solid (mesh meta "solid"), as one static body under root.
func _add_solids(root: Node3D) -> void:
	var solids := PackedVector3Array()
	for n in root.get_children():
		if n is MeshInstance3D and n.mesh and n.mesh.has_meta("solid"):
			for p in n.mesh.get_meta("solid"):
				solids.append(n.transform * p)
			if n.mesh.resource_path == "":
				n.mesh.remove_meta("solid")
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and n.multimesh.mesh.has_meta("solid"):
			var sol: PackedVector3Array = n.multimesh.mesh.get_meta("solid")
			for i in n.multimesh.instance_count:
				var ix: Transform3D = n.transform * n.multimesh.get_instance_transform(i)
				for p in sol:
					solids.append(ix * p)
	if not solids.is_empty():
		root.add_child(_body("Solids", solids))


## One landmark as its own chunk (kind "landmark": the streamer loads it from further away). Returns its circle.
func _save_dt_landmark(lm) -> Vector3:
	var root := Node3D.new()
	root.name = "dt_lm_" + String(lm.name)
	var cir: Vector3 = lm.bounds_circle()
	var aabb: AABB = lm.emit(root, mats)
	if not lm.collide.is_empty():
		root.add_child(_body("Collision", lm.collide))
	_add_solids(root)
	root.set_meta("collision_pass", true)
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	chunks_out.append({"id": root.name, "path": path, "kind": "landmark", "cx": cir.x, "cz": cir.y, "r": cir.z, "top": aabb.end.y})
	root.free()
	return cir


func _body(name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	return body


## The lit tops of the tallest towers (massing.json "crown"), as prop geometry so that they glow at night from
## across the city and the lake: Key Tower's stainless pyramid and spire, the Terminal Tower's stepped crown, cone and
## flagpole. Each lies just inside its landmark model's own crown, so up close the model covers it. No collision.
func _crowns() -> MeshInstance3D:
	var kit := PropKit.new()
	kit.collide = false
	var n := 0
	for id in massing:
		if not (massing[id] is Dictionary) or not massing[id].has("crown"):
			continue
		var cr: Dictionary = massing[id].crown
		var c := Vector3(cr.c[0], 0.0, cr.c[1])
		var col := Color(String(cr.col))
		var glow: float = cr.get("glow", 0.0)
		if cr.kind == "pyramid":
			var u := Vector3(cr.u[0], 0.0, cr.u[1]) * float(cr.hw)
			var v := Vector3(-u.z, 0.0, u.x)
			var apex := c + Vector3(0, cr.y1, 0)
			var base := [c + u + v, c - u + v, c - u - v, c + u - v]
			for i in 4:
				var a: Vector3 = base[i] + Vector3(0, cr.y0, 0)
				var b: Vector3 = base[(i + 1) % 4] + Vector3(0, cr.y0, 0)
				var nrm := (b - a).cross(apex - a).normalized()
				if nrm.dot((a + b) * 0.5 - c - Vector3(0, cr.y0, 0)) < 0.0:
					kit.add_tri(a, apex, b, col, glow, 1.0, -nrm)
				else:
					kit.add_tri(a, b, apex, col, glow, 1.0, nrm)
			if cr.has("spire"):
				kit.add_cyl(c + Vector3(0, cr.spire[0], 0), c + Vector3(0, cr.spire[1], 0), cr.spire[2], 0.06, col.lightened(0.2), 6)
		else:
			for st in cr.stages:
				kit.add_cyl(c + Vector3(0, st[0], 0), c + Vector3(0, st[1], 0), st[2], st[2], col, 8, glow)
			if cr.has("cone"):
				kit.add_cone(c + Vector3(0, cr.cone[0], 0), c + Vector3(0, cr.cone[1], 0), cr.cone[2], col, 8, glow)
			if cr.has("pole"):
				kit.add_cyl(c + Vector3(0, cr.pole[0], 0), c + Vector3(0, cr.pole[1], 0), cr.pole[2], cr.pole[2], Color("#8d8779"), 5)
		n += 1
	if n == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Crowns"
	mi.mesh = kit.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Seasonal (stage 5; key "terminal_crown" in scripts/downtown/seasons.gd): the Terminal Tower's crown floodlit red
## with a green lantern and green loggia windows, the usual December scheme (photos of 24 Dec 2023, 3 Dec 2024 and
## 15 Dec 2025, research/downtown-2026-12-05-holiday.md section 4). APPROXIMATE: the real colours change night by
## night and December 2026's list was not found. A shell just outside the crown's stone (the landmark model's and
## the far copy's), drawn additively at night only (scripts/downtown/season_glow.gdshader). It is in the always-loaded
## far city so that it shows from across the city; downtown.gd shows the node only in its dates.
func _season_crown() -> MeshInstance3D:
	var kit := PropKit.new()
	kit.collide = false
	var o := Vector3(-1559.7, 0.0, 467.7)
	var u := Vector3(0.99689, 0.0, 0.07879)
	var n := Vector3(0.07879, 0.0, -0.99689)
	var red := Color("#ff2a12")
	var green := Color("#19e04a")
	# the loggia's five arches on each face of the shaft: green
	for f in [[u, n, 15.6], [n, -u, 15.1], [-u, -n, 15.6], [-n, u, 15.1]]:
		var out: Vector3 = f[0]
		var right: Vector3 = f[1]
		var c: Vector3 = o + out * float(f[2])
		kit.add_quad(c - right * 7.6 + Vector3.UP * 134.0, c + right * 7.6 + Vector3.UP * 134.0, c + right * 7.6 + Vector3.UP * 140.4,
			c - right * 7.6 + Vector3.UP * 140.4, green, 0.0, 1.0, out)
	# the square stage and its four turrets: red
	for f in [[u, n], [n, -u], [-u, -n], [-n, u]]:
		var out: Vector3 = f[0]
		var right: Vector3 = f[1]
		var c: Vector3 = o + out * 13.5
		kit.add_quad(c - right * 13.5 + Vector3.UP * 149.4, c + right * 13.5 + Vector3.UP * 149.4, c + right * 13.5 + Vector3.UP * 159.9,
			c - right * 13.5 + Vector3.UP * 159.9, red, 0.0, 1.0, out)
	for sa in [-1.0, 1.0]:
		for sb in [-1.0, 1.0]:
			var c: Vector3 = o + u * (sa * 9.8) + n * (sb * 9.8)
			kit.add_cyl(c + Vector3.UP * 159.9, c + Vector3.UP * 166.0, 2.9, 2.9, red, 8, 0.0, 1.0, false)
			kit.add_cone(c + Vector3.UP * 166.0, c + Vector3.UP * 170.0, 2.9, red, 8, 0.0, 1.0)
	# the eight-sided stage, the round colonnade and the drum: red
	for st in [[159.9, 170.6, 10.5], [170.6, 182.4, 9.6], [182.4, 189.1, 6.6]]:
		kit.add_cyl(o + Vector3.UP * float(st[0]), o + Vector3.UP * float(st[1]), st[2], st[2], red, 12, 0.0, 1.0, false)
	# the cupola, the attic drum and the cone roof: green
	kit.add_cyl(o + Vector3.UP * 189.1, o + Vector3.UP * 196.8, 5.7, 5.7, green, 12, 0.0, 1.0, false)
	kit.add_cyl(o + Vector3.UP * 196.8, o + Vector3.UP * 201.3, 5.0, 5.0, green, 12, 0.0, 1.0, false)
	kit.add_cyl(o + Vector3.UP * 201.3, o + Vector3.UP * 208.6, 5.0, 2.0, green, 12, 0.0, 1.0, false)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/downtown/season_glow.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "Season_terminal_crown"
	mi.mesh = kit.mesh(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _save_dt_far() -> void:
	var root := Node3D.new()
	root.name = "dt_far_city"
	var mi := MeshInstance3D.new()
	mi.name = "Buildings"
	mi.mesh = _mesh(far, mats["facade_far"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = mi.mesh.get_aabb()
	root.add_child(mi)
	var crowns := _crowns()
	if crowns != null:
		root.add_child(crowns)
	root.add_child(_season_crown())
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	chunks_out.append({"id": root.name, "path": path, "kind": "far", "cx": 0.0, "cz": 0.0, "r": 0.0, "top": mi.mesh.get_aabb().end.y})
	print("downtown far city: %d triangles" % (far.v.size() / 3))
	root.free()
