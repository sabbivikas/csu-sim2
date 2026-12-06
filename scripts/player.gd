extends CharacterBody3D
## The player: walks, runs, jumps, rides the bike and (with the Extras setting) the old game's movement toys.
## Numbers are the three.js game's (src/main.js updatePlay / jump / toggleBike), checked by
## tools/player/test_player.gd (docs/parts/player.md):
##   walk 1.4 m/s, run 4.5 m/s (Shift or the outer touch stick), bike 7 / 11 m/s,
##   jump 5.2 m/s up against 14 m/s² gravity (a 0.97 m hop), double jump 4.8 m/s, glider falls at 1.4 m/s,
##   charge jump 5.2 + 13 × charge m/s (charge fills in 1.1 s), grip 9 /s on the ground, 1.3 /s in the air,
##   2.2 /s on the bike; the bike turns at most 2.6 rad/s.
## New in this rebuild (the old game walked on flat ground and roofs only): steps up to 0.45 m are climbed
## (the old roof rule let you step onto anything within 0.45 m), slopes up to 45° are walked.
## Camera: third person over the right shoulder (4.6 m, 6.4 m on the bike), Q swaps the shoulder, V first person,
## pulled in indoors (2.6 m) and kept out of walls (SpringArm3D + a shoulder ray). Portrait: 90° and +0.9 m.
## Keys (settings can rebind them, scripts/features/player_extras.gd): WASD / arrows, Shift run, Space jump,
## E bike on / off, B call the bike, Q shoulder, V first person, R rope swing (hold), Z charge jump (hold).
## Mouse: click to capture, Esc to release. Touch: scripts/player/touch.gd (stick and buttons); without it the
## left half of the screen is a stick and the right half drags the camera.
## The body is drawn by scripts/features/avatar.gd (scripts/people/person.gd) and posed by player_extras.gd.

const Bike := preload("res://scripts/player/bike.gd")

const TELEPORT_SPEED := 16.0
const TELEPORT_STEP := 1.5
const WALK := 1.4
const SPRINT := 4.5
const BIKE := 7.0
const BIKE_SPRINT := 11.0
const JUMP := 5.2
const AIR_JUMP := 4.8
const GRAVITY := 14.0
const GLIDE_FALL := 1.4
const STEP := 0.45
const CAM_DIST := 4.6
const CAM_DIST_BIKE := 6.4
const CAM_DIST_INDOOR := 2.6
const SHOULDER := 0.42
const EYE := 1.66
const EYE_BIKE := 1.55
const CAM_TARGET := 1.5
const BIKE_REACH := 4.0
const NET_DROP := 3.0           # the safety net: this far below the last floor stood on puts the player back there
const WORLD_BOTTOM := -30.0     # or below this (the deepest basement floor is at -4.2 m)
const WALL_MASK := 1 | 4        # what the wall, ledge and camera rays see (not people or loose things)
## Stairs (owner, 4 Dec 2026): the player walks the invisible ramp under every drawn flight (layer 64), never the
## steps' edges; the treads' own collision (layer 128) is for the feet (animation foot rays), not the capsule.
const STAIR_RAMP_LAYER := 64
const MASK := 1 | 4 | 16 | 32 | STAIR_RAMP_LAYER    # outdoors, interiors, loose things, people, stair ramps
const SNAP := 0.5               # floor snap: stays on a ramp going down it at a sprint (no airborne hop)
const MAX_SLOPE := 45.0         # degrees: the steepest stair ramp is 36.9 (Berkman stage steps, 22.5 cm up each 30 cm)

## action -> physical keycode (old settings.js ACTIONS defaults; web codes KeyW... map to these).
const DEFAULT_KEYS := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "sprint": KEY_SHIFT,
	"jump": KEY_SPACE, "bike": KEY_E, "callBike": KEY_B, "shoulder": KEY_Q, "firstPerson": KEY_V,
	"swing": KEY_R, "charge": KEY_Z}
## The Extras toggles (old settings.js names), all off by default as in the old game.
const EXTRAS := ["doubleJump", "glider", "swing", "wallRun", "ledgeGrab", "chargeJump"]

var phone_raised := false
var selfie_camera := false
var yaw := 0.0
var pitch := -0.25
var _cam_y := 0.0               # the camera's smoothed height (world y of the feet it follows)
var cam: Camera3D
var arm: SpringArm3D
var stick := Vector2.ZERO       # touch stick: x right, y down (back); the outer third blends to a run
var frozen := true              # until the chunks around the spawn are loaded
var drive := Vector3.ZERO       # test tours (tools/test/tour.gd): walk this way instead of reading the keys

var heading := 0.0              # the way the body faces (radians about +Y; 0 faces -Z)
var speed := 0.0                # m/s along the heading
var riding := false
var toy := ""                   # Extras holding the player: "swing", "wallrun", "hang", "climb"
var gliding := false
var charge := 0.0               # 0..1 while the charge jump key is held
var first_person := false
var shoulder := 1.0             # 1 right shoulder, -1 left
var indoor := false             # inside a building (scripts/world/interiors.gd sets it; collision is the same)
var keys := DEFAULT_KEYS.duplicate()
var extras := {}                # name -> bool (EXTRAS)
var held := {}                  # action -> bool: touch buttons and tests hold keys here
var run_toggle := false         # the touch Run button
var touch_ui := false           # scripts/player/touch.gd has the touch screen
var sit_anim := ""              # "sit" / "sit_floor" while seated (seat() / stand())
var ground_speed := 0.0
var _physics_step := Vector3.ZERO
var _step_end := Vector3.INF
var _camera_height := CAM_TARGET
var dist_moved := 0.0           # metres over the ground this physics frame
var cam_hides_body := false     # first person, or the camera pressed right up to the head
var air_jump_used := false
var bike: Node3D
var bike_pos := Vector3.ZERO
var bike_heading := 0.0

var _pivot: Node3D
var _portrait := false
var _base_fov := 70.0
var _cam_dist := CAM_DIST
var _boom_pitch := -0.25
var _look_pitch := -0.25
var _arm_started := false # polish: ease the return from an obstruction
var _air_jumps := 0
var _toy_cool := 0.0
var _wr_t := 0.0
var _wr_n := Vector3.ZERO
var _climb_t := 0.0
var _climb_from := 0.0
var _climb_fwd := 0.0
var _climb_need := 0.75
var _ledge := 0.0
var _anchor := Vector3.ZERO
var _rope_len := 0.0
var _rope_min := 0.0
var _sv := Vector3.ZERO         # swing velocity
var _rope: MeshInstance3D
var _driven := false
var _launched := false          # a jump this step: the one upward speed kept on the floor
var _last_out := Vector3.ZERO   # last place outdoors on the ground (the bike is left here when you walk in)
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _look_id := -1
var falls: Array = []           # safety-net catches: {at, back, msec} (also printed "SAFETY NET", for finding holes)
var _safe := Vector3.INF        # the last floor stood on (updated every 0.25 s on the ground)
var _safe_t := 0.0
var _end_pos := Vector3.INF     # where the last physics frame left the player (a jump from it means placed)
var _safe_before := Vector3.INF # the last floor before the latest placement
var _placed := Vector3.INF      # where the latest placement put the player
var _camera_probe := PhysicsShapeQueryParameters3D.new() # polish: anticipate a corner before the boom reaches it.
var _ray := PhysicsRayQueryParameters3D.new()
var _col := KinematicCollision3D.new()


func _ready() -> void:
	for e in EXTRAS:
		extras[e] = false
	heading = yaw
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.875
	add_child(cs)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.position.y = CAM_TARGET
	add_child(_pivot)
	arm = SpringArm3D.new()
	arm.spring_length = CAM_DIST
	arm.margin = 0.2
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	arm.shape = probe
	_camera_probe.shape = probe
	_camera_probe.exclude = [get_rid()]
	arm.add_excluded_object(get_rid())
	collision_layer = 2                # the player's own layer (nothing else needs to hit it)
	collision_mask = MASK              # one collision world: outdoors, interiors, loose things, people, stair ramps
	arm.collision_mask = WALL_MASK
	_pivot.add_child(arm)
	cam = Camera3D.new()
	cam.near = 0.25          # depth precision for the flat street layers at distance
	cam.far = 16000.0
	cam.fov = 70.0
	arm.add_child(cam)
	floor_snap_length = SNAP
	floor_max_angle = deg_to_rad(MAX_SLOPE)
	floor_constant_speed = true        # the same speed up and down a ramp
	floor_stop_on_slope = true
	floor_block_on_wall = true
	_ray.exclude = [get_rid()]
	# The bike: parked beside the spawn as in the old game (spawn + 1.6 m), leaning on its stand.
	bike = Bike.new()
	bike.name = "Bike"
	bike.top_level = true
	add_child(bike)
	bike_heading = yaw
	bike_pos = global_position + Basis(Vector3.UP, yaw) * Vector3(1.6, 0, -0.5)
	bike_pos.y = global_position.y - 0.1
	_last_out = global_position
	_rope = MeshInstance3D.new()
	_rope.name = "Rope"
	_rope.top_level = true
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.018
	cyl.bottom_radius = 0.018
	cyl.height = 1.0
	cyl.radial_segments = 4
	cyl.rings = 1
	_rope.mesh = cyl
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/solid.gdshader")
	var lin := Color("#f2efe7").srgb_to_linear()
	m.set_shader_parameter("albedo", Vector4(lin.r, lin.g, lin.b, 1.0))
	_rope.material_override = m
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope.visible = false
	add_child(_rope)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()


## Godot keeps the vertical field of view, so a portrait phone would see a 36-degree-wide slice with the
## body filling it. In portrait, widen the view and pull the camera back.
func _fit_camera() -> void:
	var vp := get_viewport().get_visible_rect().size
	_portrait = vp.y > vp.x
	_base_fov = 90.0 if _portrait else 70.0
	cam.fov = _base_fov


# ---- input ----------------------------------------------------------------------------------------------------

func is_held(action: String) -> bool:
	if held.get(action, false):
		return true
	var k: int = keys.get(action, 0)
	return k != 0 and Input.is_physical_key_pressed(k)


func _axis(action: String, alt: int) -> float:
	if phone_raised and get_viewport().gui_get_focus_owner() is LineEdit: return 0.0
	return 1.0 if (is_held(action) or Input.is_physical_key_pressed(alt)) else 0.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not phone_raised and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not DisplayServer.is_touchscreen_available() and not touch_ui:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative * 0.0025)
	elif e is InputEventKey and e.pressed and not e.echo:
		if frozen:
			return
		var k: int = e.physical_keycode
		if k == keys.jump:
			jump()
		elif k == keys.bike:
			use_bike()
		elif k == keys.callBike:
			call_bike()
		elif k == keys.shoulder:
			shoulder = -shoulder
		elif k == keys.firstPerson:
			first_person = not first_person
		elif k == keys.swing:
			start_swing()
	elif touch_ui:
		return
	elif e is InputEventScreenTouch:
		var half := get_viewport().get_visible_rect().size.x * 0.5
		if e.pressed:
			if e.position.x < half and _stick_id < 0:
				_stick_id = e.index
				_stick_origin = e.position
			elif _look_id < 0:
				_look_id = e.index
		else:
			if e.index == _stick_id:
				_stick_id = -1
				stick = Vector2.ZERO
			elif e.index == _look_id:
				_look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == _stick_id:
			stick = ((e.position - _stick_origin) / 60.0).limit_length(1.5)
		elif e.index == _look_id:
			look(e.relative * 0.005)


func look(d: Vector2) -> void:
	yaw -= d.x
	pitch = clampf(pitch - d.y, -1.2, 0.5)


## Cycle the view (the touch camera button): right shoulder, left shoulder, first person.
func cycle_view() -> void:
	if first_person:
		first_person = false
		shoulder = 1.0
	elif shoulder > 0.0:
		shoulder = -1.0
	else:
		first_person = true


# ---- actions --------------------------------------------------------------------------------------------------

func jump() -> void:
	if frozen or riding or indoor or sit_anim != "":
		return
	var again := 1 if extras.doubleJump else 0
	match toy:
		"hang":                         # pull up onto the roof
			toy = "climb"
			_climb_t = 0.0
			_climb_fwd = 0.0
			_climb_from = global_position.y
			return
		"wallrun":                      # kick off the wall
			var d := _fwd(heading) * 0.6 + _wr_n * 0.8
			heading = atan2(-d.x, -d.z)
			speed = 7.5
			velocity.y = 6.2
			toy = ""
			_toy_cool = 0.4
			_air_jumps = again
			return
		"swing":                        # let go with a hop
			_end_swing(false)
			velocity.y += 2.5
			_air_jumps = again
			return
		"climb":
			return
	if is_on_floor():
		velocity.y = JUMP
		_launched = true
		_air_jumps = again
	elif _air_jumps > 0:                # the Extras double jump
		velocity.y = AIR_JUMP
		_air_jumps -= 1
		air_jump_used = true


## E: get on or off the bike. True if it did something.
func use_bike() -> bool:
	if frozen or indoor or toy != "" or sit_anim != "" or not is_on_floor():
		return false
	if riding:
		_dismount()
		return true
	if global_position.distance_to(bike_pos) < BIKE_REACH:
		riding = true
		global_position = Vector3(bike_pos.x, maxf(global_position.y, bike_pos.y + 0.1), bike_pos.z)
		heading = bike_heading
		velocity = Vector3.ZERO
		speed = 0.0
		return true
	return false


## B: bring the bike to your side (old callBike: 1.3 m to the right).
func call_bike() -> void:
	if frozen or riding or indoor:
		return
	bike_pos = global_position + Basis(Vector3.UP, heading) * Vector3(1.3, 0, 0)
	bike_heading = heading


## The touch Use button: the bike if near or riding, else call it.
func use_or_call() -> void:
	if not use_bike():
		call_bike()


func _dismount() -> void:
	riding = false
	bike_pos = global_position
	bike_heading = heading
	var side := Basis(Vector3.UP, heading) * Vector3(0.7, 0, 0)
	if test_move(global_transform, side):
		side = -side
	global_position += side
	speed = 0.0


## Sit (a chair, bench or the floor): "sit" or "sit_floor". Any move or jump stands up.
func seat(at: Transform3D, anim := "sit") -> void:
	riding = false
	toy = ""
	sit_anim = anim
	global_position = at.origin
	heading = at.basis.get_euler().y
	velocity = Vector3.ZERO
	speed = 0.0


func stand() -> void:
	sit_anim = ""


func start_swing() -> void:
	if not extras.swing or toy != "" or riding or indoor or frozen or sit_anim != "":
		return
	# A line to the nearest tall wall ahead (old: the nearest building at least 7 m above you, 4-75 m away,
	# roughly where the camera looks): a fan of rays from the head along the camera's heading.
	var head := global_position + Vector3(0, 1.3, 0)
	var best := INF
	var found := false
	for az in [0.0, -0.25, 0.25, -0.5, 0.5]:
		for el in [0.35, 0.6, 0.85, 1.1]:
			var d := Basis(Vector3.UP, yaw + az) * Vector3(0, sin(el), -cos(el))
			var hit := _cast(head, head + d * 95.0)
			if hit.is_empty():
				continue
			var p: Vector3 = hit.position
			var dxz := Vector2(p.x - head.x, p.z - head.z).length()
			if OS.has_environment("PLAYER_DEBUG"):
				print("SWING ray az %.2f el %.2f hit %s dxz %.1f (%s)" % [az, el, str(p), dxz, str(hit.collider)])
			if p.y < global_position.y + 7.0 or dxz < 4.0 or dxz > 75.0 or dxz >= best:
				continue
			best = dxz
			found = true
			_anchor = p + Vector3(hit.normal) * 0.3
			_anchor.y = minf(p.y, global_position.y + 12.0 + dxz * 0.5)
	if not found:
		return
	toy = "swing"
	_sv = _fwd(heading) * speed
	_sv.y = maxf(velocity.y, 3.0)
	_rope_len = (_anchor - head).length()
	_rope_min = maxf(4.0, minf(_rope_len * 0.82, _anchor.y - global_position.y - 3.4))
	_rope.visible = true


func _end_swing(landed: bool) -> void:
	toy = ""
	_rope.visible = false
	_toy_cool = 0.2
	speed = minf(Vector2(_sv.x, _sv.z).length(), 18.0)
	if speed > 0.5:
		heading = atan2(-_sv.x, -_sv.z)
	velocity = Vector3(_sv.x, 0.0 if landed else _sv.y, _sv.z)


# ---- the frame ------------------------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	ground_speed = 0.0
	dist_moved = 0.0
	_physics_step = Vector3.ZERO
	_pivot.position.x = 0.0
	_pivot.position.z = 0.0
	if frozen:
		_camera(dt)
		return
	var prev := global_position
	var f := _axis("forward", KEY_UP) - _axis("back", KEY_DOWN) - stick.y
	var s := _axis("right", KEY_RIGHT) - _axis("left", KEY_LEFT) + stick.x
	var amount := Vector2(f, s).length()
	var moving := amount > 0.08
	var run_pressed := is_held("sprint") or run_toggle
	var sprint := run_pressed or stick.length() > (1.15 if riding else 0.67)
	if indoor:                                   # indoors: no bike and no toys (old insidePlay)
		if riding:
			riding = false
			bike_pos = _last_out
		if toy == "swing":
			_end_swing(false)
		elif toy != "":
			toy = ""
		charge = 0.0
	if sit_anim != "":
		if moving or drive != Vector3.ZERO or is_held("jump"):
			stand()
		else:
			velocity = Vector3.ZERO
			_camera(dt)
			return
	_toy_cool = maxf(0.0, _toy_cool - dt)
	var top := (BIKE_SPRINT if sprint else BIKE) if riding else (SPRINT if sprint else WALK)
	var want := 0.0
	if moving:
		if stick != Vector2.ZERO and not riding and not run_pressed:
			# Inner stick gives fine control, mid travel a steady walk,
			# outer travel a continuous acceleration to the keyboard run.
			var strength := minf(1.0, amount)
			want = WALK * minf(strength / 0.45, 1.0)
			want += (SPRINT - WALK) * smoothstep(0.67, 1.0, strength)
		else:
			want = top * (minf(1.0, amount) if stick != Vector2.ZERO else 1.0)
	match toy:
		"swing":
			_swing_step(dt, f, s)
		"hang":
			speed = 0.0
			velocity = Vector3.ZERO
			if is_held("back") or Input.is_physical_key_pressed(KEY_DOWN) or stick.y > 0.5:     # back lets go
				toy = ""
				_toy_cool = 0.5
		"climb":                                 # up the last metre and a half, then onto the roof
			# Old: up in 0.36 s, then forward at 2.4 m/s until 0.5 s. Here the forward part waits until the feet
			# are over the edge (a capsule cannot pass through the roof's edge) and goes on until the body is past it.
			_climb_t += dt / 0.5
			var k := minf(1.0, _climb_t * 1.4)
			global_position.y = _climb_from + (_ledge + 0.05 - _climb_from) * k
			if k >= 1.0:
				global_position += _fwd(heading) * 2.4 * dt
				_climb_fwd += 2.4 * dt
			if _climb_fwd >= _climb_need:
				toy = ""
				velocity = Vector3.ZERO
		_:
			_move(dt, f, s, moving, sprint, want)
	dist_moved = Vector2(global_position.x - prev.x, global_position.z - prev.z).length()
	if dist_moved > 3.0:                         # placed by a tour or an elevator, not moved
		dist_moved = 0.0
	_step_end = global_position
	_physics_step = global_position - prev
	ground_speed = move_speed(_physics_step, dt)
	if _physics_step.length() > TELEPORT_STEP or (dist_moved > 0.0 and ground_speed == 0.0):
		_physics_step = Vector3.ZERO
	if not indoor and is_on_floor() and toy == "":
		_last_out = global_position
	if riding:
		bike_pos = global_position
		bike_heading = heading
	if is_on_floor():
		air_jump_used = false
	_net(dt)
	_camera(dt)


## The safety net (owner, 3 Dec 2026): a drop of NET_DROP below the last floor stood on, or below the world, puts
## the player back on that floor at once, with no fall, and logs where it happened so the hole can be found.
## Being placed (by a tour, a seat, the home's start spots) is not a fall: the drop is measured from where you were
## put, and a catch then goes back to the last floor stood on before (or the placement, if there was none).
func _net(dt: float) -> void:
	var p := global_position
	if _end_pos != Vector3.INF and _end_pos.distance_to(p) > 2.5 and velocity.length() * dt < 2.5:
		if _safe != Vector3.INF:
			_safe_before = _safe
		_safe = Vector3.INF                      # placed, not moved
		_placed = p
	if is_on_floor() and toy == "" and p.y > WORLD_BOTTOM:
		_safe_t += dt
		if _safe_t >= 0.25 or _safe == Vector3.INF:
			_safe_t = 0.0
			_safe = p
	else:
		var ref := _safe if _safe != Vector3.INF else _placed
		if (ref != Vector3.INF and p.y < ref.y - NET_DROP) or p.y < WORLD_BOTTOM:
			var back := _safe
			if back == Vector3.INF:
				back = _safe_before if _safe_before != Vector3.INF else ref
			if back == Vector3.INF or back.y < WORLD_BOTTOM:
				back = Vector3(p.x, 1.0, p.z)
			falls.append({"at": p, "back": back, "msec": Time.get_ticks_msec()})
			print("SAFETY NET: fell to (%.2f, %.2f, %.2f), put back at (%.2f, %.2f, %.2f)" % [p.x, p.y, p.z, back.x, back.y, back.z])
			global_position = back + Vector3(0, 0.05, 0)
			p = global_position
			_safe = back
			velocity = Vector3.ZERO
			speed = 0.0
			gliding = false
			if toy == "swing":
				_end_swing(true)
			toy = ""
	_end_pos = p


func _move(dt: float, f: float, s: float, moving: bool, sprint: bool, want: float) -> void:
	var on_floor := is_on_floor()
	# Charge jump: crouch while the key is held, spring when it is released.
	if extras.chargeJump and on_floor and not riding and not indoor and is_held("charge"):
		charge = minf(1.0, charge + dt / 1.1)
	elif charge > 0.0:
		if on_floor and not riding:
			velocity.y = JUMP + charge * 13.0
			_launched = true
			on_floor = false
			_air_jumps = 1 if extras.doubleJump else 0
		charge = 0.0
	var grip := 2.2 if riding else (9.0 if on_floor else 1.3)     # a bike winds up slowly; in the air you keep your momentum
	speed += (want * (0.25 if charge > 0.0 else 1.0) - speed) * minf(1.0, dt * grip)
	if moving and toy != "wallrun":
		var d := Basis(Vector3.UP, yaw) * Vector3(s, 0, -f)
		var turn := wrapf(atan2(-d.x, -d.z) - heading, -PI, PI)
		heading += clampf(turn, -2.6 * dt, 2.6 * dt) if riding else turn * minf(1.0, dt * (10.0 if on_floor else 4.0))
	# Wall run: sprint along a wall while in the air and gravity lets go for a moment.
	if toy == "" and extras.wallRun and not on_floor and not riding and sprint and moving and _toy_cool <= 0.0 and speed > 3.0 and _wall_beside():
		toy = "wallrun"
		_wr_t = 1.8
		velocity.y = maxf(velocity.y, 1.5)
	if toy == "wallrun":
		if _wr_t <= 0.0 or not sprint or not _wall_at(-_wr_n * 0.85):
			toy = ""
			_toy_cool = 0.35
		else:
			_wr_t -= dt
			var t := Vector3(_wr_n.z, 0, -_wr_n.x)            # along the wall, whichever way you were already going
			if t.dot(_fwd(heading)) < 0.0:
				t = -t
			heading = atan2(-t.x, -t.z)
			speed = maxf(speed, 7.5)
	var hv := _fwd(heading) * speed
	if drive != Vector3.ZERO:                    # tests walk the player like the keys would
		hv = Vector3(drive.x, 0, drive.z)
		heading = atan2(-hv.x, -hv.z)
		speed = hv.length()
		_driven = true
	elif _driven:
		_driven = false
		speed = 0.0
		hv = Vector3.ZERO
	velocity.x = hv.x
	velocity.z = hv.z
	# Ledge grab: reach a roof edge while falling and you catch it.
	if toy == "" and extras.ledgeGrab and not on_floor and not riding and velocity.y < 2.5 and _toy_cool <= 0.0:
		var top := _ledge_ahead()
		if not is_nan(top) and global_position.y > top - 1.95 and global_position.y < top - 0.4:
			toy = "hang"
			_ledge = top
			global_position.y = top - 1.55
			velocity = Vector3.ZERO
			speed = 0.0
			return
	gliding = false
	# On the floor and not jumping: no vertical speed of our own. Walking up a ramp (the stairs) the slide leaves an
	# upward speed in velocity; kept, it carried the body on over the top landing's edge (a bounce at a sprint).
	if on_floor and (velocity.y <= 0.0 or not _launched):
		velocity.y = 0.0
	else:
		if toy == "wallrun":
			velocity.y = maxf(velocity.y - 4.0 * dt, -0.9)
		else:
			velocity.y -= GRAVITY * dt                         # jump arc
		if extras.glider and not riding and velocity.y < -GLIDE_FALL and is_held("jump"):
			velocity.y = -GLIDE_FALL                           # the glider: hold jump to drift down
			gliding = true
	var was_floor := on_floor
	move_and_slide()
	# Over the top of a ramp (a flight's head) the step's motion carries on along the slope for the rest of the
	# frame, up into the air by a few mm, and the next frame's snap pulled it down: a bounce. Snap at once.
	if was_floor and not _launched and is_on_floor() and test_move(global_transform, Vector3(0, -SNAP, 0), _col) \
			and _col.get_normal().y >= cos(floor_max_angle) and _col.get_travel().y < -0.001:
		global_position += _col.get_travel()
	_launched = false
	if is_on_wall() and was_floor and hv.length() > 0.1:
		if not _step_up(hv * dt) and riding:
			speed *= 0.6                                       # a bike that hits a wall loses its speed
	if is_on_floor() and toy == "wallrun":
		toy = ""


## Step up onto a ledge no higher than STEP: room above, room ahead at that height, and a walkable top.
func _step_up(motion: Vector3) -> bool:
	var from := global_transform
	if test_move(from, Vector3(0, STEP, 0)):
		return false
	var up := from.translated(Vector3(0, STEP, 0))
	var ahead := motion.normalized() * maxf(motion.length(), 0.12)
	if test_move(up, ahead):
		return false
	var over := up.translated(ahead)
	if not test_move(over, Vector3(0, -STEP - 0.05, 0), _col):
		return false
	if _col.get_normal().y < 0.7:
		return false
	global_position = over.origin + _col.get_travel()
	return true


func _swing_step(dt: float, f: float, s: float) -> void:
	if not is_held("swing"):
		_end_swing(false)
		return
	_rope_len = maxf(_rope_min, _rope_len - 13.0 * dt)       # reel in
	_sv.y -= GRAVITY * dt
	_sv += Basis(Vector3.UP, yaw) * Vector3(s, 0, -f) * 5.0 * dt
	_sv *= 1.0 - 0.04 * dt
	var p := global_position + _sv * dt
	var a := p + Vector3(0, 1.3, 0) - _anchor
	var l := a.length()
	if l > _rope_len:                           # the rope is taut: stay on its arc and lose any outward speed
		a /= l
		var out := _sv.dot(a)
		if out > 0.0:
			_sv -= a * out
		p = _anchor + a * _rope_len - Vector3(0, 1.3, 0)
	var col := move_and_collide(p - global_position)
	if col:
		if col.get_normal().y > 0.7:            # the ground
			if _rope_len > _rope_min + 0.05:
				_sv.y = maxf(_sv.y, 0.0)        # still reeling in: towed along until it lifts you
			elif _sv.y <= 0.0:
				_end_swing(true)
				return
		else:                                   # bounce off a wall
			_sv.x *= -0.3
			_sv.z *= -0.3
	velocity = _sv
	speed = Vector2(_sv.x, _sv.z).length()
	if speed > 0.5:
		heading = atan2(-_sv.x, -_sv.z)
	var hand := global_position + Vector3(0, 1.35, 0)
	var d := _anchor - hand
	var rl := d.length()
	var y := d / rl
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_rope.global_transform = Transform3D(Basis(x, y * rl, z), hand + d * 0.5)


static func _fwd(h: float) -> Vector3:
	return Vector3(-sin(h), 0, -cos(h))


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = WALL_MASK
	return get_world_3d().direct_space_state.intersect_ray(_ray)


## A wall at chest height this far out (offset from the body's centre line).
func _wall_at(offset: Vector3) -> bool:
	return not _wall_hit(offset).is_empty()


func _wall_hit(offset: Vector3) -> Dictionary:
	var c := global_position + Vector3(0, 0.6, 0)
	var hit := _cast(c, c + offset)
	if hit.is_empty() or absf(Vector3(hit.normal).y) > 0.5:
		return {}
	return hit


## Is there a wall to run along, to one side? (old wallBeside: eight directions round the body, not head-on;
## here the sides are tried first and the wall's own normal is kept, so the run follows the wall.)
func _wall_beside() -> bool:
	for a in [PI / 2.0, -PI / 2.0, PI / 4.0, -PI / 4.0, 3.0 * PI / 4.0, -3.0 * PI / 4.0]:
		var d := Basis(Vector3.UP, heading + a) * Vector3(0, 0, -1)
		var hit := _wall_hit(d * 0.8)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			_wr_n = Vector3(n.x, 0, n.z).normalized()
			return true
	return false


## The top of a ledge just ahead (a wall in front and a walkable surface above it), or NAN.
func _ledge_ahead() -> float:
	var fw := _fwd(heading)
	var p := global_position
	var wall := _cast(p + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0) + fw * 0.8)
	if wall.is_empty():
		wall = _cast(p + Vector3(0, 0.5, 0), p + Vector3(0, 0.5, 0) + fw * 0.8)
	if wall.is_empty():
		return NAN
	var wp: Vector3 = wall.position
	_climb_need = Vector2(wp.x - p.x, wp.z - p.z).length() + 0.45      # over the edge: the wall, then a body's width
	var from := p + fw * 0.8 + Vector3(0, 2.0, 0)
	var hit := _cast(from, from - Vector3(0, 1.65, 0))
	if hit.is_empty() or Vector3(hit.normal).y < 0.7:
		return NAN
	return Vector3(hit.position).y


# ---- camera ---------------------------------------------------------------------------------------------------

func _camera(dt: float) -> void:
	# polish: coalesce high frequency touch deltas before moving the rendered view.
	# Indoors the eye travels horizontally behind the head. A sloped boom hits
	# stair soffits and lifts the eye abruptly when it clears each tread.
	_look_pitch = lerpf(_look_pitch, pitch, 1.0 - exp(-24.0 * dt)) if touch_ui and _arm_started else pitch
	_boom_pitch = lerpf(_boom_pitch, 0.0 if indoor else _look_pitch, 1.0 - exp(-12.0 * dt))
	var target := Quaternion.from_euler(Vector3(_boom_pitch, yaw, 0))
	if touch_ui and _arm_started:
		_pivot.quaternion = _pivot.quaternion.slerp(target, 1.0 - exp(-24.0 * dt))
	else:
		_pivot.quaternion = target
	cam.rotation.x = _look_pitch - _pivot.rotation.x
	# The camera's height follows the body smoothly: a step-up or a landing moves the body at once, the view eases
	# after it (never more than 0.35 m behind; a teleport snaps).
	var gy := global_position.y
	if absf(gy - _cam_y) > 1.0:
		_cam_y = gy
	else:
		_cam_y += (gy - _cam_y) * minf(1.0, dt * 14.0)
		_cam_y = clampf(_cam_y, gy - 0.35, gy + 0.35)
	var lag := _cam_y - gy
	if first_person:
		_pivot.position.y = (EYE_BIKE if riding else EYE) + lag
		arm.position = Vector3.ZERO
		arm.spring_length = 0.0
	else:
		_pivot.position.y = CAM_TARGET + lag
		var want := (CAM_DIST_BIKE if riding else CAM_DIST) + (0.9 if _portrait else 0.0)
		if selfie_camera: want = 1.5
		if indoor:
			want = minf(want, CAM_DIST_INDOOR)
		_cam_dist += (want - _cam_dist) * minf(1.0, dt * 4.0)
		# Last tick's collision distance is the starting point when a wall clears.
		# SpringArm still performs its sphere sweep before drawing this tick.
		var previous := minf(arm.spring_length, arm.get_hit_length())
		arm.spring_length = lerpf(previous, _cam_dist, 1.0 - exp(-5.5 * dt)) if _arm_started and previous < _cam_dist else _cam_dist
		if indoor and _arm_started:
			arm.spring_length = minf(arm.spring_length, previous + 1.8 * dt)
		# Over the shoulder, but never from inside a wall: shorten the offset to what is clear.
		var sh := SHOULDER * shoulder * (0.7 if indoor else 1.0)
		if selfie_camera: sh = 0.0
		var c := _pivot.global_position
		var side := _pivot.global_basis.x.normalized()
		var hit := _cast(c, c + side * (sh + signf(sh) * 0.3))
		if not hit.is_empty():
			sh = signf(sh) * maxf(0.0, c.distance_to(Vector3(hit.position)) - 0.3)
		arm.position = Vector3(sh, 0, 0)
		if indoor and velocity.length_squared() > 0.04:
			# Sweep the next part of the walking path, giving the boom time to
			# retract before a doorway jamb crosses the line of sight.
			var stride := velocity.limit_length(6.5) * 0.20
			_camera_probe.transform = Transform3D(Basis.IDENTITY, arm.global_position + stride)
			_camera_probe.motion = arm.global_basis.z * _cam_dist
			_camera_probe.collision_mask = arm.collision_mask
			var sweep := get_world_3d().direct_space_state.cast_motion(_camera_probe)
			var ahead := maxf(0, sweep[0] * _cam_dist - arm.margin)
			if sweep[0] < 1 and ahead < arm.spring_length:
				arm.spring_length = lerpf(previous, ahead, 1 - exp(-16 * dt))
	_arm_started = true
	cam.near = 0.1 if (indoor or first_person) else 0.25
	var fov := _base_fov + (minf(7.0, (speed - 5.0) * 1.2) if speed > 5.0 else 0.0)     # widen a little at speed
	if absf(fov - cam.fov) > 0.05:
		cam.fov += (fov - cam.fov) * minf(1.0, dt * 5.0)
	_camera_height = _pivot.position.y
	cam_hides_body = first_person or (arm.spring_length > 0.0 and arm.get_hit_length() < 0.7)
	if bike:
		bike.visible = riding or not indoor
		bike.place(bike_pos, bike_heading, riding, dist_moved if riding else 0.0)


## Ground speed of the player's body from one physics step, 0 for a teleport (tours, elevators, respawns): a jump
## faster than TELEPORT_SPEED or longer than TELEPORT_STEP in one frame. Above the fastest real move (player.gd
## BIKE_SPRINT 11 m/s; on foot SPRINT 4.5) with margin.
static func move_speed(step: Vector3, dt: float) -> float:
	var d := Vector2(step.x, step.z).length()
	var spd := d / maxf(dt, 1e-4)
	if spd > TELEPORT_SPEED or step.length() > TELEPORT_STEP:
		return 0.0
	return spd


## Draw the body, boom and bike at the same point between completed physics ticks.
func render_offset() -> Vector3:
	if global_position != _step_end or frozen:
		return Vector3.ZERO
	return _physics_step * (Engine.get_physics_interpolation_fraction() - 1.0)


func _process(_dt: float) -> void:
	var offset := render_offset()
	_pivot.position = Vector3.UP * _camera_height + offset
	if riding:
		bike.global_position = bike_pos + offset


## For the prompt and the touch Use button: [action, words] for what E / jump / R would do now.
func prompt() -> Array:
	if indoor or frozen or sit_anim != "":
		return ["", ""]
	match toy:
		"hang":
			return ["jump", "Climb up"]
		"swing":
			return ["swing", "Let go"]
		"wallrun":
			return ["jump", "Kick off"]
	if riding:
		return ["bike", "Get off"]
	if global_position.distance_to(bike_pos) < BIKE_REACH:
		return ["bike", "Ride"]
	return ["callBike", "Call bike"]
