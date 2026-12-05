extends RefCounted
## polish: on a garage deck keep the ramps, core, player's deck and adjoining
## deck in view. Floors two levels away sit behind opaque slabs. Outside, restore
## the complete garage silhouette. Node visibility only affects drawing.
static func update(garage: Node3D, height: float, inside: bool) -> void:
	var levels: Array = garage.get_meta("levels")
	var current := -1
	if inside:
		for i in levels.size():
			if height >= float(levels[i]) - 0.15:
				current = i
	if garage.get_meta("polish_visible_deck", -2) == current: return
	garage.set_meta("polish_visible_deck", current)
	var frame := garage.get_node("Frame")
	for i in levels.size():
		var floor_node := frame.get_node_or_null("L%d" % (i + 1)) as Node3D
		if floor_node:
			floor_node.visible = current < 0 or absi(i - current) <= 1
