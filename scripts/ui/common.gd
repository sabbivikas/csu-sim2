extends RefCounted
## Shared bits for the UI part (title, settings, minimap, Viking Run, ambient): the one panel style of the old game
## (index.html: dark green glass, white text, hierarchy by opacity), saving to the browser's localStorage (same keys
## as the three.js game, so old saves load once the build is served from the same site) or to user:// on desktop,
## the right-hand HUD column, and who is holding the player still.
##
## Use with preload("res://scripts/ui/common.gd"); everything is static.

const INK := Color(1, 1, 1)
const DIM := Color(1, 1, 1, 0.7)
const PANEL := Color(10 / 255.0, 30 / 255.0, 24 / 255.0, 0.72)    # old --panel .58 plus blur; no blur here, so a bit denser
const ACCENT := Color("#35d49a")                                    # Viking Run green (run.js)


## The panel style: rounded, thin light border.
static func panel_box(scale: float, pad := 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = Color(1, 1, 1, 0.2)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(10 * scale))
	sb.content_margin_left = pad * scale
	sb.content_margin_right = pad * scale
	sb.content_margin_top = pad * 0.6 * scale
	sb.content_margin_bottom = pad * 0.6 * scale
	return sb


## A Theme for one part's controls: panel buttons, pressed state brighter (old .seg/.switch aria-pressed).
static func theme(scale: float) -> Theme:
	var th := Theme.new()
	th.default_font_size = int(14 * scale)
	var n := panel_box(scale, 10)
	var h := panel_box(scale, 10)
	h.bg_color = Color(0.1, 0.24, 0.2, 0.85)
	var p := panel_box(scale, 10)
	p.bg_color = Color(1, 1, 1, 0.22)
	p.border_color = Color(1, 1, 1, 0.7)
	var dis := panel_box(scale, 10)
	dis.bg_color = Color(PANEL, 0.4)
	for t in ["Button", "OptionButton"]:
		th.set_stylebox("normal", t, n)
		th.set_stylebox("hover", t, h)
		th.set_stylebox("pressed", t, p)
		th.set_stylebox("hover_pressed", t, p)
		th.set_stylebox("disabled", t, dis)
		th.set_stylebox("focus", t, StyleBoxEmpty.new())
		th.set_color("font_color", t, INK)
		th.set_color("font_hover_color", t, INK)
		th.set_color("font_pressed_color", t, INK)
		th.set_color("font_hover_pressed_color", t, INK)
		th.set_color("font_disabled_color", t, Color(1, 1, 1, 0.4))
	th.set_stylebox("panel", "PanelContainer", panel_box(scale))
	th.set_color("font_color", "Label", INK)
	th.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.75))
	th.set_constant("outline_size", "Label", int(3 * scale))
	return th


static func label(text: String, size: float, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size))
	l.add_theme_color_override("font_color", color)
	return l


# --- saving ------------------------------------------------------------------------------------------------------

## The text saved under key: localStorage[key] on the web (shared with the three.js game on csusimulator.com),
## else the file desktop_path (default user://<key>.json). "" if nothing is saved or storage is blocked.
## Every save in the game reads through here; tools/test/web_saves checks it in a real browser.
static func load_text(key: String, desktop_path := "") -> String:
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(key), true)
		return v if v is String else ""
	var path := desktop_path if desktop_path != "" else "user://%s.json" % key
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func save_text(key: String, text: String, desktop_path := "") -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem(%s,%s)}catch(e){}" % [JSON.stringify(key), JSON.stringify(text)], true)
		return
	var f := FileAccess.open(desktop_path if desktop_path != "" else "user://%s.json" % key, FileAccess.WRITE)
	if f:
		f.store_string(text)


## Reads a JSON value saved under key (localStorage on the web, user://<key>.json on desktop); {} if none or bad.
static func load_json(key: String) -> Variant:
	var text := load_text(key)
	if text == "":
		return {}
	var j := JSON.new()                  # not JSON.parse_string: a damaged save should not log an engine error
	return j.data if j.parse(text) == OK and j.data != null else {}


static func save_json(key: String, value: Variant) -> void:
	save_text(key, JSON.stringify(value))


# --- holding the player still (title, settings, full map) --------------------------------------------------------

## who: a short name. While anyone holds, player.frozen is true; when the last lets go the player is freed again,
## but only once play has started (main._playable_ms) and the character editor is not open.
static func hold(main: Node, who: String, on: bool) -> void:
	var holds: Dictionary = main.get_meta("ui_holds", {})
	if on:
		var handset = main.features.get("smartphone")
		if handset and handset.active(): handset.close()
		holds[who] = true
	else:
		holds.erase(who)
	main.set_meta("ui_holds", holds)
	var story = main.features.get("story")
	if story and story.web_goal: story.sync_web_goal()
	if main.player == null:
		return
	if not holds.is_empty():
		main.player.frozen = true
		main.player.velocity = Vector3.ZERO
	elif on == false and main._playable_ms >= 0:
		var av = main.features.get("avatar")
		if not (av and av.has_method("is_editor_open") and av.is_editor_open()):
			main.player.frozen = false


static func held(main: Node) -> bool:
	return not (main.get_meta("ui_holds", {}) as Dictionary).is_empty()


# --- modal panels (overnight build): drawn above the rest of the HUD, nearly opaque, touch controls hidden ------------

## Call once after adding a big panel to main._hud_layer. While it is visible it is moved to the front, its
## background is made nearly opaque (text over the 3D view stays readable), and the touch stick and buttons are
## hidden so taps reach the panel (phone check, 4 Dec 2026).
static func modal(main: Node, panel: Control) -> void:
	if panel is PanelContainer:
		var sb = panel.get_theme_stylebox("panel")
		if sb is StyleBoxFlat:
			sb = sb.duplicate()
			sb.bg_color.a = maxf(sb.bg_color.a, 0.94)
			panel.add_theme_stylebox_override("panel", sb)
	# polish: keep scrollable dialogs within the visible screen on rotation.
	if is_phone(main) and panel is PanelContainer and panel.get_child_count() == 1 and panel.get_child(0) is ScrollContainer:
		var scroll: ScrollContainer = panel.get_child(0)
		var preferred := panel.custom_minimum_size.max(scroll.custom_minimum_size + Vector2(36, 26))
		if preferred.x > 80 and preferred.y > 80:
			scroll.custom_minimum_size = Vector2.ZERO
			var fit := func():
				var vp: Vector2 = main.get_viewport().get_visible_rect().size
				panel.custom_minimum_size = preferred.min(vp - Vector2(16,16))
				panel.size = panel.custom_minimum_size
				panel.position = (vp - panel.size) * 0.5
			main.get_viewport().size_changed.connect(fit)
			fit.call()
	var open: Array = main.get_meta("ui_modals_open", [])
	main.set_meta("ui_modals_open", open)
	panel.visibility_changed.connect(func():
		if panel.visible:
			if not open.has(panel): open.append(panel)
			panel.move_to_front()
		else:
			open.erase(panel)
		var px = main.features.get("player_extras") if "features" in main else null
		var t = px.get("touch") if px else null
		if t is CanvasItem:
			t.visible = open.is_empty())


# --- the right-hand HUD column (minimap, time and settings buttons, Viking Run) --------------------------------

## A VBox anchored top-right on main's HUD layer, made by whichever part asks first. slot orders the children.
static func column(main: Node) -> VBoxContainer:
	if main.has_meta("ui_column"):
		return main.get_meta("ui_column")
	var s: float = main._hud_scale
	var c := VBoxContainer.new()
	c.name = "UIColumn"
	c.add_theme_constant_override("separation", int(8 * s))
	c.alignment = BoxContainer.ALIGNMENT_BEGIN
	c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var w := 228.0 * s
	c.offset_left = -w - 12
	c.offset_right = -12
	c.offset_top = 34 * s
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.theme = theme(s)
	main._hud_layer.add_child(c)
	main.set_meta("ui_column", c)
	return c


## Overnight build: one right-aligned row in the column (slot 4) for the college-life buttons (Housing, Jobs,
## Budget), so they take one line instead of three and stay clear of the touch buttons on phones.
static func add_to_life_row(main: Node, ctl: Control, order: int) -> void:
	var row: HBoxContainer = main.get_meta("ui_life_row") if main.has_meta("ui_life_row") else null
	if row == null:
		row = HBoxContainer.new()
		row.name = "LifeRow"
		row.alignment = BoxContainer.ALIGNMENT_END
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", int(6 * float(main._hud_scale)))
		main.set_meta("ui_life_row", row)
		add_to_column(main, row, 4)
	ctl.size_flags_horizontal = Control.SIZE_SHRINK_END
	ctl.set_meta("order", order)
	row.add_child(ctl)
	var kids := row.get_children()
	kids.sort_custom(func(a, b): return int(a.get_meta("order", 0)) < int(b.get_meta("order", 0)))
	for i in kids.size():
		row.move_child(kids[i], i)


static func add_to_column(main: Node, ctl: Control, slot: int) -> void:
	var c := column(main)
	ctl.set_meta("slot", slot)
	c.add_child(ctl)
	var kids := c.get_children()
	kids.sort_custom(func(a, b): return int(a.get_meta("slot", 0)) < int(b.get_meta("slot", 0)))
	for i in kids.size():
		c.move_child(kids[i], i)


## True when this run is a test or bench (fixed camera, tour, bench...): no title screen, no automatic scaling.
static func test_run(main: Node) -> bool:
	for k in ["bench", "cam", "tour", "inside-at", "inside", "census", "nohud", "notitle", "shot"]:
		if main._args.has(k):
			return true
	return false


static func is_phone(main: Node) -> bool:
	return main._is_phone() or main._args.has("phone")


## The old game's run clock: m:ss.s
static func clock(t: float) -> String:
	var m := int(t / 60.0)
	var s := fmod(t, 60.0)
	return "%d:%04.1f" % [m, s]
