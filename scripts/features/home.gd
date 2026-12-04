extends Node
## Home: 1900 Euclid Lofts and apartment 301 (the three.js game's src/lofts.js, played the same way).
## The building is baked by tools/interiors/lofts.gd (chunk in_LOFTS_1900: lobby, stair, elevator, corridors, 301);
## you walk in through the street door like any other interior (scripts/world/interiors.gd). This module adds what
## moves: the eight-floor elevator's buttons, door 301 swinging open, locked doors, the seven roommates, the sofa and
## the TV.
##
## Roommates (owner's spec: seven men from South India, the creator's own flatmates; generic people, nobody real):
## varied looks from scripts/people (builds, heights, faces, hair, skin tones, facial hair, glasses, clothes). They
## watch TV, cook and chat in the kitchen, nap, wander, and sleep 11:30 pm to 7 am (two night owls stay up until
## 1 am, as in lofts.js). Lights stay on (the kit shader has no dimmer yet: integration request in docs/parts/home.md).
##
## TV (sit on the sofa: E): three campus cams (SubViewport cameras at the old game's spots: Rhodes Tower, Euclid
## Avenue, Krenzler Field), the weather channel (drawn here from main.features["weather"]), then the live channels in
## data/tv.json: on the web, the broadcaster's own YouTube player laid over the TV screen's rectangle on the page
## (JavaScriptBridge; owner approved 2 Dec 2026) and removed when you stand up; on the desktop a card saying the live
## channels are on the web version. Keys while seated: Left/Right or [ ] change channel, M sound, E or W/A/S/D/Space
## stand up.
##
## Arguments (desktop --x, web ?x): home-sit (sit on the sofa at start, for screenshots), home-channel=N,
## home-hour=H (roommates' clock, e.g. 23.9), home-at=lobby|corridor|apt|sofa|bed1|bed2|kitchen|window|lift
## (start there; tests).

const Look := preload("res://scripts/people/look.gd")
const C := preload("res://scripts/ui/common.gd")
const Person := preload("res://scripts/people/person.gd")
const ID := "in_LOFTS_1900"
const HOME_KEY := "csu.home"
const HOME_FILE := "user://csu.home"
const NEAR := 70.0

var main: Node
var root: Node3D
var F: Transform3D
var H := 3.7875
var Y3 := 7.575
var meta: Dictionary
var lift: Node3D
var door301: Node3D
var screen: MeshInstance3D
var _screen_mat: StandardMaterial3D
var _active := false
var _t := 0.0

# UI
var prompt: Button
var lift_bar: HBoxContainer
var lift_label: Label
var tv_bar: HBoxContainer
var ch_label: Label
var b_sound: Button
var toast: Label
var _toast_t := 0.0
var _prompt_kind := ""
var _locked_t := 0.0

# The TV
var channels: Array = []
var channel := 0
var seated := false
var sound_on := false
var _sofa_cam: Camera3D
var _cam_vp: SubViewport
var _cam: Camera3D
var _wx_vp: SubViewport
var _wx_labels: Array = []
var _card_vp: SubViewport
var _card_labels: Array = []
var _tv_t := 0.0
var _glow_t := 0.0
var _iframe := false
var _was_frozen := false

# Roommates
var mates: Array = []
var _mates_node: Node3D
var _rng := RandomNumberGenerator.new()
var _laugh := 0.0
var _next_laugh := 5.0
var _hour_override := -1.0
var _visited := false
var _in_apt := false
var _home_at := ""

# Roommates' walking graph and spots (lofts.js NODES / EDGES / SPOTS, building frame u, v).
const NODES := {"W1": Vector2(-24.4, 3.35), "W2": Vector2(-24.4, 7.35), "E1": Vector2(-21.1, 3.35), "E2": Vector2(-21.1, 7.35),
	"K": Vector2(-21.3, 10.7), "K2": Vector2(-18.9, 10.65), "I1": Vector2(-26.2, 3.35), "I2": Vector2(-26.2, 7.35)}
const EDGES := {"W1": ["W2", "E1", "I1"], "W2": ["W1", "E2", "K", "I2"], "E1": ["W1"], "E2": ["W2", "K"], "K": ["E2", "W2", "K2"],
	"K2": ["K"], "I1": ["W1"], "I2": ["W2"]}
var SPOTS := {
	"tv": [{"at": Vector2(-21.95, 4.45), "node": "E1", "face": Vector2(1, 0), "sit": 1}, {"at": Vector2(-21.95, 5.95), "node": "E2", "face": Vector2(1, 0), "sit": 1},
		{"at": Vector2(-20.6, 2.75), "node": "E1", "face": Vector2(0.95, 0.3), "sit": 1}, {"at": Vector2(-20.95, 7.25), "node": "E2", "face": Vector2(0.95, -0.3), "sit": 2}],
	"kitchen": [{"at": Vector2(-18.75, 9.3), "node": "K2", "face": Vector2(1, 0)}, {"at": Vector2(-19.5, 10.85), "node": "K", "face": Vector2(0, 1)},
		{"at": Vector2(-21.25, 9.3), "node": "K", "face": Vector2(1, 0)}],
	"wander": [{"at": Vector2(-23.5, 1.4), "node": "W1", "face": Vector2(0, -1)}, {"at": Vector2(-19.2, 2.4), "node": "E1", "face": Vector2(0.3, -1)},
		{"at": Vector2(-23.2, 9.6), "node": "W2", "face": Vector2(1, 0)}],
}
# The seven roommates' looks: varied builds, heights, faces, hair, skin tones (the South Indian range of the shared
# palette), facial hair, glasses and everyday indoor clothes. No costume, nothing modelled on anyone.
const LOOKS := [
	{"body": "m", "height": "medium", "face": "oval", "skin": 0xa9764f, "hair": "short", "hairColor": 0x0e0d0f, "facialHair": "moustache", "glasses": "none", "top": "tee", "topColor": 0x27406b, "bottom": "trousers", "pants": 0x6b6f76, "shoes": "sneakers", "shoeColor": 0xe9e6de, "eyes": 0, "features": 2},
	{"body": "slim", "height": "tall", "face": "narrow", "skin": 0x7d5236, "hair": "wavy", "hairColor": 0x241c18, "facialHair": "none", "glasses": "frames", "top": "hoodie", "topColor": 0x70757d, "bottom": "trousers", "pants": 0x1c1d21, "shoes": "sneakers", "shoeColor": 0x1c1d21, "eyes": 1, "features": 5},
	{"body": "broad", "height": "medium", "face": "round", "skin": 0x93684d, "hair": "fade", "hairColor": 0x0e0d0f, "facialHair": "beard", "glasses": "none", "top": "tee", "topColor": 0x9c2b2b, "bottom": "shorts", "pants": 0x2c3646, "shoes": "sneakers", "shoeColor": 0x27406b, "eyes": 0, "features": 1},
	{"body": "m", "height": "short", "face": "square", "skin": 0x694332, "hair": "short", "hairColor": 0x241c18, "facialHair": "stubble", "glasses": "none", "top": "tee", "topColor": 0xf2efe7, "bottom": "trousers", "pants": 0x7a6a52, "shoes": "sneakers", "shoeColor": 0x7a4a2c, "eyes": 2, "features": 6},
	{"body": "slim", "height": "medium", "face": "angular", "skin": 0xb28362, "hair": "curly", "hairColor": 0x0e0d0f, "facialHair": "none", "glasses": "frames", "top": "jacket", "topColor": 0x7fb1cf, "bottom": "trousers", "pants": 0x2c3646, "shoes": "hightops", "shoeColor": 0x9c2b2b, "eyes": 1, "features": 3},
	{"body": "m", "height": "tall", "face": "heart", "skin": 0x54372a, "hair": "buzz", "hairColor": 0x0e0d0f, "facialHair": "goatee", "glasses": "none", "top": "tee", "topColor": 0xd7a739, "bottom": "shorts", "pants": 0x3d4f3a, "shoes": "sneakers", "shoeColor": 0xe9e6de, "eyes": 0, "features": 7},
	{"body": "broad", "height": "medium", "face": "oval", "skin": 0x7d5236, "hair": "wavy", "hairColor": 0x0e0d0f, "facialHair": "moustache", "glasses": "none", "top": "hoodie", "topColor": 0x6a4c8c, "bottom": "trousers", "pants": 0x6b6f76, "shoes": "sneakers", "shoeColor": 0x1c1d21, "eyes": 3, "features": 4},
]


func setup(m: Node) -> void:
	main = m
	_rng.seed = 301
	var a: Dictionary = main._args
	if a.has("home-hour"):
		_hour_override = float(a["home-hour"])
	_home_at = String(a.get("home-at", ""))
	if a.has("home-sit") and _home_at == "":
		_home_at = "sofa"
	_build_ui()
	_load_channels()
	_visited = load_visited()
	main.streamer.chunk_loaded.connect(_on_chunk)
	if main.streamer.loaded.has(ID):
		_on_chunk(ID)


# --- the building --------------------------------------------------------------------------------------------------

func _on_chunk(id: String) -> void:
	if id != ID:
		return
	root = main.streamer.loaded.get(ID)
	if root == null:
		return
	meta = root.get_meta("lofts", {})
	F = meta.get("frame", Transform3D())
	H = float(meta.get("H", H))
	Y3 = float(meta.get("Y3", Y3))
	lift = root.get_node_or_null("LoftsLift")
	door301 = root.get_node_or_null("Door301")
	screen = root.get_node_or_null("TVScreen")
	if screen:
		_screen_mat = StandardMaterial3D.new()
		_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_screen_mat.albedo_color = Color(0.04, 0.05, 0.08)
		screen.material_override = _screen_mat
	if mates.is_empty():
		_make_mates()
	if _home_at != "":
		_start_at.call_deferred(_home_at)


## Building frame (u, y, v) -> world.
func W(u: float, y: float, v: float) -> Vector3:
	return F * Vector3(u, y, v)


## World -> building frame (u, v) and y.
func L(p: Vector3) -> Vector3:
	return F.affine_inverse() * p


## World yaw for a body facing building direction (du, dv) (people and the player face -Z).
func yaw_of(du: float, dv: float) -> float:
	var d := F.basis * Vector3(du, 0, dv)
	return atan2(-d.x, -d.z)


const PLACES := {"lobby": Vector3(0, 0.05, 5.0), "lift": Vector3(3.0, 0.05, 7.3), "corridor": Vector3(-12, 2.0, 13), "door301": Vector3(-21.5, 2.0, 13),
	"apt": Vector3(-21.5, 2.0, 9.5), "sofa": Vector3(-21.0, 2.0, 5.2), "bed1": Vector3(-28.2, 2.0, 2.4), "bed2": Vector3(-28.2, 2.0, 6.4),
	"kitchen": Vector3(-21.6, 2.0, 10.4), "window": Vector3(-23.6, 2.0, 1.4), "stairs": Vector3(-5.0, 0.05, 5.8)}


## Tests: start somewhere in the building (y 2.0 above means floor 3).
func _start_at(name: String) -> void:
	_home_at = ""
	if not PLACES.has(name):
		return
	var q: Vector3 = PLACES[name]
	var y := Y3 if q.y > 1.0 else 0.0
	var p := main.player as CharacterBody3D
	p.global_position = W(q.x, y + 0.1, q.z)
	p.velocity = Vector3.ZERO
	p.yaw = yaw_of(0, 1) if name in ["lobby", "lift", "stairs", "corridor"] else yaw_of(0, -1)
	main.interiors.set_inside(true)
	if name == "sofa" or main._args.has("home-sit"):
		_sit.call_deferred()


# --- UI ------------------------------------------------------------------------------------------------------------

func _button(text: String, cb: Callable, s: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(16 * s))
	b.pressed.connect(cb)
	return b


## Channel buttons: the arrow is a drawn triangle, not a text glyph (the web build's font has no ◀ ▶ and showed
## empty boxes).
func _arrow_button(dir: int, s: float) -> Button:
	var b := _button("Ch", func(): tune(dir), s)
	var n := int(round(14 * s))
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n
			var v := absf((y + 0.5) / n - 0.5) * 2.0       # 0 at the middle row, 1 at top and bottom
			var t := u if dir > 0 else 1.0 - u            # 0 at the wide end, 1 at the point
			img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - t - v) * n * 0.5 + 0.5, 0.0, 1.0)))
	b.icon = ImageTexture.create_from_image(img)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT if dir > 0 else HORIZONTAL_ALIGNMENT_LEFT
	return b


func _build_ui() -> void:
	var layer: CanvasLayer = main._hud_layer
	var s: float = main._hud_scale
	prompt = _button("", _use, s)
	prompt.visible = false
	prompt.add_theme_font_size_override("font_size", int(18 * s))
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position.y -= 150 * s
	layer.add_child(prompt)
	lift_bar = HBoxContainer.new()
	lift_bar.visible = false
	lift_bar.add_theme_constant_override("separation", int(6 * s))
	lift_label = Label.new()
	lift_label.add_theme_font_size_override("font_size", int(16 * s))
	lift_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lift_label.add_theme_constant_override("outline_size", 4)
	lift_bar.add_child(lift_label)
	for i in 8:
		var b := _button(" %d " % (i + 1), func(): _ride(i), s)
		b.custom_minimum_size = Vector2(44, 44) * s
		b.add_theme_font_size_override("font_size", int(20 * s))
		lift_bar.add_child(b)
	layer.add_child(lift_bar)
	lift_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lift_bar.position.y -= 160 * s
	tv_bar = HBoxContainer.new()
	tv_bar.visible = false
	tv_bar.add_theme_constant_override("separation", int(8 * s))
	tv_bar.add_child(_arrow_button(-1, s))
	ch_label = Label.new()
	ch_label.custom_minimum_size = Vector2(260, 0) * s
	ch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ch_label.add_theme_font_size_override("font_size", int(15 * s))
	ch_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	ch_label.add_theme_constant_override("outline_size", 5)
	tv_bar.add_child(ch_label)
	tv_bar.add_child(_arrow_button(1, s))
	b_sound = _button("Sound: off", func(): set_sound(not sound_on), s)
	tv_bar.add_child(b_sound)
	tv_bar.add_child(_button("Stand up", stand, s))
	layer.add_child(tv_bar)
	tv_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tv_bar.position.y -= 56 * s
	toast = Label.new()
	toast.visible = false
	toast.add_theme_font_size_override("font_size", int(20 * s))
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	toast.add_theme_constant_override("outline_size", 5)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y += 150 * s
	layer.add_child(toast)


func say(text: String) -> void:
	toast.text = text
	toast.visible = true
	toast.reset_size()
	toast.position.x = (main.get_viewport().get_visible_rect().size.x - toast.size.x) / 2.0
	_toast_t = 3.2


# --- the frame loop ------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if root == null or not is_instance_valid(root):
		root = null
		return
	var p: Vector3 = main.player.global_position
	var near := Vector2(p.x - F.origin.x, p.z - F.origin.z).length() < NEAR
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t <= 0.0:
			toast.visible = false
	_locked_t -= dt
	if not near and not seated:
		if _active:
			_active = false
			prompt.visible = false
			lift_bar.visible = false
			_show_mates(false)
		return
	_active = true
	var inside: bool = main.interiors.inside
	var l := L(p)
	var k := clampi(int(round(l.y / H)), 0, 7)
	var hour := _hour()
	# Door 301 swings open as you come to it.
	if door301:
		var open := inside and k == 2 and Vector2(l.x + 21.5, l.z - 12.0).length() < 2.4
		var want := deg_to_rad(100.0) if open else 0.0
		_swing(dt, want)
	# Apartment 301: the first visit gets a welcome.
	var in_apt: bool = inside and k == 2 and l.x > -31.0 and l.x < -17.5 and l.z < 11.6
	if in_apt and not _in_apt and not _visited:
		_visited = true
		say("Home sweet home.")
		_save_visited()
	_in_apt = in_apt
	# Roommates: drawn and moving only while you are on floor 3 inside (lofts.js: k === 2 or in the apartment).
	var on3 := inside and k == 2
	_show_mates(on3 or seated)
	if on3 or seated:
		_step_mates(dt, hour)
	# The TV.
	_tv(dt)
	# What E does here.
	_t += dt
	if _t >= 0.1:
		_t = 0.0
		_prompt_for(p, l, k, inside)


var _door_a := 0.0


func _swing(dt: float, want: float) -> void:
	if not door301.has_meta("base"):
		door301.set_meta("base", door301.transform)
	_door_a += (want - _door_a) * minf(1.0, dt * 5.0)
	var base: Transform3D = door301.get_meta("base")
	door301.transform = base * Transform3D(Basis(Vector3.UP, _door_a), Vector3.ZERO)


func _hour() -> float:
	if _hour_override >= 0.0:
		return _hour_override
	var d := Clock.local_dict()
	return d.hour + d.minute / 60.0


func _prompt_for(p: Vector3, l: Vector3, k: int, inside: bool) -> void:
	_prompt_kind = ""
	var text := ""
	lift_bar.visible = false
	if seated or not inside:
		prompt.visible = false
		return
	if lift:
		if lift.player_in_car(p):
			lift_bar.visible = true
			lift_label.text = "Floor %d  " % (lift.floor_now() + 1)
			for i in 8:
				var b: Button = lift_bar.get_child(i + 1)
				b.modulate = Color(1, 0.85, 0.3) if i == lift.target else Color.WHITE
		else:
			var i: int = lift.landing_near(p)
			if i >= 0 and not (lift.at == i and lift.state in ["open", "opening"]):
				_prompt_kind = "call"
				text = "E · Call the elevator" if lift.target != i or lift.at == i else "Elevator coming…"
	if _prompt_kind == "" and k == 2:
		var so: Dictionary = meta.get("sofa", {})
		if not so.is_empty() and l.x > so.u1 - 0.2 and l.x < so.u1 + 1.3 and l.z > so.v0 - 0.3 and l.z < so.v1 + 0.3:
			_prompt_kind = "sit"
			text = "E · Sit and watch TV"
	if _prompt_kind == "":
		for d in meta.get("locked", []):
			if int(d.k) == k and Vector2(p.x - d.p.x, p.z - d.p.z).length() < 1.0:
				if _leased_lofts_door(k):           # overnight: a Lofts unit the player rents (housing.gd opens it)
					continue
				_prompt_kind = "locked"
				text = "E · Locked"
				break
	if _prompt_kind == "" and k == 0 and Vector2(l.x, l.z - 13.4).length() < 1.2:
		_prompt_kind = "locked"
		text = "E · Staff only (locked)"
	prompt.visible = _prompt_kind != ""
	prompt.text = text


func _use() -> void:
	match _prompt_kind:
		"call":
			var i: int = lift.landing_near(main.player.global_position)
			if i >= 0:
				lift.call_to(i)
		"sit":
			_sit()
		"locked":
			if _locked_t <= 0.0:
				say("Locked.")
				_locked_t = 2.0


func _ride(i: int) -> void:
	if lift and lift.player_in_car(main.player.global_position):
		lift.call_to(i)


func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or root == null:
		return
	var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
	if seated:
		if code in [KEY_RIGHT, KEY_UP, KEY_BRACKETRIGHT]:
			tune(1)
		elif code in [KEY_LEFT, KEY_DOWN, KEY_BRACKETLEFT]:
			tune(-1)
		elif code == KEY_M:
			set_sound(not sound_on)
		elif code in [KEY_E, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_ESCAPE]:
			stand()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if code == KEY_E and prompt.visible:
		_use()
		get_viewport().set_input_as_handled()
	elif lift_bar.visible and code >= KEY_1 and code <= KEY_8:
		_ride(code - KEY_1)
		get_viewport().set_input_as_handled()


# --- the sofa and the TV ---------------------------------------------------------------------------------------------

func _load_channels() -> void:
	channels.clear()
	# Campus cams at the old game's spots ([camera x, y, z, look-at x, y, z]; main.js enterHome). Rhodes Tower:
	# the Schwartz Library outline's centre (OSM way 353119402); Krenzler Field: the stadium's map pin.
	var rx := -29.86
	var rz := -85.04
	channels.append({"name": "Campus cam: Rhodes Tower", "kind": "cam", "view": [rx + 110, 38, rz + 150, rx, 55, rz]})
	# Euclid Avenue: 16 m up over the north kerb at x = -20 (westbound carriageway z 87.4, eastbound 103.3, the
	# HealthLine between them; scripts/traffic/network.res), looking west down the avenue past the East 19th Street
	# HealthLine station (x about -150) to the street's middle at x = -170.
	channels.append({"name": "Campus cam: Euclid Avenue", "kind": "cam", "view": [-20, 16, 84, -170, 0, 118]})
	channels.append({"name": "Campus cam: Krenzler Field", "kind": "cam", "view": [-288.9 + 95, 48, -213.3 + 105, -288.9, 6, -213.3]})
	channels.append({"name": "Cleveland weather", "kind": "weather"})
	var txt := FileAccess.get_file_as_string("res://data/tv.json")
	var j = JSON.parse_string(txt) if txt != "" else null
	if j is Dictionary:
		for s in j.get("streams", []):
			var c: Dictionary = s.duplicate()
			c["kind"] = "stream"
			channels.append(c)


func _sit() -> void:
	if seated or root == null:
		return
	seated = true
	var pl: CharacterBody3D = main.player
	var tvv: float = meta.get("tvv", 5.2)
	_was_frozen = pl.frozen
	pl.seat(Transform3D(Basis(Vector3.UP, yaw_of(1, 0)), W(-21.95, Y3 + 0.02, tvv)), "sit")
	pl.frozen = true
	var av = main.features.get("avatar")
	if av and av.person:
		av.person.visible = false
	if _sofa_cam == null:
		_sofa_cam = Camera3D.new()
		_sofa_cam.near = 0.05
		_sofa_cam.far = 16000.0
		main.add_child(_sofa_cam)
	_sofa_cam.look_at_from_position(W(-21.7, Y3 + 1.16, tvv), W(-17.5, Y3 + 1.35, tvv))
	var aspect: float = main.get_viewport().get_visible_rect().size.aspect()
	_sofa_cam.fov = maxf(26.0, rad_to_deg(2.0 * atan(tan(deg_to_rad(15.0)) / minf(1.0, aspect / 1.25))))
	_sofa_cam.current = true
	tv_bar.visible = true
	prompt.visible = false
	tune(0)


func stand() -> void:
	if not seated:
		return
	seated = false
	_iframe_remove()
	sound_on = false
	tv_bar.visible = false
	var pl: CharacterBody3D = main.player
	pl.stand()
	pl.frozen = _was_frozen
	var tvv: float = meta.get("tvv", 5.2)
	pl.global_position = W(-21.0, Y3 + 0.05, tvv)
	var av = main.features.get("avatar")
	if av and av.person:
		av.person.visible = true
	pl.cam.current = true
	if _screen_mat:
		_screen_mat.albedo_texture = null


## Change channel by d (0: show the current one again).
func tune(d: int) -> void:
	channel = (channel + d + channels.size()) % channels.size()
	var ch: Dictionary = channels[channel]
	ch_label.text = "%d. %s" % [channel + 1, ch.name]
	sound_on = false
	b_sound.text = "Sound: off"
	b_sound.visible = ch.kind == "stream" and OS.has_feature("web")
	_iframe_remove()
	if not seated:
		return
	match ch.kind:
		"cam":
			_cam_setup()
			_screen_tex(_cam_vp.get_texture())
		"weather":
			_wx_setup()
			_draw_weather()
			_screen_tex(_wx_vp.get_texture())
		"stream":
			if OS.has_feature("web"):
				_screen_tex(null)
				_iframe_add(ch)
			else:
				_card_setup()
				_card_labels[1].text = String(ch.name)
				_card_labels[2].text = String(ch.get("by", ""))
				_card_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				_screen_tex(_card_vp.get_texture())
	_tv_t = 99.0


func _screen_tex(t: Texture2D) -> void:
	if _screen_mat == null:
		return
	_screen_mat.albedo_texture = t
	_screen_mat.albedo_color = Color.WHITE if t else Color(0.02, 0.02, 0.03)


func _cam_setup() -> void:
	if _cam_vp:
		return
	_cam_vp = SubViewport.new()
	_cam_vp.size = Vector2i(480, 270)
	_cam_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.5
	_cam.far = 14000.0
	_cam_vp.add_child(_cam)
	add_child(_cam_vp)
	_cam.current = true


func _wx_setup() -> void:
	if _wx_vp:
		return
	_wx_vp = _panel_vp(Color("#16324f"), Color("#2f6f8f"))
	_wx_labels = [_vp_label(_wx_vp, Vector2(36, 26), 26, Color("#f4f1e8"), "CLEVELAND WEATHER"),
		_vp_label(_wx_vp, Vector2(36, 62), 20, Color("#bcd3e0"), ""),
		_vp_label(_wx_vp, Vector2(36, 100), 96, Color.WHITE, ""),
		_vp_label(_wx_vp, Vector2(36, 228), 34, Color.WHITE, ""),
		_vp_label(_wx_vp, Vector2(36, 280), 22, Color("#d6e4ec"), ""),
		_vp_label(_wx_vp, Vector2(36, 326), 15, Color("#9fb8c6"), "Weather data: Open-Meteo")]


func _card_setup() -> void:
	if _card_vp:
		return
	_card_vp = _panel_vp(Color("#14181c"), Color("#232a30"))
	_card_labels = [_vp_label(_card_vp, Vector2(36, 60), 30, Color("#f4f1e8"), "Live channels are on the web version"),
		_vp_label(_card_vp, Vector2(36, 140), 24, Color("#bcd3e0"), ""),
		_vp_label(_card_vp, Vector2(36, 180), 18, Color("#8aa0ad"), ""),
		_vp_label(_card_vp, Vector2(36, 300), 16, Color("#8aa0ad"), "Play at csusimulator.com in a browser to watch it here.")]


func _panel_vp(top: Color, bottom: Color) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 64
	gt.height = 64
	bg.texture = gt
	bg.size = Vector2(640, 360)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	vp.add_child(bg)
	add_child(vp)
	return vp


func _vp_label(vp: SubViewport, pos: Vector2, size: int, col: Color, text: String) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	vp.add_child(l)
	return l


func _draw_weather() -> void:
	var wf = main.features.get("weather")
	var w: Dictionary = wf.current if wf and "current" in wf else {}
	var d := Clock.local_dict()
	var h12: int = d.hour % 12
	_wx_labels[1].text = "%d:%02d %s · from the game's live feed" % [12 if h12 == 0 else h12, d.minute, "am" if d.hour < 12 else "pm"]
	if w.get("temp_f") != null:
		_wx_labels[2].text = "%d°F" % int(w.temp_f)
		_wx_labels[3].text = String(w.get("label", ""))
		var wm: float = float(w.get("wind_mph", -1.0))
		var wfr: float = float(w.get("wind_from", -1.0))
		var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
		var wtxt := ("Wind %d mph from the %s" % [int(round(wm)), dirs[int(round(wfr / 45.0)) % 8]]) if wm >= 0.0 and wfr >= 0.0 else "Wind: no reading"
		_wx_labels[4].text = "%s · cloud %d%%" % [wtxt, int(round(float(w.get("cover", 0.0)) * 100.0))]
	else:
		_wx_labels[2].text = "--°F"
		_wx_labels[3].text = "No reading yet" if wf else "(the weather module is not running)"
		_wx_labels[4].text = ""
	_wx_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _tv(dt: float) -> void:
	_tv_t += dt
	_glow_t += dt
	if not seated:
		# A soft changing glow while roommates are watching (lofts.js drawGlow), dark otherwise.
		if _screen_mat and _glow_t > 0.15:
			_glow_t = 0.0
			var watching := false
			for m in mates:
				if m.doing == "tv" and m.arrived:
					watching = true
			var t := Time.get_ticks_msec() / 1000.0
			_screen_mat.albedo_texture = null
			_screen_mat.albedo_color = Color(0.25 + 0.15 * sin(t * 0.7), 0.3 + 0.12 * sin(t * 0.43 + 2.0), 0.45 + 0.15 * sin(t * 0.31 + 1.0)) if watching else Color(0.03, 0.035, 0.05)
		return
	var ch: Dictionary = channels[channel]
	if ch.kind == "cam" and _tv_t > 0.25:
		_tv_t = 0.0
		var v: Array = ch.view
		_cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		_cam_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif ch.kind == "weather" and _tv_t > 5.0:
		_tv_t = 0.0
		_draw_weather()
	elif ch.kind == "stream" and _iframe and _tv_t > 0.5:
		_tv_t = 0.0
		_iframe_place()


func set_sound(on: bool) -> void:
	if not _iframe:
		return
	sound_on = on
	b_sound.text = "Sound: on" if on else "Sound: off"
	_js("(function(){var f=document.getElementById('csu-tv');if(f&&f.contentWindow)f.contentWindow.postMessage(JSON.stringify({event:'command',func:'%s',args:[]}),'https://www.youtube.com');})()" % ("unMute" if on else "mute"))


## The broadcaster's own YouTube player, embedded over the TV screen (lofts.js tune()); nothing is copied.
func _iframe_add(ch: Dictionary) -> void:
	var src := "https://www.youtube.com/embed/"
	if ch.has("list"):
		src += "videoseries?list=" + String(ch.list).uri_encode() + "&"
	elif ch.has("video"):
		src += String(ch.video).uri_encode() + "?"
	else:
		src += "live_stream?channel=" + String(ch.get("channel", "")).uri_encode() + "&"
	src += "autoplay=1&mute=1&playsinline=1&enablejsapi=1&origin="
	var title := ("%s (%s)" % [ch.name, ch.get("by", "")]).json_escape()
	_js("""(function(){var o=document.getElementById('csu-tv');if(o)o.remove();
var f=document.createElement('iframe');f.id='csu-tv';f.src=%s+encodeURIComponent(location.origin);
f.allow='autoplay; encrypted-media; picture-in-picture';f.referrerPolicy='strict-origin-when-cross-origin';f.title="%s";
f.style.cssText='position:fixed;z-index:20;border:0;background:#000;left:0;top:0;width:0;height:0;';
f.addEventListener('load',function(){[600,1800,3500].forEach(function(ms){setTimeout(function(){if(f.isConnected&&!window.csuTvSound&&f.contentWindow)f.contentWindow.postMessage(JSON.stringify({event:'command',func:'mute',args:[]}),'https://www.youtube.com');},ms);});});
document.body.appendChild(f);})()""" % [JSON.stringify(src), title])
	_iframe = true
	_iframe_place()


## Line the iframe up with the TV screen's rectangle on the page.
func _iframe_place() -> void:
	if not _iframe or screen == null or _sofa_cam == null:
		return
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	var y1 := -INF
	for c in [Vector2(-0.8, -0.45), Vector2(0.8, -0.45), Vector2(0.8, 0.45), Vector2(-0.8, 0.45)]:
		var q := _sofa_cam.unproject_position(screen.global_transform * Vector3(c.x, c.y, 0))
		x0 = minf(x0, q.x)
		x1 = maxf(x1, q.x)
		y0 = minf(y0, q.y)
		y1 = maxf(y1, q.y)
	_js("(function(){var f=document.getElementById('csu-tv'),c=document.querySelector('canvas');if(!f||!c)return;var r=c.getBoundingClientRect();window.csuTvSound=%s;f.style.left=(r.left+%f*r.width)+'px';f.style.top=(r.top+%f*r.height)+'px';f.style.width=(%f*r.width)+'px';f.style.height=(%f*r.height)+'px';})()" % [
		"true" if sound_on else "false", x0 / vs.x, y0 / vs.y, (x1 - x0) / vs.x, (y1 - y0) / vs.y])


func _iframe_remove() -> void:
	if _iframe:
		_js("(function(){var f=document.getElementById('csu-tv');if(f)f.remove();window.csuTvSound=false;})()")
	_iframe = false


func _js(code: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(code, true)


func _exit_tree() -> void:
	_iframe_remove()


# --- roommates (lofts.js stepMates) ------------------------------------------------------------------------------------

func _make_mates() -> void:
	_mates_node = Node3D.new()
	_mates_node.name = "Roommates"
	main.add_child(_mates_node)
	var lie: Array = meta.get("lie", [])
	for i in 7:
		var look := Look.defaults()
		for key in LOOKS[i]:
			look[key] = LOOKS[i][key]
		look = Look.clean(look)
		var pn := Person.new()
		pn.set_look(look)
		pn.indoor = true
		pn.name = "Roommate%d" % (i + 1)
		pn.add_to_group("npc")           # solid (scripts/crowds/bodies.gd)
		_mates_node.add_child(pn)
		var doing := "tv" if i < 4 else ("kitchen" if i < 6 else "wander")
		var spot: Dictionary = SPOTS.tv[i] if i < 4 else (SPOTS.kitchen[i - 4] if i < 6 else SPOTS.wander[0])
		var at: Vector2 = spot.at
		mates.append({"node": pn, "i": i, "u": at.x, "v": at.y, "h": atan2(spot.face.x, spot.face.y), "graph": spot.node, "spot": spot,
			"doing": doing, "path": [], "arrived": true, "until": 8.0 + _rng.randf() * 40.0, "cheer": 0.0, "lie": 0.0,
			"bed": lie[i] if i < lie.size() else {}, "phase": _rng.randf() * 6.0, "ou": 0.0, "ov": 0.0, "anim": ""})
	_show_mates(false)


var _mates_shown := true


func _show_mates(on: bool) -> void:
	if _mates_node == null or on == _mates_shown:
		return
	_mates_shown = on
	_mates_node.visible = on
	for m in mates:
		m.node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _taken(spot: Dictionary, me: Dictionary) -> bool:
	for m in mates:
		if m != me and m.spot == spot:
			return true
	return false


func _route(from: String, to: String) -> Array:
	var prev := {from: ""}
	var q := [from]
	while not q.is_empty():
		var n: String = q.pop_front()
		if n == to:
			break
		for nb in EDGES[n]:
			if not prev.has(nb):
				prev[nb] = n
				q.append(nb)
	var out := []
	var n := to
	while n != "" and prev.has(n):
		out.push_front(NODES[n])
		n = prev[n]
	return out


func _should_sleep(m: Dictionary, hour: float) -> bool:
	return (hour >= 23.5 or hour < 7.0) and (m.i >= 2 or (hour >= 1.0 and hour < 7.0))


func _choose(m: Dictionary, hour: float) -> void:
	var doing := ""
	if _should_sleep(m, hour):
		doing = "sleep"
	else:
		var meal := (hour >= 7 and hour < 9) or (hour >= 12 and hour < 13.5) or (hour >= 18 and hour < 20)
		var x := _rng.randf()
		doing = "tv" if x < (0.25 if meal else 0.45) else ("kitchen" if x < (0.7 if meal else 0.68) else ("nap" if x < 0.86 else "wander"))
	var spot := {}
	if doing == "sleep" or doing == "nap":
		spot = {"bed": true, "node": "I1" if float(m.bed.get("v", 0.0)) < 4.4 else "I2"}
	else:
		var free := []
		for s in SPOTS[doing]:
			if not _taken(s, m) or s == m.spot:
				free.append(s)
		if not free.is_empty():
			spot = free[_rng.randi() % free.size()]
	if spot.is_empty():
		doing = "wander"
		spot = SPOTS.wander[_rng.randi() % SPOTS.wander.size()]
	m.doing = doing
	m.spot = spot
	m.arrived = false
	m.path = _route(m.graph, spot.node)
	m.graph = spot.node
	if spot.has("at"):
		var a: Vector2 = spot.at
		m.path.append(Vector2(a.x + 0.75, a.y) if doing == "tv" else a)
		m.path.append(a)
	m.until = 600.0 if doing == "sleep" else 30.0 + _rng.randf() * 60.0


func _step_mates(dt: float, hour: float) -> void:
	_next_laugh -= dt
	_laugh = maxf(0.0, _laugh - dt)
	if _next_laugh <= 0.0:
		_next_laugh = 6.0 + _rng.randf() * 10.0
		_laugh = 1.3
		var tvm := mates.filter(func(x): return x.doing == "tv" and x.arrived)
		if not tvm.is_empty() and _rng.randf() < 0.4:
			tvm[_rng.randi() % tvm.size()].cheer = 0.8
	for m in mates:
		m.until -= dt
		m.cheer = maxf(0.0, m.cheer - dt)
		var sl := _should_sleep(m, hour)
		if m.arrived and (m.until <= 0.0 or (sl and m.doing != "sleep") or (not sl and m.doing == "sleep")):
			_choose(m, hour)
		var pn: Node3D = m.node
		var lying: bool = m.arrived and m.spot.has("bed")
		var b: Dictionary = m.bed
		var reach := Vector3(float(b.get("u", m.u)) - m.u, float(b.get("y", 0.0)), float(b.get("v", m.v)) - m.v).length()
		m.lie = m.lie + ((1.0 if lying else 0.0) - m.lie) * minf(1.0, dt * minf(2.6, 1.3 / maxf(0.4, reach)))
		if not lying and m.lie < 0.02:
			m.lie = 0.0
		var lk: float = m.lie * m.lie * (3.0 - 2.0 * m.lie)
		var speed := 0.0
		var anim := "idle"
		if m.lie > 0.0 and not b.is_empty() and (lying or not m.arrived):
			# Into or out of bed: ease between standing on the floor and lying on the mattress.
			var stand_xf := Transform3D(Basis(Vector3.UP, _world_yaw(m.h)), W(m.u, Y3, m.v))
			var d := (F.basis * Vector3(b.du, 0, b.dv)).normalized()
			var lie_basis := Basis(d.cross(Vector3.UP), -d, -Vector3.UP)
			var lie_xf := Transform3D(lie_basis, W(b.u, Y3 + b.y + sin(Time.get_ticks_msec() / 1000.0 * 0.9 + m.phase) * 0.008 * lk, b.v))
			pn.global_transform = stand_xf.interpolate_with(lie_xf, lk)
			anim = "idle"
		elif not m.arrived:
			var tgt: Vector2 = m.path[0] if not m.path.is_empty() else Vector2(m.u, m.v)
			var du: float = tgt.x - m.u
			var dv: float = tgt.y - m.v
			var dd := sqrt(du * du + dv * dv)
			var blocked := false
			if dd >= 0.08:
				for o in mates:
					if o != m and o.i < m.i and not o.arrived and o.lie <= 0.0 and Vector2(o.u - m.u, o.v - m.v).length() < 0.7 and (o.u - m.u) * du + (o.v - m.v) * dv > 0.0:
						blocked = true
			if dd < 0.08:
				if not m.path.is_empty():
					m.path.pop_front()
				if m.path.is_empty():
					m.arrived = true
			elif not blocked:
				var step := minf(dd, 1.15 * dt)
				m.u += du / dd * step
				m.v += dv / dd * step
				speed = step / maxf(dt, 1e-4)
				var want := atan2(du, dv)
				m.h += wrapf(want - m.h, -PI, PI) * minf(1.0, dt * 8.0)
			# Never drawn inside someone else: lean away from anyone within half a metre.
			var ou := 0.0
			var ov := 0.0
			for o in mates:
				if o != m and o.lie <= 0.5:
					var eu: float = m.u - o.u
					var ev: float = m.v - o.v
					var e := sqrt(eu * eu + ev * ev)
					if e < 0.5 and e > 1e-3:
						ou += eu / e * (0.5 - e)
						ov += ev / e * (0.5 - e)
			var ol := sqrt(ou * ou + ov * ov)
			if ol > 0.3:
				ou *= 0.3 / ol
				ov *= 0.3 / ol
			m.ou += (ou - m.ou) * minf(1.0, dt * 5.0)
			m.ov += (ov - m.ov) * minf(1.0, dt * 5.0)
			pn.global_transform = Transform3D(Basis(Vector3.UP, _world_yaw(m.h)), W(m.u + m.ou, Y3, m.v + m.ov))
			anim = "walk" if speed > 0.1 else "idle"
		else:
			var f: Vector2 = m.spot.face
			m.h += wrapf(atan2(f.x, f.y) - m.h, -PI, PI) * minf(1.0, dt * 6.0)
			var sit: int = int(m.spot.get("sit", 0))
			pn.global_transform = Transform3D(Basis(Vector3.UP, _world_yaw(m.h)), W(m.u, Y3, m.v))
			match m.doing:
				"tv":
					anim = "sit_floor" if sit == 2 else ("sit_talk" if m.cheer > 0.0 or (_laugh > 0.0 and int(m.phase * 10) % 2 == 0) else "sit")
				"kitchen":
					anim = ["talk", "drink", "idle"][m.i % 3]
				"wander":
					anim = "phone"
				_:
					anim = "idle"
		if anim != m.anim:
			m.anim = anim
			pn.play(anim, 0.3)
		pn.set_speed(speed)


func _world_yaw(h: float) -> float:
	return yaw_of(sin(h), cos(h))


# --- saving the first visit --------------------------------------------------------------------------------------------

static func load_visited() -> bool:
	return C.load_text(HOME_KEY, HOME_FILE) != ""


func _save_visited() -> void:
	C.save_text(HOME_KEY, "1", HOME_FILE)


## Overnight build (housing): the Lofts unit on this floor the player holds a lease for (never 301: not rentable).
func _leased_lofts_door(k: int) -> bool:
	if not (main.features.has("housing") and main.features.has("economy")):
		return false
	var me: Dictionary = main.features.economy.me() if main.features.economy.has_method("me") else {}
	return str(me.get("lease", "")) == "lofts:2br:%d" % ((k + 1) * 100 + 2)
