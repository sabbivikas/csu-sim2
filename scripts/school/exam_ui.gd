extends Control
## The exam paper (overnight build, 4 Dec 2026): a quiz, midterm or final as a short multiple-choice screen, taken
## in the classroom. One question at a time, four choices (tap, click, or keys 1-4), a progress line and the time
## left (real minutes), then "Hand in". The paper comes without its key (school.paper); the answers go to the server
## (school.exam), which holds the key and scores them; the result screen shows what the server recorded. Built from plain Controls on main's HUD layer.
##   open(title, questions [{s, c: [4]}], limit_s, on_done: Callable(answers: Array))
##   show_result(text)   close()

const C := preload("res://scripts/ui/common.gd")

var scale_ := 1.0
var box: PanelContainer
var title_l: Label
var info_l: Label
var stem_l: Label
var choices: VBoxContainer
var nav: HBoxContainer
var qs: Array = []
var answers: Array = []
var at := 0
var left_s := 0.0
var on_done: Callable
var state := ""                  # "", "taking", "sent", "result"


func build(layer: CanvasLayer, scale: float) -> void:
	scale_ = scale
	name = "ExamUI"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = C.theme(scale)
	layer.add_child(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	box = PanelContainer.new()
	var sb := C.panel_box(scale, 18)
	sb.bg_color = Color(0.98, 0.97, 0.93, 0.97)       # a paper sheet
	sb.border_color = Color(0.0, 0.40, 0.28, 0.9)
	sb.set_border_width_all(int(2 * scale))
	box.add_theme_stylebox_override("panel", sb)
	var vp := get_viewport().get_visible_rect().size
	box.custom_minimum_size.x = minf(620.0 * scale, vp.x - 24.0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(10 * scale))
	box.add_child(v)
	title_l = _label(18, Color(0.0, 0.30, 0.21))
	v.add_child(title_l)
	info_l = _label(13, Color(0.25, 0.25, 0.25))
	v.add_child(info_l)
	stem_l = _label(17, Color(0.08, 0.08, 0.08))
	v.add_child(stem_l)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", int(6 * scale))
	v.add_child(choices)
	nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation", int(8 * scale))
	v.add_child(nav)
	visible = false


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(size * scale_))
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	l.custom_minimum_size.x = box.custom_minimum_size.x - 40 * scale_ if box else 300
	return l


func open(title: String, questions: Array, limit_s: float, done: Callable) -> void:
	qs = questions
	answers = []
	for i in qs.size():
		answers.append(-1)
	at = 0
	left_s = limit_s
	on_done = done
	state = "taking"
	title_l.text = title
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show()


func _show() -> void:
	for c in choices.get_children() + nav.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	if state != "taking":
		return
	var q: Dictionary = qs[at]
	stem_l.text = "%d. %s" % [at + 1, q.s]
	for i in q.c.size():
		var b := Button.new()
		b.text = "%s   %s" % [["A", "B", "C", "D"][i], q.c[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(box.custom_minimum_size.x - 40 * scale_, 38 * scale_)
		b.toggle_mode = true
		b.button_pressed = answers[at] == i
		var k: int = i
		b.pressed.connect(func(): _choose(k))
		choices.add_child(b)
	if at > 0:
		nav.add_child(_nav_button("Back", func(): at -= 1; _show()))
	var answered := answers.count(-1) == 0
	if at < qs.size() - 1:
		nav.add_child(_nav_button("Next", func(): at += 1; _show()))
	nav.add_child(_nav_button("Hand in" if answered else "Hand in (%d blank)" % answers.count(-1), _hand_in))
	_info()


func _nav_button(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _choose(i: int) -> void:
	answers[at] = i
	if at < qs.size() - 1:
		at += 1
	_show()


func _info() -> void:
	var m := int(left_s) / 60
	var s := int(left_s) % 60
	info_l.text = "Question %d of %d · %d answered · %d:%02d left · keys 1-4 choose" % [at + 1, qs.size(), qs.size() - answers.count(-1), m, s]


func _hand_in() -> void:
	if state != "taking":
		return
	state = "sent"
	_show()
	stem_l.text = "Handed in. Waiting for the grade…"
	info_l.text = ""
	on_done.call(answers.duplicate())


func show_result(text: String) -> void:
	state = "result"
	_show()
	stem_l.text = text
	info_l.text = ""
	nav.add_child(_nav_button("Close", close))


func close() -> void:
	visible = false
	state = ""


func _process(dt: float) -> void:
	if not visible or state != "taking":
		return
	left_s -= dt
	if left_s <= 0.0:
		_hand_in()
	elif int(left_s + dt) != int(left_s):
		_info()


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if state == "taking" and e.keycode >= KEY_1 and e.keycode <= KEY_4:
		_choose(e.keycode - KEY_1)
		get_viewport().set_input_as_handled()
	elif state == "result" and (e.keycode == KEY_ESCAPE or e.keycode == KEY_ENTER):
		close()
		get_viewport().set_input_as_handled()
