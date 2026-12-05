extends SceneTree
## Paints the downtown minimap image into the streamed chunk world/chunks/dt_minimap.scn: 2048 px for the 2.4 km square centred on
## (-1400, -400) world metres (the same scale as the campus minimap image, which covers 2.4 km round the origin
## and so stops at x = -1200, east of Public Square). Same colours and drawing order as scripts/features/minimap.gd.
## Sources: data/downtown/world.json and, where the square overlaps the campus map, data/world.json.
## Needs a window (a SubViewport is read back), so not --headless:
##   godot --path . --script res://tools/downtown/build_map.gd
const HALF := 1200.0
const CENTRE := Vector2(-1400.0, -400.0)
const PX := 2048
const COL := {"bg": "#55574f", "road": "#2f3134", "walk": "#a09e95", "grass": "#5a7a3a", "wood": "#4a6a30",
	"water": "#2c4f63", "pitch": "#5f8540", "parking": "#3f4043", "sand": "#b8a981", "campus": "#e2ddd0", "city": "#8b8e92",
	"plaza": "#77756e", "pier": "#8d8a82", "rock": "#6b6962", "rail": "#4a4b4d"}

var down: Dictionary
var campus: Dictionary


func _init() -> void:
	down = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/world.json"))
	campus = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	_run()


func _run() -> void:
	await process_frame
	var sv := SubViewport.new()
	sv.size = Vector2i(PX, PX)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(COL.bg)
	bg.size = Vector2(PX, PX)
	sv.add_child(bg)
	var painter := Node2D.new()
	painter.draw.connect(_draw.bind(painter))
	sv.add_child(painter)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var bytes := img.save_webp_to_buffer(true, 0.82)
	# One streamed chunk that holds only the picture (lossy WebP bytes as metadata), so it costs nothing until the
	# player nears downtown: scripts/downtown/minimap_dt.gd decodes it when the chunk arrives.
	var node := Node3D.new()
	node.name = "dt_minimap"
	node.set_meta("webp", bytes)
	node.set_meta("centre", CENTRE)
	node.set_meta("half", HALF)
	var ps := PackedScene.new()
	ps.pack(node)
	var path := "res://world/chunks/dt_minimap.scn"
	ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	var part_path := "res://world/manifest_parts/downtown.json"
	var part: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(part_path))
	var chunks: Array = part.chunks.filter(func(c): return c.id != "dt_minimap")
	chunks.append({"id": "dt_minimap", "path": path, "kind": "tile", "cx": CENTRE.x, "cz": CENTRE.y, "r": HALF * 1.2, "top": 0.0, "by": "tools/downtown/build_map.gd"})
	part.chunks = chunks
	var f := FileAccess.open(part_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(part, "\t"))
	f.close()
	print("downtown minimap: %d px, %d bytes of WebP, chunk %d bytes" % [PX, bytes.size(), FileAccess.get_file_as_bytes(path).size()])
	quit()


func _q(flat: Array) -> PackedVector2Array:
	var k := PX / (2.0 * HALF)
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append((Vector2(flat[i], flat[i + 1]) / 10.0 - CENTRE + Vector2(HALF, HALF)) * k)
	return out


func _poly(n: Node2D, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		n.draw_colored_polygon(pts, col)


func _draw(n: Node2D) -> void:
	var k := PX / (2.0 * HALF)
	# Lake Erie: everything north of the mapped shoreline.
	for line in down.coast:
		var shore := _q(line)
		if shore.size() < 2:
			continue
		var poly := shore.duplicate()
		poly.append(Vector2(shore[shore.size() - 1].x, -40000.0))
		poly.append(Vector2(shore[0].x, -40000.0))
		for tri in [Geometry2D.triangulate_polygon(poly)]:
			for i in range(0, tri.size(), 3):
				n.draw_colored_polygon(PackedVector2Array([poly[tri[i]], poly[tri[i + 1]], poly[tri[i + 2]]]), Color(COL.water))
	for w in [campus, down]:
		for a in w.areas:
			if COL.has(a.k):
				_poly(n, _q(a.r), Color(COL[a.k]))
	for walk in [false, true]:
		var col := Color(COL.walk if walk else COL.road)
		for w in [campus, down]:
			for r in w.roads:
				if (r.k != "road") != walk or r.has("pier"):
					continue
				var q := _q(r.p)
				if q.size() < 2:
					continue
				var wd := maxf(1.0, float(r.w) * k)
				n.draw_polyline(q, col, wd, true)
				if wd > 2.5:
					for c in q:
						n.draw_circle(c, wd * 0.5, col)
	for r in down.rails:
		if not r.has("tu"):
			var q := _q(r.p)
			if q.size() >= 2:
				n.draw_polyline(q, Color(COL.rail), 1.2, true)
	for w in [campus, down]:
		for b in w.buildings:
			if float(b.get("y0", 0.0)) > 2.5:
				continue
			_poly(n, _q(b.r), Color(COL.campus if int(b.get("c", 0)) == 1 else COL.city))
