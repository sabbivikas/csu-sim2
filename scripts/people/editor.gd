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
	bg.color = Color(0.09, 0.1, 0.12, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	var split := BoxContainer.new() # styles: reflow when a phone rotates
	split.vertical = portrait
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)
	# Live preview: its own little world, lit like a room (no sun), the character turning slowly; drag to turn.
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.size_flags_stretch_ratio = 1.08 if portrait else 1.0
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
	_person.preview_outdoors = true # styles: independent of preview lighting
	_person.always_near = true # styles: the editor owns a separate viewport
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
	panel.size_flags_stretch_ratio = 0.92 if portrait else 1.1
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.17, 0.98)
	sb.content_margin_left = 16 * ui_scale
	sb.content_margin_right = 16 * ui_scale
	sb.content_margin_top = 12 * ui_scale
	sb.content_margin_bottom = 12 * ui_scale
	panel.add_theme_stylebox_override("panel", sb)
	split.add_child(panel)
	var apply_layout := func():
		var narrow := size.y > size.x
		split.vertical = narrow
		svc.size_flags_stretch_ratio = 1.08 if narrow else 1.0
		panel.size_flags_stretch_ratio = 0.92 if narrow else 1.1
		sb.content_margin_left = (10 if narrow else 18) * ui_scale
		sb.content_margin_right = (10 if narrow else 18) * ui_scale
	resized.connect(func(): apply_layout.call())
	apply_layout.call()
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	var title := Label.new()
	title.text = "Your character"
	title.add_theme_font_size_override("font_size", int(22 * ui_scale))
	outer.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Drag to turn · changes save automatically"
	subtitle.add_theme_font_size_override("font_size", int(12 * ui_scale))
	subtitle.modulate = Color(1, 1, 1, 0.62)
	outer.add_child(subtitle)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	outer.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", int(6 * ui_scale))
	scroll.add_child(rows)

	preload("res://scripts/wardrobe/editor.gd").build(self,rows,outer,scroll) # styles
	var prev := _row(rows, "Preview")
	var wc := CheckBox.new()
	wc.text = "Winter clothes"
	wc.add_theme_font_size_override("font_size",int(15*ui_scale))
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


func _name_row(rows: Control) -> void: # styles
	_name = LineEdit.new()
	_name.max_length = 16
	_name.placeholder_text = "Display name"
	_name.custom_minimum_size = Vector2(160, 40) * ui_scale
	_name.add_theme_font_size_override("font_size", int(15 * ui_scale))
	_name.text_changed.connect(func(t): look.name = t; _commit(false))
	_row(rows, "Name").add_child(_name)
	_refresh.append(func(): if not _name.has_focus(): _name.text = look.name)


func open(l: Dictionary) -> void:
	preload("res://scripts/wardrobe2/library.gd").editor_open = true # wardrobe2
	look = Look.clean(l)
	visible = true
	_person.set_look(look)
	for f in _refresh:
		f.call()


func close() -> void:
	preload("res://scripts/wardrobe2/library.gd").editor_open = false # wardrobe2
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
	b.custom_minimum_size = Vector2(maxf(44,b.get_combined_minimum_size().x / ui_scale + 10), 50) * ui_scale # styles
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.20, 0.22, 0.26)
	normal.set_corner_radius_all(int(7 * ui_scale))
	normal.content_margin_left = 8 * ui_scale
	normal.content_margin_right = 8 * ui_scale
	var selected := normal.duplicate() as StyleBoxFlat
	selected.bg_color = Color(0.20, 0.38, 0.32)
	selected.set_border_width_all(2)
	selected.border_color = Color(0.65, 0.84, 0.75)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("pressed", selected)
	b.add_theme_stylebox_override("hover_pressed", selected)
	return b


func _choice(parent: Control, title: String, key: String) -> void:
	var flow := _row(parent, title)
	for o in Look.Styles.choices(key, Look.OPTIONS): # styles
		var b := _button(o[1])
		b.icon = preload("res://scripts/wardrobe2/library.gd").thumbnail(key+"-"+str(o[0])) # wardrobe2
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
	preload("res://scripts/wardrobe2/colour.gd").picker(self,flow,key,values) # wardrobe2
	for i in values.size():
		var hex: int = values[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.tooltip_text = "%s #%06x" % [title, hex]
		b.custom_minimum_size = Vector2(44, 44) * ui_scale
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
		b.pressed.connect(func():
			if look.has("dyes2"): # wardrobe2
				look.dyes2.erase(key)
			look[key] = v
			_commit())
		_refresh.append(func(): b.set_pressed_no_signal(int(look[key]) == v))
		flow.add_child(b)
