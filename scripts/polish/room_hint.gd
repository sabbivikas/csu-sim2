extends RefCounted

# polish: read only the closest loaded housing chunk. Small room regions
# follow the furniture builder and take precedence over open-plan living areas.
static func at(streamer: Node, feet: Vector3) -> String:
	var point := Vector2(feet.x, feet.z)
	for id in streamer.loaded:
		if not str(id).begins_with("in_HOUSING_"): continue
		var chunk: Node3D = streamer.loaded[id]
		if not chunk.visible: continue
		var rooms: Array = chunk.get_meta("polish_rooms", [])
		for i in range(rooms.size() - 1, -1, -1):
			var room: Dictionary = rooms[i]
			if absf(feet.y - room.floor) < 1.8 and Geometry2D.is_point_in_polygon(point, room.poly):
				return room.title
	return ""
