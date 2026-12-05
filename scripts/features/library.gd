extends Node
## Runtime parts of the Michael Schwartz Library and the West / East Garage interiors (baked by
## tools/interiors/library.gd and tools/interiors/garages.gd; sources in research/library-garages-2026-12-03.md).
##
## - Doors that follow the hours (group "lg_door", meta "hours" = a data/hours.json key): the Innerlink access points
##   in the garages (6 am to midnight with a Viking Card, locked overnight: CSU access page) and the library's entrance
##   (the library's posted hours; after 5 pm with a Viking Card). Locked only against coming in: from inside you can
##   always leave. The leaves swing open as you walk up. Needs scripts/features/hours.gd; without it every door opens.
## - While you are on a garage deck or inside the library, the modelled shell (the garages' solid deck bands, the
##   podium's storeys and the tower's structure would cut through the floors) is cut away through the street-door
##   portal (look_portal_c), so the baked floors show.
## - Only the library floor you are on is drawn (floors are closed off by their ceilings; the stair and the lift are
##   walled), which keeps the other floors' stacks and furniture off the GPU.
## - School hook: is_study_spot(p) is true on the library's homework desks (rooms of kind "study").
## Switch off with ?nofeature=library.

const TICK := 0.2
var main: Node
var _hours: Node
var _doors: Array = []          # [Node3D]
var _chunks := {}               # id -> Node3D (in_LB_*, in_G_*)
var _t := 0.0
var _shell := {}                # the garage box being cut away, or {}
var _prompt: Label
var _open_cache := {}           # hours key -> bool, refreshed every tick
var _lib_floor := -2


func setup(m: Node) -> void:
	main = m
	_hours = main.features.get("hours")
	main.streamer.chunk_loaded.connect(_on_chunk)
	for id in main.streamer.loaded:
		_on_chunk(id)
	_prompt = Label.new()
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", int(17 * main._hud_scale))
	_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y -= 150 * main._hud_scale
	main._hud_layer.add_child(_prompt)


func _on_chunk(id: String) -> void:
	if not (id.begins_with("in_LB_") or id.begins_with("in_G_")):
		return
	var n: Node3D = main.streamer.loaded.get(id)
	if n == null:
		return
	_chunks[id] = n
	_doors = _doors.filter(func(d): return is_instance_valid(d))
	for d in n.find_children("Door_*", "Node3D", true, false):
		if d.is_in_group("lg_door"):
			_doors.append(d)
	_lib_floor = -2


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var t0 := Time.get_ticks_usec()
	var p: Vector3 = main.player.global_position
	_t += delta
	if _t >= TICK:
		_t = 0.0
		_tick(p)
	_swing(p, delta)
	if not _shell.is_empty():
		RenderingServer.global_shader_parameter_set("look_portal_c", _shell.portal)
		RenderingServer.global_shader_parameter_set("look_portal_yc", _shell.portal_y)
	Prof.add("library", Time.get_ticks_usec() - t0)


func _tick(p: Vector3) -> void:
	_open_cache.clear()
	var inside: bool = main.interiors.inside
	# Garage shell: cut away while on a deck of that garage.
	var was := not _shell.is_empty()
	_shell = {}
	if inside:
		for id in _chunks:
			var n = _chunks[id]          # untyped: a freed chunk must reach the is_instance_valid check
			if not is_instance_valid(n) or not n.has_meta("shell_box"):
				continue
			var on_deck := _in_garage(n, p)
			if main.streamer.phone:
				preload("res://scripts/polish/mobile_decks.gd").update(n, p.y, on_deck) # polish
			if on_deck:
				_shell = n.get_meta("shell_box")
				break
	if was and _shell.is_empty() and main.streamer.phone:
		for id in _chunks:
			var garage = _chunks[id]
			if is_instance_valid(garage) and garage.has_meta("garage"):
				preload("res://scripts/polish/mobile_decks.gd").update(garage, p.y, false) # polish
	if was and _shell.is_empty():
		RenderingServer.global_shader_parameter_set("look_portal_yc", Vector3.ZERO)
	# Library floors.
	for id in _chunks:
		var n = _chunks[id]          # untyped: a freed chunk must reach the is_instance_valid check
		if not is_instance_valid(n) or n.get_meta("lg_kind", "") != "library":
			continue
		var fr: Node3D = n.get_node_or_null("Frame")
		if fr == null:
			continue
		var f := -1
		# Inside the library, or inside next door (Berkman's floor 2 Innerlink passage looks through the library's
		# floor 2 doorway): the floor at the player's height.
		if inside:
			var lv: Array = n.get_meta("levels", [])
			f = 0
			for i in lv.size():
				if p.y > float(lv[i]) - 1.0:
					f = i
		if f == _lib_floor:
			continue
		_lib_floor = f
		for i in 4:
			var part: Node3D = fr.get_node_or_null("F%d" % (i + 1))
			if part:
				part.visible = (i == 0) if f < 0 else i == f
	# Doors: locked against coming in while closed.
	var msg := ""
	for d in _doors:
		if not is_instance_valid(d) or not d.is_inside_tree():
			continue
		var key: String = d.get_meta("hours", "")
		var open := _is_open(key)
		var lp: Vector3 = d.global_transform.affine_inverse() * p
		var outside := lp.z > -0.05
		var block := not open and outside
		var sh: CollisionShape3D = d.get_node("Block/Shape")
		if sh.disabled == block:
			sh.disabled = not block
		d.set_meta("blocked", block)
		if block and lp.length() < 3.0 and absf(lp.y) < 2.5:
			msg = "%s: locked now%s" % [d.get_meta("name", "Door"), _hours_note(key)]
	_prompt.text = msg
	_prompt.visible = msg != ""


func _is_open(key: String) -> bool:
	if key == "" or _hours == null:
		return true
	if not _open_cache.has(key):
		# The player is a student: the Viking Card opens card-access hours only where a CSU page says students' cards
		# open that door (hours.gd student_card: the library after 5 pm, the Innerlink access points).
		_open_cache[key] = _hours.is_open(key, -1.0, _hours.student_card(key))
	return _open_cache[key]


func _hours_note(key: String) -> String:
	if _hours == null:
		return ""
	var t: String = _hours.hours_text(key)
	var nc: String = _hours.next_change(key)
	return "  (%s%s)" % [t, ("; " + nc) if nc != "" else ""]


## Leaves swing in (away from the locked-out side) when you are within 2.6 m and the door lets you through.
func _swing(p: Vector3, delta: float) -> void:
	for d in _doors:
		if not is_instance_valid(d) or not d.is_visible_in_tree():
			continue
		var lp: Vector3 = d.global_transform.affine_inverse() * p
		var want := 0.0
		if lp.length() < 2.6 and absf(lp.y - 1.0) < 2.0 and not d.get_meta("blocked", false):
			want = deg_to_rad(82.0)
		var l: Node3D = d.get_node("LeafL")
		var r: Node3D = d.get_node("LeafR")
		if absf(l.rotation.y - want) > 0.001:
			l.rotation.y = move_toward(l.rotation.y, want, delta * 2.4)
			r.rotation.y = -l.rotation.y


func _in_garage(n: Node3D, p: Vector3) -> bool:
	for z in n.get_meta("zones", []):
		if (z.has("garage") or z.has("shell")) and p.y >= z.y0 - 0.5 and p.y <= z.y1 + 1.0 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), z.poly):
			return true
	return false


func _in_zones(n: Node3D, p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for z in n.get_meta("zones", []):
		if p.y >= z.y0 and p.y <= z.y1 and Geometry2D.is_point_in_polygon(q, z.poly):
			return true
	return false


## School hook (scripts/features/school.gd): the library's homework desks.
func is_study_spot(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for id in _chunks:
		var n = _chunks[id]          # untyped: a freed chunk must reach the is_instance_valid check
		if not is_instance_valid(n):
			continue
		for r in n.get_meta("rooms", []):
			if r.kind == "study" and p.y >= r.y0 - 0.3 and p.y <= r.y1 and Geometry2D.is_point_in_polygon(q, r.poly):
				return true
	return false
