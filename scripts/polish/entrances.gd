extends Node
## polish: marks the existing walk-through aperture. The model never owns player movement or collision.

var _streamer: Node
var _box: BoxMesh
var _front_material := ShaderMaterial.new()

func setup(main: Node) -> void:
	_streamer = main.streamer
	if _streamer.phone and "interiors" in main:
		main.interiors.window_view_changed.connect(_window_crowd.bind(main))
	_box = BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.86
	_box.material = paint
	_front_material.shader = preload("res://scripts/polish/entry_front.gdshader")
	_streamer.chunk_loaded.connect(_loaded)
	for id in _streamer.loaded:
		_loaded(id)

func _window_crowd(active: bool, main: Node) -> void:
	var crowds = main.features.get("crowds")
	if not crowds or not crowds.out_crowd: return
	var street = crowds.out_crowd
	if active and not street.has_meta("polish_street_distance"):
		street.set_meta("polish_street_distance", street.view_distance)
		street.view_distance = minf(34.0, street.view_distance)
	elif not active and street.has_meta("polish_street_distance"):
		street.view_distance = street.get_meta("polish_street_distance")
		street.remove_meta("polish_street_distance")

func _loaded(id: String) -> void:
	if id.begins_with("t_"):
		if _streamer.phone and _streamer.outdoor_limit > 0.0:
			preload("res://scripts/polish/window_detail.gd").update(_streamer.loaded[id], true)
		# The tile's generic opaque storefront door would otherwise sit on top of the actual shop window.
		var old_front: MeshInstance3D = _streamer.loaded[id].get_node_or_null("places_fronts")
		if old_front:
			old_front.material_override = _front_material
	if not id.begins_with("in_"):
		return
	var chunk: Node3D = _streamer.loaded[id]
	if _streamer.phone and id != "in_LOFTS_1900":
		var batches := chunk.get_node_or_null("PolishRoomProps")
		if batches:
			for child in chunk.get_children():
				if child.has_meta("polish_batched"): child.hide()
			batches.show()
		for clock in chunk.find_children("*", "Node3D", true, false):
			if clock.get_script() == preload("res://scripts/world/kit_clock.gd"):
				for hand in clock.get_children():
					if hand is MeshInstance3D: hand.visibility_range_end = 9.0
		for label: Label3D in chunk.find_children("*","Label3D",true,false):
			var distance := clampf(label.pixel_size * label.font_size * 80.0, 5.5, 16.0)
			if label.visibility_range_end == 0 or label.visibility_range_end > distance:
				label.visibility_range_end = distance
		for light: Light3D in chunk.find_children("*","Light3D",true,false):
			if light is DirectionalLight3D: continue
			light.distance_fade_enabled = true
			light.distance_fade_begin = 6.0
			light.distance_fade_length = 3.0
			light.shadow_enabled = false
	var entries: Array = chunk.get_meta("entrances", [])
	for i in entries.size():
		var e: Dictionary = entries[i]
		var threshold := Node3D.new()
		threshold.name = "PolishEntrance%d" % i
		chunk.add_child(threshold)
		var aperture: Vector4 = e.portal
		var outward := Vector3(aperture.z, 0, aperture.w).normalized()
		# The approach point is 5 cm above the finished walking floor. Some portal masks extend below it.
		threshold.global_transform = Transform3D(Basis(Vector3.UP.cross(outward), Vector3.UP, outward),
			Vector3(aperture.x, e.at.y - 0.05, aperture.y))
		_fit(threshold, e, id)
		if id.begins_with("in_R_"):
			_storefront(chunk, e, id)

func _fit(door: Node3D, e: Dictionary, id: String) -> void:
	var opening: Vector3 = e.portal_y
	var half := maxf(0.44, opening.z)
	var height := opening.y - door.global_position.y
	var parts: Array = []
	var metal := Color("#232629") if id in ["in_R_bombay", "in_R_rascal", "in_R_gochu"] else Color("#909a99")
	var rubber := Color("#373c41")
	# Keep the middle open and the mat flush with the apron, including wide public entries.
	for side in [-1.0, 1.0]:
		parts.append([Vector3(side * (half + 0.04), height * 0.5, 0.12), Vector3(0.085, height, 0.12), metal])
	parts.append([Vector3(0, height + 0.045, 0.12), Vector3(half * 2.0 + 0.16, 0.09, 0.12), metal])
	var mat_half := minf(half + 0.08, 1.9)
	parts.append([Vector3(0, 0.014, 0.63), Vector3(mat_half * 2, 0.025, 1.08), rubber])
	for j in 5:
		parts.append([Vector3(0, 0.028, 0.22 + 0.19 * j), Vector3(mat_half * 1.92, 0.006, 0.022), Color("#5b615f")])
	if id in ["in_R_yourstruly", "in_R_ahroma"]:
		# The owner's photograph shows a dark bracket with a cream-and-brown hanging nameplate.
		parts.append([Vector3(-half - 0.21, height + 0.48, 0.34), Vector3(0.05, 0.055, 0.69), Color("#453e35")])
		parts.append([Vector3(-half - 0.21, height + 0.25, 0.45), Vector3(0.085, 0.31, 0.68), Color("#654d38") if id == "in_R_yourstruly" else Color("#36533c")])
		for side in [-1.0, 1.0]:
			var sign := _lettering(door, "Yours Truly" if id == "in_R_yourstruly" else "Café Ah-Roma", 0.0019, 20)
			sign.position = Vector3(-half - 0.21 + side * 0.048, height + 0.25, 0.45)
			sign.rotation.y = side * PI / 2
			sign.modulate = Color("#fff1cd")
	elif id == "in_R_bombay":
		# The photographed entrance sits inside a black fascia and a dark reveal.
		parts.append([Vector3(0, height + 0.24, 0.08), Vector3(half * 2 + 0.45, 0.40, 0.28), Color("#242228")])
		var sign := _lettering(door, "Bombay Chaat", 0.003, 20)
		sign.position = Vector3(0, height + 0.24, 0.226)
	elif id == "in_R_pizzahut":
		for j in 4:
			parts.append([Vector3(0, height + 0.18 + 0.075 * j, 0.32), Vector3(2.0, 0.055, 0.84), Color("#b8b9b4")])
	elif id in ["in_R_sittoos", "in_R_moes"]:
		# Photo shows a short red canvas valance above the pedestrian door.
		parts.append([Vector3(0, height + 0.27, 0.40), Vector3(half * 2 + 0.4, 0.12, 0.83), Color("#9b3738")])
		parts.append([Vector3(0, height + 0.17, 0.81), Vector3(half * 2 + 0.4, 0.18, 0.04), Color("#963333")])
	elif id == "in_SC_hall":
		parts.append([Vector3(0, height + 0.25, 0.14), Vector3(half * 2.0 + 0.17, 0.35, 0.14), Color("#d7d4c8")])
		var sign := _lettering(door, "STUDENT CENTER", 0.0032, 23)
		sign.position = Vector3(0, height + 0.25, 0.22)
		sign.modulate = Color("#363634")
	# A brass door glyph sits on the jamb at handle height, below the sign fascia.
	var jamb := Vector3(half + 0.042, 1.12, 0.19)
	parts.append([jamb, Vector3(0.14, 0.21, 0.018), metal.darkened(0.44)])
	for side in [-1, 1]:
		parts.append([jamb + Vector3(side * 0.041, 0, 0.012), Vector3(0.014, 0.14, 0.012), Color("#e4d5a6")])
	parts.append([jamb + Vector3(0, 0.066, 0.012), Vector3(0.093, 0.014, 0.012), Color("#e4d5a6")])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _box
	mm.instance_count = parts.size()
	for i in parts.size():
		var part: Array = parts[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(part[1]), part[0]))
		mm.set_instance_color(i, part[2])
	var trim := MultiMeshInstance3D.new()
	trim.name = "DoorTrim"
	trim.multimesh = mm
	trim.visibility_range_end = 40.0
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(trim)
func _lettering(parent: Node3D, words: String, pixel: float, max_distance: float) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = 42
	label.pixel_size = pixel
	label.outline_size = 0
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.visibility_range_end = max_distance
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label

func _storefront(chunk: Node3D, e: Dictionary, id: String) -> void:
	# The baked restaurant rooms begin their guest polygon with the two ends of the glazed front.
	# The room's wall, sill, mullions and door already exist behind the city shell. Expose that elevation.
	var zones: Array = chunk.get_meta("zones", [])
	if zones.is_empty():
		return
	var floor_poly: PackedVector2Array = zones[0].poly
	if floor_poly.size() < 2:
		return
	var a := floor_poly[0]
	var b := floor_poly[1]
	var centre := (a + b) * 0.5
	var normal: Vector4 = e.portal
	e["polish_front"] = Vector4(centre.x, centre.y, normal.z, normal.w)
	e["polish_front_y"] = Vector3(e.at.y - 0.05, minf(zones[0].y1 - 0.72, e.at.y + 2.78), a.distance_to(b) * 0.5 - 0.07)
	# The glazed frontage is the only outward view in these rectangular rooms.
	if floor_poly.size() == 4:
		var pane := AABB(Vector3(a.x, e.at.y - 0.25, a.y), Vector3.ZERO)
		pane = pane.expand(Vector3(b.x, zones[0].y1 + 0.5, b.y)).grow(0.9)
		zones[0]["polish_window_bounds"] = pane
	if id == "in_R_vikingpub" and floor_poly.size() == 4:
		# polish: the host landmark's plinth runs through the public house at table height.
		# Extend the existing exterior cut to the back wall, keeping its street edge in place.
		var outward := Vector2(normal.z, normal.w).normalized()
		var room_depth := (a - floor_poly[3]).dot(outward) + 0.08
		var half_depth := (room_depth + 1.0) * 0.5
		var cut_centre := centre - outward * (half_depth - 1.0)
		e.polish_front = Vector4(cut_centre.x, cut_centre.y, outward.x * half_depth, outward.y * half_depth)
		e.polish_front_y.z = a.distance_to(b) * 0.5 + 0.08
	if not zones[0].get("open", false) and floor_poly.size() == 4:
		var window_zone: Dictionary = zones[0].duplicate()
		var depth := minf(2.5, (floor_poly[3] - a).length())
		var inward := -Vector2(normal.z, normal.w).normalized() * depth
		window_zone.poly = PackedVector2Array([a, b, b + inward, a + inward])
		window_zone.open = true
		zones.append(window_zone)
		chunk.set_meta("zones", zones)

## Two contiguous storefronts can both be in view. Inside the campus links, their portal slots stay reserved.
static func show_neighbors(candidates: Array, primary: Dictionary) -> void:
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	var slot := 0
	for row in candidates:
		var e: Dictionary = row[1]
		if e == primary:
			continue
		var suffix := "a" if slot == 0 else "b"
		RenderingServer.global_shader_parameter_set("look_portal_" + suffix, e.polish_front)
		RenderingServer.global_shader_parameter_set("look_portal_y" + suffix, e.polish_front_y)
		slot += 1
		if slot == 2:
			return

static func approaching(position: Vector3, entry: Dictionary) -> bool:
	var portal: Vector4 = entry.portal
	var offset := position - Vector3(portal.x, entry.at.y, portal.y)
	return offset.length_squared() <= 2.8 * 2.8 and absf(offset.y) < 1.1 and offset.dot(Vector3(portal.z, 0, portal.w)) >= -0.1

static func position_hint(hint: Label, touch: Control) -> void:
	var viewport := hint.get_viewport_rect().size
	var left := viewport.x * 0.5 + hint.offset_left
	var right := viewport.x * 0.5 + hint.offset_right
	var bottom := viewport.y - 48.0
	for id in ["jump","run","emote","view","use","swing","charge"]:
		var target: Rect2 = touch.button_rect(id)
		if target.has_area() and left <= target.end.x and right >= target.position.x:
			bottom = minf(bottom, target.position.y - 8)
	hint.offset_bottom = bottom - viewport.y
	hint.offset_top = hint.offset_bottom - hint.get_line_height() - 4
