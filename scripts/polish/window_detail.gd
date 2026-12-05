extends RefCounted
## polish: omit small outdoor props behind the glass in mobile open interiors.
## Streets, shells, signs on buildings and the skyline keep their regular geometry.
## Retain the tile's original visibility flags when restoring the street view.
static func update(tile: Node, simplify: bool) -> void:
	if tile.get_meta("polish_window_detail", false) == simplify:
		return
	tile.set_meta("polish_window_detail", simplify)
	if simplify:
		var hidden: Array[Node3D] = []
		for child in tile.get_children():
			if not child is GeometryInstance3D or not child.visible:
				continue
			var n := String(child.name)
			if (n.begins_with("flora_trees_") and n.ends_with("_near")) or n.begins_with("furniture_") or n in ["LampPools", "streets_paint"]:
				hidden.append(child)
				child.hide()
		tile.set_meta("polish_hidden_detail", hidden)
	else:
		for child in tile.get_meta("polish_hidden_detail", []):
			child.show()
		tile.remove_meta("polish_hidden_detail")
