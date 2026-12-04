extends SceneTree
## Prints the streamed chunks a fresh visitor waits for before play (main.gd: everything within 150 m of the
## spawn), as a JSON list, so the web page can fetch them while the engine is still starting.
##   godot --headless --path . --script res://tools/web_preload.gd -- out.json
func _init() -> void:
	var m: Dictionary = preload("res://scripts/world/manifest.gd").load_all()
	var sp: Array = m.spawn
	var p: Vector3 = Geo.to_world(sp[0], sp[1], Geo.Unit.M)
	var out := []
	for c in m.chunks:
		if c.kind != "far" and c.kind != "interior" and Vector2(c.cx - p.x, c.cz - p.z).length() - c.r < 150.0:
			out.append(c.id)
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0] if a.size() > 0 else "user://preload.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("preload: %d chunks" % out.size())
	quit()
