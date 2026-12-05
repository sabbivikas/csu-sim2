extends Node
## The minimap downtown. The campus minimap (scripts/features/minimap.gd) draws one 2.4 km image round the origin,
## which ends at x = -1200, east of Public Square. This node holds a second image of the same scale for downtown
## (2.4 km round (-1400, -400), painted by tools/downtown/build_map.gd into the streamed chunk dt_minimap) and, while
## the player is where the campus image would run out, points the minimap's own shader at it. Nothing in the
## minimap feature changes: it sets its uniforms each frame and this node, which runs after it, sets them again.
## The full map (M) still shows the campus frame only.

var main: Node
var tex: ImageTexture
var centre := Vector2(-1400.0, -400.0)
var half := 1200.0
var _on := false


func setup(m: Node) -> void:
	main = m
	process_priority = 100          # after the minimap feature's own _process


func _process(_dt: float) -> void:
	var mm = main.features.get("minimap")
	if mm == null or mm.get("_state") != 2 or main.player == null:
		return
	if tex == null:
		var n: Node = main.streamer.get_node_or_null("dt_minimap")
		if n == null or not n.has_meta("webp"):
			return
		var img := Image.new()
		if img.load_webp_from_buffer(n.get_meta("webp")) != OK:
			return
		img.generate_mipmaps()
		tex = ImageTexture.create_from_image(img)
		centre = n.get_meta("centre", centre)
		half = n.get_meta("half", half)
	var p: Vector3 = main.player.global_position
	var rel := Vector2(p.x, p.z) - centre
	# Where the 170 m view would leave the campus image, and this image still holds all of it.
	var want: bool = (p.x < -1030.0 or p.z < -1030.0) and absf(rel.x) < half - 170.0 and absf(rel.y) < half - 170.0
	var mat: ShaderMaterial = mm.get("_mini_mat")
	if want:
		mat.set_shader_parameter("map", tex)
		mat.set_shader_parameter("center", (rel + Vector2(half, half)) / (2.0 * half))
		_on = true
	elif _on:
		mat.set_shader_parameter("map", mm.texture)
		_on = false
