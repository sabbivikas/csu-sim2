extends Node
## The shared people system, plugged into the game (parity step 7: "Shared rig, looks ..." and the character
## editor). Gives the player a body (scripts/people/person.gd) in the saved look, and the C key / open_editor()
## opens the character editor (scripts/people/editor.gd). Other modules make people through it:
##   var av = main.features["avatar"]
##   av.make_person(look)  -> Node3D (person.gd)       av.make_crowd() -> Node3D (crowd_mm.gd)
##   av.look  (the player's look)   av.winter  (dress for winter now)   av.look_changed (signal)
## Test switches (desktop --x / web ?x):
##   --avatar-lineup             twelve varied people in a row in front of the spawn (screenshots)
##   --avatar-anims              the same row playing walk, run, idle, sit, sit_eat, carry_tray, queue_idle, jump, wave ...
##   --avatar-crowd=N            N walkers from crowd_mm.gd round the spawn (cost measurements)
##   --avatar-players=N          N person.gd walkers (the multiplayer case); --avatar-lod=M sets their lod_distance
##   --avatar-editor             open the editor at start
##   --avatar-winter=0|1         force winter clothes off or on

signal look_changed(look: Dictionary)

const Look := preload("res://scripts/people/look.gd")
const Person := preload("res://scripts/people/person.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const Editor := preload("res://scripts/people/editor.gd")

var main: Node
var look: Dictionary
var person: Node3D
var winter := false
var editor: Control
var _player: CharacterBody3D
var _heading := 0.0
var _last_pos := Vector3.ZERO
var _test: Array = []          # [{node or crowd id, path...}] for the test walkers
var _crowd: Node3D
var _winter_check := 0.0


func setup(m: Node) -> void:
	main = m
	var apparel := preload("res://scripts/wardrobe2/stream.gd").new() # wardrobe2
	apparel.game = m
	add_child(apparel)
	var styles := preload("res://scripts/wardrobe/stream.gd").new() # styles
	styles.game = m
	add_child(styles)
	_player = m.player
	look = Look.load_saved()
	winter = _winter_now()
	# The player's body replaces the placeholder capsule from player.gd (see Integration requests).
	for c in _player.get_children():
		if c is MeshInstance3D and c.mesh is CapsuleMesh:
			c.visible = false
	person = Person.new()
	person.name = "Avatar"
	person.set_look(look)
	person.winter = winter
	person.always_near = true
	if main._args.has("phone") or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"):
		Person.max_near = 4
	_player.add_child(person)
	_heading = _player.yaw
	_last_pos = _player.global_position
	var a: Dictionary = m._args
	if a.has("styles-study"): # styles: explicit QA scene only
		var study := preload("res://scripts/wardrobe/crowd_study.gd").new()
		main.add_child(study)
		study.setup(a["styles-study"])
	if a.has("avatar-lineup") or a.has("avatar-anims"):
		_lineup(a.has("avatar-anims"))
	if a.has("avatar-crowd"):
		_spawn_crowd(int(a["avatar-crowd"]))
	if a.has("avatar-players"):
		_spawn_players(int(a["avatar-players"]))
	if a.has("avatar-editor"):
		open_editor.call_deferred()


## A person in a look (person.gd). Add it to the scene yourself; winter is set from the date.
func make_person(l: Dictionary) -> Node3D:
	var p := Person.new()
	p.set_look(l)
	p.winter = winter
	return p


## A crowd (crowd_mm.gd) for many people at once. Add it to the scene yourself.
func make_crowd() -> Node3D:
	var c := CrowdMM.new()
	c.winter = winter
	return c


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_WM_CLOSE_REQUEST:
		Person.release()


func _exit_tree() -> void:
	Person.release()


func open_editor() -> void:
	if editor == null:
		editor = Editor.new()
		editor.ui_scale = main._hud_scale
		main._hud_layer.add_child(editor)
		editor.changed.connect(_on_look)
		editor.done.connect(_on_done)
	_player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	editor.open(look)


func is_editor_open() -> bool:
	return editor != null and editor.visible


func _on_look(l: Dictionary) -> void:
	look = l
	person.set_look(l)
	look_changed.emit(l)


func _on_done(l: Dictionary) -> void:
	_on_look(l)
	Look.save(l)
	_player.frozen = false


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or is_editor_open():
		return
	var hit := k.is_action(&"csu_character") if InputMap.has_action(&"csu_character") else k.physical_keycode == KEY_C
	var f: Dictionary = main.features if main and "features" in main else {}
	var busy: bool = (f.has("ui") and f.ui.has_method("on_title") and f.ui.on_title()) \
		or (f.has("settings") and f.settings.has_method("is_open") and f.settings.is_open())
	if hit and not busy:
		open_editor()
		get_viewport().set_input_as_handled()


func _winter_now() -> bool:
	var a: Dictionary = main._args
	if a.has("avatar-winter"):
		return String(a["avatar-winter"]) == "1"
	var d := Time.get_datetime_dict_from_unix_time(int(Clock.unix() + Clock.utc_offset_h(Clock.unix()) * 3600.0))
	var snow := 0.0
	if main.sky and "weather" in main.sky and main.sky.weather is Dictionary:
		snow = float(main.sky.weather.get("snow_cover", 0.0))
		var feed = main.features.get("weather")
		var temp = feed.current.get("temp_f") if feed and "current" in feed else null # styles: actual weather overrides calendar fallback
		if temp is float or temp is int:
			return snow > 0.3 or temp <= 45 or (temp <= 52 and main.sky.weather.get("rain",0.0) > 0.0)
	return Look.is_winter(d.month, snow)


func _process(dt: float) -> void:
	if person == null:
		return
	_winter_check -= dt
	if _winter_check <= 0.0:
		_winter_check = 5.0
		var w := _winter_now()
		if w != winter:
			winter = w
			person.winter = w
			if _crowd:
				_crowd.winter = w
			for t in _test:
				if t.has("node"):
					t.node.winter = w
	# The player's body: walk / run / idle / jump from how it moves; it turns to face where it is going.
	var pos := _player.global_position
	var v := (pos - _last_pos) / maxf(dt, 1e-4)
	var spd := move_speed(pos - _last_pos, dt)
	_last_pos = pos
	var flat := Vector2(v.x, v.z)
	person.set_speed(spd)
	if not _player.is_on_floor() and absf(v.y) > 0.5 and not _player.frozen:
		person.play("jump", 0.1)
	elif person.anim in ["jump", "idle", "walk", "run"]:
		person.play("run" if spd > 3.0 else ("walk" if spd > 0.15 else "idle"), 0.15)
	if spd > 0.3:
		var want := atan2(-flat.x, -flat.y)
		_heading = lerp_angle(_heading, want, 1.0 - exp(-12.0 * dt))
	person.global_rotation = Vector3(0, _heading, 0)
	person.indoor = main.interiors.inside if main.interiors else false
	_move_test(dt)


## Ground speed of the player's body from one frame's move, 0 for a teleport (tours, elevators, respawns): a jump
## faster than TELEPORT_SPEED or longer than TELEPORT_STEP in one frame. Above the fastest real move (player.gd
## BIKE_SPRINT 11 m/s; on foot SPRINT 6.5) with margin, so a sprint plays the sprint (it used to cut off at 6 m/s,
## below SPRINT, and a sprinting body showed idle).
const TELEPORT_SPEED := 16.0
const TELEPORT_STEP := 1.5


static func move_speed(step: Vector3, dt: float) -> float:
	var d := Vector2(step.x, step.z).length()
	var spd := d / maxf(dt, 1e-4)
	if spd > TELEPORT_SPEED or step.length() > TELEPORT_STEP:
		return 0.0
	return spd


## Another player's ground speed over their snapshot buffer (scripts/features/net.gd: [time, x, y, z, ...], oldest
## first, about a second of them): the steps' ground distance over their time, leaving out teleport steps (faster
## than TELEPORT_SPEED, e.g. a tour or an elevator hop) instead of reading them as a sprint, then capped at 12 m/s.
static func snap_speed(snaps: Array) -> float:
	var dist := 0.0
	var time := 0.0
	for i in range(1, snaps.size()):
		var a: Array = snaps[i - 1]
		var b: Array = snaps[i]
		var dt: float = b[0] - a[0]
		if dt <= 0.0:
			continue
		var step := Vector3(b[1] - a[1], b[2] - a[2], b[3] - a[3])
		if step.length() / dt > TELEPORT_SPEED:
			continue
		dist += Vector2(step.x, step.z).length()
		time += dt
	return minf(dist / time, 12.0) if time > 0.05 else 0.0


# ---- test scenes ----------------------------------------------------------------------------------------------

const LINEUP_SEEDS := [3, 11, 25, 40, 58, 77, 91, 104, 133, 150, 171, 196]
const LINEUP_ANIMS := ["walk", "run", "idle", "sit", "sit_eat", "carry_tray", "queue_idle", "jump", "wave", "phone", "talk", "sit_floor"]


## Twelve people in a row 6 m in front of the spawn, facing the player's camera; seeds picked so the row shows
## every head covering, a range of skin tones, hair, faces and clothes (see docs/parts/avatar.md).
func _lineup(anims: bool) -> void:
	var fwd := Basis(Vector3.UP, _player.yaw) * Vector3(0, 0, -1)
	var right := Basis(Vector3.UP, _player.yaw) * Vector3(1, 0, 0)
	var base: Vector3 = _player.global_position + fwd * 6.0
	var looks := _lineup_looks()
	for i in 12:
		var p := make_person(looks[i])
		p.indoor = main._args.has("inside-at")
		main.add_child(p)
		p.global_position = base + right * ((i - 5.5) * 0.85)
		p.global_rotation.y = _player.yaw + PI      # facing back towards the camera
		if anims:
			p.play(LINEUP_ANIMS[i])
			p.set_speed(1.4 if i == 0 else (5.0 if i == 1 else (1.1 if i == 5 else 0.0)))
		_test.append({"node": p})


func _lineup_looks() -> Array:
	var out := []
	for s in LINEUP_SEEDS:
		out.append(Look.random_look(s))
	# Make sure the row shows each head covering, long, curly, braids and bald, and the full skin range.
	var fix := [
		{"hat": "hijab", "skin": 0x7d5236, "top": "jacket", "bottom": "skirt", "topColor": 0x27406b},
		{"hat": "turban", "skin": 0xa9764f, "facialHair": "beard", "body": "broad", "topColor": 0x006747},
		{"hat": "none", "hair": "long", "skin": 0xf1d3b8, "body": "f", "topColor": 0xf2efe7},
		{"hat": "none", "hair": "curly", "skin": 0x54372a, "topColor": 0xd7a739},
		{"hat": "none", "hair": "braids", "skin": 0x38261f, "body": "f", "topColor": 0x9c2b2b},
		{"hat": "none", "hair": "bald", "skin": 0xe0b48f, "height": "tall", "topColor": 0x70757d},
		{"hat": "cap", "skin": 0x93684d, "hair": "short", "topColor": 0x6a4c8c},
		{"hat": "beanie", "skin": 0xd9ab88, "glasses": "frames", "topColor": 0x7fb1cf},
		{"hat": "none", "hair": "locs", "skin": 0x694332, "lanyard": "yes", "topColor": 0x1e2024},
		{"hat": "none", "hair": "bun", "skin": 0xb28362, "glasses": "shades", "topColor": 0xc7673c},
		{"hat": "none", "hair": "coily", "skin": 0xc99a76, "height": "short", "topColor": 0xe0a3b6},
		{"hat": "none", "hair": "pony", "skin": 0xf5dcc8, "bag": "backpack", "topColor": 0x006747},
	]
	for i in 12:
		for k in fix[i]:
			out[i][k] = fix[i][k]
	return out


func _spawn_crowd(n: int) -> void:
	_crowd = make_crowd()
	main.add_child(_crowd)
	var c: Vector3 = _player.global_position
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in n:
		var a := r.randf() * TAU
		var rad := 8.0 + r.randf() * 110.0
		var p := c + Vector3(cos(a), 0, sin(a)) * rad
		var heading := r.randf() * TAU
		var anim: String = ["walk", "walk", "walk", "idle", "phone", "talk", "carry_tray", "queue_idle"][r.randi() % 8]
		var spd := 1.2 + r.randf() * 0.4 if anim in ["walk", "carry_tray"] else 0.0
		var id: int = _crowd.add(CrowdMM.wardrobe_look(i), Transform3D(Basis(Vector3.UP, heading), p), anim, spd)
		_test.append({"crowd": id, "pos": p, "heading": heading, "speed": spd, "home": p})


func _spawn_players(n: int) -> void:
	var c: Vector3 = _player.global_position
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in n:
		var a := r.randf() * TAU
		var p := make_person(Look.random_look(500 + i))
		if main._args.has("avatar-lod"):
			p.lod_distance = float(main._args["avatar-lod"])
		main.add_child(p)
		p.global_position = c + Vector3(cos(a), 0, sin(a)) * (5.0 + r.randf() * 40.0)
		var heading := r.randf() * TAU
		p.play("walk")
		p.set_speed(1.3)
		_test.append({"node": p, "pos": p.global_position, "heading": heading, "speed": 1.3, "home": p.global_position})


## Test walkers wander: straight on, turning gently, back toward home when 30 m out. Ground height = spawn's.
func _move_test(dt: float) -> void:
	for t in _test:
		if not t.has("speed") or t.speed <= 0.0:
			continue
		var p: Vector3 = t.pos
		if p.distance_to(t.home) > 30.0:
			var to: Vector3 = t.home - p
			t.heading = lerp_angle(t.heading, atan2(-to.x, -to.z), dt * 0.8)
		else:
			t.heading += sin(Time.get_ticks_msec() * 0.0003 + p.x) * dt * 0.2
		p += Basis(Vector3.UP, t.heading) * Vector3(0, 0, -1) * t.speed * dt
		t.pos = p
		var xf := Transform3D(Basis(Vector3.UP, t.heading), p)
		if t.has("crowd"):
			_crowd.set_xform(t.crowd, xf)
		else:
			t.node.global_transform = xf
