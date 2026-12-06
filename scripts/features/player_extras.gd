extends Node
## The player's body, prompt, touch controls and settings (parity step 11, "Player" rows; docs/parts/player.md).
## scripts/player.gd moves the player; this module:
##   - drives the body (scripts/people/person.gd, made by avatar.gd in the saved look, or here if avatar is off):
##     idle / walk / run / jump / sit from the motion, and the poses the rig has no animation for (riding,
##     hanging, crouching for a charge jump, gliding, leaning off a wall: scripts/player/body.gd); hides it in
##     first person or when the camera is pressed against the head;
##   - shows the prompt (desktop: "E · Ride", "B · Call bike", "Space · Climb up" ...);
##   - on touch screens (and ?phone / ?touch) adds scripts/player/touch.gd: stick, Jump, Run, Use, View
##     (+ Swing, Charge with their Extras);
##   - reads main.features["settings"] if present (key bindings, the Extras toggles; old csu.settings names).
## Test switches (desktop --x, web ?x):
##   --extras=all | doubleJump,glider,swing,wallRun,ledgeGrab,chargeJump   turn Extras on (settings off by default)
##   --player-view=first | left       start in first person, or over the left shoulder
##   --player-ride                    start on the bike
##   --player-sit=sit | sit_floor     start seated
##   --touch                          touch controls on a desktop (mouse clicks act as touches)

const Body := preload("res://scripts/player/body.gd")
const Touch := preload("res://scripts/player/touch.gd")
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")

## Web key codes (old settings) -> Godot keys, for the ones OS.find_keycode_from_string does not know.
const WEB_KEYS := {"ShiftLeft": KEY_SHIFT, "ShiftRight": KEY_SHIFT, "ControlLeft": KEY_CTRL, "ControlRight": KEY_CTRL,
	"AltLeft": KEY_ALT, "AltRight": KEY_ALT, "Space": KEY_SPACE, "Enter": KEY_ENTER, "Tab": KEY_TAB,
	"ArrowUp": KEY_UP, "ArrowDown": KEY_DOWN, "ArrowLeft": KEY_LEFT, "ArrowRight": KEY_RIGHT, "Backquote": KEY_QUOTELEFT,
	"Slash": KEY_SLASH, "Comma": KEY_COMMA, "Period": KEY_PERIOD, "Semicolon": KEY_SEMICOLON, "Quote": KEY_APOSTROPHE,
	"Minus": KEY_MINUS, "Equal": KEY_EQUAL, "BracketLeft": KEY_BRACKETLEFT, "BracketRight": KEY_BRACKETRIGHT,
	"Backslash": KEY_BACKSLASH, "Backspace": KEY_BACKSPACE}

var main: Node
var player: CharacterBody3D
var person: Node3D
var body := Body.new()
var touch: Control
var prompt_label: Label
var _avatar: Node
var _settings: Node
var _winter_t := 0.0
var _settings_t := 0.0
var _lean := 0.0
var _hud_t := 0
var _arg_extras := ""
var _settings_signal := false


func setup(m: Node) -> void:
	main = m
	player = m.player
	_avatar = m.features.get("avatar")
	if _avatar and _avatar.get("person"):
		person = _avatar.person
		_avatar.set_process(false)            # this module drives the player's body (see Integration requests)
	else:
		person = Person.new()
		person.name = "Avatar"
		person.always_near = true
		person.set_look(Look.load_saved())
		player.add_child(person)
	bind_body()
	var a: Dictionary = m._args
	_arg_extras = String(a.get("extras", ""))
	_settings = m.features.get("settings")
	if _settings:
		for sig in ["changed", "settings_changed"]:
			if _settings.has_signal(sig):
				_settings.connect(sig, func(_v = null): _apply_settings())
				_settings_signal = true
	_apply_settings()
	if a.has("player-view"):
		if a["player-view"] == "first":
			player.first_person = true
		elif a["player-view"] == "left":
			player.shoulder = -1.0
	if a.has("player-ride"):
		player.riding = true
		player.bike_pos = player.global_position
	if a.has("player-sit"):
		player.seat(Transform3D(Basis(Vector3.UP, player.yaw), player.global_position), String(a["player-sit"]) if a["player-sit"] != "" else "sit")
	var scale: float = m._hud_scale
	prompt_label = Label.new()
	prompt_label.name = "PlayerPrompt"
	prompt_label.add_theme_font_size_override("font_size", int(16 * scale))
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	prompt_label.add_theme_constant_override("outline_size", 5)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.size.x = 400 * scale
	prompt_label.position = Vector2(-200 * scale, -64 * scale) + prompt_label.position
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	m._hud_layer.add_child(prompt_label)
	if _wants_touch(a):
		if a.has("touch"):
			Input.emulate_touch_from_mouse = true
		touch = Touch.new()
		touch.player = player
		touch.hud_layer = m._hud_layer
		touch.use_cb = use
		touch.emote_cb = _touch_emote
		touch.show_swing = player.extras.swing
		touch.show_charge = player.extras.chargeJump
		m._hud_layer.add_child(touch)
		player.touch_ui = true
		prompt_label.visible = false


func bind_body() -> void:
	person.posed.connect(func(dt: float): body.apply(person, player, dt))


func _wants_touch(a: Dictionary) -> bool:
	if a.has("touch") or a.has("phone") or main._is_phone():
		return true
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))
	return false


## The Use button and E: a door or elevator first (interiors.gd), then the bike.
func use() -> void:
	var it: Node = main.interiors
	if it and it.prompt.visible and not it.prompt.disabled:
		it._use()
	else:
		player.use_or_call()


# ---- settings ---------------------------------------------------------------------------------------------------

func _settings_values() -> Dictionary:
	if _settings == null:
		return {}
	if _settings.has_method("values"):
		return _settings.values()
	var v = _settings.get("values")
	return v if v is Dictionary else {}


func _apply_settings() -> void:
	var v := _settings_values()
	var keys = v.get("keys")
	if keys is Dictionary:
		for action in keys:
			if player.DEFAULT_KEYS.has(action):
				var kc := keycode(keys[action])
				if kc != 0:
					player.keys[action] = kc
	for e in player.EXTRAS:
		if v.has(e):
			player.extras[e] = bool(v[e])
	if _arg_extras != "":
		for e in player.EXTRAS:
			if _arg_extras == "all" or e in _arg_extras.split(","):
				player.extras[e] = true
	if touch:
		touch.show_swing = player.extras.swing
		touch.show_charge = player.extras.chargeJump
		touch.refresh()


## A key from the settings: a Godot keycode, or a web code as the old game saved them ("KeyW", "ShiftLeft").
static func keycode(v) -> int:
	if v is int or v is float:
		return int(v)
	var s := String(v)
	if WEB_KEYS.has(s):
		return WEB_KEYS[s]
	if s.begins_with("Key") or s.begins_with("Digit"):
		s = s.trim_prefix("Key").trim_prefix("Digit")
	return OS.find_keycode_from_string(s)


# ---- every frame ------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if person == null or not is_instance_valid(person):
		return
	_avatar_chores(dt)
	if _settings == null:
		_settings = main.features.get("settings")
	_settings_t -= dt
	if _settings and not _settings_signal and _settings_t <= 0.0:     # a settings module without a signal: poll
		_settings_t = 2.0
		_apply_settings()
	# Speed over the ground, measured (a player pushing against a wall does not walk on the spot).
	var spd: float = player.ground_speed
	person.position = player.render_offset()
	var anim := "idle"
	if player.sit_anim != "":
		anim = player.sit_anim
		spd = 0.0
	elif player.riding or player.toy in ["hang", "climb", "swing"]:
		spd = 0.0
	elif not player.is_on_floor() and player.toy != "wallrun" and not player.frozen:
		anim = "jump"
	else:
		anim = "run" if spd > 4.0 else ("walk" if spd > 0.15 else "idle")
	if main.features.has("food") and main.features.food.economy != null: # codex/food: keep movement and seated poses while holding a meal.
		anim = main.features.food.pose(anim)
	if player.phone_raised and anim in ["idle","walk","run"]:
		anim = "phone"
	if player.phone_raised and anim in ["sit","sit_read","sit_talk","sit_write"]:
		anim = "sit_phone"
	person.set_speed(spd)
	if anim != person.anim:
		person.play(anim, 0.12 if anim == "jump" else 0.2)
	# Lean away from the wall on a wall run (old: 0.3 rad).
	var want_lean := 0.0
	if player.toy == "wallrun":
		var right := Basis(Vector3.UP, player.heading) * Vector3.RIGHT
		want_lean = -signf(player._wr_n.dot(right)) * 0.3
	_lean += (want_lean - _lean) * minf(1.0, dt * 10.0)
	person.rotation = Vector3(0, player.heading, _lean)
	person.visible = not player.cam_hides_body
	person.indoor = main.interiors.inside if main.interiors else false
	_hud_t += 1
	if _hud_t % 6 == 0:
		_update_prompt()


func _update_prompt() -> void:
	var it: Node = main.interiors
	var interior_prompt: bool = it != null and it.prompt.visible
	var pr: Array = player.prompt()
	if touch:
		var t: String = pr[1]
		if interior_prompt and not it.prompt.disabled:
			t = "Use"
		touch.set_use_text(t if t != "" else "·")
		# polish: keep modal and map touches with their own controls.
		touch.visible = not player.frozen and main.get_meta("ui_modals_open", []).is_empty() and not (_avatar and _avatar.has_method("is_editor_open") and _avatar.is_editor_open())
		return
	var text := ""
	if pr[1] != "" and not interior_prompt:
		text = "%s · %s" % [OS.get_keycode_string(player.keys.get(pr[0], 0)), pr[1]]
	prompt_label.text = text
	prompt_label.visible = text != "" and not main._args.has("cam")


## What avatar.gd's _process did for the player's body (winter clothes by the date) and its test walkers,
## now that this module drives the body.
func _avatar_chores(dt: float) -> void:
	if _avatar == null:
		return
	if not _avatar._test.is_empty():
		_avatar._move_test(dt)
	_winter_t -= dt
	if _winter_t > 0.0:
		return
	_winter_t = 5.0
	var w: bool = _avatar._winter_now()
	if w != _avatar.winter:
		_avatar.winter = w
		person.winter = w
		if _avatar._crowd:
			_avatar._crowd.winter = w
		for t in _avatar._test:
			if t.has("node"):
				t.node.winter = w


# --- emotes (overnight build, anim agent's request): X waves, F cycles the three dances; others see them ------------
var _dance := 0

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or player == null or player.frozen or person == null or not person.has_method("emote_local"):
		return
	if k.physical_keycode == KEY_X:
		person.emote_local("wave")
	elif k.physical_keycode == KEY_F:
		_dance = _dance % 3 + 1
		person.emote_local("dance%d" % _dance)
	else:
		return
	get_viewport().set_input_as_handled()


var _touch_emote_i := 0

func _touch_emote() -> void:          # the touch Emote button: wave, dance 1, 2, 3, wave...
	if person == null or not person.has_method("emote_local") or player.frozen:
		return
	person.emote_local(["wave", "dance1", "dance2", "dance3"][_touch_emote_i % 4])
	_touch_emote_i += 1
