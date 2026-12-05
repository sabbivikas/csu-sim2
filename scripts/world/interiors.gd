extends Node
## Walking in and out of the interiors baked by tools/build_interiors.gd (the Innerlink and Berkman Hall).
##
## No teleport doors (step 3b): you walk in. Each interior root carries meta "entrances" (street doors: a "near" band
## just inside the shell, a "far" band out on the pavement), "zones" (what each space is built from, and whether
## you can see outside from it) and its elevators (group "lift", scripts/world/elevator.gd).
## One collision world (owner's physics bugs, 3 Dec 2026): the player always collides with the outdoors (layer 1),
## the interiors (layer 4), loose things (16) and people (32). The interiors replace the building shells they stand
## in: tools/bake_collision.gd cut each tile's shells into pieces with meta "interiors", and a piece is off while
## any of those chunks is loaded. You are inside while you stand in one of the loaded interiors' zones.
## Doors with hours are gates (group "hours_gate", baked): a gate is on against whoever stands on the open side of a
## place that is closed, so you can always leave a building that closes around you but cannot come back in, and
## the Innerlink's doors into a closed building are locked from the Innerlink side. A closed street door says so.
## While you are in a space with no view outside (a corridor, a classroom, a stair), the outdoor world is hidden and
## the sun casts no shadows; that is most of the frame time saved indoors (step 3b, DESIGN.md).
## Inside, the HUD shows what the space around the player is built from, word for word from the builder.
##
## Floors (step 3c): an interior chunk is split into parts (Node3D children); a part with meta "y_range" is drawn only
## while the player's feet are within it (Berkman's floors, its Innerlink corridor, the auditorium, the halls), so a
## floor you cannot see costs no draw calls. Parts without it (the cores, other buildings' corridors) always draw.
##
## Hours: doors follow data/hours.json through scripts/features/hours.gd when that module runs. A Viking Card opens
## "card access" times only where a CSU page says students' cards open that door (hours.gd student_card: the
## Innerlink's access points 6 am to midnight, the library). Without the module, Berkman's posted hours are built in.

const PLAYER_MASK := 1 | 4 | 16 | 32 | 64 # outdoors, interiors, loose things (sc_physics.gd), people (crowds), stair ramps
const CAMERA_MASK := 1 | 4
const GATE_TICK := 0.2
const SHOW_NEAR := 20.0          # interiors drawn (and the shell opened at the door) within this of an entrance

var streamer: Node3D
var player: CharacterBody3D
var ground: Node3D               # main.gd's ground plane, hidden with the outdoor world
var sun: DirectionalLight3D
signal window_view_changed(near: bool) # polish: tell streamed scenery when the mobile view changes.

var entry_hint: Label # polish: screen-space hint, never attached to a sign.
var prompt: Button
var zone_label: Label
var lift_bar: HBoxContainer
var inside := false
var outdoor_on := true
var outdoor_near := false   # an open zone: outdoors drawn, but only OPEN_ZONE_DRAW m of it and no sun shadows
const OPEN_ZONE_DRAW := 160.0
var labels := false             # ?labels: show what each space is built from (hidden by default, owner 3 Dec)
var show_all := false            # --inside: show every loaded interior (screenshots with a fixed camera)
var _shadows := true
var _near_at := Vector3.ZERO
var _lift: Node3D                # the elevator whose landing or car the player is at
var _lift_floor := -1            # the landing floor, or -1 inside the car
var _closed := false
var _show := false
var _parts: Array = []           # [[Node3D part, Vector2 y_range]] of the loaded interiors (step 3c)
var _parts_dirty := true
var _shells_dirty := true
var _gates: Array = []           # the baked door gates of the loaded interiors
var _gates_dirty := true
var _gate_t := 0.0


func setup(s: Node3D, p: CharacterBody3D, layer: CanvasLayer, scale: float) -> void:
	streamer = s
	player = p
	player.collision_mask = PLAYER_MASK
	player.arm.collision_mask = CAMERA_MASK
	streamer.chunk_loaded.connect(_on_chunk)
	streamer.chunk_unloaded.connect(func(_id): _shells_dirty = true; _gates_dirty = true)
	prompt = Button.new()
	prompt.visible = false
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.add_theme_font_size_override("font_size", int(18 * scale))
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position.y -= 110 * scale
	prompt.pressed.connect(_use)
	layer.add_child(prompt)
	entry_hint = Label.new()
	entry_hint.text = "Walk in"
	entry_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	entry_hint.offset_left = -48 * scale
	entry_hint.offset_right = 48 * scale
	entry_hint.offset_top = -76 * scale
	entry_hint.offset_bottom = -48 * scale
	entry_hint.add_theme_constant_override("outline_size", 4)
	entry_hint.hide()
	layer.add_child(entry_hint)
	lift_bar = HBoxContainer.new()
	lift_bar.visible = false
	lift_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lift_bar.position.y -= 120 * scale
	lift_bar.add_theme_constant_override("separation", int(8 * scale))
	for i in 8:                 # up to 8 stops; buttons past an elevator's stops are hidden
		var b := Button.new()
		b.text = " %d " % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 48) * scale
		b.add_theme_font_size_override("font_size", int(22 * scale))
		b.pressed.connect(func(): ride(i))
		lift_bar.add_child(b)
	layer.add_child(lift_bar)
	zone_label = Label.new()
	zone_label.visible = false
	zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE # polish: room names never intercept the joystick.
	zone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zone_label.add_theme_font_size_override("font_size", int(13 * scale))
	zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	zone_label.add_theme_constant_override("outline_size", 4)
	zone_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	zone_label.offset_left = 12
	zone_label.offset_right = -12
	zone_label.offset_top = -110.0 * scale
	zone_label.offset_bottom = -34.0 * scale
	zone_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	layer.add_child(zone_label)
	if streamer.phone: # polish: keep room names clear of the left thumb and action buttons.
		zone_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		zone_label.position = Vector2(12,16) * scale
		zone_label.size = Vector2(198,52) * scale
		zone_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		zone_label.add_theme_font_size_override("font_size", roundi(17 * scale))


func _on_chunk(id: String) -> void:
	_shells_dirty = true
	_gates_dirty = true
	if id.begins_with("in_"):
		var n: Node3D = streamer.loaded[id]
		n.visible = show_all or ((inside or _show) and (player == null or _near(n, player.global_position)))
		_parts_dirty = true


## Whether interior chunk n is worth drawing from p: within NEAR_BOX of the box round its zones (step 3c: inside
## Berkman, the Student Center's, library's and class buildings' interiors were all drawn behind the walls). A chunk
## with no zones is always drawn.
const NEAR_BOX := 25.0
func _near(n: Node, p: Vector3) -> bool:
	if not n.has_meta("_box"):
		var b := Rect2()
		var first := true
		for z in n.get_meta("zones", []):
			for v in z.poly:
				if first:
					b = Rect2(v, Vector2.ZERO)
					first = false
				else:
					b = b.expand(v)
		n.set_meta("_box", b if not first else Rect2(-1e9, -1e9, 2e9, 2e9))
	var r: Rect2 = n.get_meta("_box")
	var margin := 5.0 if inside and streamer.phone else NEAR_BOX # polish: rooms next door sit behind opaque walls.
	return r.grow(margin).has_point(Vector2(p.x, p.z))


## Draw only the parts (floors) the player can see from height y.
func _floors(y: float) -> void:
	if _parts_dirty:
		_parts_dirty = false
		_parts.clear()
		for n in _interiors():
			for c in n.get_children():
				if c.has_meta("y_range"):
					_parts.append([c, c.get_meta("y_range")])
	for pr in _parts:
		if not is_instance_valid(pr[0]):         # its chunk was unloaded (checked before a typed assignment, which errors)
			_parts_dirty = true
			continue
		var node: Node3D = pr[0]
		var r: Vector2 = pr[1]
		var want := show_all or (y >= r.x and y <= r.y)
		if node.visible != want:
			node.visible = want


func _interiors() -> Array:
	var out := []
	for id in streamer.loaded:
		if String(id).begins_with("in_"):
			out.append(streamer.loaded[id])
	return out


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode == KEY_E and prompt.visible and not prompt.disabled:
		_use()
	elif _lift and _lift_floor < 0 and e.keycode >= KEY_1 and e.keycode < KEY_1 + _lift.stops.size():
		ride(e.keycode - KEY_1)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_usec()
	_tick()
	Prof.add("interiors", Time.get_ticks_usec() - t)


func _tick() -> void:
	if _shells_dirty:
		_shells_dirty = false
		_shells()
	_gate_t += get_process_delta_time()
	if player and _gate_t >= GATE_TICK:
		_gate_t = 0.0
		_doors_tick(player.global_position)
	var cam := get_viewport().get_camera_3d()
	if show_all:
		if cam and Engine.get_process_frames() % 6 == 0:
			_portals(cam.global_position, true)
	if player == null or player.frozen:
		entry_hint.hide()
		return
	if Engine.get_process_frames() % 3 != 0:
		return
	var p := player.global_position
	var q := Vector2(p.x, p.z)
	if _show or inside:
		_floors(p.y)
	# Inside is where the zones are; a closed street door says so as you come up to it.
	var near_d := INF
	_closed = false
	var closed_at := {}
	var by_open_door := false # polish
	for n in _interiors():
		for e in n.get_meta("entrances", []):
			var at: Vector3 = e.at
			if not inside and preload("res://scripts/polish/entrances.gd").approaching(p, e):
				by_open_door = true
			near_d = minf(near_d, Vector2(at.x - p.x, at.z - p.z).length())
			if not inside and Geometry2D.is_point_in_polygon(q, _grow(e.near)) and not _open(e):
				_closed = true
				closed_at = e
	var in_zone := not _zone(p).is_empty()
	if in_zone != inside:
		set_inside(in_zone)
	_show = inside or show_all or near_d < SHOW_NEAR
	for n in _interiors():
		var v := show_all or (_show and _near(n, p))
		if n.visible != v:
			n.visible = v
	# Where we are: the zone decides whether the outdoor world is drawn.
	var zone := _zone(p) if inside else {}
	if inside and not zone.is_empty():
		var street_visible := bool(zone.get("open", false))
		if street_visible and streamer.phone and zone.has("polish_window_bounds") and cam:
			# polish: reject scenery only if the entire glazed wall is outside the camera frustum.
			var pane: AABB = zone.polish_window_bounds
			for plane in cam.get_frustum():
				if plane.is_point_over(pane.get_support(-plane.normal)):
					street_visible = false
					break
		_set_outdoor(street_visible, true, p)
	elif not inside:
		_set_outdoor(true)
	if not show_all:
		_portals(p, false)
	# Elevators.
	_lift = null
	_lift_floor = -1
	if inside:
		for lf in get_tree().get_nodes_in_group("lift"):
			if lf.player_in_car(p):
				_lift = lf
				break
			var i: int = lf.landing_near(p)
			if i >= 0:
				_lift = lf
				_lift_floor = i
				break
	# The button: a closed door, or calling an elevator.
	if _closed:
		prompt.visible = true
		prompt.disabled = true
		prompt.text = "%s: closed now%s" % [closed_at.name, _hours_note(closed_at)]
	elif _lift and _lift_floor >= 0:
		var here: bool = _lift.at == _lift_floor and _lift.state in ["open", "opening"]
		prompt.visible = not here
		prompt.disabled = false
		prompt.text = "E · Call the elevator" if _lift.target != _lift_floor or _lift.at == _lift_floor else "Elevator coming…"
	else:
		prompt.visible = false
	entry_hint.visible = by_open_door and not inside and not prompt.visible
	lift_bar.visible = _lift != null and _lift_floor < 0
	if lift_bar.visible:
		for i in lift_bar.get_child_count():
			var b: Button = lift_bar.get_child(i)
			b.visible = i < _lift.stops.size()
			b.text = " %s " % _lift_name(i)
			b.modulate = Color(1, 0.85, 0.3) if i == _lift.target else Color.WHITE
	# What this space is built from.
	if inside:
		var room := preload("res://scripts/polish/room_hint.gd").at(streamer, p) # polish
		var txt: String = zone.get("text", "") if labels else room
		if _lift and _lift_floor < 0:
			txt = "Elevator: floor %s. Press 1 to %d.%s" % [_lift_name(_lift.floor_now()), _lift.stops.size(), ("  " + txt) if labels else ""]
		zone_label.text = txt
		zone_label.visible = txt != ""
	else:
		zone_label.visible = false


## The near band also counts from just outside the shell: the capsule stops against the wall a body's width out.
func _grow(poly: PackedVector2Array) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(poly, 0.5)
	return g[0] if not g.is_empty() else poly


func _zone(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, p.z)
	for n in _interiors():
		var zs: Array = n.get_meta("zones", [])
		for i in range(zs.size() - 1, -1, -1):     # rooms are listed after the corridors: they win
			var z: Dictionary = zs[i]
			if p.y >= z.y0 and p.y <= z.y1 and Geometry2D.is_point_in_polygon(q, z.poly):
				return z
	return {}


func _use() -> void:
	if _lift and _lift_floor >= 0:
		_lift.call_to(_lift_floor)


## Pick a floor (0-based) in the elevator the player is standing in.
func ride(i: int) -> void:
	if _lift and _lift_floor < 0 and i < _lift.stops.size():
		_lift.call_to(i)


## Inside or outside (what is drawn, the camera, no bike indoors). Collision is the same either way. Also used by
## test tours that start the player indoors.
func set_inside(into: bool) -> void:
	inside = into
	player.indoor = into
	for n in _interiors():
		n.visible = show_all or ((into or _show) and _near(n, player.global_position))


## Hide or show the outdoor world: streamed outdoor chunks, the ground plane, sun shadows.
## Open zones (near = true): the outdoors is seen through glass, so only the near city is drawn and the sun casts no
## shadows; that keeps the Student Center atrium and the garage decks at 60 fps in Chrome.
func _set_outdoor(on: bool, near := false, at := Vector3.ZERO) -> void:
	near = near and on
	var backdrop: bool = near and streamer.phone
	var backdrop_changed: bool = streamer.mobile_landmark_backdrop != backdrop
	streamer.mobile_landmark_backdrop = backdrop
	if not backdrop_changed and on == outdoor_on and near == outdoor_near and (not near or at.distance_to(_near_at) < 20.0):
		return
	var shadows_were := outdoor_on and not outdoor_near
	if streamer.phone and near != outdoor_near: # polish: restore street detail on exiting the windowed interior.
		window_view_changed.emit(near)
		for id in streamer.loaded:
			if String(id).begins_with("t_"):
				preload("res://scripts/polish/window_detail.gd").update(streamer.loaded[id], near)
	outdoor_on = on
	outdoor_near = near
	_near_at = at
	var draw_distance := 32.0 if streamer.phone else OPEN_ZONE_DRAW # polish: near city remains visible through open sides.
	streamer.set_outdoor(on, draw_distance if near else 0.0, at)
	if ground:
		ground.visible = on
	if sun:
		var shadows_now := on and not near
		if shadows_were and not shadows_now:
			_shadows = sun.shadow_enabled
			sun.shadow_enabled = false
		elif shadows_now and not shadows_were:
			sun.shadow_enabled = _shadows


## Doorways cut through the building shells (look_portal_* in shaders/look.gdshaderinc): the two link ends nearest
## to p while inside with the outdoors drawn, and the street door nearest to p when close to it.
func _portals(p: Vector3, all: bool) -> void:
	var off := Vector3.ZERO
	var il: Dictionary = streamer.manifest.get("innerlink", {})
	var links_on := (inside and outdoor_on or all) and not il.is_empty()
	if links_on:
		var near := []
		for q in il.portals:
			near.append([Vector2(q[0] - p.x, q[1] - p.z).length(), Vector4(q[0], q[1], q[2], q[3])])
		near.sort_custom(func(x, y): return x[0] < y[0])
		var yv := Vector3(il.y, il.ceil, il.half)
		RenderingServer.global_shader_parameter_set("look_portal_a", near[0][1])
		RenderingServer.global_shader_parameter_set("look_portal_b", near[1][1] if near.size() > 1 else near[0][1])
		RenderingServer.global_shader_parameter_set("look_portal_ya", yv)
		RenderingServer.global_shader_parameter_set("look_portal_yb", yv)
	else:
		RenderingServer.global_shader_parameter_set("look_portal_ya", off)
		RenderingServer.global_shader_parameter_set("look_portal_yb", off)
	var best := {}
	var neighboring_fronts := [] # polish: adjacent restaurant windows share the two unused outdoor portals.
	var bd := INF if all else SHOW_NEAR # polish: fixed-camera tours use the nearest loaded door.
	for n in _interiors():
		for e in n.get_meta("entrances", []):
			var at: Vector3 = e.at
			var d := Vector2(at.x - p.x, at.z - p.z).length()
			if d < bd:
				bd = d
				best = e
			if not links_on and outdoor_on and d < SHOW_NEAR and e.has("polish_front"):
				neighboring_fronts.append([d, e])
	if not neighboring_fronts.is_empty():
		preload("res://scripts/polish/entrances.gd").show_neighbors(neighboring_fronts, best)
	if not best.is_empty() and (outdoor_on or all):
		# polish: the baked restaurant wall and glazing fill the wider opening in the exterior shell.
		RenderingServer.global_shader_parameter_set("look_portal_c", best.get("polish_front", best.portal))
		RenderingServer.global_shader_parameter_set("look_portal_yc", best.get("polish_front_y", best.portal_y))
	else:
		RenderingServer.global_shader_parameter_set("look_portal_yc", off)


## Shell pieces (tools/bake_collision.gd) are off while an interior that replaces them is loaded.
func _shells() -> void:
	for id in streamer.loaded:
		if not String(id).begins_with("t_"):
			continue
		var body: Node = streamer.loaded[id].get_node_or_null("Collision")
		if body == null:
			continue
		for cs in body.get_children():
			if not cs.has_meta("interiors"):
				continue
			var off := false
			for w in cs.get_meta("interiors"):
				if streamer.loaded.has(w):
					off = true
					break
			if cs.disabled != off:
				cs.disabled = off


## Door gates: on against the player on the open side of a closed place (ka on the -n side, kb on the +n side).
## Within 0.45 m of the door's plane a gate keeps its state, so it never closes on someone standing in it.
func _doors_tick(p: Vector3) -> void:
	if _gates_dirty:
		_gates_dirty = false
		_gates.clear()
		for n in _interiors():
			_gates.append_array(n.find_children("Gate_*", "StaticBody3D", true, false))
	var cache := {}
	for g in _gates:
		if not is_instance_valid(g):
			_gates_dirty = true
			continue
		var gp: Vector3 = g.get_meta("p")
		if absf(gp.x - p.x) > 40.0 or absf(gp.z - p.z) > 40.0:
			continue
		var s: float = (p - gp).dot(g.get_meta("n"))
		var cs: CollisionShape3D = g.get_node("Shape")
		var block := cs.disabled == false
		if s > 0.45:
			block = not _key_open(String(g.get_meta("ka")), cache)
		elif s < -0.45:
			block = not _key_open(String(g.get_meta("kb")), cache)
		if cs.disabled == block:
			cs.disabled = not block


## Whether the player may go into place key now (walk-in hours, or the card where a CSU page says students' cards
## open it). "" is never locked.
func _key_open(key: String, cache := {}) -> bool:
	if key == "":
		return true
	if cache.has(key):
		return cache[key]
	var h := _hours()
	var ok := true
	if h:
		ok = h.is_open(key, -1.0, h.student_card(key))
	elif key == "berkman":
		ok = _open({"hours": "berkman"})
	cache[key] = ok
	return ok


func _hours() -> Node:
	var m := get_parent()
	return m.features.get("hours") if m != null and "features" in m else null


## Street doors follow data/hours.json (scripts/features/hours.gd); the card only where hours.gd student_card() has
## a CSU page for it (the Innerlink's access points, 6 am-midnight, locked overnight: S1). Without the hours module:
## Berkman Hall's posted building hours (CSU access page), other doors open.
func _open(d: Dictionary) -> bool:
	var h := _hours()
	if h:
		var k := String(d.get("hours", ""))
		return _key_open(k)
	if d.hours != "berkman":
		return true
	var t := Clock.local_dict()
	var m: int = t.hour * 60 + t.minute
	match int(t.weekday):
		0: return m >= 600 and m < 960                # Sun 10 am to 4 pm
		6: return m >= 510 and m < 1050               # Sat 8:30 am to 5:30 pm
		_: return m >= 420 and m < 1320               # Mon to Fri 7 am to 10 pm


## The label of an elevator stop: its name if the bake gave one, else its number.
func _lift_name(i: int) -> String:
	return _lift.names[i] if i < _lift.names.size() and _lift.names[i] != "" else str(i + 1)


func _hours_note(d: Dictionary) -> String:
	var hm := _hours()
	if hm:
		var k := String(d.get("hours", ""))
		var nc: String = hm.next_change(k)
		return "  (%s%s)" % [hm.hours_text(k), ("; " + nc) if nc != "" else ""]
	if d.hours == "berkman":
		return "  (Mon–Fri 7 am–10 pm, Sat 8:30 am–5:30 pm, Sun 10 am–4 pm)"
	var h: int = Clock.local_dict().hour
	if h < 6:
		return "  (Innerlink 6 am–midnight; CSU ID needed now)"
	return "  (Innerlink, open 6 am–midnight)"
