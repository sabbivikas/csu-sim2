extends SceneTree
## polish: exercise the stream listener with the real entrance metadata from every baked interior.
const Entrances := preload("res://scripts/polish/entrances.gd")

class Stream extends Node:
	signal chunk_loaded(id: String)
	var loaded := {}
	var phone := true
	var outdoor_limit := 66.0

class Game extends Node:
	var streamer := Stream.new()

func _init() -> void:
	_check.call_deferred()

func _check() -> void:
	var game := Game.new()
	root.add_child(game)
	game.add_child(game.streamer)
	var feature := Entrances.new()
	game.add_child(feature)
	feature.setup(game)
	var count := 0
	var fronts := 0
	var expected_fronts := 0
	var errors := 0
	# The simplified campus supplies the skyline through windows. Restore outdoor
	# landmarks immediately when the player returns to the street.
	var world := preload("res://scripts/world/streamer.gd").new()
	var interiors := preload("res://scripts/world/interiors.gd").new()
	interiors.streamer = world
	world.phone = true
	var landmark := {"kind":"landmark","cx":0.0,"cz":0.0,"r":1.0}
	interiors._set_outdoor(true, true, Vector3.ZERO)
	if world._outdoor_vis(landmark) or not world._outdoor_vis({"kind":"far"}): errors += 1
	interiors._set_outdoor(true)
	if not world._outdoor_vis(landmark) or world.outdoor_limit != 0: errors += 1
	# Loading indoor views must still prefetch the actual exit and restore the normal outdoor radius.
	world.starting = false
	world.load_radius = 400
	var street := {"id":"near_exit","kind":"tile","cx":50,"cz":0,"r":5}
	var distant := {"id":"other_street","kind":"tile","cx":300,"cz":0,"r":5}
	world.manifest = {"chunks":[street,distant]}
	interiors._set_outdoor(true,true,Vector3.ZERO)
	world._plan(Vector3.ZERO)
	if world._queue != [street]: errors += 1
	var cached := Node3D.new()
	world.add_child(cached)
	world.loaded[distant.id] = cached
	world._plan(Vector3.ZERO)
	if not world.loaded.has(distant.id) or cached.is_queued_for_deletion(): errors += 1
	world.loaded.erase(distant.id)
	interiors._set_outdoor(true)
	world._plan(Vector3.ZERO)
	if world._queue != [street,distant]: errors += 1
	interiors.free()
	world.free()
	# A newly streamed street tile must also restore the detail it showed before entry.
	var tile: Node3D = load("res://world/chunks/t_-2_0.scn").instantiate()
	game.streamer.add_child(tile)
	var benches: Node3D = tile.get_node("furniture_benches")
	var racks: Node3D = tile.get_node("furniture_racks")
	racks.hide()
	game.streamer.loaded["t_-2_0"] = tile
	game.streamer.chunk_loaded.emit("t_-2_0")
	if benches.visible or not tile.get_node("Buildings").visible:
		errors += 1
	preload("res://scripts/polish/window_detail.gd").update(tile, false)
	if not benches.visible or racks.visible:
		errors += 1
	game.streamer.loaded.erase("t_-2_0")
	tile.free()
	for path in DirAccess.get_files_at("res://world/chunks"):
		if not path.begins_with("in_") or not path.ends_with(".scn"):
			continue
		var original: Node3D = load("res://world/chunks/" + path).instantiate()
		var chunk := Node3D.new()
		chunk.set_meta("entrances", original.get_meta("entrances", []))
		chunk.set_meta("zones", original.get_meta("zones", []))
		original.free()
		var id := path.get_basename()
		if id.begins_with("in_R_"):
			expected_fronts += 1
		game.streamer.loaded[id] = chunk
		game.add_child(chunk)
		game.streamer.chunk_loaded.emit(id)
		var entries: Array = chunk.get_meta("entrances")
		for i in entries.size():
			var trim: Node3D = chunk.get_node_or_null("PolishEntrance%d" % i)
			if not trim or not trim.has_node("DoorTrim"):
				errors += 1
				continue
			var e: Dictionary = entries[i]
			var portal: Vector4 = e.portal
			var normal := Vector3(portal.z, 0, portal.w).normalized()
			if not trim.basis.z.is_equal_approx(normal) or trim.position.distance_to(Vector3(portal.x, e.at.y - 0.05, portal.y)) > 0.01:
				errors += 1
			for label in trim.find_children("*", "Label3D", true, false):
				if label.text == "Entrance": errors += 1
			var foot := trim.position + Vector3.UP * 0.05
			if not Entrances.approaching(foot + normal * 2.5, e) or Entrances.approaching(foot + normal * 3, e) or Entrances.approaching(foot + Vector3.UP * 3, e) or Entrances.approaching(foot - normal, e):
				errors += 1
			count += 1
			if id.begins_with("in_R_"):
				if not e.has("polish_front_y") or e.polish_front_y.z < e.portal_y.z:
					errors += 1
				else:
					fronts += 1
				if id == "in_R_vikingpub":
					# polish: the old host's raised slab must clear all four corners of the guest room.
					var cut: Vector4 = e.polish_front
					var axis := Vector2(cut.z, cut.w)
					var across := axis.normalized().orthogonal()
					for corner in chunk.get_meta("zones")[0].poly:
						var offset: Vector2 = corner - Vector2(cut.x, cut.y)
						if absf(offset.dot(axis.normalized())) >= axis.length() or absf(offset.dot(across)) >= e.polish_front_y.z:
							errors += 1
		game.streamer.loaded.erase(id)
		chunk.free()
	print("Entrance checks: %d marked doorways, %d restaurant facades, %d errors" % [count, fronts, errors])
	game.free()
	quit(1 if errors or count == 0 or fronts != expected_fronts or fronts < 9 else 0)
