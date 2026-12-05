extends SceneTree
## Lays walk frames side by side as strips, for the report.
##   godot --headless --path . --script res://tools/downtown/strip.gd -- <frames dir> <name prefix> <out prefix> [per strip] [frame width]
## Frames are the .png or .jpg files in the directory whose names start with the prefix, in name order. Writes
## <out prefix>_1.jpg, _2.jpg ... with `per strip` frames each (default 4), each frame `frame width` px wide (480).


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3:
		print("strip: frames dir, name prefix and out prefix needed")
		quit(1)
		return
	var per := int(a[3]) if a.size() > 3 else 4
	var w := int(a[4]) if a.size() > 4 else 480
	var files := []
	for f in DirAccess.get_files_at(a[0]):
		if f.begins_with(a[1]) and (f.ends_with(".png") or f.ends_with(".jpg")):
			files.append(f)
	files.sort()
	var n := 0
	for s in range(0, files.size(), per):
		var strip: Image = null
		var h := 0
		for i in mini(per, files.size() - s):
			var img := Image.load_from_file(a[0].path_join(files[s + i]))
			if img == null:
				continue
			h = int(round(float(w) * img.get_height() / img.get_width()))
			img.resize(w, h, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			if strip == null:
				strip = Image.create(per * w + (per - 1) * 4, h, false, Image.FORMAT_RGB8)
				strip.fill(Color.WHITE)
			strip.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(i * (w + 4), 0))
		if strip != null:
			n += 1
			strip.save_jpg("%s_%d.jpg" % [a[2], n], 0.82)
			print("strip: %s_%d.jpg  (%s to %s)" % [a[2], n, files[s], files[mini(s + per, files.size()) - 1]])
	quit()
