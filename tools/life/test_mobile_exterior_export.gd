extends SceneTree
## Run from outside the project with --main-pack /path/to/export/index.pck --script /absolute/path/to/this.gd
## This reads the actual exported package, without mounting any downtown world chunks.
func _initialize() -> void:
	var pack_ok := true
	for id in ["browns","guardians","rocket"]:
		var path := "res://assets/life/mobile_exterior/%s.res" % id
		var resource := load(path)
		var deps := ResourceLoader.get_dependencies(path)
		if not resource or not deps.is_empty():
			pack_ok = false
			printerr(id," bundle missing or references external resources: ",deps)
			continue
		var meshes: Dictionary = resource.get_meta("meshes")
		var surfaces := 0
		var vertices := 0
		var indices := 0
		var all: Array = []
		for chunk in meshes.values():
			all.append_array(chunk.values())
		for tile in resource.get_meta("pavement").values():
			all.append(tile.mesh)
		for mesh in all:
			if mesh:
				surfaces += 1
				vertices += mesh.surface_get_array_len(0)
				indices += mesh.surface_get_array_index_len(0)
		print(id," bytes ",FileAccess.get_file_as_bytes(path).size()," external dependencies ",deps.size(),
			" surfaces ",surfaces," vertices ",vertices," triangle indices ",indices)
	for family in [0,3,6,7]:
		for lod in (["far","distant"] if family<6 else ["far"]):
			var path := "res://world/meshes/flora_tree_%d_%s.res" % [family,lod]
			if not load(path) is ArrayMesh:
				pack_ok = false
	for path in ["res://assets/life/mobile_exterior/index.tres","res://assets/life/mobile_exterior/pavement.tres",
		"res://scripts/life/mobile_exterior.gd","res://scripts/life/mobile_exterior_trees.gd"]:
		if not load(path):
			pack_ok = false
	for id in ["dt_lm_stadium","dt_lm_progressive_field","dt_lm_rocket_arena"]:
		if ResourceLoader.exists("res://world/chunks/%s.scn" % id):
			printerr("Detailed stadium leaked into boot pack: ",id)
			pack_ok = false
	quit(0 if pack_ok else 1)
