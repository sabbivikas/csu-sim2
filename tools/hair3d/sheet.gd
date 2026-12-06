extends SceneTree
## Compose a labelled proof sheet from a JSON spec and save it as WebP.
## godot --script tools/hair3d/sheet.gd -- spec.json
## spec: {"out", "title", "columns", "cell": [w, h], "scale", "cells": [{"img", "label", "header"}]}
## A cell with "header" spans the row and holds only text. "scale" enlarges with nearest filtering.


func _init() -> void:
	build.call_deferred()


func build() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var columns: int = spec.columns
	var cell := Vector2i(spec.cell[0], spec.cell[1])
	var label_h := 30
	var pad := 8
	var rows: Array = [[]]
	for c in spec.cells:
		if c.has("header"):
			if not rows[-1].is_empty():
				rows.append([])
			rows[-1].append(c)
			rows.append([])
		else:
			if rows[-1].size() == columns:
				rows.append([])
			rows[-1].append(c)
	if rows[-1].is_empty():
		rows.pop_back()
	var width: int = columns * (cell.x + pad) + pad
	var height := 60
	for r in rows:
		height += 44 if r[0].has("header") else cell.y + label_h + pad
	# An off-screen viewport: sheets may be taller than the display.
	var view := SubViewport.new()
	view.size = Vector2i(width, height)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.transparent_bg = false
	root.add_child(view)
	var canvas := Control.new()
	canvas.size = Vector2(width, height)
	view.add_child(canvas)
	var bg := ColorRect.new()
	bg.color = Color("#1f2429")
	bg.size = Vector2(width, height)
	canvas.add_child(bg)
	var title := Label.new()
	title.text = spec.title
	title.position = Vector2(pad, 12)
	title.add_theme_font_size_override("font_size", 28)
	canvas.add_child(title)
	var y := 60
	for r in rows:
		if r[0].has("header"):
			var h := Label.new()
			h.text = r[0].header
			h.position = Vector2(pad, y + 6)
			h.add_theme_font_size_override("font_size", 24)
			h.add_theme_color_override("font_color", Color("#f2c76e"))
			canvas.add_child(h)
			y += 44
			continue
		for i in r.size():
			var c: Dictionary = r[i]
			var x: int = pad + i * (cell.x + pad)
			var img := Image.load_from_file(c.img)
			if img:
				if spec.get("scale", 1) != 1:
					img.resize(img.get_width() * spec.scale, img.get_height() * spec.scale, Image.INTERPOLATE_NEAREST)
				var tr := TextureRect.new()
				tr.texture = ImageTexture.create_from_image(img)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.position = Vector2(x, y)
				tr.size = cell
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if spec.get("scale", 1) != 1 else CanvasItem.TEXTURE_FILTER_LINEAR
				canvas.add_child(tr)
			var l := Label.new()
			l.text = c.get("label", "")
			l.position = Vector2(x, y + cell.y + 2)
			l.size = Vector2(cell.x, label_h)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 19)
			canvas.add_child(l)
		y += cell.y + label_h + pad
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var out: String = spec.out
	var image := view.get_texture().get_image()
	var err := image.save_webp(out, true, .82) if out.ends_with(".webp") else image.save_png(out)
	quit(0 if err == OK else 1)
