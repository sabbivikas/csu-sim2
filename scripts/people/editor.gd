extends Control
## The character editor (old src/editor.js, same choices in the same order, plus this rebuild's new fields):
## a panel of choices that change the character at once, with a live 3D preview that turns, saved as `csu.look`
## (localStorage on the web, user://csu.look.json on desktop; look.gd save/load_saved).
##
##   var ed = preload("res://scripts/people/editor.gd").new(); layer.add_child(ed)
##   ed.open(look); ed.changed.connect(f); ed.done.connect(g)

signal changed(look: Dictionary)
signal done(look: Dictionary)

const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")

var look: Dictionary = Look.defaults()
var ui_scale := 1.0
var _refresh: Array[Callable] = []
var _name: LineEdit
var _person: Node3D
var _pivot: Node3D
var _viewport: SubViewport
var _preview_winter := false
var _drag := false
var _spin := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.1, 0.12, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	var split: BoxContainer = VBoxContainer.new() if portrait else HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)
	# Live preview: its own little world, lit like a room (no sun), the character turning slowly; drag to turn.
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.size_flags_stretch_ratio = 0.8 if portrait else 1.0
	svc.gui_input.connect(_preview_input)
	split.add_child(svc)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_viewport)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_person = Person.new()
	_person.indoor = true
	_person.lod_distance = 1000.0
	_pivot.add_child(_person)
	var floor_disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.55
	cyl.height = 0.02
	floor_disc.mesh = cyl
	floor_disc.position.y = -0.01
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(0.2, 0.22, 0.25)
	floor_disc.material_override = fm
	_viewport.add_child(floor_disc)
	var cam := Camera3D.new()
	cam.fov = 30.0
	_viewport.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 4.4), Vector3(0, 0.95, 0))
	cam.current = true
	# The panel of choices.
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.2 if portrait else 1.1
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.17, 0.98)
	sb.content_margin_left = 16 * ui_scale
	sb.content_margin_right = 16 * ui_scale
	sb.content_margin_top = 12 * ui_scale
	sb.content_margin_bottom = 12 * ui_scale
	panel.add_theme_stylebox_override("panel", sb)
	split.add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	var title := Label.new()
	title.text = "Your character"
	title.add_theme_font_size_override("font_size", int(22 * ui_scale))
	outer.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", int(6 * ui_scale))
	scroll.add_child(rows)

	_name = LineEdit.new()
	_name.max_length = 16
	_name.placeholder_text = "Shown above your head"
	_name.custom_minimum_size = Vector2(240, 32) * ui_scale
	_name.add_theme_font_size_override("font_size", int(15 * ui_scale))
	_name.text_changed.connect(func(t): look.name = t; _commit(false))
	_row(rows, "Name").add_child(_name)
	_refresh.append(func(): if not _name.has_focus(): _name.text = look.name)
	_choice(rows, "Build", "body")
	_choice(rows, "Height", "height")
	_choice(rows, "Face", "face")
	_numbers(rows, "Face details", "features", Look.N_FEATURES)
	_swatches(rows, "Eye colour", "eyes", Look.EYES, true)
	_choice(rows, "Facial hair", "facialHair")
	_swatches(rows, "Skin", "skin", Look.OPTIONS.skin)
	_choice(rows, "Hair", "hair")
	_swatches(rows, "Hair colour", "hairColor", Look.OPTIONS.hairColor)
	_choice(rows, "Head covering", "hat")
	_swatches(rows, "Head covering / scarf colour", "hatColor", Look.OPTIONS.hatColor)
	_choice(rows, "Eyewear", "glasses")
	_choice(rows, "Top", "top")
	_swatches(rows, "Top colour", "topColor", Look.OPTIONS.topColor)
	_choice(rows, "Bottoms", "bottom")
	_swatches(rows, "Bottoms colour", "pants", Look.OPTIONS.pants)
	_choice(rows, "Shoes", "shoes")
	_swatches(rows, "Shoe colour", "shoeColor", Look.OPTIONS.shoeColor)
	_choice(rows, "Bag", "bag")
	_choice(rows, "Lanyard", "lanyard")
	_choice(rows, "Scarf", "scarf")
	var prev := _row(rows, "Preview")
	var wc := CheckBox.new()
	wc.text = "Winter clothes"
	wc.toggled.connect(func(on): _preview_winter = on; _person.winter = on)
	prev.add_child(wc)
	for a in [["idle", "Stand"], ["walk", "Walk"], ["wave", "Wave"], ["sit", "Sit"], ["carry_tray", "Tray"]]:
		var b := _button(a[1])
		b.pressed.connect(func(): _person.play(a[0]); _person.set_speed(1.3 if a[0] == "walk" else 0.0))
		prev.add_child(b)
	var note := Label.new()
	note.text = "In winter everyone wears a coat, scarf and boots outdoors (a beanie if bareheaded)."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", int(13 * ui_scale))
	note.modulate = Color(1, 1, 1, 0.6)
	rows.add_child(note)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	outer.add_child(actions)
	var rnd := _button("Random")
	rnd.pressed.connect(func(): var n: String = look.name; look = Look.random_look(randi()); look.name = n; _commit())
	var reset := _button("Reset")
	reset.pressed.connect(func(): look = Look.defaults(); _name.text = ""; _commit())
	var ok := _button("Done")
	ok.pressed.connect(close)
	for b in [rnd, reset, ok]:
		actions.add_child(b)
	_person.set_look(look)


func open(l: Dictionary) -> void:
	look = Look.clean(l)
	visible = true
	_person.set_look(look)
	for f in _refresh:
		f.call()


func close() -> void:
	visible = false
	_name.release_focus()
	done.emit(look)


func _process(dt: float) -> void:
	if visible and not _drag:
		_spin += dt * 0.35
	if _pivot:
		_pivot.rotation.y = _spin + PI      # face the camera (the rig faces -Z)


func _preview_input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		_drag = e.pressed
	elif (e is InputEventMouseMotion and _drag) or e is InputEventScreenDrag:
		_spin += e.relative.x * 0.01


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and (e as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _commit(refresh_name := true) -> void:
	look = Look.clean(look)
	Look.save(look)
	_person.set_look(look)
	for f in _refresh:
		f.call()
	if refresh_name:
		_name.text = look.name
	changed.emit(look)


func _row(parent: Control, title: String) -> HFlowContainer:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", int(14 * ui_scale))
	l.modulate = Color(1, 1, 1, 0.75)
	parent.add_child(l)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", int(4 * ui_scale))
	flow.add_theme_constant_override("v_separation", int(4 * ui_scale))
	parent.add_child(flow)
	return flow


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(15 * ui_scale))
	b.custom_minimum_size = Vector2(0, 30 * ui_scale)
	return b


func _choice(parent: Control, title: String, key: String) -> void:
	var flow := _row(parent, title)
	for o in Look.OPTIONS[key]:
		var b := _button(o[1])
		b.toggle_mode = true
		var id: String = o[0]
		b.pressed.connect(func(): look[key] = id; _commit())
		_refresh.append(func(): b.set_pressed_no_signal(look[key] == id))
		flow.add_child(b)


func _numbers(parent: Control, title: String, key: String, n: int) -> void:
	var flow := _row(parent, title)
	for i in n:
		var b := _button(str(i + 1))
		b.toggle_mode = true
		b.pressed.connect(func(): look[key] = i; _commit())
		_refresh.append(func(): b.set_pressed_no_signal(int(look[key]) == i))
		flow.add_child(b)


func _swatches(parent: Control, title: String, key: String, values: Array, by_index := false) -> void:
	var flow := _row(parent, title)
	for i in values.size():
		var hex: int = values[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.tooltip_text = "%s #%06x" % [title, hex]
		b.custom_minimum_size = Vector2(30, 30) * ui_scale
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Look.rgb(hex)
			box.set_corner_radius_all(int(4 * ui_scale))
			if st.contains("pressed"):
				box.set_border_width_all(int(3 * ui_scale))
				box.border_color = Color(1, 1, 1)
			elif st == "hover":
				box.set_border_width_all(1)
				box.border_color = Color(1, 1, 1, 0.5)
			b.add_theme_stylebox_override(st, box)
		var v: int = i if by_index else hex
		b.pressed.connect(func(): look[key] = v; _commit())
		_refresh.append(func(): b.set_pressed_no_signal(int(look[key]) == v))
		flow.add_child(b)
