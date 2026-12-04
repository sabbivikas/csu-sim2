extends SceneTree
## Write one .pck per world chunk for the web build, so chunks stream instead of being in the first download.
##     godot --headless --path . --script res://tools/pack_chunks.gd -- build/web/chunks
## Each pack holds res://world/chunks/<id>.scn at its own path; scripts/world/streamer.gd fetches and mounts it.

func _init() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "build/web/chunks"
	if not out_dir.is_absolute_path():
		out_dir = ProjectSettings.globalize_path("res://").path_join(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var manifest: Dictionary = preload("res://scripts/world/manifest.gd").load_all()
	var total := 0
	for c in manifest.chunks:
		var pk := PCKPacker.new()
		var dest := out_dir.path_join(c.id + ".pck")
		if pk.pck_start(dest) != OK:
			push_error("cannot write " + dest)
			quit(1)
			return
		pk.add_file(c.path, ProjectSettings.globalize_path(c.path))
		pk.flush()
		total += FileAccess.get_file_as_bytes(dest).size()
	print("packed %d chunks, %d bytes, into %s" % [manifest.chunks.size(), total, out_dir])
	quit()
