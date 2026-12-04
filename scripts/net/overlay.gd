extends Control
## Name tags and chat bubbles over other players, drawn in one canvas item (old net.js #tags: a name in dim
## white with a shadow, and the last thing said in a rounded panel above it for 6 s). net.gd fills the arrays
## each frame and calls queue_redraw(); nothing here allocates per frame except Godot's own text shaping cache.

const C := preload("res://scripts/ui/common.gd")

var ui_scale := 1.0
var n := 0
var at := PackedVector2Array()       # screen point just above each head
var names: Array[String] = []
var says: Array[String] = []         # "" = no bubble
var _font: Font
var _box: StyleBoxFlat


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_box = C.panel_box(ui_scale, 9)
	_box.set_corner_radius_all(int(10 * ui_scale))


func ensure(count: int) -> void:
	if at.size() < count:
		at.resize(count)
		names.resize(count)
		says.resize(count)


func _draw() -> void:
	var fs := int(12 * ui_scale)
	var bs := int(13 * ui_scale)
	var maxw := 220.0 * ui_scale
	var shadow := Color(0, 0, 0, 0.8)
	# Same kind of drawing together, so the canvas renderer batches it (outlines, names, boxes, bubble text):
	# drawn interleaved, 50 tags measured about 70 more draw calls in phone mode (docs/parts/multiplayer.md).
	for i in n:
		var nm: String = names[i]
		var w := _font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_font.draw_string_outline(get_canvas_item(), at[i] + Vector2(-w * 0.5, 0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(3 * ui_scale), shadow)
	for i in n:
		var nm: String = names[i]
		var w := _font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_font.draw_string(get_canvas_item(), at[i] + Vector2(-w * 0.5, 0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C.DIM)
	var pad := Vector2(9, 4) * ui_scale
	for i in n:                      # bubbles over every name: boxes, then their text
		var s: String = says[i]
		if s == "":
			continue
		draw_style_box(_box, _bubble(at[i], s, fs, bs, maxw, pad))
	for i in n:
		var s: String = says[i]
		if s == "":
			continue
		var r := _bubble(at[i], s, fs, bs, maxw, pad)
		_font.draw_multiline_string(get_canvas_item(), Vector2(r.position.x + pad.x, r.position.y + pad.y + _font.get_ascent(bs)),
			s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - pad.x * 2.0, bs, -1, C.INK)


func _bubble(p: Vector2, s: String, fs: int, bs: int, maxw: float, pad: Vector2) -> Rect2:
	var sz := _font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, maxw, bs)
	return Rect2(p.x - sz.x * 0.5 - pad.x, p.y - fs - 3 * ui_scale - sz.y - pad.y * 2.0, sz.x + pad.x * 2.0, sz.y + pad.y * 2.0)
