extends SceneTree
## Probe (temporary, mine): the library outline in the library frame.
func _init() -> void:
	var P = preload("res://tools/interiors/lg_parts.gd").new(Vector2(-27.0, -76.45), 0.14395)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for b in world.buildings:
		if int(b.id) == 353119402:
			var out := []
			for p in Geo.ring2d(b.r):
				var q: Vector2 = P.l2(p)
				out.append("(%.1f, %.1f)" % [q.x, q.y])
			print(", ".join(out))
	quit()
