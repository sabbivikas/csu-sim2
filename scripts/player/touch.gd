extends Control
## Touch controls (phones, ?phone, --touch): a floating stick under the left thumb, the camera under the right,
## and round buttons in the bottom-right corner, as in the old game (index.html #stick / #btnJump ...):
##   Jump (hold to glide with the Extras glider), Run (toggles running), Use (the prompt: Ride, Get off, Call bike,
##   an elevator or a door), View (right shoulder -> left shoulder -> first person), and with their Extras on,
##   Swing (hold) and Charge (hold).
## Sizes follow the short side of the canvas (buttons 7.5 % of it across... see _layout), so they stay thumb-sized
## in landscape and portrait: at least 44 pt across on a 390 x 844 pt phone (Apple's minimum touch target,
## research/player-2026-12-03.md).
## Touches that land on another HUD button (the elevator floor buttons, the door prompt) are left to it.

var player: CharacterBody3D
var hud_layer: CanvasLayer
var use_cb: Callable            # what Use does (player_extras.gd: the interiors prompt first, then the bike)
var show_swing := false
var show_charge := false
var use_text := "Call bike"
var emote_cb: Callable          # overnight: the Emote button (player_extras.gd: wave, then the dances)

var _buttons: Array = []        # [{id, text, c: Vector2, r: float}]
var _touch_btn := {}            # touch index -> button id
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look_id := -1
var _look_at := Vector2.ZERO # polish: the previous position of the right thumb alone
var _stick_r := 80.0
var _rest := Vector2.ZERO       # where the stick ring rests when no thumb is on it
var _font: Font



func _ready() -> void:
	name = "Touch"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_resize) # polish
	visibility_changed.connect(_release_all)
	get_window().focus_exited.connect(_release_all)
	_layout()


func refresh() -> void:
	_layout()


## Lay out the buttons from the canvas size (the canvas is stretched from 1280 x 720, so in portrait it is
## 1280 wide and very tall; main.gd scales the HUD text by 2.6 there).
func _layout() -> void:
	var sz := get_viewport().get_visible_rect().size
	var portrait := sz.y > sz.x
	var s := minf(sz.x, sz.y)
	var r := clampf(s * (0.075 if portrait else 0.072), 24, 48) if OS.has_feature("web") else s * 0.075 # polish
	var rj := r * 1.3
	var gap := r * 0.35
	var m := s * 0.035
	var bottom := s * (0.11 if portrait else 0.07)          # above the credits line
	_stick_r = s * (0.11 if portrait else 0.12)
	_rest = Vector2(m + _stick_r * 1.4, sz.y - bottom - _stick_r * 1.4)
	var jc := Vector2(sz.x - m - rj, sz.y - bottom - rj)
	_buttons = [
		{"id": "jump", "text": "Jump", "c": jc, "r": rj},
		{"id": "run", "text": "Run", "c": jc + Vector2(-(rj + r + gap), rj - r), "r": r},
		{"id": "use", "text": use_text, "c": jc + Vector2(0, -(rj + r + gap)), "r": r},
		{"id": "view", "text": "View", "c": jc + Vector2(-(rj + r + gap), -(rj + r + gap) + (rj - r) * 0.0), "r": r},
	]
	var row := jc.y - (rj + r + gap) - (2.0 * r + gap)
	if show_swing:
		_buttons.append({"id": "swing", "text": "Swing", "c": Vector2(jc.x, row), "r": r})
	if show_charge:
		_buttons.append({"id": "charge", "text": "Charge", "c": Vector2(jc.x - (rj + r + gap), row), "r": r})
	if emote_cb.is_valid():
		_buttons.append({"id": "emote", "text": "Emote", "c": Vector2(jc.x - 2.0 * (rj + r + gap), jc.y + rj - r), "r": r})
	queue_redraw()


func set_use_text(t: String) -> void:
	if t == use_text:
		return
	use_text = t
	for b in _buttons:
		if b.id == "use":
			b.text = t
	queue_redraw()


func button_rect(id: String) -> Rect2:
	for b in _buttons:
		if b.id == id:
			return Rect2(b.c - Vector2(b.r, b.r), Vector2(b.r, b.r) * 2.0)
	return Rect2()


func _button_at(p: Vector2) -> String:
	for b in _buttons:
		if p.distance_to(b.c) <= b.r * 1.08:
			return b.id
	return ""


# polish: touch indices can vanish on rotation, focus loss, or opening a panel.
func _release_all() -> void:
	if player == null:
		return
	for action in _touch_btn.values():
		_press(action, false)
	_touch_btn.clear()
	_stick_id = -1
	_look_id = -1
	player.stick = Vector2.ZERO
	queue_redraw()


func _resize() -> void:
	_release_all()
	_layout()


func _blocked(p: Vector2) -> bool:
	return hud_layer != null and _over_control(hud_layer, p)


func _over_control(parent: Node, p: Vector2) -> bool:
	for child in parent.get_children():
		if child == self or not child is Control or not child.is_visible_in_tree():
			continue
		var within: bool = child.get_global_rect().has_point(p)
		if child.clip_contents and not within:
			continue
		if within and child.mouse_filter == Control.MOUSE_FILTER_STOP:
			return true
		if _over_control(child, p):
			return true
	return false


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or player == null:
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			if player.frozen or _blocked(e.position):
				return
			var id := _button_at(e.position)
			if id != "":
				_touch_btn[e.index] = id
				_press(id, true)
			elif e.position.x < get_viewport().get_visible_rect().size.x * 0.5 and _stick_id < 0:
				_stick_id = e.index
				_stick_origin = e.position
				_stick_at = e.position
				queue_redraw()
			elif _look_id < 0 and e.position.x >= get_viewport().get_visible_rect().size.x * 0.5:
				_look_id = e.index
				_look_at = e.position
			else:
				return
			get_viewport().set_input_as_handled()
		else:
			if _touch_btn.has(e.index):
				_press(_touch_btn[e.index], false)
				_touch_btn.erase(e.index)
			elif e.index == _stick_id:
				_stick_id = -1
				player.stick = Vector2.ZERO
				queue_redraw()
			elif e.index == _look_id:
				_look_id = -1
			else:
				return
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		if e.index == _stick_id:
			var d: Vector2 = e.position - _stick_origin
			d = d.limit_length(_stick_r * 1.5)
			_stick_at = _stick_origin + d
			player.stick = d / _stick_r                   # past the rim (> 1.15) runs, as in the old game
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif e.index == _look_id:
			var delta: Vector2 = e.position - _look_at
			_look_at = e.position
			player.look(delta * (2.25 / minf(size.x, size.y)))
			get_viewport().set_input_as_handled()
		elif _touch_btn.has(e.index):
			get_viewport().set_input_as_handled()


func _press(id: String, down: bool) -> void:
	match id:
		"jump":
			player.held["jump"] = down
			if down:
				player.jump()
		"run":
			if down:
				player.run_toggle = not player.run_toggle
		"use":
			if down and use_cb.is_valid():
				use_cb.call()
		"view":
			if down:
				player.cycle_view()
		"swing":
			player.held["swing"] = down
			if down:
				player.start_swing()
		"charge":
			player.held["charge"] = down
		"emote":
			if down and emote_cb.is_valid():
				emote_cb.call()
	queue_redraw()


func _draw() -> void:
	var c := _stick_origin if _stick_id >= 0 else _rest
	var a := 0.55 if _stick_id >= 0 else 0.3
	draw_circle(c, _stick_r, Color(0, 0, 0, 0.18 * a / 0.3))
	draw_arc(c, _stick_r, 0, TAU, 48, Color(1, 1, 1, a), maxf(2.0, _stick_r * 0.04), true)
	draw_circle(_stick_at if _stick_id >= 0 else _rest, _stick_r * 0.42, Color(1, 1, 1, a * 0.8))
	for b in _buttons:
		var on: bool = b.id in _touch_btn.values() or (b.id == "run" and player != null and player.run_toggle)
		draw_circle(b.c, b.r, Color(1, 1, 1, 0.42) if on else Color(0.08, 0.09, 0.1, 0.42))
		draw_arc(b.c, b.r, 0, TAU, 40, Color(1, 1, 1, 0.75), maxf(2.0, b.r * 0.045), true)
		var fs := int(b.r * (0.36 if String(b.text).length() > 6 else 0.42))
		var t: String = b.text
		var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		if w > b.r * 1.8:
			fs = int(fs * b.r * 1.8 / w)
			w = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var pos: Vector2 = b.c + Vector2(-w * 0.5, fs * 0.35)
		draw_string_outline(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 8), Color(0, 0, 0, 0.7))
		draw_string(_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
