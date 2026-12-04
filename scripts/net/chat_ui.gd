extends VBoxContainer
## Campus chat, after the old index.html #chat: bottom-left, the last 7 lines (sender dim, text white, fading
## after 14 s; shown again at 0.7 while typing), and a text box (140 characters, "Say something to campus")
## that appears while typing. Above it, how many are on campus ("12 on campus now"). Chat text is only ever set
## as plain Label text (never parsed as markup), like the old textContent.
## Signals: submitted(text), closed. API: line(name, text, mine), open_input(), close_input(), typing(), set_count(n)

signal submitted(text: String)
signal closed

const C := preload("res://scripts/ui/common.gd")
const KEEP := 7
const FADE_AFTER := 14.0

var ui_scale := 1.0
var _count: Label
var _log: VBoxContainer
var _input: LineEdit
var _ages: Array = []            # [Label, seconds shown]


func _ready() -> void:
	var s := ui_scale
	theme = C.theme(s)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var vp := get_viewport().get_visible_rect().size
	var w := minf(340.0 * s, vp.x * 0.7)
	offset_left = 16 * s
	offset_right = 16 * s + w
	offset_bottom = -(66.0 if vp.y > vp.x else 34.0) * s
	offset_top = offset_bottom
	add_theme_constant_override("separation", int(2 * s))
	_count = C.label("", 12 * s, C.DIM)
	_count.uppercase = true
	_count.add_theme_constant_override("outline_size", int(3 * s))
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_count)
	_log = VBoxContainer.new()
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_theme_constant_override("separation", int(2 * s))
	add_child(_log)
	_input = LineEdit.new()
	_input.max_length = 140
	_input.placeholder_text = "Say something to campus"
	_input.visible = false
	_input.custom_minimum_size = Vector2(w, 34 * s)
	_input.add_theme_font_size_override("font_size", int(14 * s))
	var box := C.panel_box(s, 12)
	_input.add_theme_stylebox_override("normal", box)
	_input.add_theme_stylebox_override("focus", box)
	_input.add_theme_color_override("font_color", C.INK)
	_input.text_submitted.connect(_on_submit)
	_input.gui_input.connect(_on_input_key)
	_input.focus_exited.connect(func(): if _input.visible: close_input())
	add_child(_input)


func set_count(n: int) -> void:
	_count.text = ("%d on campus now" % n) if n > 1 else ("You are the first one here" if n == 1 else "")


func line(who: String, text: String, mine := false) -> void:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = size.x
	l.add_theme_font_size_override("font_size", int(14 * ui_scale))
	l.add_theme_constant_override("outline_size", int(3 * ui_scale))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sender dim, message white (old #chatlog b): two Labels in a row, so no markup is ever parsed.
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(6 * ui_scale))
	if who != "":
		var b := C.label(who, 14 * ui_scale, C.DIM)
		b.add_theme_constant_override("outline_size", int(3 * ui_scale))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(b)
	l.text = text
	l.custom_minimum_size.x = 0
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if mine:
		l.add_theme_color_override("font_color", Color(0.85, 1.0, 0.92))
	row.add_child(l)
	_log.add_child(row)
	_ages.append([row, 0.0])
	while _log.get_child_count() > KEEP:
		var old := _log.get_child(0)
		_log.remove_child(old)
		old.queue_free()
		_ages.pop_front()


func typing() -> bool:
	return _input.visible


func open_input() -> void:
	_input.visible = true
	_input.text = ""
	_input.grab_focus()


func set_text(t: String) -> void:
	_input.text = t
	_input.caret_column = t.length()


func close_input() -> void:
	_input.visible = false
	_input.release_focus()
	closed.emit()


func _on_submit(text: String) -> void:
	submitted.emit(text)
	_input.text = ""
	close_input()


func _on_input_key(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and k.keycode == KEY_ESCAPE:
		_input.text = ""
		close_input()
		_input.accept_event()


func _process(dt: float) -> void:
	var t := typing()
	for a in _ages:
		a[1] += dt
		var target := 1.0 if a[1] < FADE_AFTER else (0.7 if t else 0.0)
		var row: Control = a[0]
		row.modulate.a = move_toward(row.modulate.a, target, dt * 0.5 if target < row.modulate.a else dt * 4.0)
