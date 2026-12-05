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
	# Supplement the original garage stress views under the ramp with walkable aisles.
	for id in ["in_G_EG","in_G_WG"]:
		var garage: Node3D = load("res://world/chunks/" + id + ".scn").instantiate()
		var frame: Node3D = garage.get_node("Frame")
		var levels: Array = garage.get_meta("levels")
		for level in [0, levels.size()-1]:
			var spot: Vector3 = frame.transform * Vector3(-8.5, levels[level] + 0.12, 2.0)
			views.append({"name":id + ("_aisle" if level == 0 else "_roof_aisle"),"id":id,
				"at":[spot.x, spot.y, spot.z, frame.rotation.y]})
		garage.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/polish"))
	FileAccess.open("res://shots/polish/views.json",FileAccess.WRITE).store_string(JSON.stringify(views))
	print("polish interior views: ",views.size())
	quit()
