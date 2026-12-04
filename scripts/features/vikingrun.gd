extends Node
## The Viking Run (port of the three.js game's src/run.js and its chip in main.js, part "ui", 3 Dec 2026): touch five
## campus landmarks, in any order, as fast as you can. A pillar of light marks each one still to do, and the minimap
## shows them (on its rim when off the map). Best times are kept per style, as in the old game: "on foot", or
## "anything goes" if any module reported help (a feature with run_assist() -> true, e.g. a bike or an Extras toy,
## once those exist). Saved under the old key csu.run ({"foot": s, "any": s}; desktop user://csu.run.json).
##
## Start: the Viking Run key (G) or click the chip under the minimap. Give up: hold the key, or click the chip twice.
## Beacons stand on open ground just outside each building (run.js rule: walk out from the footprint's centre on
## the given side, then 7 m more); placed by rule, not surveyed.
## API: begin(), give_up(), active, time, best, markers() -> Array[Vector2], state() -> Dictionary.

const C := preload("res://scripts/ui/common.gd")
const MapData := preload("res://scripts/ui/map_data.gd")
const KEY := "csu.run"
# name, building (matched by OSM name), side its beacon is on (x, z); run.js STOPS
const STOPS := [
	["Rhodes Tower", "Schwartz Library", Vector2(0, 1)],        # the plaza south of the tower
	["Student Center", "Student Center", Vector2(0, 1)],
	["Fenn Tower", "Fenn Tower", Vector2(0, 1)],
	["Wolstein Center", "Wolstein Center", Vector2(0, -1)],
	["Mather Mansion", "Mather Mansion", Vector2(0, 1)],
]
const REACH := 4.5              # metres from a beacon that counts as touching it

var main: Node
var active := false
var time := 0.0
var assisted := false
var best := {}
var stops: Array = []           # {name, at: Vector2, node: Node3D, done}
var _group: Node3D
var _pillar_mat: StandardMaterial3D
var _chip: PanelContainer
var _rows: VBoxContainer
var _time_label: Label
var _pulse := 0.0
var _hold := 0.0
var _armed := -100.0
var _drawn := ""


func setup(m: Node) -> void:
	main = m
	var saved = C.load_json(KEY)
	if typeof(saved) == TYPE_DICTIONARY:
		for k in ["foot", "any"]:
			if saved.has(k) and (typeof(saved[k]) == TYPE_FLOAT or typeof(saved[k]) == TYPE_INT):
				best[k] = float(saved[k])
	var s: float = main._hud_scale
	_chip = PanelContainer.new()
	_chip.name = "VikingRun"
	_chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_chip.custom_minimum_size.x = 228 * s
	_chip.gui_input.connect(_on_chip)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", int(1 * s))
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_child(_rows)
	C.add_to_column(main, _chip, 3)
	_draw_chip()
	if main._args.has("run"):          # tests and screenshots: start the run once play begins
		set_meta("start_when_ready", true)


func _place_stops() -> void:
	if not stops.is_empty():
		return
	var md = MapData.get_shared()
	_group = Node3D.new()
	_group.name = "VikingRunBeacons"
	main.add_child(_group)
	_pillar_mat = StandardMaterial3D.new()
	_pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pillar_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_pillar_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pillar_mat.disable_fog = true
	_pillar_mat.albedo_color = Color(C.ACCENT, 0.3)
	var ring_mat: StandardMaterial3D = _pillar_mat.duplicate()
	ring_mat.albedo_color = Color(Color("#9df0cf"), 0.8)
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.1
	pillar.bottom_radius = 1.1
	pillar.height = 70.0
	pillar.radial_segments = 18
	pillar.rings = 1
	pillar.cap_top = false
	pillar.cap_bottom = false
	var ring := TorusMesh.new()
	ring.inner_radius = REACH - 0.35
	ring.outer_radius = REACH
	ring.rings = 40
	ring.ring_segments = 4
	for st in STOPS:
		var bi: int = md.find_building(st[1])
		if bi < 0:
			push_warning("Viking Run: no building called %s" % st[1])
			continue
		var b: Array = md.buildings[bi]
		var c: Vector2 = b[3].get_center()
		var spot := Vector2.INF
		for dir in [st[2], Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]:
			var r := 0.0
			while r < 200.0 and md.building_at(c.x + dir.x * r, c.y + dir.y * r) >= 0:
				r += 2.0
			var p: Vector2 = c + dir * (r + 7.0)
			if md.building_at(p.x, p.y) < 0:
				spot = p
				break
		if spot == Vector2.INF:
			continue
		var n := Node3D.new()
		n.position = Vector3(spot.x, 0, spot.y)
		var pm := MeshInstance3D.new()
		pm.mesh = pillar
		pm.material_override = _pillar_mat
		pm.position.y = 35.0
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(pm)
		var rm := MeshInstance3D.new()
		rm.mesh = ring
		rm.material_override = ring_mat
		rm.scale = Vector3(1, 0.06, 1)
		rm.position.y = 0.12
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(rm)
		n.visible = false
		_group.add_child(n)
		stops.append({"name": st[0], "at": spot, "node": n, "done": false})
	print("ui vikingrun: %d beacons %s" % [stops.size(), str(stops.map(func(x): return [x.name, x.at.round()]))])


func begin() -> void:
	_place_stops()
	if active or stops.is_empty():
		return
	active = true
	time = 0.0
	assisted = false
	for s in stops:
		s.done = false
		s.node.visible = true
	_draw_chip()


func give_up() -> void:
	if active:
		_stop()


func _stop() -> void:
	active = false
	for s in stops:
		s.node.visible = false
	_draw_chip()


## Beacons still to reach (world x, z), for the minimap and the full map.
func markers() -> Array:
	var out := []
	if active:
		for s in stops:
			if not s.done:
				out.append(s.at)
	return out


func state() -> Dictionary:
	return {"active": active, "time": time, "assisted": assisted, "best": best,
		"stops": stops.map(func(s): return {"name": s.name, "done": s.done})}


func _on_chip(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	_chip.accept_event()
	if not active:
		begin()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _armed < 2.5:           # a second tap confirms
		give_up()
	else:
		_armed = now


func _unhandled_input(e: InputEvent) -> void:
	if main == null or main._playable_ms < 0 or C.held(main):
		return
	if e is InputEventKey and e.pressed and not e.echo and _is_run_key(e) and not active:
		begin()
		get_viewport().set_input_as_handled()


func _is_run_key(e: InputEvent) -> bool:
	if InputMap.has_action(&"csu_run"):
		return e.is_action(&"csu_run")
	return e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_G


func _process(dt: float) -> void:
	if main == null:
		return
	var ui = main.features.get("ui")
	_chip.visible = not (ui and ui.has_method("on_title") and ui.on_title())
	if has_meta("start_when_ready") and main._playable_ms >= 0:
		remove_meta("start_when_ready")
		begin()
	if not active:
		return
	time += dt
	_pulse += dt
	_pillar_mat.albedo_color.a = 0.24 + 0.1 * sin(_pulse * 3.0)
	for f in main.features.values():
		if f.has_method("run_assist") and f.run_assist():
			assisted = true
	var held := Input.is_action_pressed(&"csu_run") if InputMap.has_action(&"csu_run") else Input.is_physical_key_pressed(KEY_G)
	_hold = _hold + dt if held else 0.0
	if _hold > 1.0 and time > 1.2:
		_hold = 0.0
		give_up()
		return
	var p: Vector3 = main.player.global_position
	var left := 0
	var changed := false
	for s in stops:
		if s.done:
			continue
		if Vector2(p.x, p.z).distance_to(s.at) < REACH and p.y < 3.0:
			s.done = true
			s.node.visible = false
			changed = true
		else:
			left += 1
	if left == 0:
		var style := "any" if assisted else "foot"
		var record: bool = not best.has(style) or time < best[style]
		if record:
			best[style] = snappedf(time, 0.1)
			C.save_json(KEY, best)
		var text := "Viking Run · %s %s%s" % [C.clock(time), "on foot" if style == "foot" else "anything goes", " · new best" if record else ""]
		print("ui vikingrun: finished %s" % text)
		_stop()
		if ui and ui.has_method("show_banner"):
			ui.show_banner(text, 6.0, 6.5)
		return
	if changed:
		_draw_chip()
	if _time_label:
		_time_label.text = "Viking Run  " + C.clock(time)


func _key_name() -> String:
	var st = main.features.get("settings")
	return st.key_label("run") if st else "G"


func _draw_chip() -> void:
	for c in _rows.get_children():
		c.queue_free()
	_time_label = null
	var phone := C.is_phone(main)
	var row := Callable(self, "_row")
	if not active:
		row.call("Viking Run", false, 15.0)
		row.call("Tap to start" if phone else "%s to start · touch five landmarks" % _key_name(), true, 13.0)
		var times := []
		if best.has("foot"):
			times.append("on foot " + C.clock(best.foot))
		if best.has("any"):
			times.append("anything goes " + C.clock(best.any))
		if not times.is_empty():
			row.call("Best: " + " · ".join(times), true, 13.0)
		return
	_time_label = row.call("Viking Run  " + C.clock(time), false, 15.0)
	for st in stops:
		row.call(("✓ " if st.done else "○ ") + st.name, st.done, 13.0)
	row.call("Tap twice to give up" if phone else "Hold %s to give up" % _key_name(), true, 13.0)


func _row(text: String, dim: bool, size: float) -> Label:
	var l := C.label(text, size * main._hud_scale, C.DIM if dim else C.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(l)
	return l
