extends SceneTree
## Bakes the map data for the minimap, full map, Viking Run and ambient sound into one small compressed resource:
## res://assets/ui/map_shapes.res (part "ui", 3 Dec 2026). Source: data/world.json (OSM via the old game).
## Run: godot --headless --path . --script res://tools/ui/build_map.gd
##
## Meta on the saved Resource (all metres, +x east, +z south):
##   areas_k  PackedByteArray  kind per area (index into KINDS)
##   areas_n  PackedInt32Array point count per area;   areas_p all points as int16 decimetre pairs (PackedByteArray)
##   roads_k  PackedByteArray  0 road, 1 walk;          roads_w PackedFloat32Array width (m)
##   roads_m  PackedByteArray  traffic weight x100 for main streets (ambient.js rule), else 0
##   roads_n, roads_p          as for areas
##   bld_c    PackedByteArray  1 campus building;       bld_n, bld_p as for areas
##   bld_name PackedStringArray OSM name or ""
const KINDS := ["parking", "grass", "wood", "pitch", "water", "sand"]


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var r := Resource.new()
	var ak := PackedByteArray(); var an := PackedInt32Array(); var ap := PackedVector2Array()
	for a in d.areas:
		var k := KINDS.find(a.k)
		if k < 0:
			continue
		ak.append(k); an.append(a.r.size() / 2)
		for i in range(0, a.r.size(), 2):
			ap.append(Vector2(a.r[i], a.r[i + 1]) / 10.0)
	var rk := PackedByteArray(); var rw := PackedFloat32Array(); var rm := PackedByteArray(); var rn := PackedInt32Array(); var rp := PackedVector2Array()
	var main_re := RegEx.create_from_string("^(primary|secondary|trunk|tertiary)")
	for rd in d.roads:
		rk.append(0 if rd.k == "road" else 1)
		rw.append(float(rd.w))
		var m := 0
		if rd.k == "road" and (main_re.search(str(rd.get("c", ""))) != null or float(rd.w) >= 12.0):
			m = 100 if str(rd.get("n", "")).to_lower().contains("euclid") else 70
		rm.append(m)
		rn.append(rd.p.size() / 2)
		for i in range(0, rd.p.size(), 2):
			rp.append(Vector2(rd.p[i], rd.p[i + 1]) / 10.0)
	var bc := PackedByteArray(); var bn := PackedInt32Array(); var bp := PackedVector2Array(); var names := PackedStringArray()
	for b in d.buildings:
		bc.append(1 if b.get("c", 0) else 0)
		bn.append(b.r.size() / 2)
		names.append(str(b.get("n", "")) if b.get("n") != null else "")
		for i in range(0, b.r.size(), 2):
			bp.append(Vector2(b.r[i], b.r[i + 1]) / 10.0)
	for kv in [["areas_k", ak], ["areas_n", an], ["areas_p", _pack(ap)], ["roads_k", rk], ["roads_w", rw], ["roads_m", rm],
			["roads_n", rn], ["roads_p", _pack(rp)], ["bld_c", bc], ["bld_n", bn], ["bld_p", _pack(bp)], ["bld_name", names]]:
		r.set_meta(kv[0], kv[1])
	r.set_meta("source", "data/world.json (OpenStreetMap via the three.js game), baked by tools/ui/build_map.gd")
	var err := ResourceSaver.save(r, "res://assets/ui/map_shapes.res", ResourceSaver.FLAG_COMPRESS)
	print("map_shapes: %d areas, %d roads, %d buildings, err %d, %d bytes" % [ak.size(), rk.size(), bc.size(), err,
		FileAccess.get_file_as_bytes("res://assets/ui/map_shapes.res").size()])
	quit()


## Points as little-endian int16 decimetres (the world spans about +-1.2 km, well inside +-3.2 km).
static func _pack(pts: PackedVector2Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(pts.size() * 4)
	for i in pts.size():
		out.encode_s16(i * 4, clampi(roundi(pts[i].x * 10.0), -32768, 32767))
		out.encode_s16(i * 4 + 2, clampi(roundi(pts[i].y * 10.0), -32768, 32767))
	return out
