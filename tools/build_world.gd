extends SceneTree
## Offline world bake. Run after `godot --headless --path . --import`:
##     godot --headless --path . --script res://tools/build_world.gd
##
## Reads data/world.json (OSM, decimetres) and data/setting.json (metres) and the landmark models in models/,
## and writes:
##   world/chunks/t_<i>_<j>.scn   one 200 m tile: rule-built buildings, roads, footpaths, areas, mapped trees, collision
##   world/chunks/lm_<name>.scn   one landmark model (Blender), placed as in the old game's src/landmarks.js
##   world/setting.scn            always loaded: Lake Erie and the downtown skyline beyond the map
##   world/materials/*.res, world/meshes/*.res   shared by every chunk (stay in the main pack)
##   world/manifest.json          chunk list with bounds, spawn point, named buildings
## Every position goes through Geo.to_world().

const TILE := 200.0
const OUT := "res://world"

# From the old game's src/landmarks.js: model file, OSM ids it replaces, placement (local metres, radians).
const LANDMARKS := [
	{"file": "fenn-tower", "ids": [353119792], "x": 257.35, "z": 12.85, "rot": 0.1492},
	{"file": "rhodes-tower", "ids": [], "x": -27.0, "z": -76.45, "rot": 0.1445},  # building:part inside the library
	{"file": "schwartz-library", "ids": [353119402], "x": 0.0, "z": 0.0, "rot": 0.0},
	{"file": "student-center", "ids": [353119400], "x": 0.0, "z": 0.0, "rot": 0.0},
	{"file": "berkman-hall", "ids": [353119401], "x": 0.0, "z": 0.0, "rot": 0.0},
	{"file": "wolstein-center", "ids": [53639570], "x": 0.0, "z": 0.0, "rot": 0.0},
	{"file": "campus-buildings", "ids": [353119328, 353119166, 353119810, 353118744, 353118869, 353120253,
		353119884, 353120090, 443870878, 104247593, 353119811, 510784003, 353119165, 104247603,
		451583936, 353120409, 5406168, 387414102, 137993275, 120933098, 116620435, 53639569, 363490981], "x": 0.0, "z": 0.0, "rot": 0.0},
	{"file": "class-buildings", "ids": [363490995, 133048099, 367473901, 353119791], "x": 0.0, "z": 0.0, "rot": 0.0},
]

var mats := {}
const Outdoor := preload("res://tools/outdoor/outdoor.gd")
var outdoor: Outdoor
# Outdoor modules, in build order (tools/outdoor/<name>.gd). Missing ones are skipped.
const OUTDOOR_MODULES := ["lamps", "streets", "furniture", "transit", "csu_letters", "flora", "skybridges", "places", "playhouse", "krenzler"]
var world: Dictionary
var tiles := {}   # Vector2i -> {walls: arrays, ground layers..., trees: [], collide: PackedVector3Array}
var manifest := {"tile": TILE, "chunks": [], "names": [], "spawn": []}


func _init() -> void:
	_bake()      # downtown: tools/downtown/build_downtown.gd extends this script and bakes its own tiles instead


func _bake() -> void:
	var t0 := Time.get_ticks_msec()
	world = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/chunks"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/materials"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "/meshes"))
	for f in DirAccess.get_files_at(OUT + "/chunks"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + "/chunks/" + f))
	_make_materials()
	labels = _json_or_empty("res://data/building_labels.json")       # tools/reference_index.py
	osm_tags = _json_or_empty("res://data/osm_building_tags.json")   # tools/osm_tags.py
	height_refs = _json_or_empty("res://data/height_refs.json")      # sourced storey counts
	var refs: Dictionary = _json_or_empty("res://data/building_refs.json")   # research/place-buildings-2026-12-02.md
	for id in refs:
		var r: Dictionary = refs[id]
		if WALLS.has(r.get("style", "")) and String(r.get("tone", "")).begins_with("#"):
			STYLE_OVERRIDES[int(id)] = [r.style, Color(r.tone).to_rgba32() >> 8]
	if OS.get_environment("CSU_LOFTS") == "old":
		STYLE_OVERRIDES[386224962] = LOFTS_OLD

	far = _new_arrays(true)
	var replaced := {}
	for lm in LANDMARKS:
		for id in lm.ids:
			replaced[int(id)] = true
			_replaced_by[int(id)] = lm.file

	# Class buildings with no OSM outline get a plain shell from their interior layout (tools/interiors/
	# class_buildings.gd): data/classbuildings_layout.json buildings[k].shell = {"h": m, "replaces": [osm ids]},
	# outline from buildings[k].outline (game metres). Approximate massing, labelled in the research note.
	var shells := []
	var cbl: Dictionary = _json_or_empty("res://data/classbuildings_layout.json").get("buildings", {})
	for k in cbl:
		var sh = cbl[k].get("shell")
		if sh is Dictionary and cbl[k].has("outline"):
			var flat := []
			for p in cbl[k].outline:
				flat.append(float(p[0]) * 10.0)
				flat.append(float(p[1]) * 10.0)
			shells.append({"id": -1000 - shells.size(), "h": float(sh.h), "hs": "approx", "c": 0, "n": cbl[k].get("name", k), "r": flat})
			for rid in sh.get("replaces", []):
				replaced_osm[int(rid)] = true
	var n_b := 0
	for b in world.buildings:
		if replaced_osm.has(int(b.id)):
			continue
		for part in _parts(b):
			_add_building(part, replaced.has(int(b.id)))
		n_b += 1
	for b in shells:
		_add_building(b, false)
		n_b += 1
	for r in world.roads:
		_add_road(r)
	for a in world.areas:
		_add_area(a)
	# Street furniture, trees, markings and the rest, one module each (tools/outdoor/*.gd, see outdoor.gd).
	outdoor = Outdoor.new(world)
	for m in OUTDOOR_MODULES:
		var t1 := Time.get_ticks_msec()
		var mod = load("res://tools/outdoor/%s.gd" % m).new()
		mod.build(outdoor)
		print("outdoor %s: %d ms" % [m, Time.get_ticks_msec() - t1])
	for key in outdoor.tile_keys():
		_tile_at(Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE))

	var n_tiles := 0
	for key in tiles:
		_save_tile(key, tiles[key])
		n_tiles += 1
	for lm in LANDMARKS:
		_save_landmark(lm)
	_save_far()
	_save_setting()
	_spawn_and_names()

	var f := FileAccess.open(OUT + "/manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t"))
	f.close()
	print("built %d buildings into %d tiles, %d landmark chunks, in %d ms" % [n_b, n_tiles, LANDMARKS.size(), Time.get_ticks_msec() - t0])
	quit()


# --- materials -------------------------------------------------------------------------------------------------

func _make_materials() -> void:
	var facade := ShaderMaterial.new()
	facade.shader = load("res://shaders/facade.gdshader")
	_save_mat("facade", facade)
	# Flat ground layers: opaque, separated in depth by shaders/ground.gdshader (layer 0 is the ground plane).
	var order := ["area", "road", "walk"]     # as the three.js game layered them: walks and lines over roads
	for i in order.size():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		m.set_shader_parameter("layer", float(i + 1))
		_save_mat(order[i], m)


func _save_mat(name: String, m: Material) -> void:
	var path := "%s/materials/%s.res" % [OUT, name]
	ResourceSaver.save(m, path)
	mats[name] = load(path)


# --- tiles -------------------------------------------------------------------------------------------------------

func _tile_key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.z / TILE))


func _tile_at(p: Vector3) -> Dictionary:
	var k := _tile_key(p)
	if not tiles.has(k):
		tiles[k] = {
			"walls": _new_arrays(true), "area": _new_arrays(false), "walk": _new_arrays(false), "road": _new_arrays(false),
			"collide": PackedVector3Array(),
		}
	return tiles[k]


func _new_arrays(uv: bool) -> Dictionary:
	var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}
	if uv:
		d.uv = PackedVector2Array()
		d.uv2 = PackedVector2Array()
		d.cu = PackedFloat32Array()     # CUSTOM0 per vertex: floor height, bay width, glass fraction, tone
		d.sw = PackedFloat32Array()     # CUSTOM1 per vertex: where the near/far copy switches (see _far_switch)
	return d


## Append one triangle, ordered so its front face points along `n` (Godot: clockwise front faces).
func _tri(arr: Dictionary, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, uv2 := Vector2.ZERO, cu := Vector4.ZERO) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b; b = c; c = t
		var tu := ub; ub = uc; uc = tu
	arr.v.append_array([a, b, c])
	arr.n.append_array([n, n, n])
	var lin := col.srgb_to_linear()      # Palette colours are sRGB; vertex colours are read as linear
	lin.a = col.a
	arr.c.append_array([lin, lin, lin])
	if arr.has("uv"):
		arr.uv.append_array([ua, ub, uc])
		arr.uv2.append_array([uv2, uv2, uv2])
		for k in 3:
			arr.cu.append_array([cu.x, cu.y, cu.z, cu.w])
			arr.sw.append_array([_sw.x, _sw.y, _sw.z, _sw.w])


func _hash(id: int) -> int:
	return absi(hash(id))


# Wall families, as in the three.js game (world.js WALLS): colour, floor height m, bay width m, glass fraction.
# These are placed by rule (a seeded random pick per building), not read from photos: research/reference-index.md
# lists the buildings whose real material is known, and STYLE_OVERRIDES applies those.
const WALLS := {
	"concrete": [0xbdb6a8, 3.9, 3.2, 0.55], "precast": [0xd4cab4, 3.9, 2.8, 0.5], "tanBrick": [0xb88a5e, 3.7, 2.6, 0.42],
	"redBrick": [0x9c4a36, 3.6, 2.4, 0.4], "limestone": [0xcbbf9f, 4.0, 3.0, 0.4], "curtain": [0x74879a, 3.9, 1.6, 0.9],
	"panel": [0xdedcd4, 3.8, 3.0, 0.6], "garage": [0xbfb9ac, 3.2, 8.0, 0.97], "shed": [0x9a9c9c, 0.0, 0.0, 0.0],
}
const STYLE_ID := {"concrete": 1, "precast": 2, "tanBrick": 3, "redBrick": 4, "limestone": 5, "curtain": 6, "panel": 7, "garage": 8, "shed": 9}
const ROOFS := [0x5a5d62, 0x6a6b6c, 0x7a7870, 0x4e5156]
# OSM id -> [family, wall colour or -1] where a photo shows the real wall (sources in research/reference-index.md).
var STYLE_OVERRIDES := {
	386224962: ["redBrick", 0x6e4a3a],   # 1900 Euclid Lofts: dark brown brick (ForRent listing photo, viewed 2026-12-02)
}
# The owner is choosing between the photo's dark brown and the three.js game's red brick for 1900 Euclid Lofts
# (3 Dec 2026). CSU_LOFTS=old builds the old game's look (red-brick family, seeded tone); the default is the photo.
const LOFTS_OLD := ["redBrick", -1]


## Buildings whose OSM footprint holds parts of different heights, with a source for the tall part's height.
## id -> [height m, the footprint edge it fronts (two world points), depth m, note]. The part is the band of the
## footprint within `depth` of that edge, at `height`; the rest keeps the OSM height.
const TALL_PARTS := {
	# B. F. Keith Building, 1621 Euclid: 82.9 m to the architectural top, 21-22 storeys (CTBUH Skyscraper Center
	# building 47884; Wikipedia, citing Emporis / SkyscraperPage / Structurae; viewed 2026-12-03,
	# research/places-photos-2026-12-03.md). The OSM footprint also takes in the Palace Theatre behind it, which keeps
	# OSM's 4 levels. The tower's depth back from Euclid (20 m) is a guess: approximate.
	367476616: [82.9, [Vector2(-409.2, 139.3), Vector2(-451.5, 145.3)], 20.0],
}


func _parts(b: Dictionary) -> Array:
	if height_refs.has(str(int(b.id))):          # a sourced storey count (data/height_refs.json)
		b = b.duplicate()
		b.h = float(height_refs[str(int(b.id))].h)
		b.hs = "storeys"
	if not TALL_PARTS.has(int(b.id)):
		return [b]
	var spec: Array = TALL_PARTS[int(b.id)]
	var ring := Geo.ring2d(b.r)
	var e0: Vector2 = spec[1][0]
	var e1: Vector2 = spec[1][1]
	var along := (e1 - e0).normalized()
	var c := Vector2.ZERO
	for q in ring:
		c += q
	c /= ring.size()
	var inward := Vector2(-along.y, along.x)
	if inward.dot(c - e0) < 0.0:
		inward = -inward
	var band := PackedVector2Array([e0 - along * 5.0 - inward * 2.0, e1 + along * 5.0 - inward * 2.0,
		e1 + along * 5.0 + inward * spec[2], e0 - along * 5.0 + inward * spec[2]])
	var tall := Geometry2D.intersect_polygons(ring, band)
	var rest := Geometry2D.clip_polygons(ring, band)
	if tall.is_empty() or rest.is_empty():
		return [b]
	var out := []
	for pair in [[tall[0], float(spec[0]), "source"], [rest[0], float(b.h), String(b.hs)]]:
		var q: Dictionary = b.duplicate()
		var flat := []
		for v in pair[0]:
			flat.append(v.x * 10.0)
			flat.append(v.y * 10.0)
		q.r = flat
		q.h = pair[1]
		q.hs = pair[2]
		out.append(q)
	return out


## The far city: every building's walls and roof again, in one chunk that is always loaded, so streets end in
## buildings as they did in the three.js game (which drew the whole city). Each building switches between its
## streamed tile copy and this far copy at one distance from its own centre (CUSTOM1 = centre x, z, radius 0,
## kind 0; shaders/facade.gdshader), so exactly one copy draws. A building a landmark model replaces is only in the
## far copy, and switches by its landmark chunk's circle (kind 1), as the streamer loads that chunk.
var far := {}
var _replaced_by := {}     # OSM id -> landmark file
var _far_lm := []          # [landmark file, start vertex, end vertex] for replaced buildings in `far`
var _lm_circle := {}       # landmark file -> Vector3(cx, cz, r) of its saved chunk
var height_refs := {}
var replaced_osm := {}   # OSM ids a class-building shell stands in for
var _sw := Vector4.ZERO    # CUSTOM1 for the triangles being added

var labels := {}      # OSM id (String) -> 0 no reference, 1 approximate, 2 verified (the ?labels debug view)
var osm_tags := {}    # OSM id (String) -> appearance tags (building:colour, roof:colour, roof:shape, material, roof:height)


static func _json_or_empty(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


func _label(id) -> float:
	return float(labels.get(str(int(id)), 0))


## The three.js game's wallStyle(), with its seeded generator, so a building gets the same family and tint.
## Every pick is drawn from rng(id) in the old order, so a building looks the same on every visit; a photo
## (STYLE_OVERRIDES) or an OSM tag (owner's rule: use OSM's colour, material or roof colour where it has one)
## replaces the pick afterwards without changing the draws.
func _wall_style(b: Dictionary) -> Dictionary:
	var r := _Rng.new(int(b.id))
	var name: String = b.get("n", "")
	var h: float = b.h
	var fam: String
	var pick := func(list: Array) -> String: return list[int(floorf(r.next() * list.size()))]
	if name.to_lower().contains("garage"):
		fam = "garage"
	elif h < 5.0:
		fam = "shed"
	elif h > 45.0:
		fam = pick.call(["curtain", "curtain", "precast", "limestone"])
	elif int(b.get("c", 0)) == 1:
		fam = pick.call(["concrete", "concrete", "precast", "tanBrick", "curtain", "panel"])
	else:
		fam = pick.call(["redBrick", "redBrick", "tanBrick", "concrete", "limestone", "panel", "precast"])
	var hex: int = WALLS[fam][0]
	var ov = STYLE_OVERRIDES.get(int(b.id))
	if ov != null:
		fam = ov[0]
		hex = ov[1] if ov[1] >= 0 else WALLS[fam][0]
	var t: Dictionary = osm_tags.get(str(int(b.id)), {})
	var mat := String(t.get("material", t.get("building:material", "")))
	if ov == null and mat == "brick":
		fam = "tanBrick" if fam != "redBrick" else fam
	if ov == null and t.has("building:colour"):
		hex = Color.from_string(String(t["building:colour"]), _hex(hex)).to_rgba32() >> 8
	var tone := r.next()
	var wall := _offset_hsl(_hex(hex), (r.next() - 0.5) * 0.015, (r.next() - 0.5) * 0.05, (r.next() - 0.5) * 0.07)
	var roof := _hex(ROOFS[int(floorf(r.next() * ROOFS.size()))])
	if t.has("roof:colour"):
		roof = Color.from_string(String(t["roof:colour"]), roof)
	var id := float(STYLE_ID[fam] + (10 if int(b.get("c", 0)) == 1 else 0))
	return {"id": id, "wall": wall, "roof": roof, "tone": tone, "floor_h": WALLS[fam][1], "bay": WALLS[fam][2], "glass": WALLS[fam][3]}


static func _hex(x: int) -> Color:
	return Color8((x >> 16) & 255, (x >> 8) & 255, x & 255)


## three.js Color.offsetHSL works on the linear values; return an sRGB colour (what _tri expects).
static func _offset_hsl(c: Color, dh: float, ds: float, dl: float) -> Color:
	var l := c.srgb_to_linear()
	var mx := maxf(l.r, maxf(l.g, l.b))
	var mn := minf(l.r, minf(l.g, l.b))
	var hue := 0.0
	var sat := 0.0
	var lig := (mx + mn) / 2.0
	if mx != mn:
		var d := mx - mn
		sat = d / (mx + mn) if lig <= 0.5 else d / (2.0 - mx - mn)
		if mx == l.r:
			hue = (l.g - l.b) / d + (6.0 if l.g < l.b else 0.0)
		elif mx == l.g:
			hue = (l.b - l.r) / d + 2.0
		else:
			hue = (l.r - l.g) / d + 4.0
		hue /= 6.0
	hue = fposmod(hue + dh, 1.0)
	sat = clampf(sat + ds, 0.0, 1.0)
	lig = clampf(lig + dl, 0.0, 1.0)
	var q := lig * (1.0 + sat) if lig <= 0.5 else lig + sat - lig * sat
	var p := 2.0 * lig - q
	var out := Color(_hue2rgb(p, q, hue + 1.0 / 3.0), _hue2rgb(p, q, hue), _hue2rgb(p, q, hue - 1.0 / 3.0))
	return out.linear_to_srgb()


static func _hue2rgb(p: float, q: float, t: float) -> float:
	t = fposmod(t, 1.0)
	if t < 1.0 / 6.0:
		return p + (q - p) * 6.0 * t
	if t < 0.5:
		return q
	if t < 2.0 / 3.0:
		return p + (q - p) * 6.0 * (2.0 / 3.0 - t)
	return p


## mulberry32, as the three.js game seeds it.
class _Rng:
	var a: int
	func _init(seed: int) -> void:
		a = seed & 0xffffffff
	func next() -> float:
		a = (a + 0x6d2b79f5) & 0xffffffff
		var t: int = ((a ^ (a >> 15)) * (1 | a)) & 0xffffffff
		t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xffffffff)) & 0xffffffff) ^ t
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0


func _add_building(b: Dictionary, replaced: bool) -> void:
	var ring := Geo.ring2d(b.r)
	if ring.size() < 3:
		return
	var h: float = b.h
	var c := Vector2.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var tile := _tile_at(Vector3(c.x, 0, c.y))
	var inside_sign := 1.0
	# Which side is outside: test a point just off the first edge.
	var e0 := ring[1] - ring[0]
	var probe := (ring[0] + ring[1]) * 0.5 + Vector2(e0.y, -e0.x).normalized() * 0.05
	if Geometry2D.is_point_in_polygon(probe, ring):
		inside_sign = -1.0
	var st := _wall_style(b)
	_sw = Vector4(c.x, c.y, 0.0, 0.0)
	var dst: Dictionary = tile.walls if not replaced else far
	var start: int = dst.v.size()
	var wall_col := Color(st.wall.r, st.wall.g, st.wall.b, 1.0)
	var roof_col := Color(st.roof.r, st.roof.g, st.roof.b, 0.0)
	var lab := _label(b.id)
	var uv2 := Vector2(st.id + 100.0 * lab, h)        # walls: style + 100 * label (shaders/facade.gdshader)
	var roof_uv2 := Vector2(0.1 * (lab + 1.0), h)     # roofs: 0.1 * (label + 1)
	var fh: float = h / maxf(1.0, roundf(h / st.floor_h)) if st.floor_h > 0.0 else 0.0
	var u := 0.0
	for i in ring.size():
		var p0 := ring[i]
		var p1 := ring[(i + 1) % ring.size()]
		var d := p1 - p0
		var len := d.length()
		if len < 0.01:
			continue
		var n2 := Vector2(d.y, -d.x).normalized() * inside_sign
		var n := Vector3(n2.x, 0, n2.y)
		var a := Vector3(p0.x, 0, p0.y)
		var bb := Vector3(p1.x, 0, p1.y)
		var a2 := a + Vector3(0, h, 0)
		var b2 := bb + Vector3(0, h, 0)
		tile.collide.append_array([a, bb, b2, a, b2, a2])
		if true:                          # every building's walls go to dst (its tile, or the far city if replaced)
			var bay: float = len / maxf(1.0, roundf(len / st.bay)) if st.bay > 0.0 else 1.0
			var g: float = 0.0 if len < 2.2 else st.glass          # no windows on slivers of wall
			var cu := Vector4(fh if g > 0.0 else 0.0, bay, g, st.tone)
			_tri(dst, a, bb, b2, n, wall_col, Vector2(0, 0), Vector2(len, 0), Vector2(len, h), uv2, cu)
			_tri(dst, a, b2, a2, n, wall_col, Vector2(0, 0), Vector2(len, h), Vector2(0, h), uv2, cu)
	var shape := String(osm_tags.get(str(int(b.id)), {}).get("roof:shape", "flat"))
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		var a := Vector3(ring[idx[i]].x, h, ring[idx[i]].y)
		var bb := Vector3(ring[idx[i + 1]].x, h, ring[idx[i + 1]].y)
		var cc := Vector3(ring[idx[i + 2]].x, h, ring[idx[i + 2]].y)
		tile.collide.append_array([a, bb, cc])
		if not (shape in ["dome", "hipped"]):
			_tri(dst, a, bb, cc, Vector3.UP, roof_col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, roof_uv2)
	if shape in ["dome", "hipped"]:
		_shaped_roof(dst, ring, c, h, shape, float(osm_tags[str(int(b.id))].get("roof:height", "-1")), roof_col, roof_uv2)
	if replaced:
		_far_lm.append([_replaced_by.get(int(b.id), ""), start, far.v.size()])
	else:                      # the same triangles again in the far city
		for k in ["v", "n", "c", "uv", "uv2"]:
			far[k].append_array(dst[k].slice(start))
		far.cu.append_array(dst.cu.slice(start * 4))
		far.sw.append_array(dst.sw.slice(start * 4))


## A roof of the shape OSM tags (roof:shape dome or hipped), drawn by shrinking the footprint toward its centre:
## a dome in quarter-circle steps, a hipped roof as one slope to a ridge point. The roof height is OSM's roof:height
## when tagged, else guessed from the footprint size (approximate: labelled in research/reference-index.md).
func _shaped_roof(arr: Dictionary, ring: PackedVector2Array, c: Vector2, h: float, shape: String, rh: float, col: Color, uv2: Vector2) -> void:
	var rad := INF
	for p in ring:
		rad = minf(rad, p.distance_to(c))
	if rh <= 0.0:
		rh = rad * (0.45 if shape == "dome" else 0.3)
	var steps := 6 if shape == "dome" else 1
	var prev := ring
	var prev_y := h
	for k in range(1, steps + 1):
		var th := PI * 0.5 * k / steps
		var s := cos(th) if shape == "dome" else 0.0
		var y := h + rh * (sin(th) if shape == "dome" else 1.0)
		var cur := PackedVector2Array()
		for p in ring:
			cur.append(c + (p - c) * s)
		for i in ring.size():
			var j := (i + 1) % ring.size()
			var a := Vector3(prev[i].x, prev_y, prev[i].y)
			var bq := Vector3(prev[j].x, prev_y, prev[j].y)
			var cq := Vector3(cur[j].x, y, cur[j].y)
			var dq := Vector3(cur[i].x, y, cur[i].y)
			var n := (bq - a).cross(dq - a).normalized()
			var mid := (a + bq + cq + dq) * 0.25
			if n.dot(mid - Vector3(c.x, h, c.y)) < 0.0:
				n = -n
			if n == Vector3.ZERO:
				continue
			_tri(arr, a, bq, cq, n, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, uv2)
			if k < steps or shape != "hipped":
				_tri(arr, a, cq, dq, n, col, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, uv2)
		prev = cur
		prev_y = y


func _add_road(r: Dictionary) -> void:
	var pts: Array = r.p
	var w: float = r.w
	var walk: bool = r.k == "walk"
	var col: Color = Palette.PAVING if walk else Palette.ASPHALT
	for i in range(0, pts.size() - 2, 2):
		var a := Geo.to_world(pts[i], pts[i + 1])
		var b := Geo.to_world(pts[i + 2], pts[i + 3])
		var d := b - a
		if d.length() < 0.01:
			continue
		var dir := d.normalized()
		var side := Vector3(-dir.z, 0, dir.x) * (w * 0.5)
		var ext := dir * (w * 0.5)        # overlap at joints; no visible seam since layers share one colour
		var a0 := a - ext
		var b0 := b + ext
		var tile := _tile_at((a + b) * 0.5)
		var arr: Dictionary = tile.walk if walk else tile.road
		_tri(arr, a0 - side, b0 - side, b0 + side, Vector3.UP, col)
		_tri(arr, a0 - side, b0 + side, a0 + side, Vector3.UP, col)
		if not walk and w >= 8.0:         # a yellow centre line on the wider roads, as the three.js game drew it
			var ls := Vector3(-dir.z, 0, dir.x) * 0.09
			_tri(tile.walk, a - ls, b - ls, b + ls, Vector3.UP, Palette.LINE)
			_tri(tile.walk, a - ls, b + ls, a + ls, Vector3.UP, Palette.LINE)


func _add_area(a: Dictionary) -> void:
	var ring := Geo.ring2d(a.r)
	if ring.size() < 3:
		return
	var col: Color = {"grass": Palette.LAWN, "wood": Palette.WOOD, "pitch": Palette.PITCH, "parking": Palette.PARKING,
		"water": Palette.WATER, "sand": Palette.SAND}.get(a.k, Palette.LAWN)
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


func _mesh(arr: Dictionary, mat: Material) -> ArrayMesh:
	if arr.v.is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = arr.v
	a[Mesh.ARRAY_NORMAL] = arr.n
	a[Mesh.ARRAY_COLOR] = arr.c
	if arr.has("uv"):
		a[Mesh.ARRAY_TEX_UV] = arr.uv
		a[Mesh.ARRAY_TEX_UV2] = arr.uv2
	var flags := 0
	if arr.has("cu"):
		a[Mesh.ARRAY_CUSTOM0] = arr.cu
		a[Mesh.ARRAY_CUSTOM1] = arr.sw
		flags = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	m.surface_set_material(0, mat)
	return m


## Give every descendant of `root` the owner `root`, so PackedScene.pack() saves them.
func _own(root: Node, n: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(root, c)


func _save_tile(key: Vector2i, t: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "t_%d_%d" % [key.x, key.y]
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
	if not t.collide.is_empty():
		var body := StaticBody3D.new()
		body.name = "Collision"
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(t.collide)
		shape.backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		root.add_child(body)
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var centre := Vector2((key.x + 0.5) * TILE, (key.y + 0.5) * TILE)
	manifest.chunks.append({"id": root.name, "path": path, "kind": "tile", "cx": centre.x, "cz": centre.y,
		"r": TILE * 0.7072, "top": aabb.end.y if not first else 0.0})
	root.free()


## The far city chunk (see `far`): no shadows, no collision; streamed first-class like a tile but always wanted.
func _save_far() -> void:
	for r in _far_lm:                      # replaced buildings switch with their landmark chunk
		var circ: Vector3 = _lm_circle.get(r[0], Vector3.ZERO)
		for i in range(r[1], r[2]):
			far.sw[i * 4] = circ.x; far.sw[i * 4 + 1] = circ.y; far.sw[i * 4 + 2] = circ.z; far.sw[i * 4 + 3] = 1.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/facade.gdshader")
	mat.set_shader_parameter("far_copy", true)
	_save_mat("facade_far", mat)
	var root := Node3D.new()
	root.name = "far_city"
	var mi := MeshInstance3D.new()
	mi.name = "Buildings"
	mi.mesh = _mesh(far, mats["facade_far"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = mi.mesh.get_aabb()
	root.add_child(mi)
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	manifest.chunks.append({"id": root.name, "path": path, "kind": "far", "cx": 0.0, "cz": 0.0, "r": 0.0, "top": mi.mesh.get_aabb().end.y})
	print("far city: %d triangles" % (far.v.size() / 3))
	root.free()


# --- landmarks ---------------------------------------------------------------------------------------------------

func _save_landmark(lm: Dictionary) -> void:
	var src: PackedScene = load("res://models/%s.glb" % lm.file)
	var inst := src.instantiate()
	var root := Node3D.new()
	root.name = "lm_" + String(lm.file).replace("-", "_")
	var place := Transform3D(Basis(Vector3.UP, lm.rot), Geo.to_world(lm.x, lm.z, Geo.Unit.M))
	var aabb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = place * _global_xf(mi, inst)
		var m: Mesh = mi.mesh.duplicate(true)
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if mat:
				m.surface_set_material(s, _landmark_mat(mat, _landmark_label(mi, inst, lm)))
		var out := MeshInstance3D.new()
		out.name = String(mi.name)
		out.mesh = m
		out.transform = xf
		root.add_child(out)
		var box := xf * m.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	inst.free()
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/chunks/%s.scn" % [OUT, root.name]
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var c := aabb.get_center()
	_lm_circle[lm.file] = Vector3(c.x, c.z, Vector2(aabb.size.x, aabb.size.z).length() * 0.5)
	manifest.chunks.append({"id": root.name, "path": path, "kind": "landmark", "cx": c.x, "cz": c.z,
		"r": Vector2(aabb.size.x, aabb.size.z).length() * 0.5, "top": aabb.end.y})
	root.free()


var _lm_mats := {}


## The model's own material colour, drawn in the look (shaders/landmark.gdshader); one material per colour.
## The reference label of the building a landmark mesh belongs to: its nearest ancestor named by OSM id
## (campus-buildings.glb, class-buildings.glb), else the landmark's own id. Rhodes Tower (no id) is approximate.
func _landmark_label(mi: Node, top: Node, lm: Dictionary) -> float:
	var n := mi
	while n and n != top:
		if String(n.name).is_valid_int():
			return _label(int(String(n.name)))
		n = n.get_parent()
	return _label(lm.ids[0]) if lm.ids.size() > 0 else 1.0


func _landmark_mat(src: Material, label := 1.0) -> Material:
	var col := Color(0.8, 0.8, 0.8)
	if src is BaseMaterial3D:
		col = src.albedo_color
	var is_glass := String(src.resource_name).begins_with("glass")
	var key := "%s|%s|%d" % [col.to_html(false), is_glass, int(label)]
	if not _lm_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/landmark.gdshader")
		var lin := col.srgb_to_linear()
		m.set_shader_parameter("albedo", Vector4(lin.r, lin.g, lin.b, 1.0))   # a Color is dropped for a plain vec4
		m.set_shader_parameter("glass", is_glass)
		m.set_shader_parameter("label", label)
		_lm_mats[key] = m
	return _lm_mats[key]


func _global_xf(n: Node3D, top: Node) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p and p != top:
		if p is Node3D:
			xf = p.transform * xf
		p = p.get_parent()
	if top is Node3D:
		xf = top.transform * xf
	return xf


# --- trees -------------------------------------------------------------------------------------------------------

func _save_setting() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/setting.json"))
	var root := Node3D.new()
	root.name = "Setting"
	# Lake Erie: everything north of the stitched OSM shoreline (old tools/build_setting.py), metres.
	var shore := PackedVector2Array()
	for i in range(0, s.shore.size(), 2):
		var p := Geo.to_world(s.shore[i], s.shore[i + 1], Geo.Unit.M)
		shore.append(Vector2(p.x, p.z))
	var far := -14000.0
	var poly := shore.duplicate()
	poly.append(Vector2(shore[shore.size() - 1].x, far))
	poly.append(Vector2(shore[0].x, far))
	var lake := _new_arrays(false)
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		_tri(lake, Vector3(poly[idx[i]].x, 0.15, poly[idx[i]].y), Vector3(poly[idx[i + 1]].x, 0.15, poly[idx[i + 1]].y),
			Vector3(poly[idx[i + 2]].x, 0.15, poly[idx[i + 2]].y), Vector3.UP, Palette.WATER)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/lake.gdshader")
	var lm := _mesh(lake, water)
	if lm:
		var mi := MeshInstance3D.new()
		mi.name = "LakeErie"
		mi.mesh = lm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	print("lake triangles: ", idx.size() / 3, " shore points: ", shore.size())
	# Skyline: real downtown towers at their mapped positions and heights (OSM). As in the three.js game
	# (src/setting.js), the three the eye looks for get a simple outline of their real massing; the rest are plain
	# blocks. All of it is approximate, meant to be read from a distance through the haze.
	var sky := _new_arrays(false)
	const STONE := 0xd8cfbf
	const CREAM := 0xd9cdb2
	const GRANITE := 0xa9806c
	const GLASS := 0x8aa2b5
	const DARK := 0x46544f
	var plain := [0xcfc6b4, 0x8f9aa3, 0xb9b0a0, 0x9fa8ad, 0xc4b59c]
	var k := 0
	for t in s.skyline:
		var c := Geo.to_world(t.x, t.z, Geo.Unit.M)
		var h: float = t.h
		match String(t.n):
			"Key Tower":
				_box(sky, c, 62, 62, 0, 40, STONE); _box(sky, c, 46, 46, 40, 228, STONE); _box(sky, c, 36, 36, 228, 252, STONE)
				_prism(sky, c, 26.0, 0.0, 252, 274, 4, 0xc9c2b6, PI / 4.0)
				_prism(sky, c, 1.3, 0.4, 274, h, 6, 0xb9bcc0)
			"Terminal Tower":
				_box(sky, c, 95, 95, 0, 42, CREAM); _box(sky, c, 34, 34, 42, 150, CREAM)
				_prism(sky, c, 15, 15, 150, 176, 8, CREAM); _prism(sky, c, 10.5, 10.5, 176, 196, 8, CREAM)
				_prism(sky, c, 9, 0.6, 196, h, 8, 0xc9bda0); _prism(sky, c, 0.8, 0.3, h, h + 19, 5, 0xb9bcc0)
			"200 Public Square":
				_box(sky, c, t.w * 0.78, t.d * 0.78, 0, 170, GRANITE); _box(sky, c, t.w * 0.6, t.d * 0.6, 170, 188, GRANITE)
				_box(sky, c, t.w * 0.42, t.d * 0.42, 188, h, GRANITE)
			"Sherwin-Williams Tower":
				_box(sky, c, 58, 58, 0, h - 8, GLASS); _box(sky, c, 50, 50, h - 8, h, 0x7b93a6)
			"Tower at Erieview":
				_box(sky, c, 52, 30, 0, h, DARK)
			_:
				_box(sky, c, t.w * 0.75, t.d * 0.75, 0, h, plain[k % plain.size()])
		k += 1
	var skyline_mat := ShaderMaterial.new()
	skyline_mat.shader = load("res://shaders/skyline.gdshader")
	var skm := _mesh(sky, skyline_mat)
	var smi := MeshInstance3D.new()
	smi.name = "Skyline"
	smi.mesh = skm
	root.add_child(smi)
	for c in root.get_children():
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, OUT + "/setting.scn", ResourceSaver.FLAG_COMPRESS)
	root.free()


## A box from y0 to y1 centred on c (three.js BoxGeometry), into arrays without UVs.
func _box(arr: Dictionary, c: Vector3, w: float, d: float, y0: float, y1: float, hex: int) -> void:
	_prism(arr, c, sqrt(w * w + d * d) * 0.5, -1.0, y0, y1, 4, hex, 0.0, Vector2(w, d))


## A prism or frustum about the vertical through c: radius r at y0, rt at y1 (rt < 0: same as r), `sides` sides
## starting at angle a0; `wd` set makes it a w x d box instead. Sides and top cap; no bottom (never seen).
func _prism(arr: Dictionary, c: Vector3, r: float, rt: float, y0: float, y1: float, sides: int, hex: int,
		a0 := 0.0, wd := Vector2.ZERO) -> void:
	if rt < 0.0:
		rt = r
	var col := _hex(hex)
	var lo := []
	var hi := []
	for i in sides:
		var p: Vector2
		var pt: Vector2
		if wd != Vector2.ZERO:
			var sx: float = [1.0, -1.0, -1.0, 1.0][i]
			var sz: float = [1.0, 1.0, -1.0, -1.0][i]
			p = Vector2(wd.x * 0.5 * sx, wd.y * 0.5 * sz)
			pt = p
		else:
			var ang := a0 + TAU * i / sides
			p = Vector2(cos(ang), sin(ang)) * r
			pt = Vector2(cos(ang), sin(ang)) * rt
		lo.append(c + Vector3(p.x, y0, p.y))
		hi.append(c + Vector3(pt.x, y1, pt.y))
	var top := c + Vector3(0, y1, 0)
	for i in sides:
		var j := (i + 1) % sides
		var a: Vector3 = lo[i]
		var b: Vector3 = lo[j]
		var mid := (a + b) * 0.5
		var n := Vector3(mid.x - c.x, 0, mid.z - c.z).normalized()
		if rt < r:      # leaning in: tilt the normal up
			n = (n + Vector3(0, (r - rt) / maxf(y1 - y0, 0.01), 0)).normalized()
		_tri(arr, a, b, hi[j], n, col)
		_tri(arr, a, hi[j], hi[i], n, col)
		if rt > 0.0:
			_tri(arr, hi[i], hi[j], top, Vector3.UP, col)


# --- spawn and names ---------------------------------------------------------------------------------------------

func _spawn_and_names() -> void:
	var rings := []
	for b in world.buildings:
		var ring := Geo.ring2d(b.r)
		rings.append(ring)
		if b.has("n"):
			var c := Vector2.ZERO
			for p in ring:
				c += p
			c /= ring.size()
			manifest.names.append({"n": b.n, "x": snappedf(c.x, 0.1), "z": snappedf(c.y, 0.1), "campus": int(b.c),
				"ring": Array(ring).map(func(p): return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)])})
	# Spawn: the footpath point nearest the Student Center that is not inside any building.
	var sc := Vector2.ZERO
	for b in world.buildings:
		if int(b.id) == 353119400:
			var ring := Geo.ring2d(b.r)
			for p in ring:
				sc += p
			sc /= ring.size()
	var best := Vector2.ZERO
	var best_d := INF
	for r in world.roads:
		if r.k != "walk":
			continue
		for i in range(0, r.p.size(), 2):
			var p3 := Geo.to_world(r.p[i], r.p[i + 1])
			var p := Vector2(p3.x, p3.z)
			var d := p.distance_to(sc)
			if d >= best_d:
				continue
			var blocked := false
			for ring in rings:
				if Geometry2D.is_point_in_polygon(p, ring):
					blocked = true
					break
			if not blocked:
				best = p
				best_d = d
	manifest.spawn = [snappedf(best.x, 0.1), snappedf(best.y, 0.1)]
	print("spawn ", best, " (%.1f m from the Student Center centroid)" % best_d)
