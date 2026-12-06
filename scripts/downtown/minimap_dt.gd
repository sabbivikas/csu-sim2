extends Node
## The minimap downtown. The campus minimap (scripts/features/minimap.gd) draws one 2.4 km image round the origin,
## which ends at x = -1200, east of Public Square. This node loads the second image for downtown
## (2.4 km round (-1400, -400), painted by tools/downtown/build_map.gd into the streamed chunk dt_minimap) and registers it with the minimap.
## The full map uses this image for downtown players and distant destinations.

var main: Node


func setup(m: Node) -> void:
	main = m


func _process(_dt: float) -> void:
	var mm = main.features.get("minimap")
	if mm == null or mm.get("_state") != 2 or main.player == null:
		return
	var n: Node = main.streamer.get_node_or_null("dt_minimap")
	if n == null or not n.has_meta("webp"):
		return
	var img := Image.new()
	if img.load_webp_from_buffer(n.get_meta("webp")) != OK:
		return
	img.generate_mipmaps()
	mm.set_downtown_map(ImageTexture.create_from_image(img), n.get_meta("centre", Vector2(-1400, -400)), n.get_meta("half", 1200.0))
	set_process(false)
