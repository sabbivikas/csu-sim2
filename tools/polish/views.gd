extends SceneTree
## polish: add playable chunks which have no furniture-test view, including
## Innerlink corridors and newly baked restaurant scenes. Output stays local.
func _initialize() -> void:
	var views: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/perf/interior_views.json"))
	var covered := {}
	for view in views:
		covered[str(view.id).to_upper()] = true
	for file in DirAccess.get_files_at("res://world/chunks"):
		var id := file.get_basename()
		if not file.ends_with(".scn") or not id.begins_with("in_") or covered.has(id.to_upper()): continue
		var scene: Node3D = load("res://world/chunks/" + file).instantiate()
		var zones: Array = scene.get_meta("zones", [])
		if not zones.is_empty():
			var zone: Dictionary = zones[0]
			var polygon: PackedVector2Array = zone.poly
			var triangles := Geometry2D.triangulate_polygon(polygon)
			if triangles.size() >= 3:
				var center := (polygon[triangles[0]] + polygon[triangles[1]] + polygon[triangles[2]]) / 3
				views.append({"name":id,"id":id,"at":[center.x,zone.y0 + 0.6,center.y,0]})
		scene.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/polish"))
	FileAccess.open("res://shots/polish/views.json",FileAccess.WRITE).store_string(JSON.stringify(views))
	print("polish interior views: ",views.size())
	quit()
