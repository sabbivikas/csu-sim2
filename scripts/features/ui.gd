extends Node
## Title screen, place banner and HUD buttons (port of the three.js game's index.html #title, main.js updateTitle /
## play / customize, and hud.js place(); part "ui", 3 Dec 2026).
##
## Title screen: a slow flyover circles five landmarks in turn (main.js TOUR: 14 s a leg, gliding to the next at the
## end of each), with the old title text, a loading bar (the chunks play waits for), Play (enabled once playable)
## and Customize character (main.features["avatar"].open_editor() when that module is present). While it shows,
## main's HUD layer is hidden and the player is held still; Play hands the view to the player's camera, starts
## ambient sound (browsers allow sound only after a click) and captures the mouse on desktop.
## It is skipped in test and bench runs (--bench, --cam, --tour, --inside-at, --nohud, --notitle ...); --title forces it.
##
## HUD (right-hand column, under the minimap): the time of day button (cycles main.features["weather"].time_preset;
## shows its hud_text()) and Settings. Banner: a big fading title when you arrive somewhere new (the building name
## main.gd finds), and the Viking Run result. A short key list at the bottom on desktop that fades after 25 s.
## API: show_title(), play(), on_title() -> bool, show_banner(text, secs := 3.2, hold := 0.0).

const C := preload("res://scripts/ui/common.gd")
# x, z (world metres), height, caption. Heights and years: Wikipedia articles viewed 3 Dec 2026 (research/ui-2026-12-03.md)
const TOUR := [
	[-27.0, -76.0, 110.0, "Rhodes Tower · 363 feet, 1971"], [-15.0, 33.0, 17.0, "Student Center"],
	[257.0, 13.0, 81.0, "Fenn Tower · 266 feet, opened 1930"], [-120.0, 360.0, 22.0, "Wolstein Center · opened 1991"],
	[388.0, -62.0, 12.0, "Mather Mansion"],
]
const LEG := 14.0
const BANNER_TRIM := ", CSU$|^Cleveland State University |^CSU | Campus at CSU.*$|/Main Classroom Building$"

var main: Node
var mode := "play"               # title, edit (character editor opened from the title), play
var _layer: CanvasLayer
var _title: Control
var _caption: Label
var _msg: Label
var _bar: ColorRect
var _bar_back: ColorRect
var _play: Button
var _cam: Camera3D
var _tour_t := 0.0
var _tour_leg := -1
var _hud_was := true
var _banner: Label
var _banner_tween: Tween
var _banner_hold := 0.0
var _last_place := ""
var _place_t := 0.0
var _time_btn: Button
var _help: Label
var _help_t := 0.0
var _trim: RegEx


func setup(m: Node) -> void:
	main = m
	_trim = RegEx.create_from_string(BANNER_TRIM)
	var s: float = main._hud_scale
	# Banner
	_banner = C.label("", 30 * s)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var vp0: Vector2 = main.get_viewport().get_visible_rect().size
	if vp0.y > vp0.x:          # portrait: full width, below the school panel and the right column
		_banner.offset_left = 16
		_banner.offset_right = -16
		_banner.offset_top = vp0.y * 0.36
		_banner.add_theme_font_size_override("font_size", int(22 * s))
	else:
		_banner.offset_left = 330 * s
		_banner.offset_right = -250 * s
		_banner.offset_top = 64 * s
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	_banner.add_theme_constant_override("outline_size", int(8 * s))
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main._hud_layer.add_child(_banner)
	# Time and Settings buttons, each on its own row, right-aligned (old #time and #gear)
	_time_btn = Button.new()
	_time_btn.tooltip_text = "Change the time of day"
	_time_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_time_btn.pressed.connect(_next_time)
	C.add_to_column(main, _time_btn, 1)
	var gear := Button.new()
	gear.text = "Settings"
	gear.tooltip_text = "Settings (Esc)"
	gear.size_flags_horizontal = Control.SIZE_SHRINK_END
	gear.pressed.connect(func():
		var st = main.features.get("settings")
		if st:
			st.open())
	C.add_to_column(main, gear, 2)
	# Key help (desktop)
	_help = C.label("", 12 * s, C.DIM)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_help.offset_left = -900 * s
	_help.offset_right = -14 * s
	_help.offset_top = -48 * s
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_help.add_theme_constant_override("outline_size", 3)
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.visible = not C.is_phone(main)
	main._hud_layer.add_child(_help)
	var st = main.features.get("settings")
	if st:
		st.changed.connect(func(k): if k == "keys": _help_text())
	_help_text()
	_build_title()
	if main._args.has("title") or not C.test_run(main):
		show_title()


func on_title() -> bool:
	return mode == "title"


# --- title screen ------------------------------------------------------------------------------------------------

func _build_title() -> void:
	var s: float = main._hud_scale
	var phone := C.is_phone(main)
	_layer = CanvasLayer.new()
	_layer.layer = 10
	_layer.visible = false
	add_child(_layer)
	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.theme = C.theme(s)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_title)
	var shade := TextureRect.new()      # old #title gradient: dark at the bottom, clear by 70% up
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.024, 0.07, 0.055, 0.0), Color(0.024, 0.07, 0.055, 0.0),
		Color(0.024, 0.07, 0.055, 0.4), Color(0.024, 0.07, 0.055, 0.88)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(shade)
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = vp.x * 0.06
	box.offset_right = vp.x * 0.06 + minf(720.0 * s, vp.x * 0.88)
	box.offset_bottom = -vp.y * (0.06 if phone else 0.09)
	box.offset_top = box.offset_bottom
	box.add_theme_constant_override("separation", int(10 * s))
	_title.add_child(box)
	var kicker := C.label("WALK THE REAL CAMPUS", 14 * s, C.DIM)
	box.add_child(kicker)
	var h1 := C.label("Cleveland State\nUniversity Simulator", (44.0 if phone else 60.0) * s)
	h1.add_theme_constant_override("line_spacing", int(-6 * s))
	box.add_child(h1)
	var p := C.label("Every building stands on its real footprint. An unofficial project, not affiliated with the university. Created by Vikas Sabbi.", 15 * s, C.DIM)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.custom_minimum_size.x = minf(560.0 * s, vp.x * 0.85)
	box.add_child(p)
	_msg = C.label("Loading the campus…", 14 * s, C.DIM)
	box.add_child(_msg)
	_bar_back = ColorRect.new()
	_bar_back.color = Color(1, 1, 1, 0.2)
	_bar_back.custom_minimum_size = Vector2(240 * s, 3 * s)
	_bar_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(_bar_back)
	_bar = ColorRect.new()
	_bar.color = Color.WHITE
	_bar.size = Vector2(0, 3 * s)
	_bar_back.add_child(_bar)
	var menu := HBoxContainer.new()
	menu.add_theme_constant_override("separation", int(10 * s))
	box.add_child(menu)
	_play = Button.new()
	_play.text = "Play"
	_play.disabled = true
	_play.custom_minimum_size = Vector2(120 * s, 46 * s)
	_play.add_theme_font_size_override("font_size", int(18 * s))
	_play.pressed.connect(play)
	menu.add_child(_play)
	var cust := Button.new()
	cust.text = "Customize character"
	cust.custom_minimum_size.y = 46 * s
	cust.add_theme_font_size_override("font_size", int(18 * s))
	cust.pressed.connect(_customize)
	cust.visible = main.features.has("avatar")
	menu.add_child(cust)
	_caption = C.label("", 14 * s, C.DIM)
	_caption.add_theme_font_override("font", _italic())
	if phone:
		box.add_child(_caption)
	else:
		_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_caption.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_caption.offset_right = -vp.x * 0.06
		_caption.offset_left = _caption.offset_right - 500 * s
		_caption.offset_bottom = -vp.y * 0.09
		_caption.offset_top = _caption.offset_bottom - 24 * s
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_title.add_child(_caption)
	var credit := C.label(main.CREDITS, 12 * s, C.DIM)    # the credits line stays on the title screen too
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_left = 12
	credit.offset_top = (-44.0 if vp.y > vp.x else -26.0) * s
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_child(credit)
	_cam = Camera3D.new()
	_cam.name = "TitleCamera"
	_cam.near = 0.5
	_cam.far = 16000.0
	_cam.fov = 75.0 if vp.y > vp.x else 55.0
	main.add_child.call_deferred(_cam)


func _italic() -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	return f


func show_title() -> void:
	if mode == "title":
		return
	if mode == "play":
		_hud_was = main._hud_layer.visible
	mode = "title"
	main._hud_layer.visible = false
	_layer.visible = true
	_tour_leg = -1
	C.hold(main, "title", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _cam.is_inside_tree():
		_cam.current = true
	print("ui: title screen")


func play() -> void:
	if main._playable_ms < 0:
		return
	mode = "play"
	_layer.visible = false
	main._hud_layer.visible = _hud_was
	main.player.cam.current = true
	C.hold(main, "title", false)
	main.player.frozen = C.held(main)
	_help_t = 0.0
	var amb = main.features.get("ambient")
	if amb and amb.has_method("unlock"):
		amb.unlock()
	if not DisplayServer.is_touchscreen_available() and not C.is_phone(main):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("ui: play")


func _customize() -> void:
	var av = main.features.get("avatar")
	if av == null or main._playable_ms < 0:
		return
	mode = "edit"
	_layer.visible = false
	main._hud_layer.visible = true        # the editor lives on main's HUD layer
	main.player.cam.current = true
	av.open_editor()


func _process(dt: float) -> void:
	if main == null:
		return
	if mode == "edit":
		var av = main.features.get("avatar")
		if av == null or not av.is_editor_open():
			show_title()
		else:
			main.player.frozen = true
	if mode == "title":
		main.player.frozen = true          # main.gd frees the player when the chunks are in
		_update_title(dt)
	else:
		_update_banner(dt)
		if _help.visible and mode == "play":
			_help_t += dt
			_help.modulate.a = clampf((30.0 - _help_t) / 5.0, 0.0, 1.0)
	if Engine.get_process_frames() % 15 == 0:
		var w = main.features.get("weather")
		var t: String = w.hud_text() if w and w.has_method("hud_text") else Clock.local_string()
		if _time_btn.text != t:
			_time_btn.text = t


func _update_title(dt: float) -> void:
	if not _cam.current and _cam.is_inside_tree():
		_cam.current = true
	# Loading: how many of the chunks play waits for are in.
	var ids: Array = main._spawn_ids
	var have := 0
	for id in ids:
		if main.streamer.loaded.has(id):
			have += 1
	var f := 1.0 if ids.is_empty() else float(have) / ids.size()
	if main._playable_ms >= 0:
		f = 1.0
		if _play.disabled:
			_play.disabled = false
			_msg.text = "Ready."
			if main._args.has("autoplay"):      # tests: press Play by itself
				play.call_deferred()
	_bar.size = Vector2(_bar_back.size.x * f, _bar_back.size.y)
	# Flyover: slow orbit of each landmark in turn, gliding to the next at the end of a leg.
	_tour_t += dt
	var i := int(_tour_t / LEG) % TOUR.size()
	var a: Array = TOUR[i]
	var b: Array = TOUR[(i + 1) % TOUR.size()]
	if i != _tour_leg:
		_tour_leg = i
		_caption.text = a[3]
	var u := smoothstep(0.82, 1.0, fmod(_tour_t, LEG) / LEG)
	var x: float = lerpf(a[0], b[0], u)
	var z: float = lerpf(a[1], b[1], u)
	var h: float = lerpf(a[2], b[2], u)
	var r := 70.0 + h * 1.5
	var ang := _tour_t * 0.11
	_cam.position = Vector3(x + sin(ang) * r, 18.0 + h * 0.55, z + cos(ang) * r)
	_cam.look_at(Vector3(x, h * 0.5, z))


# --- banner, time, help -----------------------------------------------------------------------------------------

func show_banner(text: String, secs := 3.2, hold := 0.0) -> void:
	_banner.text = text
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.5)
	_banner_tween.tween_interval(secs)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.7)
	_banner_hold = hold


func _update_banner(dt: float) -> void:
	_banner_hold -= dt
	_place_t -= dt
	if _place_t > 0.0 or main.hud_place == null:
		return
	_place_t = 0.25
	var name: String = main.hud_place.text
	if name == _last_place:
		return
	_last_place = name
	if name != "" and _banner_hold <= 0.0:
		show_banner(_trim.sub(name, "", true))


func _next_time() -> void:
	var w = main.features.get("weather")
	if w and w.has_method("time_preset"):
		w.time_preset(int(w.preset) + 1)


func _help_text() -> void:
	var st = main.features.get("settings")
	var k := func(id: String, d: String) -> String: return st.key_label(id) if st else d
	_help.text = "%s%s%s%s walk · %s run · %s jump · %s map · %s Viking Run · %s time · Esc settings" % [
		k.call("forward", "W"), k.call("left", "A"), k.call("back", "S"), k.call("right", "D"), k.call("sprint", "Shift"),
		k.call("jump", "Space"), k.call("map", "M"), k.call("run", "G"), k.call("time", "T")]
