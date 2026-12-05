extends SceneTree
## Build only the streamed dish packs. The destination is the export's existing chunks folder.
const Sig = preload("res://scripts/food/signatures.gd")
const Props = preload("res://scripts/food/props.gd")
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dest := args[0] if not args.is_empty() else "build/web/chunks"
	if not dest.is_absolute_path(): dest = ProjectSettings.globalize_path("res://").path_join(dest)
	DirAccess.make_dir_recursive_absolute(dest)
	var tmp := ProjectSettings.globalize_path("res://.godot/food-meshes")
	DirAccess.make_dir_recursive_absolute(tmp)
	var total := 0
	var count := 0
	for venues in Sig.GROUPS.values():
		for venue in venues:
			var rows := Sig.items(venue)
			if rows.is_empty(): continue
			var pack := PCKPacker.new()
			var path := dest.path_join(Sig.pack_name(venue) + ".pck")
			if pack.pck_start(path) != OK: quit(1); return
			for row in rows:
				var mesh := Props.mesh(row[2])
				var file := tmp.path_join(row[2] + ".res")
				if not mesh or ResourceSaver.save(mesh, file, ResourceSaver.FLAG_COMPRESS) != OK:
					printerr("Cannot bake ", row[2])
					quit(1)
					return
				if pack.add_file(Sig.mesh_path(row[2]), file) != OK: quit(1); return
				count += 1
			if pack.flush() != OK: quit(1); return
			total += FileAccess.get_file_as_bytes(path).size()
	print("FOOD PACKS: %d dishes, %d bytes (compressed resources)" % [count, total])
	quit(0 if total < 4000000 and count > 0 else 1)
