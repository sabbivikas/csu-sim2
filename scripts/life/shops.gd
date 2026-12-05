extends Node3D
## Downtown life entry point. Fixed camera tours and players both stream the nearest shop activity.
const Hours := preload("res://scripts/life/shops/hours.gd")
const Lobby := preload("res://scripts/life/shops/lobby.gd")
const People := preload("res://scripts/life/shops/people.gd")
const Catalog := preload("res://scripts/food/catalog.gd")
var main: Node
var venues: Dictionary
var frames := {}
var rooms := {}
var opened := {}
var cast := People.new()
var nearby := []
var _next_scan := 0.0
var _next_pose := 0.0
var _minute := -1
var _civil := {}
var prompt := Button.new()
var balance_label := Label.new()
var _balance_until := 0
var _last_action := {}

func setup(game: Node, life: Node) -> void:
	main = game
	venues = life._read("shops").venues
	for key in venues:
		var row: Dictionary = venues[key]
		frames[key] = Transform3D(Basis(Vector3.UP,deg_to_rad(float(row.yaw))),Vector3(row.at[0],0,row.at[1]))
	prompt.visible = false
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	main._hud_layer.add_child(prompt)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y -= 150*main._hud_scale
	prompt.pressed.connect(_use)
	main._hud_layer.add_child(balance_label)
	balance_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	balance_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	balance_label.position.y -= 196*main._hud_scale
	balance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	balance_label.hide()

func _exit_tree() -> void:
	for control in [prompt,balance_label]:
		if is_instance_valid(control):
			control.queue_free()

func _process(delta: float) -> void:
	if not main or not main.player: return
	_next_scan -= delta
	_next_pose -= delta
	if _next_pose > 0 and _next_scan > 0: return
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var now := Clock.unix()
	var player: Vector3 = main.player.global_position
	if _next_scan <= 0 or floori(now/60) != _minute:
		_next_scan = 0.45
		_minute = floori(now/60)
		_civil = Time.get_datetime_dict_from_unix_time(int(now)+Clock.utc_offset_h(now)*3600)
		_scan(player,camera.global_position,now)
	if _next_pose <= 0:
		_next_pose = 0.08 if not nearby.is_empty() else 0.45
		for key in nearby:
			var row: Dictionary = venues[key]
			var count: int = Hours.visitors(row,_civil) if opened[key] else 0
			var frame: Transform3D = frames[key]
			if rooms.has(key): frame.origin.y = Lobby.FLOOR
			cast.sync(self,key,frame,row,count,now)
		_show_action(action_at(player))

func _scan(player: Vector3, eye: Vector3, now: float) -> void:
	nearby.clear()
	for key in venues:
		var frame: Transform3D = frames[key]
		var row: Dictionary = venues[key]
		var near := minf(eye.distance_squared_to(frame.origin),player.distance_squared_to(frame.origin)) < 54*54
		if near and row.has("chunk"):
			near = main.streamer.loaded.has(row.chunk)
		if not near:
			if cast.ids.has(key): cast.sync(self,key,frame,row,0,now)
			if rooms.has(key):
				rooms[key].queue_free()
				rooms.erase(key)
			continue
		nearby.append(key)
		var on := Hours.open(row,_civil,int(now))
		var changed: bool = opened.get(key) != on
		opened[key] = on
		if row.kind in ["bank","office","shop"]:
			if not rooms.has(key):
				var room := Lobby.new()
				room.transform = frame
				room.position.y = Lobby.FLOOR
				add_child(room)
				room.build(row)
				rooms[key] = room
				changed = true
			if changed: rooms[key].light(on)

func action_at(p: Vector3) -> Dictionary:
	var best := {}
	var distance := 2.25
	for key in rooms:
		var row: Dictionary = venues[key]
		var local: Vector3 = frames[key].affine_inverse()*p
		var spots := {"enter":Vector3(0,0,-1.65),"exit":Vector3(0,Lobby.FLOOR+0.09,4.15)}
		if row.get("atm") == "lobby" and opened[key]: spots["atm"] = Vector3(3.65,Lobby.FLOOR+0.09,6.35)
		if row.get("atm") == "walk_up": spots["atm"] = Vector3(2.1,0,-1.65)
		for action in spots:
			var gap := local.distance_to(spots[action])
			if gap < distance:
				distance = gap
				best = {"id":key,"action":"closed" if action=="enter" and not opened[key] else action}
	return best

func _show_action(action: Dictionary) -> void:
	if action != _last_action:
		balance_label.hide()
		_last_action = action
	if Time.get_ticks_msec() > _balance_until: balance_label.hide()
	prompt.visible = not action.is_empty()
	if action.is_empty(): return
	var title := str(venues[action.id].name)
	var words := {"enter":"Enter "+title,"exit":"Return to street","atm":"View game balance","closed":title+" · closed"}
	prompt.text = words[action.action] + ("  [U]" if action.action!="closed" else "")
	prompt.disabled = action.action == "closed"

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_U and prompt.is_visible_in_tree() and not prompt.disabled and not main.player.frozen:
		get_viewport().set_input_as_handled()
		_use()

func _use() -> void:
	if main.player.frozen: return
	var action := action_at(main.player.global_position)
	if action.is_empty(): return
	var key: String = action.id
	var now := Clock.unix()
	var date := Time.get_datetime_dict_from_unix_time(int(now)+Clock.utc_offset_h(now)*3600)
	var on := Hours.open(venues[key],date,int(now))
	match action.action:
		"enter","exit":
			if action.action=="enter" and not on: return
			var entering: bool = action.action=="enter"
			main.player.global_position = frames[key]*Vector3(0,Lobby.FLOOR+0.18 if entering else 0.18,4.65 if entering else -2.3)
			main.player.velocity = Vector3.ZERO
			main.player.yaw = deg_to_rad(float(venues[key].yaw)) + (PI if entering else 0.0)
			_show_action(action_at(main.player.global_position))
		"atm":
			if not on and venues[key].get("atm")!="walk_up": return
			var economy = main.features.get("economy")
			balance_label.text = "Game balance unavailable"
			if economy and economy.me().has("money"):
				balance_label.text = "Game balance  " + Catalog.dollars(economy.money())
			balance_label.show()
			_balance_until = Time.get_ticks_msec()+4500

## Read-only integration with the offline QA inspector. Wallet values stay in the player's HUD.
func stats() -> Dictionary:
	var presence := {}
	for key in nearby:
		presence[key] = {"open": opened.get(key,false), "people": cast.ids.get(key,[]).size()}
	var state := {"venues":presence,"action":_last_action}
	if "square" in nearby:
		var square := {}
		for key in ["tree","rink","lights","fountain"]:
			var chunk: Node3D = main.streamer.loaded.get("dt_lm_se_square_" + key)
			var mesh_name := "Flat" if key == "fountain" else "Props"
			var props := chunk.get_node_or_null(mesh_name) as MeshInstance3D if chunk else null
			square[key] = props != null and props.mesh != null and props.mesh.get_surface_count() > 0 and props.is_visible_in_tree()
		var street = main.features.downtown.part.street_crowd
		square.skaters = street.skaters.n if street and street.skaters else 0
		var game: Dictionary = get_parent().game_at("rocket",int(Clock.unix()))
		square.game = game.get("id","") if not game.is_empty() and int(game.start) <= Clock.unix() else ""
		state.square = square
	return state
