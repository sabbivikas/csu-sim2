extends Node
## The downtown and lakefront extension at run time. The map itself is baked into streamed tiles
## (tools/downtown/build_downtown.gd); this node only does what a baked tile cannot.
##   - The distant skyline blocks (world/setting.scn "Skyline": 15 downtown towers as plain boxes, drawn when the map
##     ended at the campus edge) are hidden: every one of them is now a real building in the downtown tiles, and its
##     far copy (dt_far_city) is always loaded.
##   - The minimap gets a second image for downtown (minimap_dt.gd).
##   - Lake Erie: the water, its ice in winter and the cut ground plane (lake.gd).

const MinimapDt := preload("res://scripts/downtown/minimap_dt.gd")
const Lake := preload("res://scripts/downtown/lake.gd")

var main: Node


func setup(m: Node) -> void:
	main = m
	for n in main.get_children():
		if n.name == "Setting":
			var sky := n.get_node_or_null("Skyline")
			if sky:
				sky.visible = false
	var mm := MinimapDt.new()
	mm.name = "MinimapDt"
	add_child(mm)
	mm.setup(main)
	var lake := Lake.new()
	lake.name = "Lake"
	add_child(lake)
	lake.setup(main)
