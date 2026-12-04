extends RefCounted
## The flat map of the area (res://assets/ui/map_shapes.res, baked by tools/ui/build_map.gd from data/world.json):
## areas, streets and footpaths, building footprints and names. One shared copy (MapData.get_shared()), used by the
## minimap and full map, the Viking Run (where to stand each beacon) and ambient sound (how near the main streets are).

const PATH := "res://assets/ui/map_shapes.res"
const KINDS := ["parking", "grass", "wood", "pitch", "water", "sand"]

var areas: Array = []        # [kind String, PackedVector2Array]
var roads: Array = []        # [walk bool, width m, traffic weight 0..1, PackedVector2Array]
var buildings: Array = []    # [campus bool, name, PackedVector2Array, Rect2 bounds]
var main_segments := PackedFloat32Array()   # ax, az, bx, bz, weight: main streets (ambient.js rule)
var _grid := {}              # Vector2i(50 m cell) -> [building index]


static func get_shared() -> RefCounted:
	var e := Engine.get_main_loop() as SceneTree
	if e and e.has_meta("ui_map_data"):
		return e.get_meta("ui_map_data")
	var d = load("res://scripts/ui/map_data.gd").new()
	d._load()
	if e:
		e.set_meta("ui_map_data", d)
	return d


func _load() -> void:
	var r := load(PATH)
	if r == null:
		push_warning("ui: %s missing (run tools/ui/build_map.gd)" % PATH)
		return
	var ap := _unpack(r.get_meta("areas_p"))
	var an: PackedInt32Array = r.get_meta("areas_n")
	var ak: PackedByteArray = r.get_meta("areas_k")
	var o := 0
	for i in an.size():
		areas.append([KINDS[ak[i]], ap.slice(o, o + an[i])])
		o += an[i]
	var rp := _unpack(r.get_meta("roads_p"))
	var rn: PackedInt32Array = r.get_meta("roads_n")
	var rk: PackedByteArray = r.get_meta("roads_k")
	var rw: PackedFloat32Array = r.get_meta("roads_w")
	var rm: PackedByteArray = r.get_meta("roads_m")
	o = 0
	for i in rn.size():
		var pts := rp.slice(o, o + rn[i])
		roads.append([rk[i] == 1, rw[i], rm[i] / 100.0, pts])
		if rm[i] > 0:
			for j in pts.size() - 1:
				main_segments.append_array([pts[j].x, pts[j].y, pts[j + 1].x, pts[j + 1].y, rm[i] / 100.0])
		o += rn[i]
	var bp := _unpack(r.get_meta("bld_p"))
	var bn: PackedInt32Array = r.get_meta("bld_n")
	var bc: PackedByteArray = r.get_meta("bld_c")
	var names: PackedStringArray = r.get_meta("bld_name")
	o = 0
	for i in bn.size():
		var pts := bp.slice(o, o + bn[i])
		var rect := Rect2(pts[0], Vector2.ZERO)
		for q in pts:
			rect = rect.expand(q)
		buildings.append([bc[i] == 1, names[i], pts, rect])
		for cx in range(floori(rect.position.x / 50.0), floori(rect.end.x / 50.0) + 1):
			for cz in range(floori(rect.position.y / 50.0), floori(rect.end.y / 50.0) + 1):
				var k := Vector2i(cx, cz)
				if not _grid.has(k):
					_grid[k] = []
				_grid[k].append(i)
		o += bn[i]


static func _unpack(b: PackedByteArray) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(b.size() / 4)
	for i in out.size():
		out[i] = Vector2(b.decode_s16(i * 4), b.decode_s16(i * 4 + 2)) * 0.1
	return out


## Index of the building whose footprint holds (x, z), or -1.
func building_at(x: float, z: float) -> int:
	var p := Vector2(x, z)
	for i in _grid.get(Vector2i(floori(x / 50.0), floori(z / 50.0)), []):
		if buildings[i][3].grow(0.01).has_point(p) and Geometry2D.is_point_in_polygon(p, buildings[i][2]):
			return i
	return -1


## The first building whose OSM name contains `part`, or -1.
func find_building(part: String) -> int:
	for i in buildings.size():
		if String(buildings[i][1]).contains(part):
			return i
	return -1


## 0..1: how loud the traffic is at a point (1 at the kerb of Euclid, fading out by about 140 m; ambient.js).
func traffic_at(x: float, z: float) -> float:
	var best := 0.0
	var s := main_segments
	for i in range(0, s.size(), 5):
		var ax := s[i]; var az := s[i + 1]; var bx := s[i + 2]; var bz := s[i + 3]
		if absf(x - (ax + bx) * 0.5) > 220.0 or absf(z - (az + bz) * 0.5) > 220.0:
			continue
		var dx := bx - ax
		var dz := bz - az
		var ll := dx * dx + dz * dz
		var t := clampf(((x - ax) * dx + (z - az) * dz) / (ll if ll > 0.0 else 1.0), 0.0, 1.0)
		var d := Vector2(ax + dx * t - x, az + dz * t - z).length()
		best = maxf(best, s[i + 4] * pow(maxf(0.0, 1.0 - d / 140.0), 1.6))
	return best
