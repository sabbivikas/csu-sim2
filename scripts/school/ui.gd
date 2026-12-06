extends Control
## The school panel (as the old game's #school panel, src/school.js): who you are, your subject, the next class
## (or the class in session) with its room, building, floor and instructor, Skip to class / Real time / Next
## school day, Week & grades, homework due, GPA, and the schedule of the room you stand in. A toast line on top
## for what just happened. J hides or shows the panel, K switches Next class / Week & grades.
## Built from plain Controls; rebuilt only when what it shows changes (checked twice a second).

const BTN_BG := Color(1, 1, 1, 0.12)
const GREEN := Color(0.0, 0.40, 0.28, 0.88)     # the old game's rgba(0,103,71,.85)

var handheld := false
var school: Node                 # scripts/features/school.gd
var scale_ := 1.0
var panel: PanelContainer
var box: VBoxContainer
var toast_box: PanelContainer
var toast_label: Label
var head: Label
var body: RichTextLabel
var buttons: HFlowContainer
var picker: VBoxContainer
var subject_pick: OptionButton
var room_text: RichTextLabel
var foot: HBoxContainer
var foot_label: Label
var change_btn: Button
var mini: Button                 # the panel folded away: one line, tap to open
var big_toast: Label             # a moment's message at the bottom, also when the panel is folded
var _sig := ""
var _btn_sig := ""
var _toast_t := 0.0


var pw_ := 300.0     # panel width (narrower on a portrait phone)


func build(layer: CanvasLayer, s: Node, scale: float) -> void:
	school = s
	scale_ = scale
	name = "SchoolUI"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font_size = int(13 * scale)
	theme = th
	layer.add_child(self)
	# Portrait phone: the panel stops short of the right-hand column (date and weather line, 248 wide in main.gd's
	# HUD), which it used to cover; its text wraps instead.
	var vp := get_viewport().get_visible_rect().size
	pw_ = 300 * scale
	if vp.y > vp.x and not preload("res://scripts/ui/common.gd").is_phone(s.main): # polish: mobile uses CSS-point controls.
		pw_ = minf(pw_, vp.x - 248 * scale - 12 - 12 - 12)

	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.08, 0.74)
	sb.set_corner_radius_all(int(8 * scale))
	sb.content_margin_left = 12 * scale
	sb.content_margin_right = 12 * scale
	sb.content_margin_top = 8 * scale
	sb.content_margin_bottom = 8 * scale
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(12, 64 * scale)
	panel.custom_minimum_size.x = pw_
	panel.size = Vector2(pw_, 10)
	add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", int(3 * scale))
	if preload("res://scripts/ui/common.gd").is_phone(school.main): # polish
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll)
		scroll.add_child(box)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var fit := func():
			var screen := get_viewport().get_visible_rect().size
			panel.custom_minimum_size = Vector2(minf(320 * scale, screen.x - 24), minf(420 * scale, screen.y - 72))
			panel.position = Vector2(12, 60 * scale)
			panel.size = panel.custom_minimum_size
		get_viewport().size_changed.connect(fit)
		fit.call()
	else:
		panel.add_child(box)

	toast_box = PanelContainer.new()
	var tb := StyleBoxFlat.new()
	tb.bg_color = GREEN
	tb.set_corner_radius_all(int(6 * scale))
	tb.content_margin_left = 8 * scale
	tb.content_margin_right = 8 * scale
	tb.content_margin_top = 3 * scale
	tb.content_margin_bottom = 3 * scale
	toast_box.add_theme_stylebox_override("panel", tb)
	toast_label = Label.new()
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.custom_minimum_size.x = pw_ - 30 * scale
	toast_box.add_child(toast_label)
	toast_box.visible = false
	box.add_child(toast_box)

	head = Label.new()
	head.add_theme_font_size_override("font_size", int(15 * scale))
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = pw_ - 24 * scale
	box.add_child(head)
	body = _rich()
	box.add_child(body)
	picker = VBoxContainer.new()
	picker.add_theme_constant_override("separation", int(4 * scale))
	box.add_child(picker)
	buttons = HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", int(5 * scale))
	buttons.add_theme_constant_override("v_separation", int(4 * scale))
	box.add_child(buttons)
	room_text = _rich()
	box.add_child(room_text)
	foot = HBoxContainer.new()
	foot_label = Label.new()
	foot_label.modulate = Color(1, 1, 1, 0.7)
	foot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_label)
	change_btn = _button("change", func(): school.act("reset"))
	change_btn.flat = true
	foot.add_child(change_btn)
	box.add_child(foot)

	mini = _button("", func(): school.act("toggle"))
	mini.position = Vector2(12, 64 * scale)
	mini.visible = false
	add_child(mini)

	big_toast = Label.new()
	big_toast.add_theme_font_size_override("font_size", int(16 * scale))
	big_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	big_toast.add_theme_constant_override("outline_size", 5)
	big_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	big_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	big_toast.offset_left = -420 * scale
	big_toast.offset_right = 420 * scale
	big_toast.offset_top = -170 * scale
	big_toast.offset_bottom = -140 * scale
	big_toast.visible = false
	add_child(big_toast)
	# Keep the mouse wheel and clicks on the panel from reaching the game.
	panel.mouse_filter = Control.MOUSE_FILTER_STOP


func _rich() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = pw_ - 24 * scale_
	r.add_theme_font_size_override("normal_font_size", int(13 * scale_))
	r.add_theme_font_size_override("bold_font_size", int(13 * scale_))
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	return r


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 26 * scale_
	var n := StyleBoxFlat.new()
	n.bg_color = BTN_BG
	n.border_color = Color(1, 1, 1, 0.25)
	n.set_border_width_all(1)
	n.set_corner_radius_all(int(6 * scale_))
	n.content_margin_left = 8 * scale_
	n.content_margin_right = 8 * scale_
	n.content_margin_top = 2 * scale_
	n.content_margin_bottom = 2 * scale_
	var hv := n.duplicate()
	hv.bg_color = Color(1, 1, 1, 0.22)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.pressed.connect(cb)
	return b


## A message on the panel's green line (7 s) and at the bottom of the screen (5 s).
func toast(t: String) -> void:
	toast_label.text = (t if t.begins_with("Next:") else "✓ " + t)
	toast_box.visible = true
	big_toast.text = t
	big_toast.visible = true
	_toast_t = 7.0
	_sig = ""


func tick(dt: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t < 2.0:
			big_toast.visible = false
		if _toast_t <= 0.0:
			toast_box.visible = false
			_sig = ""


## v: {mode: "type"|"subject"|"main", hidden, head, body, buttons: [[label, action]], room, foot, mini, subjects, levels}
func show_view(v: Dictionary) -> void:
	var sig := JSON.stringify(v)
	if sig == _sig:
		return
	_sig = sig
	panel.visible = not v.hidden and not handheld
	mini.visible = v.hidden and not handheld
	# polish: the housing hint expands in place with a single tap.
	if preload("res://scripts/ui/common.gd").is_phone(school.main):
		var locked: bool = v.get("housing_locked", false)
		mini.text = "Classes"
		if not v.hidden:
			mini.text = "Classes\nFind housing first" if locked else "Close classes"
		mini.custom_minimum_size = Vector2(0, 44 * scale_)
		mini.reset_size()
		mini.position.y = 64 * scale_ if v.hidden or locked else 10 * scale_
		mini.visible = not handheld
		if locked:
			panel.hide()
			return
	else:
		mini.text = v.mini
	if v.hidden:
		return
	panel.call_deferred("reset_size")
	head.text = v.head
	body.text = v.body
	body.visible = v.body != ""
	room_text.text = v.room
	room_text.visible = v.room != ""
	foot.visible = v.foot != ""
	foot_label.text = v.foot
	# Buttons and the picker are rebuilt only when their set changes (they hold callbacks).
	var bsig: String = String(v.mode) + "|" + JSON.stringify(v.buttons) + "|" + JSON.stringify(v.get("levels", [])) + "|" + JSON.stringify(v.get("subjects", []))
	if bsig == _btn_sig:
		return
	_btn_sig = bsig
	for c in buttons.get_children() + picker.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	subject_pick = null
	for b in v.buttons:
		var act: String = b[1]
		buttons.add_child(_button(b[0], func(): school.act(act)))
	if v.mode == "type":
		for L in v.levels:
			var lv: String = L[0]
			var bt := _button("%s\n%s" % [L[1], L[2]], func(): school.act("type:" + lv))
			bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bt.custom_minimum_size.x = pw_ - 24 * scale_
			bt.custom_minimum_size.y = 40 * scale_
			picker.add_child(bt)
	elif v.mode == "subject":
		subject_pick = OptionButton.new()
		subject_pick.focus_mode = Control.FOCUS_NONE
		subject_pick.add_item("Choose…")
		for s in v.subjects:
			subject_pick.add_item(s[1])
			subject_pick.set_item_metadata(subject_pick.item_count - 1, s[0])
		subject_pick.custom_minimum_size.y = 28 * scale_
		subject_pick.clip_text = true      # a long subject name must not widen the panel past pw_
		subject_pick.get_popup().add_theme_font_size_override("font_size", int(13 * scale_))
		subject_pick.item_selected.connect(func(i):
			if i > 0:
				school.act("subject:" + String(subject_pick.get_item_metadata(i))))
		picker.add_child(subject_pick)
