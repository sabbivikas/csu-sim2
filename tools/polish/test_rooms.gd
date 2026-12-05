extends SceneTree
## polish: all named room hints must be reachable at their baked height.
const Hints := preload("res://scripts/polish/room_hint.gd")
class Loaded extends Node:
	var loaded := {}

func _initialize() -> void:
	call_deferred("_check_rooms")

func _check_rooms() -> void:
	var streamer := Loaded.new()
	root.add_child(streamer)
	var chunks := 0
	var rooms := 0
	var failures := 0
	for file in DirAccess.get_files_at("res://world/chunks"):
		if not file.begins_with("in_HOUSING_") or not file.ends_with(".scn"): continue
		var chunk: Node3D = load("res://world/chunks/" + file).instantiate()
		streamer.add_child(chunk)
		chunk.visible = true
		streamer.loaded[file.get_basename()] = chunk
		var regions: Array = chunk.get_meta("polish_rooms",[])
		var titles: Array[String] = []
		for region in regions:
			var title: String = region.title
			if not title in titles: titles.append(title)
			var reached := false
			var outline: PackedVector2Array = region.poly
			var triangles := Geometry2D.triangulate_polygon(outline)
			for idx in range(0,triangles.size(),3):
				var p := (outline[triangles[idx]] + outline[triangles[idx+1]] + outline[triangles[idx+2]])/3.0
				if Hints.at(streamer,Vector3(p.x,region.floor+0.01,p.y)) == title:
					reached = true
					break
			if not reached:
				printerr(file, " room hint not reached: ", title)
				failures += 1
		if regions.is_empty(): failures += 1
		print(file, " ", titles)
		chunks += 1
		rooms += regions.size()
		streamer.loaded.clear()
		chunk.free()
	streamer.free()
	print("POLISH ROOM HINTS: ", rooms," regions across ", chunks, " buildings, ",failures," failures")
	quit(1 if failures else 0)
