extends RefCounted
## What the outdoor modules (tools/outdoor/<name>.gd) get from tools/build_world.gd, and where they put things.
## Each module is a script with `func build(o: Outdoor) -> void` that reads the data below and calls the put_*
## functions with world positions (metres, +x east, +y up, +z south). Everything is sorted into the 200 m streamed
## tiles by position and saved with them, so nothing here costs anything until its tile streams in.
##
## Data (parsed JSON, as the three.js game had it):
##   world     data/world.json   (decimetres: convert with Geo.to_world / Geo.ring, never by hand)
##   streets   data/streets.json (metres, local frame)
##   places    data/places.json
##   setting   data/setting.json (metres)
## Helpers: building_at(x, z) -> the world.json building dict or {}; in_campus(x, z); campus (PackedVector2Array).
##
## Output:
##   geo(p, name) -> PropKit       merged static geometry for the tile containing p, one mesh per name per tile
##                                 (give world coordinates to the kit). Use for one-off shapes and markings.
##   instance(name, mesh, xf)      one copy of a shared mesh (a MultiMesh per name per tile). Use for repeats.
##   node(p, n)                    any other node (Label3D for plain-text signs), positioned in world space.
## Options: shadows(name, false) stops a geo/instance group casting shadows (flat markings, small things);
##          material(name, mat) gives a geo group its own material.

const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const INSTANCES := preload("res://scripts/world/instances.gd")
const TILE := 200.0

var world: Dictionary
var streets: Dictionary
var places: Dictionary
var setting: Dictionary
var campus := PackedVector2Array()

var _tiles := {}       # Vector2i -> {"geo": {name: PropKit}, "inst": {name: [mesh, PackedVector3Array...]}, "nodes": []}
var _no_shadow := {}
var _mats := {}        # geo name -> Material (default: the prop material)
var _grid := {}        # building lookup: Vector2i(40 m cell) -> [index]
var _rings := []       # PackedVector2Array per building
var _boxes := []       # Rect2 per building
const CELL := 40.0


func _init(w: Dictionary) -> void:
	world = w
	streets = _json("res://data/streets.json")
	places = _json("res://data/places.json")
	setting = _json("res://data/setting.json")
	for p in Geo.ring(w.campus):
		campus.append(Vector2(p.x, p.z))
	for i in w.buildings.size():
		var r := PackedVector2Array()
		for p in Geo.ring(w.buildings[i].r):
			r.append(Vector2(p.x, p.z))
		_rings.append(r)
		var box := Rect2(r[0], Vector2.ZERO)
		for p in r:
			box = box.expand(p)
		_boxes.append(box)
		for ix in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
			for iz in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
				var k := Vector2i(ix, iz)
				if not _grid.has(k):
					_grid[k] = []
				_grid[k].append(i)


static func _json(path: String):
	if not FileAccess.file_exists(path):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func building_at(x: float, z: float) -> Dictionary:
	var list = _grid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list:
		var p := Vector2(x, z)
		for i in list:
			if _boxes[i].has_point(p) and Geometry2D.is_point_in_polygon(p, _rings[i]):
				return world.buildings[i]
	return {}


func in_campus(x: float, z: float) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(x, z), campus)


func _tile(p: Vector3) -> Dictionary:
	var k := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
	if not _tiles.has(k):
		_tiles[k] = {"geo": {}, "inst": {}, "nodes": []}
	return _tiles[k]


func geo(p: Vector3, name: String) -> PropKit:
	var t := _tile(p)
	if not t.geo.has(name):
		t.geo[name] = PropKit.new()
	return t.geo[name]


func instance(name: String, mesh: Mesh, xf: Transform3D) -> void:
	var t := _tile(xf.origin)
	if not t.inst.has(name):
		t.inst[name] = [mesh, []]
	t.inst[name][1].append(xf)


func node(p: Vector3, n: Node3D) -> void:
	n.position = p
	_tile(p).nodes.append(n)


func shadows(name: String, on: bool) -> void:
	if on:
		_no_shadow.erase(name)
	else:
		_no_shadow[name] = true


## Give a geo group its own material instead of the prop look (e.g. the indoor shader for faces seen from inside).
func material(name: String, mat: Material) -> void:
	_mats[name] = mat


func tile_keys() -> Array:
	return _tiles.keys()


## Add this tile's outdoor things under `root` (called by build_world.gd when it saves the tile). Returns their AABB.
func emit(key: Vector2i, root: Node3D) -> AABB:
	var aabb := AABB()
	var first := true
	if not _tiles.has(key):
		return aabb
	var t: Dictionary = _tiles[key]
	for name in t.geo:
		var k: PropKit = t.geo[name]
		if k.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.name = name
		mi.mesh = k.mesh(_mats.get(name))
		if _no_shadow.has(name):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		aabb = mi.mesh.get_aabb() if first else aabb.merge(mi.mesh.get_aabb())
		first = false
	for name in t.inst:
		var mesh: Mesh = t.inst[name][0]
		var xfs: Array = t.inst[name][1]
		if mesh.resource_path == "":     # shared by every tile: save once, outside the tile scenes
			var path := "res://world/meshes/%s.res" % name
			ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
			mesh.take_over_path(path)
		var buf := PackedFloat32Array()
		var box := AABB()
		var ma := mesh.get_aabb()
		if ma.size == Vector3.ZERO:      # primitive meshes have no AABB in the headless build: a generous stand-in
			ma = AABB(Vector3(-10, -1, -10), Vector3(20, 14, 20))
		for i in xfs.size():
			var x: Transform3D = xfs[i]
			buf.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y,
				x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
			box = x * ma if i == 0 else box.merge(x * ma)
		var mmi := MultiMeshInstance3D.new()
		mmi.set_script(INSTANCES)
		mmi.name = name
		mmi.mesh = mesh
		mmi.buffer = buf
		mmi.custom_aabb = box
		if _no_shadow.has(name):
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
		aabb = box if first else aabb.merge(box)
		first = false
	for n in t.nodes:
		root.add_child(n)
	return aabb
