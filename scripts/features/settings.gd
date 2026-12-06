extends Node
## Settings (port of the three.js game's src/settings.js, part "ui", 3 Dec 2026): every player control in one panel,
## saved in this browser under the old key csu.settings (desktop: user://csu.settings.json), same value names, so a
## save made by the old game loads here once the build is served from the same site.
##
## Tabs: Controls (click a key, press the new one; a key already in use swaps), Display (quality, FPS, minimap,
## north-up, trees), Sound, Online, Extras. Footer: Character, Main menu, Resume. Esc or the HUD's Settings button
## opens it; while open the player stands still and game keys are held back.
##
## For other modules:
##   main.features["settings"].get("quality")   any value by its old name (Object.get reaches _get below)
##   .value(key) / .set_value(key, v)           the same, explicitly
##   changed(key) signal                        after any change ("keys" when a key was rebound); one argument
##   values                                     the whole dictionary, old names, with values.keys = {id: code}
##   action(id) -> StringName                   the InputMap action for an old action id: "forward" -> csu_forward,
##                                              "time" -> time_of_day (weather.gd already listens for that one)
##   key_label(id) -> String                    "W", "L Shift"...
##   open(status := "") / close() / is_open()
## Quality: presets apply 3D resolution scale, sun shadows, grass, far trees and mesh LOD; Auto starts at High
## (Low on phones) and lowers / raises the 3D resolution scale by measured frame time, as the old game did with
## its pixel cap. Automatic scaling is off in test and bench runs so measurements stay comparable.

signal changed(key: String)

const C := preload("res://scripts/ui/common.gd")
const Keys := preload("res://scripts/ui/keys.gd")
const KEY := "csu.settings"

# id, group, label, default code (settings.js ACTIONS, same order)
const ACTIONS := [
	["forward", "Move", "Forward", "KeyW"], ["back", "Move", "Back", "KeyS"], ["left", "Move", "Left", "KeyA"],
	["right", "Move", "Right", "KeyD"], ["sprint", "Move", "Sprint", "ShiftLeft"], ["jump", "Move", "Jump", "Space"],
	["bike", "Bike", "Get on / off", "KeyE"], ["callBike", "Bike", "Call bike", "KeyB"],
	["shoulder", "Camera", "Swap shoulder", "KeyQ"], ["firstPerson", "Camera", "First person", "KeyV"],
	["map", "World", "Open map", "KeyM"], ["time", "World", "Time of day", "KeyT"],
	["run", "World", "Viking Run: start / hold to give up", "KeyG"], ["budget", "World", "Budget", "KeyL"],
	["chat", "Online", "Campus chat", "Enter"], ["character", "Online", "Edit character", "KeyC"],
	["swing", "Extras", "Rope swing (hold)", "KeyR"], ["charge", "Extras", "Charge jump (hold)", "KeyZ"],
]
const ARROWS := {"forward": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}   # always move as well
const MobileQuality := preload("res://scripts/life/mobile_quality.gd") # downtown-life
const DEFAULTS := {
	"quality": "auto", "showFps": false, "northUp": false, "leaves": "season", "minimap": true,
	"volume": 0.7, "ambient": 0.6, "tags": true, "chat": true,
	"doubleJump": false, "glider": false, "swing": false, "wallRun": false, "ledgeGrab": false, "chargeJump": false,
}
# 3D resolution scale, sun shadows (0 off, 2 or 4 splits), shadow distance, grass, far trees, mesh LOD threshold
const PRESETS := {
	"low": {"scale": 0.7, "shadows": 0, "dist": 0.0, "grass": false, "far_trees": false, "lod": 4.0},
	"medium": {"scale": 0.85, "shadows": 2, "dist": 220.0, "grass": true, "far_trees": true, "lod": 2.0},
	"high": {"scale": 1.0, "shadows": 4, "dist": 400.0, "grass": true, "far_trees": true, "lod": 1.0},
}
const HIDE_LAYER := 1 << 19      # hidden things go on render layer 20, which no camera draws

var main: Node
var values := {}
var keys := {}                   # id -> code string
var _layer: CanvasLayer
var _panel: PanelContainer
var _pages := {}                 # tab name -> [Button, Control]
var _refresh: Array = []         # Callables that re-read values into the controls
var _listening := ""             # the action waiting for a key press
var _status: Label
var _fps: Label
var _scale := 1.0
var _scale_cap := 1.0
var _last_quality := ""
var _sun_orig := {}
var _acc := 0.0
var _frames := 0
var _slow := 0
var _fast := 0
var _fps_t := 0.0
var _auto_ok := true
var _leaf_override := false


func _ready() -> void:
	_load()
	_register_actions()


func _get(p: StringName) -> Variant:
	if values.has(String(p)):
		return values[String(p)]
	if String(p) == "keys":
		return keys
	return null


func value(key: String) -> Variant:
	return keys if key == "keys" else values.get(key, DEFAULTS.get(key))


func set_value(key: String, v: Variant) -> void:
	values[key] = v
	_save()
	_apply(key)
	changed.emit(key)


func action(id: String) -> StringName:
	return &"time_of_day" if id == "time" else StringName("csu_" + id)


func key_label(id: String) -> String:
	return Keys.label(keys.get(id, ""))


func is_open() -> bool:
	return _panel != null and _panel.visible


# --- load, save, input map -------------------------------------------------------------------------------------

func _load() -> void:
	var saved = C.load_json(KEY)
	if typeof(saved) != TYPE_DICTIONARY:
		saved = {}
	values = DEFAULTS.duplicate()
	for k in DEFAULTS:      # only values of the right type, as settings.js load()
		if saved.has(k) and typeof(saved[k]) == typeof(DEFAULTS[k]):
			values[k] = saved[k]
		elif saved.has(k) and typeof(DEFAULTS[k]) == TYPE_FLOAT and typeof(saved[k]) == TYPE_INT:
			values[k] = float(saved[k])
	for a in ACTIONS:
		keys[a[0]] = a[3]
	values["keys"] = keys              # the same dictionary: player_extras.gd reads values.keys
	var sk = saved.get("keys", {})
	if typeof(sk) == TYPE_DICTIONARY:
		for id in sk:
			if keys.has(id) and typeof(sk[id]) == TYPE_STRING and Keys.to_key(sk[id]) != KEY_NONE:
				keys[id] = sk[id]
		# Older saves may already use L. Give Budget a free default from the same map.
		if not sk.has("budget") and keys.values().count(keys.budget) > 1:
			for a in ACTIONS:
				if not a[3] in keys.values():
					keys.budget = a[3]
					break


func _save() -> void:
	C.save_json(KEY, values)


func _register_actions() -> void:
	for a in ACTIONS:
		var name := action(a[0])
		if InputMap.has_action(name):
			InputMap.action_erase_events(name)
		else:
			InputMap.add_action(name)
		InputMap.action_add_event(name, Keys.event(keys[a[0]]))
		if ARROWS.has(a[0]):
			var e := InputEventKey.new()
			e.physical_keycode = ARROWS[a[0]]
			InputMap.action_add_event(name, e)


# --- set up ----------------------------------------------------------------------------------------------------

func setup(m: Node) -> void:
	main = m
	var sun: DirectionalLight3D = main.sky.sun
	_sun_orig = {"on": sun.shadow_enabled, "mode": sun.directional_shadow_mode, "dist": sun.directional_shadow_max_distance}
	_auto_ok = C.is_phone(main) or not C.test_run(main) or main._args.has("polish-qa") # polish + downtown-life: profile the automatic tier on touch and in QA.
	_build_panel()
	_fps = C.label("", 12 * main._hud_scale, C.DIM)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps.offset_left = -120 * main._hud_scale
	_fps.offset_right = 120 * main._hud_scale
	_fps.offset_top = 8
	_fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_fps.add_theme_constant_override("outline_size", 3)
	main._hud_layer.add_child(_fps)
	main.streamer.chunk_loaded.connect(_on_chunk)
	for k in ["quality", "showFps", "leaves", "volume"]:
		_apply(k)
	if main._args.has("quality"):        # --quality=low|medium|high|auto for A/B (not saved)
		values.quality = String(main._args.quality)
		_apply("quality")


func _apply(key: String) -> void:
	match key:
		"quality":
			_apply_quality()
		"showFps":
			_fps.visible = values.showFps
		"leaves":
			_apply_leaves()
		"volume":
			var w = main.features.get("weather")
			if w and w.has_method("set_volume"):
				w.set_volume(values.volume)
		"keys":
			_register_actions()


# downtown-life: Auto picks a mobile budget on phones and tablets. Explicit presets keep their resolution.
func _quality_preset(choice: String) -> Dictionary:
	if choice == "auto" and C.is_phone(main):
		return MobileQuality.PRESET
	return PRESETS.get(choice, PRESETS.high)

func _apply_quality() -> void:
	var q: String = values.quality
	var p := _quality_preset(q)
	# polish + downtown-life: on touch, Auto budgets the 3D buffer by screen pixels (MobileQuality.render_scale)
	# while the HUD stays at native resolution.
	_scale_cap = _mobile_scale_cap() if q == "auto" and C.is_phone(main) else float(p.scale)
	if q != _last_quality or _scale > _scale_cap:
		_scale = _scale_cap        # a new choice starts at full sharpness; Auto then adapts
	_last_quality = q
	var vp := main.get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _scale
	vp.mesh_lod_threshold = p.lod
	if C.is_phone(main): # downtown-life: the touch HUD remains at native UI scale.
		vp.msaa_3d = Viewport.MSAA_DISABLED
		main.player.cam.far = MobileQuality.CAMERA_METRES
	var sun: DirectionalLight3D = main.sky.sun
	sun.shadow_enabled = _sun_orig.on and p.shadows > 0
	if p.shadows == 4:
		sun.directional_shadow_mode = _sun_orig.mode
		sun.directional_shadow_max_distance = _sun_orig.dist
	elif p.shadows == 2:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = p.dist
	RenderingServer.global_shader_parameter_set("look_split", 1.0 if sun.shadow_enabled else 0.0)
	for id in main.streamer.loaded:
		_quality_chunk(main.streamer.loaded[id])
	_cull_cameras()


func _mobile_scale_cap() -> float:
	return MobileQuality.render_scale(main.get_window().size)

func _quality_chunk(n: Node) -> void:
	var p := _quality_preset(values.quality)
	for g in n.find_children("flora_grass*", "MultiMeshInstance3D", true, false):
		_hide(g, not p.grass)
	for t in n.find_children("flora_trees_*_far", "MultiMeshInstance3D", true, false):
		_hide(t, not p.far_trees)


func _hide(g: VisualInstance3D, off: bool) -> void:
	if not g.has_meta("ui_layers"):
		g.set_meta("ui_layers", g.layers)
	g.layers = HIDE_LAYER if off else int(g.get_meta("ui_layers"))


func _cull_cameras() -> void:
	var cams := [main.player.cam, main.get_viewport().get_camera_3d()]
	for c in cams:
		if c:
			c.cull_mask &= ~HIDE_LAYER


func _apply_leaves() -> void:
	_leaf_override = values.leaves == "always"
	var leafy: bool = _leaf_override or Clock.in_leaf()
	RenderingServer.global_shader_parameter_set("look_leaf", 1.0 if leafy else 0.0)
	for id in main.streamer.loaded:
		_leaves_chunk(main.streamer.loaded[id])


func _leaves_chunk(n: Node) -> void:
	var trees := n.get_node_or_null("Trees") as MultiMeshInstance3D
	if trees and trees.multimesh:
		var leafy: bool = _leaf_override or Clock.in_leaf()
		trees.multimesh.mesh = main.streamer._leafy if leafy else main.streamer._bare


func _on_chunk(id: String) -> void:
	var n: Node = main.streamer.loaded.get(id)
	if n == null or String(id).begins_with("in_"):
		return
	_quality_chunk(n)
	if _leaf_override:
		_leaves_chunk(n)


# --- per frame: FPS readout, Auto quality ------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _leaf_override:      # sky.gd sets look_leaf from the calendar; "Always in leaf" wins
		RenderingServer.global_shader_parameter_set("look_leaf", 1.0)
	if Engine.get_process_frames() % 60 == 0:
		_cull_cameras()
	_acc += delta
	_frames += 1
	if _acc < 0.5:
		return
	var ms := _acc / _frames * 1000.0
	if _status and _panel and _panel.visible:      # overnight: keep the Online status live while the panel is open
		var net = main.features.get("net")
		if net and net.has_method("status_text") and net.status_text() != "":
			_status.text = net.status_text()
	if values.showFps:
		_fps.text = "%d fps · %.1f ms" % [roundi(1000.0 / ms), ms]
	if values.quality == "auto" and C.is_phone(main):
		var cap := _mobile_scale_cap()
		if not is_equal_approx(cap, _scale_cap):
			_scale_cap = cap
			_scale = minf(_scale, cap)
			main.get_viewport().scaling_3d_scale = _scale
	if values.quality == "auto" and _auto_ok and main._playable_ms >= 0:
		_slow = _slow + 1 if ms > 21.0 else 0
		_fast = _fast + 1 if ms < (18.0 if main.streamer.phone else 13.0) else 0
		# polish: Retina screens can start under 0.55. Give Auto room to reduce
		# the actual 3D framebuffer while leaving the touch HUD at native resolution.
		var mobile: bool = main.streamer.phone
		var floor_scale := minf(0.55, _scale_cap * 0.55) if mobile else 0.55
		var overloaded := mobile and ms > 35.0
		if _slow >= (2 if overloaded else 4) and _scale > floor_scale:
			_scale = maxf(floor_scale, _scale * (0.78 if overloaded else 0.894))
			_slow = 0
			main.get_viewport().scaling_3d_scale = _scale
		elif _fast >= 10 and _scale < _scale_cap:
			_scale = minf(_scale_cap, _scale * 1.07)
			_fast = 0
			main.get_viewport().scaling_3d_scale = _scale
	_acc = 0.0
	_frames = 0


func quality_state() -> Dictionary:
	var vp := main.get_viewport()
	return {"quality": values.quality, "scale": vp.scaling_3d_scale, "cap": _scale_cap, "shadows": main.sky.sun.shadow_enabled,
		"lod": vp.mesh_lod_threshold}


# --- the panel -----------------------------------------------------------------------------------------------------

func open(status := "") -> void:
	if _status:
		var net = main.features.get("net") if main.features.has("net") else main.features.get("multiplayer")
		if status == "" and net and net.has_method("status_text"):
			status = net.status_text()
		_status.text = status if status != "" else "Not connected: playing alone."
	_listening = ""
	_show_tab("Controls")
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	C.hold(main, "settings", true)


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	_listening = ""
	C.hold(main, "settings", false)


func _input(e: InputEvent) -> void:
	if not is_open() or not (e is InputEventKey):
		return
	var k := e as InputEventKey
	get_viewport().set_input_as_handled()      # nothing else sees keys while the panel is open
	if not k.pressed or k.echo:
		return
	if _listening == "":
		if k.physical_keycode == KEY_ESCAPE or k.keycode == KEY_ESCAPE:
			close()
		return
	if k.physical_keycode != KEY_ESCAPE:
		var code := Keys.from_event(k)
		if code != "":
			for id in keys:              # swap, so no action is left without a key
				if keys[id] == code and id != _listening:
					keys[id] = keys[_listening]
			keys[_listening] = code
	_listening = ""
	_save()
	_apply("keys")
	changed.emit("keys")
	_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if main == null or is_open():
		return
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		var ui = main.features.get("ui")
		if ui and ui.has_method("on_title") and ui.on_title():
			return
		var av = main.features.get("avatar")
		if av and av.has_method("is_editor_open") and av.is_editor_open():
			return
		if not (main.get_meta("ui_modals_open", []) as Array).is_empty():
			return      # a housing / jobs / budget panel is open: its own Esc handler closes it (overnight build)
		open()


func _redraw() -> void:
	for f in _refresh:
		f.call()


func _build_panel() -> void:
	var s: float = main._hud_scale
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.theme = C.theme(s)
	var pb := C.panel_box(s, 18)
	pb.bg_color.a = 0.9            # nothing blurs what is behind, so the panel is nearly solid
	_panel.add_theme_stylebox_override("panel", pb)
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	var w := minf(420.0 * s, vp.x - 36.0)
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -w - 18
	_panel.offset_right = -18
	_panel.offset_top = 18
	_panel.offset_bottom = minf(vp.y - 40, 640 * s)
	_panel.visible = false
	_layer.add_child(_panel)
	if C.is_phone(main): # polish: refit even when Safari changes its toolbar height.
		main.get_viewport().size_changed.connect(func():
			var screen: Vector2 = main.get_viewport().get_visible_rect().size
			_panel.offset_left = -minf(420 * s, screen.x - 36) - 18
			_panel.offset_bottom = minf(screen.y - 18, 640 * s))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(8 * s))
	_panel.add_child(box)
	box.add_child(C.label("Settings", 22 * s))
	var tabs := HFlowContainer.new() # polish: wrap when a phone rotates
	tabs.add_theme_constant_override("separation", int(14 * s))
	box.add_child(tabs)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.18)
	rule.custom_minimum_size.y = 1
	box.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	for name in ["Controls", "Display", "Sound", "Online", "Extras"]:
		var t := Button.new()
		t.text = name
		t.flat = true
		t.toggle_mode = true
		t.add_theme_color_override("font_color", C.DIM)
		t.add_theme_color_override("font_pressed_color", C.INK)
		t.add_theme_color_override("font_hover_pressed_color", C.INK)
		t.pressed.connect(_show_tab.bind(name))
		tabs.add_child(t)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", int(4 * s))
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(page)
		_pages[name] = [t, page]

	# Controls
	var controls: VBoxContainer = _pages.Controls[1]
	var group := ""
	for a in ACTIONS:
		if a[1] != group:
			group = a[1]
			controls.add_child(_heading(group))
		var b := Button.new()
		b.custom_minimum_size.x = 104 * s
		var id: String = a[0]
		b.pressed.connect(func():
			_listening = "" if _listening == id else id
			_redraw())
		_refresh.append(func(): b.text = "Press a key…" if _listening == id else key_label(id))
		_line(controls, a[2], b)
	controls.add_child(_note("Arrow keys always move as well. Mouse looks; click the view to capture it."))
	var reset := Button.new()
	reset.text = "Reset keys"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(func():
		for a in ACTIONS:
			keys[a[0]] = a[3]
		_listening = ""
		_save()
		_apply("keys")
		changed.emit("keys")
		_redraw())
	controls.add_child(reset)

	# Display
	var display: VBoxContainer = _pages.Display[1]
	_pick(display, "Quality", "quality", [["auto", "Auto"], ["low", "Low"], ["medium", "Medium"], ["high", "High"]],
		"Auto lowers sharpness to keep the game smooth")
	_toggle(display, "Show FPS", "showFps")
	_toggle(display, "Minimap", "minimap", "The round map in the corner")
	_toggle(display, "Minimap north-up", "northUp", "Off: the map turns with you")
	_pick(display, "Trees", "leaves", [["season", "Follow the season"], ["always", "Always in leaf"]],
		"Cleveland trees are bare from December to March")

	# Sound
	var sound: VBoxContainer = _pages.Sound[1]
	_slider(sound, "Thunder volume", "volume")
	_slider(sound, "Ambient volume", "ambient")
	sound.add_child(_note("Ambient: traffic near the main streets, wind, birds by day, your footsteps, and a murmur by doors."))

	# Online
	var online: VBoxContainer = _pages.Online[1]
	_toggle(online, "Name tags", "tags", "Names above other players")
	_toggle(online, "Campus chat", "chat", "The message log and speech bubbles")
	_status = _note("")
	online.add_child(_status)

	# Extras
	var extras: VBoxContainer = _pages.Extras[1]
	_toggle(extras, "Double jump", "doubleJump", "Jump once more in the air")
	_toggle(extras, "Glider", "glider", "Hold jump while falling to drift down slowly")
	_toggle(extras, "Rope swing", "swing", "Hold the swing key to throw a line to a tall building ahead; let go to fly")
	_toggle(extras, "Wall run", "wallRun", "Sprint along a wall while in the air; jump to kick off")
	_toggle(extras, "Ledge grab", "ledgeGrab", "Catch a roof edge as you fall; jump climbs up, back lets go")
	_toggle(extras, "Charge jump", "chargeJump", "Hold the charge key on the ground, release to launch")
	extras.add_child(_note("Roofs are solid: land on any building and walk around up there. On a phone, Swing and Charge buttons appear when switched on; push the stick past its rim to sprint for a wall run."))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(8 * s))
	box.add_child(foot)
	for pair in [["Character", _on_character], ["Main menu", _on_menu], ["Resume", Callable()]]:
		var b := Button.new()
		b.text = pair[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var fn: Callable = pair[1]
		b.pressed.connect(func():
			close()
			if fn.is_valid():
				fn.call())
		foot.add_child(b)
	_show_tab("Controls")


func _on_character() -> void:
	var av = main.features.get("avatar")
	if av and av.has_method("open_editor"):
		av.open_editor()


func _on_menu() -> void:
	var ui = main.features.get("ui")
	if ui and ui.has_method("show_title"):
		ui.show_title()


func _show_tab(name: String) -> void:
	for n in _pages:
		_pages[n][0].set_pressed_no_signal(n == name)
		_pages[n][1].visible = n == name
	_listening = ""
	_redraw()


func _heading(text: String) -> Label:
	var l := C.label(text.to_upper(), 11 * main._hud_scale, C.DIM)
	l.custom_minimum_size.y = 26 * main._hud_scale
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _note(text: String) -> Label:
	var l := C.label(text, 12 * main._hud_scale, C.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200 * main._hud_scale
	return l


func _line(page: Control, text: String, ctl: Control, hint := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(12 * main._hud_scale))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	var l := C.label(text, 14 * main._hud_scale)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(l)
	if hint != "":
		var n := _note(hint)
		n.custom_minimum_size.x = 120 * main._hud_scale
		words.add_child(n)
	row.add_child(words)
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ctl)
	page.add_child(row)


func _toggle(page: Control, text: String, key: String, hint := "") -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size.x = 62 * main._hud_scale
	b.toggled.connect(func(on): set_value(key, on); _redraw())
	_refresh.append(func():
		b.set_pressed_no_signal(values[key])
		b.text = "On" if values[key] else "Off")
	_line(page, text, b, hint)


func _pick(page: Control, text: String, key: String, options: Array, hint := "") -> void:
	var o := OptionButton.new()
	for i in options.size():
		o.add_item(options[i][1], i)
	o.item_selected.connect(func(i): set_value(key, options[i][0]))
	_refresh.append(func():
		for i in options.size():
			if options[i][0] == values[key]:
				o.select(i))
	_line(page, text, o, hint)


func _slider(page: Control, text: String, key: String) -> void:
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.custom_minimum_size.x = 150 * main._hud_scale
	sl.value_changed.connect(func(v): set_value(key, v))
	_refresh.append(func(): sl.set_value_no_signal(values[key]))
	_line(page, text, sl)
