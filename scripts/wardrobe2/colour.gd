extends RefCounted
const KEYS := ["topColor", "pants", "shoeColor", "hatColor", "hairColor", "outerColor"]


static func clean(raw: Variant) -> Dictionary:
	var result := {}
	if raw is Dictionary:
		for k in KEYS:
			var v = raw.get(k)
			if (v is int or v is float) and v == int(v) and v >= 0 and v <= 0xffffff:
				result[k] = int(v)
	return result


static func set_dye(editor, key: String, value: int, palette: Array) -> void:
	var rgb := Color.hex((value << 8) | 255)
	var nearest := 0
	var error := INF
	for i in palette.size():
		var c := Color.hex((int(palette[i]) << 8) | 255)
		var dist := Vector3(rgb.r - c.r, rgb.g - c.g, rgb.b - c.b).length_squared()
		if dist < error:
			nearest = i
			error = dist
	editor.look[key] = palette[nearest]
	var dyes := clean(editor.look.get("dyes2"))
	if palette.has(value):
		dyes.erase(key)
	else:
		dyes[key] = value
	editor.look.dyes2 = dyes
	editor._commit()


static func picker(editor, row: Control, key: String, palette: Array) -> void:
	if not KEYS.has(key):
		return
	var button := ColorPickerButton.new()
	button.custom_minimum_size = Vector2(60, 44) * editor.ui_scale
	button.edit_alpha = false
	button.tooltip_text = "Choose a custom colour"
	row.add_child(button)
	button.popup_closed.connect(
		func(): set_dye(editor, key, button.color.to_rgba32() >> 8, palette)
	)
	editor._refresh.append(
		func():
			var value: int = editor.look.get("dyes2", {}).get(key, editor.look[key])
			button.color = Color.hex((value << 8) | 255)
	)


static func dressed(l: Dictionary) -> Dictionary:
	var result := l.duplicate()
	result.merge(clean(l.get("dyes2")), true)
	if l.has("innerTop"):
		result.innerColor = clean(l.get("dyes2")).get("topColor", l.innerColor)
		result.topColor = result.outerColor if l.get("outerwear", "none") != "none" else l.topColor
	return result


static func crowd_material(base: ShaderMaterial, look: Dictionary) -> ShaderMaterial:
	var dyes := clean(look.get("dyes2"))
	if dyes.is_empty():
		return base
	var material: ShaderMaterial = base.duplicate()
	var values := dressed(look)
	for key in KEYS:
		if key == "outerColor":
			continue
		var color := Color.hex((int(values[key]) << 8) | 255).srgb_to_linear()
		material.set_shader_parameter("w2_" + key, Vector3(color.r, color.g, color.b))
	var inner := (
		Color.hex((int(values.get("innerColor", values.topColor)) << 8) | 255).srgb_to_linear()
	)
	material.set_shader_parameter("w2_inner", Vector3(inner.r, inner.g, inner.b))
	material.set_shader_parameter("w2_custom", true)
	return material
