extends RefCounted
## polish: omit small outdoor props behind the glass in mobile open interiors.
## Retain street surfaces, building fronts and the skyline through the windows.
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
			# Keep the opaque walls, skybridges and street surfaces.
			# Small street writing and signal housings are indistinct through glass.
			if child is Label3D or n.begins_with("furniture_") or n.begins_with("transit_") or n.begins_with("streets_signal") or n.begins_with("flora_") or n in ["LampPools", "Lamps", "streets_paint", "skybridges_inner"]:
				hidden.append(child)
				child.hide()
		tile.set_meta("polish_hidden_detail", hidden)
	else:
		for child in tile.get_meta("polish_hidden_detail", []):
			child.show()
		tile.remove_meta("polish_hidden_detail")
