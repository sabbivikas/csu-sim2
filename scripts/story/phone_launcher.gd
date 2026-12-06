extends RefCounted
const Pocket = preload("res://scripts/story/phone_skin.gd")
const Icon = preload("res://scripts/story/app_icon.gd")

static func tile(phone: Node, name_: String, dock: bool) -> Button:
	var button := Button.new()
	button.accessibility_name = name_
	button.tooltip_text = name_
	button.flat = true
	button.custom_minimum_size = Vector2(44,48 if dock else 78)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for key in ["normal","hover","pressed","hover_pressed"]: button.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	button.pressed.connect(func(): phone.launch(name_,button))
	var icon := Icon.new()
	icon.app = name_
	icon.badge = int(phone.badges.get(name_,0))
	icon.max_side = 41 if dock else 52
	button.add_child(icon)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not dock:
		icon.offset_bottom = -18
		var caption := Pocket.label(name_,12,Color.WHITE)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_shadow_color",Color(0.08,0.10,0.20,0.85))
		caption.add_theme_constant_override("shadow_offset_y",1)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_top = -19
	return button

static func build(phone: Node, story: Node) -> void:
	var widget := VBoxContainer.new()
	widget.add_theme_constant_override("separation",-2)
	phone.choices.add_child(widget)
	phone.widget_date = Pocket.label("",14,Color.WHITE,true)
	phone.widget_clock = Pocket.label("",48,Color.WHITE,true)
	widget.add_child(phone.widget_date)
	var clock_row := HBoxContainer.new()
	widget.add_child(clock_row)
	phone.widget_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock_row.add_child(phone.widget_clock)
	phone.wallet = Button.new()
	phone.wallet.flat = true
	phone.wallet.tooltip_text = "Open Bank"
	phone.wallet.add_theme_color_override("font_color",Color.WHITE)
	phone.wallet.pressed.connect(phone.open_app.bind("Bank"))
	clock_row.add_child(phone.wallet)
	phone.home_goal = phone._choice(story.hud.text,story.open.bind("goal"))
	phone.home_goal.autowrap_mode = TextServer.AUTOWRAP_OFF
	phone.home_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	phone.home_goal.add_theme_stylebox_override("normal",Pocket.box(Color("#1c264a99"),12,9))
	phone.home_goal.add_theme_color_override("font_color",Color.WHITE)
	var grid := GridContainer.new()
	grid.columns = 4
	phone.choices.add_child(grid)
	for name_ in phone.APPS:
		var item := tile(phone,name_,false)
		grid.add_child(item)
		phone.tiles.append(item)
	var glass := Pocket.box(Color(0.91,0.94,1,0.30),20,4)
	glass.border_color = Color(1,1,1,0.45)
	glass.set_border_width_all(1)
	phone.dock.add_theme_stylebox_override("panel",glass)
	var row := HBoxContainer.new()
	phone.dock.add_child(row)
	for name_ in Pocket.DOCK: row.add_child(tile(phone,name_,true))
	phone._status()
