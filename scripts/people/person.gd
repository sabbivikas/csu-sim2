extends Node3D
## One person drawn with the shared rig: a Skeleton3D with the 22 Mixamo bones of rig.gd and one skinned mesh built
## from a look (body_mesh.gd), so a person is one draw call (two while holding a prop). Used for the player,
## other players, roommates, teachers and anyone close; crowds far away use crowd_mm.gd instead.
##
##   var p = preload("res://scripts/people/person.gd").new()
##   p.set_look(look)            # a look Dictionary (look.gd); winter = true dresses it for winter
##   p.play("walk")              # anim.gd ANIMS: idle walk run jump sit sit_eat carry_tray queue_idle wave sleep lean_wall ...
##   p.set_speed(1.4)            # m/s over the ground: drives the stride (feet do not slide) and idle/walk/run
##   p.indoor = true             # lit like the rooms around it instead of by the sun
##   p.play_emote("dance1")      # wave, dance1, dance2, dance3 (dance = dance1), yawn; stop_emote(); emote_length(e)
## The node's origin is between the feet; it faces -Z.
##
## Animation (DESIGN.md "People animation"): Mixamo clips (clips.gd, streamed in after start) on the 22 bones,
## anim.gd's procedural poses for what no clip covers and until the clips arrive. A cheap layered controller per
## person instead of an AnimationTree:
##   - locomotion: Standing Idle, Unarmed Walk Forward, Jogging and Running (2) blended by measured ground speed,
##     travel stripped at bake and played at speed / stride (1.4 m/s walk, ~3.5 jog, 6.5 sprint);
##   - transitions: Start / Stop Walking (by distance), Left / Right Turn 90 on the spot (by angle), Stand To Sit /
##     Sit To Stand, Jump / Falling Idle / Falling To Landing in the air;
##   - upper-body layers: Box Idle (tray), Ascending Stairs on stairs, Waving, and the moments (Button Pushing,
##     door clips: play_emote("button" / "door_in" / "door_out")); seated Typing / Writing / Asking Question;
##   - feet: foot locking and two-bone leg IK onto the ground under each foot (rays on IK_MASK = 1|4|16|128: floors
##     and the visible stair treads, never the smooth stair ramp on layer 64), Hips dropped to the lower foot, a
##     landing foot moved off a nosing onto one tread, strides warped to the treads on stairs.
## The person measures its own motion (vertical speed, turn rate), so the player, NPCs, roommates and remote
## players all get it without extra calls.

const FaceMotion := preload("res://scripts/wardrobe2_heads/expression.gd") # wardrobe2
var _expression := FaceMotion.new()

const HandAttachment = preload("res://scripts/food/hand_attachment.gd")
var _food_hand: HandAttachment

const Look := preload("res://scripts/people/look.gd")
const Anim := preload("res://scripts/people/anim.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Rig := preload("res://scripts/people/rig.gd")

## Beyond this distance from the camera the person is handed to a shared crowd_mm.gd (baked poses, low detail).
var lod_distance := 25.0
## Not drawn beyond this (metres).
var view_distance := 160.0
var indoor := false:
	set(v):
		if v == indoor:
			return
		if _far_id != 0: # styles: unregister from the previous indoor/outdoor crowd
			_set_far(false)
		indoor = v
		if winter and not look.is_empty(): # styles
			_rebuild()
		if _mesh:
			_mesh.material_override = material(indoor, anim == "sit_floor") # wardrobe2
			_prop.material_override = material(indoor)
var preview_outdoors := false # styles
var winter := false:
	set(v):
		if v != winter:
			winter = v
			_rebuild()
var look: Dictionary = {}
var anim := "idle"
var speed := 0.0

signal posed(dt: float)

var skeleton: Skeleton3D
var _visual: Node3D
const ClothMotion := preload("res://scripts/wardrobe2/motion.gd")
var _cloth_motion: ClothMotion # wardrobe2
var _mesh: MeshInstance3D
var _prop: MeshInstance3D
var _lod := -1
var _phase := 0.0
var _t := 0.0
var _pose := PackedFloat32Array()        # procedural (anim.gd Euler)
var _pq := Clips.new_pose()               # the same as a quat pose
var _qp := Clips.new_pose()               # the target pose this frame (clips + procedural layers)
var _from := Clips.new_pose()             # snapshot when the animation changed
var _out := Clips.new_pose()              # what the skeleton shows
var _ta := Clips.new_pose()
var _tb := Clips.new_pose()
var _te := PackedFloat32Array()
var _blend := 1.0
var _blend_time := 0.2
var _prop_kind := ""

static var _skin: Skin
static var _mats := {}
static var _props := {}


## Drop the shared resources (skin, materials, props). Call at shutdown: static variables are otherwise freed
## after the rendering server has gone, which prints RID errors at exit.
static func release() -> void:
	_skin = null
	_mats.clear()
	_props.clear()
	_crowds.clear()
	_all.clear()
	Clips.release()
	preload("res://scripts/people/crowd_mm.gd").release()


static func material(is_indoor: bool, floor_seat := false) -> ShaderMaterial:
	var key := int(is_indoor) + 2 * int(floor_seat) # wardrobe2
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/people_skin.gdshader")
		m.set_shader_parameter("indoor", is_indoor)
		m.set_shader_parameter("wardrobe2_floor_seat", floor_seat)
		m.set_shader_parameter("styles_fabric",preload("res://scripts/wardrobe/pieces.gd").fabric()) # styles
		m.set_shader_parameter("wardrobe2_weave",BodyMesh.Clothing.textile()) # wardrobe2
		_mats[key] = m
	return _mats[key]


static func shared_skin() -> Skin:
	if _skin == null:
		_skin = Rig.make_skin()
	return _skin


func _init() -> void:
	# After whatever moves or turns it this frame (avatar.gd, NPC walkers: priority 0), so the feet are placed for
	# where it is drawn; before net.gd's poser (100).
	process_priority = 10
	_pose.resize(Anim.N * 3 + 3)
	_te.resize(Anim.N * 3 + 3)
	_expression.seed_offset = float(get_instance_id() % 547) * .089 # wardrobe2
	_rng.seed = get_instance_id()
	_toff = _rng.randf() * 60.0
	_next_variant = _rng.randf_range(7.0, 16.0)
	if _rng.randf() < 0.12:
		_walk_clip = "catwalk"
	_arm_swing = _rng.randf_range(0.82, 1.22)
	_gait_roll = _rng.randf_range(0.65, 1.25)
	_gait_bob = _rng.randf_range(0.75, 1.2)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	skeleton = Rig.make_skeleton()
	_visual.add_child(skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Body"
	_prop = MeshInstance3D.new()
	_prop.name = "Prop"
	_prop.visible = false
	for mi in [_mesh, _prop]:
		skeleton.add_child(mi)
		mi.skin = shared_skin()
		mi.skeleton = NodePath("..")
		mi.material_override = material(indoor, mi == _mesh and anim == "sit_floor")
		mi.visibility_range_end = view_distance
		mi.custom_aabb = AABB(Vector3(-0.8, -0.2, -0.8), Vector3(1.6, 2.4, 1.6))
	if look.is_empty():
		look = Look.defaults()


func _ready() -> void:
	_rebuild()
	_lpos = global_position
	_lyaw = global_rotation.y
	_apply(0.0)


func set_look(l: Dictionary) -> void:
	look = Look.clean(l)
	_rebuild()


func play(a: String, blend_time := 0.2) -> void:
	if a == anim or not Anim.ANIMS.has(a):
		return
	var was: String = Anim.ANIMS[anim][0]
	var now: String = Anim.ANIMS[a][0]
	# Walk, run and idle share one continuously sampled locomotion blend.
	if Anim.ANIMS[anim] == Anim.ANIMS[a]:
		anim = a
		return
	# Restart a fade from its current clip pose. The rendered pose already has
	# ground correction and additive motion, which will be applied again below.
	Clips.blend(_from, _qp, smoothstep(0.0, 1.0, _blend), _from)
	if was == "air" and now != "air":
		_land = 1.0
		_land_k = clampf(-_vy_air / 6.0, 0.35, 1.0)    # harder landings squash further
		_land_t = float(Clips.info("land").get("touch", 0.3)) - 0.03 if Clips.ready() and Clips.has("land") else -1.0
	elif now == "air" and was != "air":
		_air_t = 0.0
		_air_new = true                                 # takeoff or stepping off: decided when it first moves
		_takeoff = true
		blend_time = minf(blend_time, 0.06)             # the takeoff crouch shows at once
	_sit_c = ""
	if was == "auto" and now == "sit" and Clips.ready() and Clips.has("stand_to_sit"):
		_sit_c = "stand_to_sit"                         # Stand To Sit, then the seated clip
	elif was == "sit" and now == "auto" and Clips.ready() and Clips.has("sit_to_stand"):
		_sit_c = "sit_to_stand"
	if _sit_c != "":
		_sit_t = 0.0
		var g0: String = Anim.ANIMS[a][1] if now == "sit" else Anim.ANIMS[anim][1]
		_sit_desk = not (g0 in ["", "talk"])            # at a desk or table: no stepping through it
		blend_time = 0.15
	elif now != was and (now in ["sit", "floor", "lie"] or was in ["sit", "floor", "lie"]):
		blend_time = maxf(blend_time, 0.5)              # sitting down and standing up take a moment
	_getup = 0.0 if (was == "floor" and now == "auto" and Clips.has("get_up")) else -1.0
	anim = a
	if _mesh and (was == "floor" or now == "floor"): # wardrobe2: floor contact for coat and skirt hems
		_mesh.material_override = material(indoor, now == "floor")
	_blend = 0.0
	_blend_time = maxf(blend_time, 0.001)
	_variant_w = 0.0
	_variant = ""
	_set_prop()


## An emote (emotes and the net part's remote players): "wave", "dance1".."dance3" ("dance" = dance1), "yawn".
## It plays over whatever the person is doing and stops by itself (wave, yawn) or after 8 s / when they move.
func play_emote(e: String) -> void:
	if e == "dance":
		e = "dance1"
	if e in MOMENT_CLIP and not (Clips.ready() and Clips.has(e)):
		return
	if not Anim.EMOTES.has(e) and not (e in MOMENT_CLIP):
		e = "wave"
	# An explicit gesture replaces the previous idle pose, which can tilt the hips
	# and pull an otherwise raised hand down even after the wave has blended in.
	_variant = ""
	_variant_w = 0.0
	_still = 0.0
	_set_prop()
	_emote = e
	_emote_last = e
	_emote_t = 0.0
	_emote_serial += 1


## The local player's own emote (keys / touch button): plays it and tells the net part, so everyone near sees it.
func emote_local(e: String) -> void:
	play_emote(e)
	var m: Node = get_tree().current_scene if is_inside_tree() else null
	if m and "features" in m and m.features is Dictionary and m.features.has("net") and m.features.net.has_method("send_emote"):
		m.features.net.send_emote(_emote)


func stop_emote() -> void:
	_emote = ""


## Seconds an emote plays (the net part holds remote players' emotes this long): whole clip cycles once the
## clips are loaded (EMOTE_PLAYS), anim.gd's procedural lengths until then.
func emote_length(e: String) -> float:
	if e == "dance":
		e = "dance1"
	Clips.request()
	if e in MOMENT_CLIP:
		return Clips.info(e).length if Clips.ready() and Clips.has(e) else 0.0
	if not Anim.EMOTES.has(e):
		e = "wave"
	if _emote_clip(e):
		return Clips.info(e).length * float(EMOTE_PLAYS.get(e, 1))
	return float(Anim.EMOTES[e][0])


func _emote_clip(e: String) -> bool:
	return (e in EMOTE_CLIP or e in MOMENT_CLIP) and Clips.ready() and Clips.has(e)


func emote() -> String:
	return _emote


func set_speed(v: float) -> void:
	speed = v


## Triangles of the mesh currently drawn (for budgets).
func triangles() -> int:
	return BodyMesh.triangles(_dressed(), maxi(_lod, 0))


func _dressed() -> Dictionary:
	return Look.winter_dress(look) if winter and (not indoor or preview_outdoors) else Look.outer_layer(look) # styles


func _rebuild() -> void:
	if not is_inside_tree() and _lod < 0:
		return
	var l := _dressed()
	var lod := 0
	_mesh.mesh = BodyMesh.person_mesh(l, lod)
	if _far_id != 0:
		_far_crowd().set_look(_far_id, l)
	var w := 1.0
	var d := 0.99
	match l.body:
		"broad": w = 1.16; d = 1.1
		"f": w = 0.91
		"slim": w = 0.84
	var h := 1.075 if l.height == "tall" else (0.92 if l.height == "short" else 1.0)
	_visual.scale = Vector3(w, h, d)
	_lod = lod


func follow_food(mesh: MeshInstance3D, kind: String, remaining: float) -> void:
	if not _food_hand:
		_food_hand = HandAttachment.new()
	_food_hand.follow(skeleton, mesh, kind, remaining)


func _set_prop() -> void:
	var g: String = Anim.ANIMS[anim][1]
	var kind: String = Anim.PROP.get(g, "")
	if has_meta("food_in_hand") and kind in ["tray", "cup", "fork"]: # codex/food: the purchased mesh occupies this hand.
		kind = ""
	if _variant in ["text", "phone_call"] and _variant_w > 0.3:
		kind = "phone"
	# The tray and the laptop are placed for the clip that holds them (Box Idle, Typing) once the clips are in.
	var key := kind
	var clip: String = PROP_CLIP.get(kind, "")
	if clip != "" and Clips.ready() and Clips.has(clip):
		key = kind + "@" + clip
	if key == _prop_kind:
		return
	_prop_kind = key
	_prop.visible = kind != ""
	if kind != "":
		if not _props.has(key):
			var held := PackedFloat32Array()
			if key != kind:
				held = Clips.new_pose()
				Clips.sample(clip, 0.0, held)
			_props[key] = BodyMesh.prop_mesh(kind, held)
		_prop.mesh = _props[key]


func _process(dt: float) -> void:
	Clips.request()
	_t = fmod(_t + dt, Anim.LOOP * 100.0)
	_phase = fmod(_phase + speed * dt * Anim.stride_rate(speed), TAU)
	_blend = minf(1.0, _blend + dt / _blend_time)
	_measure(dt)
	var cam := get_viewport().get_camera_3d()
	if cam and is_visible_in_tree():
		var dist := cam.global_position.distance_to(global_position)
		_dist = dist
		_rank_all()
		var far := (dist > lod_distance or not _near_ok) and not always_near
		if far != (_far_id != 0):
			_set_far(far)
		if far:
			if _cloth_motion: # wardrobe2
				_cloth_motion.queue_free()
				_cloth_motion = null
				_mesh.material_override = material(indoor, anim == "sit_floor") # wardrobe2
			_emote_tick(dt)
			_emote_w = 1.0 if _emote != "" else 0.0
			if dist < view_distance:
				var c: Node3D = _far_crowd()
				c.set_xform(_far_id, global_transform)
				c.set_anim(_far_id, anim)
				c.set_speed(_far_id, speed)
				_far_emote_sync(c)
			return
	elif _far_id != 0:
		_set_far(false)
	_apply(dt)
	posed.emit(dt)
	_expression.step(_mesh, dt, anim, _emote, has_meta("food_in_hand") or Anim.PROP.has(Anim.ANIMS[anim][1])) # wardrobe2
	if cam and is_visible_in_tree() and (always_near or _dist < 10.0) and _mesh.mesh and _mesh.mesh.get_meta("wardrobe2_flexible",false): # wardrobe2
		if not _cloth_motion:
			_cloth_motion = ClothMotion.new()
			_visual.add_child(_cloth_motion)
			_cloth_motion.setup(skeleton,_mesh)
		_cloth_motion.follow(material(indoor, anim == "sit_floor"))
	elif _cloth_motion:
		_cloth_motion.queue_free()
		_cloth_motion = null
		_mesh.material_override = material(indoor, anim == "sit_floor") # wardrobe2


## Skeletons are the expensive part (about 0.5 ms of render CPU each on the desktop bench, docs/parts/avatar.md):
## only the `max_near` people nearest the camera get one; the rest are drawn by the shared crowd even when close.
static var max_near := 8
## The player's own body: always a full skeleton, whatever the budget.
var always_near := false
var _dist := 0.0
var _near_ok := true
static var _all: Array = []
static var _ranked_frame := -1


func _styles_refresh() -> void: # styles
	_rebuild()


func _enter_tree() -> void:
	add_to_group("styles_meshes") # styles
	_all.append(self)


static func _rank_all() -> void:
	var f := Engine.get_process_frames()
	if f - _ranked_frame < 8 and f >= _ranked_frame:      # re-ranked every 8 frames
		return
	_ranked_frame = f
	_all.sort_custom(func(a, b): return a._dist < b._dist)
	var n := 0
	for p in _all:
		if not p.always_near and not p.is_visible_in_tree():
			p._near_ok = false            # hidden (e.g. NPCs of an interior not shown) hold no full-character slot
			continue
		p._near_ok = n < max_near
		if not p.always_near:
			n += 1


## Far away a person is drawn by a shared crowd (crowd_mm.gd: baked poses, one draw call per body shape) instead
## of its own skeleton, which costs far more per person in this renderer (docs/parts/avatar.md, measured).
var _far_id := 0
static var _crowds := {}


func _far_crowd() -> Node3D:
	var key := "%d|%d" % [int(indoor), get_viewport().get_instance_id()]
	var c = _crowds.get(key)
	if c == null or not is_instance_valid(c):
		c = preload("res://scripts/people/crowd_mm.gd").new()
		c.name = "PeopleFar"
		c.indoor = indoor
		c.lod_distance = 0.0           # everything it draws is already far: low detail only
		var host: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
		host.add_child(c)
		_crowds[key] = c
	return c


## Far away the emote is shown by the crowd's emote rows (crowd_mm.gd set_emote): sent when it starts or stops.
var _far_sent := ""
var _far_c: Node3D = null        # the crowd drawing this person while far
var _emote_serial := 0
var _far_serial := -1


func _far_emote_sync(c: Node3D) -> void:
	if _emote == _far_sent and (_emote == "" or _emote_serial == _far_serial):
		return
	_far_sent = _emote
	_far_serial = _emote_serial
	c.set_emote(_far_id, _emote, _emote_t, emote_length(_emote) if _emote != "" else 0.0)


func _set_far(on: bool) -> void:
	if on and _far_id == 0:
		var c := _far_crowd()
		_far_sent = ""
		_far_c = c
		_far_id = c.add(_dressed(), global_transform, anim, speed)
		_mesh.visible = false
		_prop.visible = false
	elif not on and _far_id != 0:
		if _far_c != null and is_instance_valid(_far_c):    # the crowd it joined (indoor may have changed since);
			_far_c.remove(_far_id)                          # not re-created while the scene is torn down
		_far_c = null
		_far_id = 0
		_mesh.visible = true
		_prop.visible = _prop_kind != ""


func _exit_tree() -> void:
	_all.erase(self)
	if _far_id != 0:
		_set_far(false)


# ---- animation controller ----------------------------------------------------------------------------------------

## Lock planted feet to the ground (two-bone IK) on people with a skeleton. Off: the clips' own foot motion only.
var foot_lock := true
var _rng := RandomNumberGenerator.new()
var _toff := 0.0                 # each person's own offset into the long clips (not everyone texting in step)
var _cyc := 0.0                  # gait cycles walked (locomotion clips are aligned: cycle 0 = left foot lands)
var _still := 0.0                # seconds standing still
var _variant := ""               # an idle variety clip playing now (look, text, phone_call) or "yawn"
var _variant_t := 0.0
var _variant_len := 0.0
var _variant_w := 0.0
var _next_variant := 10.0
var _emote := ""
var _emote_last := ""
var _emote_t := 0.0
var _emote_w := 0.0
var _getup := -1.0               # seconds into the get-up clip (standing up from the floor), -1 = not
var _land := 0.0                 # landing squash, 1 -> 0 over LAND_SECS
var _land_k := 1.0               # how hard (0.35 soft step down .. 1 a fall from a jump)
const LAND_SECS := 0.5
var _air_t := 0.0                # seconds in the air
var _air_new := false
var _takeoff := false            # left the ground going up (a jump), not stepping off a ledge
var _vy := 0.0                   # measured vertical speed (m/s), smoothed
var _vy_air := 0.0               # vertical speed while in the air (for the landing)
var _yaw_rate := 0.0
var _dyaw := 0.0                 # radians turned this frame
var _prev_speed := 0.0
var _walk_clip := "walk"         # a few NPCs walk the catwalk walk
var _arm_swing := 1.0            # individual upper-body variation; stride and foot contacts stay clip-driven
var _gait_roll := 1.0
var _gait_bob := 1.0
var _stand_t := 0.0              # seconds standing still (speed under 0.05)
var _start_d := -1.0             # metres into start_walk (-1 = not starting)
var _start_w := 0.0
var _stop_t := -1.0              # seconds into stop_walk (-1 = not stopping)
var _stop_w := 0.0
var _turn_c := ""                # turn clip playing ("turn_l", "turn_r") or ""
var _turn_a := 0.0               # radians turned since it started
var _turn_t := 0.0
var _turn_still := 0.0
var _turn_w := 0.0
var _sit_c := ""                 # stand_to_sit / sit_to_stand playing, or ""
var _sit_t := 0.0
var _sit_desk := false           # the seat is at a desk: the transition stays close to the seat
var _land_t := -1.0              # seconds into the land clip (-1 = none)
var _land_cw := 0.0              # its weight this frame
var _gnd := [0.0, 0.0]           # foot IK: ground under each foot [right, left], model space, smoothed
var _gnd_hips := 0.0
var _warp := 1.0                 # stride warp: feet's forward reach from the Hips scaled (shorter steps on stairs)
## Foot IK on the ground under each foot (rays, IK_MASK). Tests without colliders see flat ground.
var foot_ik := true
static var _ray: PhysicsRayQueryParameters3D
var _stair := 0.0                # -1 down .. +1 up
var _lpos := Vector3.ZERO
var _lyaw := 0.0
var _lock := [{"on": false, "w": 0.0, "at": Vector3.ZERO, "kind": 0}, {"on": false, "w": 0.0, "at": Vector3.ZERO, "kind": 0}]
## Last frame's planted-foot data for tests: world positions of the sole points.
var feet_world: Array = [Vector3.ZERO, Vector3.ZERO]

const ARMS := Rig.ARMS
const ARMS_HEAD := Rig.ARMS_HEAD
const UPPER := Rig.UPPER
## Standing gestures the clips cover themselves (otherwise anim.gd's arms are laid over the clip's legs).
const CLIP_GESTURE := {"": "idle", "phone": "text", "talk": "talk", "lean_wall": "lean"}
## Standing gestures whose arms come from a clip laid over the legs (Box Idle holds the tray at the waist).
## Props placed in a clip's pose (BodyMesh.prop_mesh) when that clip plays them.
const PROP_CLIP := {"tray": "tray", "laptop": "typing"}
const ARMS_CLIP := {"tray": "tray"}
## Seated gestures with their own clip (the rest: Seated Idle with anim.gd's arms holding the prop).
const SIT_CLIP := {"": "sit", "talk": "sit_talk", "type": "typing", "write": "writing", "raise": "ask"}
## Emotes played from clips once loaded (Waving: one raised hand, arms and head only).
const EMOTE_CLIP := ["wave", "dance1", "dance2", "dance3", "yawn"]
## Moments played from clips over the legs (arms, head and spine): pushing a button, opening a door. Only once the
## clips are loaded (play_emote ignores them before); far people do not show them.
const MOMENT_CLIP := ["button", "door_in", "door_out"]
const EMOTE_PLAYS := Clips.EMOTE_PLAYS
## Foot IK rays: the walkable layers (1 outdoors, 4 interiors, 16 loose things) and 128, the visible stair treads'
## colliders, never 64 (the invisible smooth ramp under each staircase that the player's capsule rides on), so the
## feet land on real treads.
const IK_MASK := 1 | 4 | 16 | 128
## A foot is planted (and locked) while its lowest sole point is within 1.5 cm of the floor (rig.gd's sole points sit
## at 8 mm standing).
const PLANTED := 0.023
const FOOT_FLAT := 0.21                   # heel to toe tip on the ground, metres
const SOLE_Y := 0.008
## Stairs: metres walked per gait cycle (two steps: two 28 cm treads).
const STAIR_CYCLE := 0.56
## Ascending Stairs' bones laid over the walk going up.
const CLIMB_UPPER := [Rig.SPINE, Rig.SPINE1, Rig.SPINE2, Rig.NECK, Rig.HEAD, Rig.L_SHOULDER, Rig.L_ARM, Rig.L_FOREARM,
	Rig.L_HAND, Rig.R_SHOULDER, Rig.R_ARM, Rig.R_FOREARM, Rig.R_HAND]
## What NPCs do now and then while standing still (clips; the player's own body only looks around or yawns).
const NPC_VARIETY := ["look", "text", "phone_call", "look", "yawn", "sad", "warm_up"]


## The person's own motion: vertical speed (stairs, jumps, landings) and turn rate (leaning into turns).
func _measure(dt: float) -> void:
	if dt <= 0.0:
		return
	var p := global_position
	var v := (p - _lpos) / dt
	var yaw := global_rotation.y
	var dyaw := wrapf(yaw - _lyaw, -PI, PI) / dt
	_lpos = p
	_lyaw = yaw
	if v.length() > 20.0:            # placed (teleports, tours)
		v = Vector3.ZERO
		dyaw = 0.0
	_dyaw = dyaw * dt
	var k := 1.0 - exp(-10.0 * dt)
	_vy = lerpf(_vy, v.y, k)
	_yaw_rate = lerpf(_yaw_rate, clampf(dyaw, -8.0, 8.0), 1.0 - exp(-6.0 * dt))
	var legs: String = Anim.ANIMS[anim][0]
	if legs == "air":
		_vy_air = minf(_vy, v.y)        # the speed it comes down at (the smoothed one lags)
		if _air_new and (absf(v.y) > 0.3 or _air_t > 0.1):     # the first frame it moves up or down
			_air_new = false
			_takeoff = v.y > 0.3
			if _takeoff:
				_vy = maxf(_vy, v.y)     # the push-off is instant: do not ease into it
				_air_t = 0.0
		_air_t += dt
	var st := 0.0
	if legs == "auto" and speed > 0.3 and absf(_vy) > 0.25 and absf(_vy) < 4.0:
		st = clampf(_vy / maxf(speed, 0.5) * 1.6, -1.0, 1.0)     # slope of the path: stairs are about 30 degrees
	_stair = lerpf(_stair, st, 1.0 - exp(-5.0 * dt))
	if _land > 0.0:
		_land = maxf(0.0, _land - dt / LAND_SECS)


func _apply(dt: float) -> void:
	var spec: Array = Anim.ANIMS[anim]
	var legs: String = spec[0]
	var g: String = spec[1]
	if Clips.ready():
		_clip_layer(legs, g, dt)
	else:
		_qp = _procedural_pose().duplicate()
	_emote_layer(dt)
	if _blend < 1.0:
		Clips.blend(_from, _qp, smoothstep(0.0, 1.0, _blend), _out)
	else:
		_out = _qp.duplicate() # wardrobe2: copy the packed pose before applying IK.
	_additive(legs)
	# Whole-body emotes, the stepping idle clips (Sad Idle, Warming Up) and the clips that step on their own (turns,
	# standing up, landing) place the feet themselves: let go smoothly.
	var own := maxf(maxf(_emote_w if _emote_whole() else 0.0, _variant_w if _variant in ["sad", "warm_up"] else 0.0),
		1.0 if _sit_c != "" else 0.0)
	var lock_k := 1.0 - smoothstep(0.0, 0.6, own)
	if legs == "auto" and _getup < 0.0 and dt > 0.0 and (foot_lock or foot_ik):
		_feet(dt, lock_k)
	else:
		for side in 2:
			_lock[side].on = false
			_lock[side].w = 0.0
			_gnd[side] = 0.0
		_gnd_hips = 0.0
	if _food_hand and g in ["eat", "drink"]:
		_food_hand.reach_mouth(_out)
	_prev_speed = speed
	for b in Rig.N:
		skeleton.set_bone_pose_rotation(b, Rig.q(_out, b))
	skeleton.set_bone_pose_position(Rig.HIPS, Rig.POS[Rig.HIPS] + Rig.off(_out))


## wardrobe2: a complete sampled clip already supplies all 22 joints. Compute
## the procedural pose only when an animation needs its fallback or arm layer.
func _procedural_pose() -> PackedFloat32Array:
	Anim.pose(anim, _phase, _t, speed, _pose)
	if Anim.ANIMS[anim][0] == "air":
		_air(_pose)
	Clips.from_euler(_pose, _pq)
	return _pq


## Jumping and falling before the clips arrive (hand-made, anim.gd air_pose): takeoff crouch springing open, arms up
## and knees tucked at the top, legs reaching down and arms out coming down.
func _air(e: PackedFloat32Array) -> void:
	Anim.air_pose(e, _vy, _air_t, _takeoff)


## Clips for the legs and body; procedural arms where the gesture holds something or points.
func _clip_layer(legs: String, g: String, dt: float) -> void:
	match legs:
		"auto":
			_locomotion(g, dt)
			if ARMS_CLIP.has(g) and Clips.has(ARMS_CLIP[g]):
				Clips.sample(ARMS_CLIP[g], _t + _toff, _tb)
				Clips.blend_bones(_qp, _tb, ARMS_HEAD, 1.0)
			elif not CLIP_GESTURE.has(g) or not Clips.has(CLIP_GESTURE[g]):
				Clips.blend_bones(_qp, _procedural_pose(), ARMS_HEAD, 1.0)
			elif g == "phone" and speed > 0.3 and not Clips.has("walk_text"):
				Clips.blend_bones(_qp, _procedural_pose(), ARMS_HEAD, 1.0)
			_transitions(g, dt)
			_sit_layer(dt)
			_land_layer(dt)
		"sit":
			var c: String = SIT_CLIP.get(g, "sit_desk")
			if c == "sit" and _walk_clip == "catwalk" and Clips.has("sit_alt"):
				c = "sit_alt"                      # the owner's Sitting for some (the ones who also walk the catwalk)
			if not Clips.has(c):
				c = "sit_desk" if Clips.has("sit_desk") else "sit"
			Clips.sample(c, _t + _toff, _qp)
			if not SIT_CLIP.has(g) or (g == "talk" and not Clips.has("sit_talk")):
				Clips.blend_bones(_qp, _procedural_pose(), ARMS_HEAD, 1.0)
			_sit_layer(dt)
		"air":
			if Clips.has("jump") and Clips.has("fall"):
				_air_clips(dt)
			else:
				_qp = _procedural_pose().duplicate()
		"lie":
			if Clips.has("sleep"):                 # Laying Sleeping: on the back, head toward +Z, as _lying()
				Clips.sample("sleep", _t + _toff, _qp)
			else:
				_qp = _procedural_pose().duplicate()
		_:
			_qp = _procedural_pose().duplicate()


## Locomotion by ground speed: Standing Idle, Unarmed Walk Forward (1.4 m/s), Jogging (3.5 m/s, with some of the
## sprint's long stride mixed in), Running (the sprint, 5-6.5 m/s). Every gait is played by distance (the gait cycle
## advances by the metres walked over the blended stride length), so the feet do not slide at any speed.
## Stairs: the walk's legs with whole treads a step (one up to 1.1 m/s, two up to 4 m/s, then three: STAIR_CYCLE is
## a gait cycle of one tread a step), foot IK putting each foot on a real tread (_feet), and going up Ascending Stairs'
## upper body (the lean and arms of climbing). Its legs do not fit our stairs: Mixamo's stair is 43 degrees with
## 23 cm risers (ours 17 / 28 cm, 31 degrees), so its feet would land between our treads. Going down: the walk only
## (Mixamo's Descending Stairs keeps both feet on one level while the Hips sink: a squat, see tools/anim/bake.gd).
func _locomotion(g: String, dt: float) -> void:
	var s := speed
	var texting := g == "phone" and s < 2.0 and Clips.has("walk_text")
	var walk := "walk_text" if texting else ("walk" if always_near or not Clips.has(_walk_clip) else _walk_clip)
	var w_move := smoothstep(0.05, 0.5, s)
	var w_jog := 0.0 if texting or not Clips.has("jog") else smoothstep(1.7, 2.4, s)
	var w_run := 0.0 if texting else smoothstep(2.0, 6.0, s)
	var up := smoothstep(0.25, 0.6, _stair) * (1.0 - smoothstep(2.5, 3.5, s)) if Clips.has("stairs_up") else 0.0
	var on_stairs := smoothstep(0.25, 0.6, absf(_stair))
	var stride := Clips.cycle_length(walk)
	if w_jog > 0.0:
		stride = lerpf(stride, Clips.cycle_length("jog"), w_jog)
	if w_run > 0.0:
		stride = lerpf(stride, Clips.cycle_length("run"), w_run)
	var natural := stride
	if on_stairs > 0.0:   # whole treads a step: one walking, two at the player's walk (2.3 m/s), three sprinting
		var k := 1.0 if s < 1.1 else (2.0 if s < 4.0 else 3.0)
		stride = lerpf(stride, STAIR_CYCLE * k, on_stairs)
	# The clip's steps are shortened to match (foot IK, _feet): its feet reach forward and back from the Hips by
	# this much less, so a planted foot moves back exactly as fast as the person moves on.
	_warp = clampf(stride / maxf(natural, 0.1), 0.3, 1.0) if w_move > 0.0 else 1.0
	_cyc = fposmod(_cyc + s * dt / maxf(stride, 0.1), 6.0)
	# Standing: the idle clip (or the gesture's own clip), with now and then something to do.
	var stand: String = CLIP_GESTURE.get(g, "idle")
	if not Clips.has(stand):
		stand = "idle"
	Clips.sample(stand, _t + _toff, _qp)
	if g == "" and global_transform.basis.y.y > 0.8:     # upright (home.gd lays sleepers down whole)
		_idle_variety(dt)
	if w_move > 0.0:
		_sample_cycle(walk, _ta)
		if w_jog > 0.0:
			_sample_cycle("jog", _tb)
			Clips.blend(_ta, _tb, w_jog, _ta)
		if w_run > 0.0:
			_sample_cycle("run", _tb)
			Clips.blend(_ta, _tb, w_run, _ta)
		if up > 0.0:
			_sample_cycle("stairs_up", _tb)
			Clips.blend_bones(_ta, _tb, CLIMB_UPPER, up)
		Clips.blend(_qp, _ta, w_move, _qp)
	if _getup >= 0.0:
		var L: float = Clips.info("get_up").length
		_getup += dt
		var w := 1.0 - smoothstep(L - 0.5, L, _getup)
		if speed > 0.6 or _getup >= L:
			_getup = -1.0
		else:
			Clips.sample("get_up", _getup, _tb)
			Clips.blend(_qp, _tb, w, _qp)


func _sample_cycle(clip: String, out: PackedFloat32Array) -> void:
	var d := Clips.info(clip)
	var cycles := maxf(1.0, d.cycles)
	Clips.sample(clip, fposmod(_cyc, cycles) / cycles * d.length, out)


## Starting, stopping and turning on the spot: Start Walking and Stop Walking played by the distance really walked
## (their forward travel was taken out by bake.gd and kept per frame), Left / Right Turn 90 by the angle really
## turned. Each hands over to the walk or the idle at a matching foot.
func _transitions(g: String, dt: float) -> void:
	var s := speed
	var plain := g == "" and _emote == "" and _getup < 0.0 and _sit_c == "" and _land_t < 0.0
	# Start: from standing still (0.3 s or more) into a walk.
	if s < 0.05:
		_stand_t += dt
	else:
		if _stand_t > 0.3 and _start_d < 0.0 and s < 2.6 and plain and Clips.has("start_walk") and Clips.has("walk"):
			_start_d = 0.0
			_stop_t = -1.0
		_stand_t = 0.0
	if _start_d >= 0.0:
		var d := Clips.info("start_walk")
		var dist: PackedFloat32Array = d.dist
		var dj := _dist_at(dist, d.fps, float(d.join))
		_start_d += s * dt
		var t0 := maxf(0.0, _time_at(dist, d.fps, 0.02) - 0.15)
		var at := _dist_at(dist, d.fps, t0) + _start_d
		var t := _time_at(dist, d.fps, at)
		# Hand over to the walk: its gait phase follows the clip's (join_cyc at the join, the metres before it back).
		var wc := Clips.cycle_length("walk")
		_cyc = fposmod(float(d.join_cyc) * maxf(1.0, Clips.info("walk").cycles) - (dj - at) / maxf(wc, 0.1), 6.0)
		var want := 1.0 - smoothstep(dj - 0.35, dj, at)
		if s < 0.02 or not plain or at >= dj:
			want = 0.0
		_start_w = move_toward(_start_w, want, dt / (0.12 if want > _start_w else 0.2))
		if _start_w <= 0.0 and want <= 0.0:
			_start_d = -1.0
		else:
			Clips.sample("start_walk", t, _tb)
			Clips.blend(_qp, _tb, _start_w, _qp)
	# Stop: walking (0.6 m/s or more) slowing below 0.6 m/s. Played from where the clip's remaining travel is about
	# what is left (the frame whose feet best match the walk's now), by distance while still moving, then in time.
	if _prev_speed >= 0.6 and s < 0.6 and s < _prev_speed and _stop_t < 0.0 and plain and _start_d < 0.0 and Clips.has("stop_walk"):
		var d := Clips.info("stop_walk")
		var dist: PackedFloat32Array = d.dist
		var end := dist[dist.size() - 1]
		_stop_t = _best_match("stop_walk", _time_at(dist, d.fps, end - 0.6), _time_at(dist, d.fps, end - 0.15))
		_stop_w = 0.0
	if _stop_t >= 0.0:
		var d := Clips.info("stop_walk")
		var dist: PackedFloat32Array = d.dist
		var L: float = d.length
		if s > 0.05:
			_stop_t = maxf(_stop_t + dt * 0.5, _time_at(dist, d.fps, _dist_at(dist, d.fps, _stop_t) + s * dt))
		else:
			_stop_t += dt
		var want := 1.0 - smoothstep(L - 0.6, L, _stop_t)
		if s > 0.8 or not plain:
			want = 0.0
		_stop_w = move_toward(_stop_w, want, dt / (0.15 if want > _stop_w else 0.25))
		if (_stop_w <= 0.0 and want <= 0.0) or _stop_t >= L:
			_stop_t = -1.0
			_stop_w = 0.0
		else:
			Clips.sample("stop_walk", _stop_t, _tb)
			Clips.blend(_qp, _tb, _stop_w, _qp)
	# Turning on the spot (0.2 m/s or less, turning faster than 50 degrees a second).
	var rate := _dyaw / maxf(dt, 1e-4)
	if _turn_c == "" and s < 0.2 and absf(rate) > 0.9 and plain and Clips.has("turn_l") and Clips.has("turn_r"):
		_turn_c = "turn_l" if rate > 0.0 else "turn_r"
		_turn_a = 0.0
		_turn_t = 0.0
		_turn_still = 0.0
	if _turn_c != "":
		var d := Clips.info(_turn_c)
		var yaw: PackedFloat32Array = d.yaw
		var total: float = d.turn
		var L: float = d.length
		_turn_a += _dyaw * signf(total)
		_turn_still = _turn_still + dt if absf(rate) < 0.3 else 0.0
		# A quarter turn plays the whole clip (its own turn is 82-95 degrees).
		_turn_t = minf(L, maxf(_turn_t, _time_at_abs(yaw, d.fps, _turn_a * absf(total) / (PI * 0.5))))
		var want := 1.0 - smoothstep(L - 0.3, L, _turn_t)
		if s > 0.4 or not plain or _turn_still > 0.1:     # stopped turning: back to the idle's stance
			want = 0.0
		_turn_w = move_toward(_turn_w, want, dt / (0.1 if want > _turn_w else 0.2))
		if _turn_w <= 0.0 and want <= 0.0:     # faded out (its last frame held meanwhile, no snap)
			_turn_c = ""
			_turn_w = 0.0
		else:
			Clips.sample(_turn_c, _turn_t, _tb)
			Clips.blend(_qp, _tb, _turn_w, _qp)


## Sitting down and standing up (Stand To Sit, Sit To Stand), laid over the seated or standing pose and faded out
## over their last 0.45 s. At a desk the step to and from the seat is kept short (no stepping through the desk).
func _sit_layer(dt: float) -> void:
	if _sit_c == "":
		return
	var L: float = Clips.info(_sit_c).length
	_sit_t += dt
	var w := 1.0 - smoothstep(L - 0.45, L, _sit_t)
	if _sit_c == "sit_to_stand" and speed > 0.6:
		w *= 1.0 - smoothstep(0.6, 1.2, speed)
	if _sit_t >= L or w <= 0.0:
		_sit_c = ""
		return
	Clips.sample(_sit_c, _sit_t, _tb)
	if _sit_desk:
		var o := Clips.off(_tb)
		Clips.set_off(_tb, Vector3(o.x * 0.35, o.y, o.z * 0.35))
	Clips.blend(_qp, _tb, w, _qp)


## Landing (Falling To Landing from its touch-down): the clip's weight follows how hard the landing was; walking or
## running on lands with the procedural dip only (_additive).
func _land_layer(dt: float) -> void:
	_land_cw = 0.0
	if _land_t < 0.0:
		return
	var L: float = Clips.info("land").length
	_land_t += dt
	var w := (1.0 - smoothstep(L - 0.45, L, _land_t)) * clampf(_land_k * 1.5, 0.0, 1.0) * (1.0 - smoothstep(0.8, 2.0, speed))
	if _land_t >= L:
		_land_t = -1.0
		return
	if w <= 0.0:
		return
	Clips.sample("land", _land_t, _tb)
	Clips.blend(_qp, _tb, w, _qp)
	_land_cw = w


## In the air with the clips: Jump from just before its lift-off (the Hips height held, the node does the rising),
## then Falling Idle for long falls; stepping off a ledge goes straight into Falling Idle.
func _air_clips(dt: float) -> void:
	var d := Clips.info("jump")
	var lift: float = d.get("lift", 0.8)
	var touch: float = d.get("touch", 1.3)
	var fall_w := 0.0
	if _takeoff:
		Clips.sample("jump", minf(lift - 0.1 + _air_t, touch - 0.1), _qp)
		fall_w = smoothstep(0.0, 0.35, _air_t - (touch - lift - 0.2))
		fall_w = maxf(fall_w, smoothstep(4.0, 7.0, -_vy))
	else:
		_locomotion("", dt)
		fall_w = smoothstep(0.08, 0.35, _air_t)
	if fall_w > 0.0:
		Clips.sample("fall", _air_t, _tb)
		Clips.blend(_qp, _tb, fall_w, _qp)


## Clip time at which a travelling clip has covered `x` metres (dist: metres per baked frame), and the reverse.
static func _time_at(dist: PackedFloat32Array, fps: int, x: float) -> float:
	var n := dist.size()
	if x <= dist[0]:
		return 0.0
	for i in range(1, n):
		if dist[i] >= x:
			var k := (x - dist[i - 1]) / maxf(dist[i] - dist[i - 1], 1e-6)
			return (i - 1 + k) / fps
	return float(n - 1) / fps


static func _dist_at(dist: PackedFloat32Array, fps: int, t: float) -> float:
	var f := clampf(t * fps, 0.0, dist.size() - 1.0)
	var i := mini(int(f), dist.size() - 2)
	return lerpf(dist[i], dist[i + 1], f - i)


## The same for the angle turned (yaw: radians per baked frame, either sign), from its size.
static func _time_at_abs(yaw: PackedFloat32Array, fps: int, a: float) -> float:
	var n := yaw.size()
	for i in range(1, n):
		if absf(yaw[i]) >= a:
			var k := (a - absf(yaw[i - 1])) / maxf(absf(yaw[i]) - absf(yaw[i - 1]), 1e-6)
			return (i - 1 + clampf(k, 0.0, 1.0)) / fps
	return float(n - 1) / fps


## The time in [t0, t1] where clip's feet (relative to the Hips) best match the pose being shown now.
func _best_match(clip: String, t0: float, t1: float) -> float:
	var g := Clips.globals(_qp)
	var f0 := Clips.feet(g)
	var h0: Vector3 = (g[Rig.HIPS] as Transform3D).origin
	var best := t0
	var err := 1e9
	var tmp := Clips.new_pose()
	for i in 13:
		var t := lerpf(t0, t1, i / 12.0)
		Clips.sample(clip, t, tmp)
		var gt := Clips.globals(tmp)
		var ft := Clips.feet(gt)
		var ht: Vector3 = (gt[Rig.HIPS] as Transform3D).origin
		var e := 0.0
		for side in 2:
			var a: Vector3 = (f0[side] as Vector3) - h0
			var b: Vector3 = (ft[side] as Vector3) - ht
			e += Vector2(a.z - b.z, a.y - b.y).length_squared()
		if e < err:
			err = e
			best = t
	return best


## Idle variety: after standing still a while, look around, check the phone, take a call or yawn, then back.
## The player's own body only looks around or yawns (no phone appearing in their hand).
func _idle_variety(dt: float) -> void:
	if speed > 0.05:
		_still = 0.0
	else:
		_still += dt
	if _variant == "" and _still > _next_variant and _emote == "":
		var pick: Array = ["look", "yawn"] if always_near else NPC_VARIETY
		_variant = pick[_rng.randi() % pick.size()]
		if _variant == "yawn":
			play_emote("yawn")
			_variant = ""
			_still = 0.0
			_next_variant = _rng.randf_range(12.0, 30.0)
			return
		if not Clips.has(_variant):
			_variant = ""
			return
		_variant_t = 0.0
		match _variant:
			"look":
				_variant_len = Clips.info(_variant).length
			"warm_up":                         # one round of the stretches
				_variant_len = Clips.info(_variant).length + 0.5
			"sad":
				_variant_len = _rng.randf_range(6.0, 12.0)
			_:
				_variant_len = _rng.randf_range(10.0, 20.0)
	if _variant == "":
		return
	_variant_t += dt
	var on := _variant_t < _variant_len - 0.5 and speed < 0.3
	_variant_w = clampf(_variant_w + (dt if on else -dt) / 0.5, 0.0, 1.0)
	if _variant_w > 0.0:
		Clips.sample(_variant, _variant_t + (_toff if _variant in ["text", "phone_call", "sad"] else 0.0), _tb)
		Clips.blend(_qp, _tb, _variant_w, _qp)
	elif not on:
		_variant = ""
		_still = 0.0
		_next_variant = _rng.randf_range(10.0, 25.0)
	_set_prop()


## The emote's clock: ends by itself after its length, when the person walks off (not a door or button moment),
## jumps or lies down.
func _emote_tick(dt: float) -> void:
	if _emote != "":
		_emote_t += dt
		var dur := emote_length(_emote)
		var walked := speed > 0.6 and _emote_t > 0.3 and not (_emote in MOMENT_CLIP)
		if (dur > 0.0 and _emote_t >= dur) or walked or Anim.ANIMS[anim][0] in ["air", "lie"]:
			_emote = ""


## Whether the emote shown now moves the whole body (and so places the feet itself).
func _emote_whole() -> bool:
	var e := _emote if _emote != "" else _emote_last
	if e == "" or e == "wave" or e in MOMENT_CLIP:
		return false
	return _emote_clip(e) or bool(Anim.EMOTES.get(e, [0, false])[1])


func _emote_layer(dt: float) -> void:
	_emote_tick(dt)
	var want := 1.0 if _emote != "" else 0.0
	_emote_w = move_toward(_emote_w, want, dt / 0.45)      # eased in and out over 0.45 s (no jerk at the start)
	if _emote_w <= 0.0:
		return
	var e := _emote if _emote != "" else _emote_last     # fading out: the last emote's frame
	if e == "":
		return
	_emote_last = e
	var standing: bool = Anim.ANIMS[anim][0] == "auto"
	var whole: bool = bool(Anim.EMOTES.get(e, [0, false])[1])
	if _emote_clip(e):
		# The clip (Hip Hop Dancing, Macarena Dance, Bboy Hip Hop Move, Yawn, Waving, the moments): the whole body
		# when standing (the dances and the yawn), the upper body over a seat, the wave and the moments always over
		# the legs. Played from its start, held at the last frame while fading out.
		Clips.sample(e, minf(_emote_t, emote_length(e) - 0.001), _tb)
		whole = standing and not (e == "wave" or e in MOMENT_CLIP)
	else:
		Anim.emote_pose(e, _emote_t, _te)
		Clips.from_euler(_te, _tb)
	var w := smoothstep(0.0, 1.0, _emote_w)
	if whole:
		Clips.blend(_qp, _tb, w, _qp)
	else:
		for b in UPPER:                   # the wave leans the body a little, the yawn stretches it
			Clips.set_q(_qp, b, Clips.q(_qp, b).slerp(Clips.q(_tb, b), w))


## Small layers added on top: the landing dip, leaning into stairs and into turns.
func _additive(legs: String) -> void:
	if legs != "auto":
		return
	# The captured clips already carry the main swing. Add only a small counter-rotation
	# and weight transfer, varied per person, and let the existing foot lock run after it.
	# This avoids changing clip stride metadata or reintroducing foot slide.
	# Authored starts and stops own their foot placement. Fade this layer out as either
	# transition takes over so its pelvis offset cannot compound the transition's IK.
	var moving := smoothstep(0.15, 0.9, speed) * (1.0 - maxf(_start_w, _stop_w))
	if moving > 0.0 and anim not in ["carry_tray", "phone"]:
		var phase := _cyc * TAU
		var swing := sin(phase) * moving * (0.038 if speed > 4.0 else 0.072) * _arm_swing
		if _walk_clip == "catwalk":
			swing *= 0.65
		_rot_x(Rig.L_ARM, swing)
		_rot_x(Rig.R_ARM, -swing)
		_rot_x(Rig.L_FOREARM, -absf(swing) * 0.18)
		_rot_x(Rig.R_FOREARM, -absf(swing) * 0.18)
		var transfer := sin(phase) * moving * 0.014 * _gait_roll
		_rot_z(Rig.SPINE, transfer * 0.45)
		_rot_z(Rig.SPINE1, transfer * 0.55)
		Clips.set_q(_out, Rig.HIPS, Clips.q(_out, Rig.HIPS) * Quaternion(Vector3.BACK, -transfer * 0.45))
		Clips.set_off(_out, Clips.off(_out) + Vector3(0, cos(phase * 2.0) * 0.0035 * moving * _gait_bob, 0))
	if _land > 0.0:
		# Landing squash (hand-made): down fast (0.07 s), knees bent, leaning in, arms forward and out for
		# balance, then a slower rise with a little stretch at the end.
		var u := 1.0 - _land
		var c := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.14, 0.85, u)) * _land_k * _land_strength()
		var st := sin(PI * smoothstep(0.6, 1.0, u)) * 0.25 * _land_k
		_rot_x(Rig.L_UPLEG, 0.5 * c)
		_rot_x(Rig.R_UPLEG, 0.42 * c)
		_rot_x(Rig.L_LEG, -0.95 * c)
		_rot_x(Rig.R_LEG, -0.85 * c)
		_rot_x(Rig.L_FOOT, 0.5 * c)
		_rot_x(Rig.R_FOOT, 0.45 * c)
		_rot_x(Rig.SPINE1, -0.3 * c + 0.05 * st)
		_rot_x(Rig.HEAD, 0.15 * c)
		_rot_x(Rig.L_ARM, 0.45 * c)
		_rot_x(Rig.R_ARM, 0.45 * c)
		_rot_z(Rig.L_ARM, -0.35 * c)
		_rot_z(Rig.R_ARM, 0.35 * c)
		Clips.set_off(_out, Clips.off(_out) + Vector3(0, -0.17 * c + 0.015 * st, 0))
	if absf(_stair) > 0.02:
		if _stair > 0.0:          # up: lean in (Ascending Stairs leans in by itself: a little more on top)
			_rot_x(Rig.SPINE1, -(0.06 if Clips.ready() and Clips.has("stairs_up") else 0.14) * _stair)
		else:                     # down: sit back a little, soft knees
			_rot_x(Rig.SPINE1, 0.06 * -_stair)
	var lean := clampf(_yaw_rate * speed * 0.035, -0.2, 0.2)
	if absf(lean) > 0.003:
		Clips.set_q(_out, Rig.HIPS, Quaternion(Vector3.BACK, lean * 0.6) * Clips.q(_out, Rig.HIPS))
		_rot_z(Rig.SPINE1, lean * 0.4)


## The procedural dip gives way to the landing clip where that plays.
func _land_strength() -> float:
	return 1.0 - _land_cw


func _rot_x(b: int, a: float) -> void:
	Clips.set_q(_out, b, Clips.q(_out, b) * Quaternion(Vector3.RIGHT, a))


func _rot_z(b: int, a: float) -> void:
	Clips.set_q(_out, b, Clips.q(_out, b) * Quaternion(Vector3.BACK, a))


## Foot IK and foot locking, on people with a skeleton (legs "auto").
## Ground: a ray down under each foot (IK_MASK: walkable layers and the stair treads, never the smooth stair ramp the
## capsule rides on) gives the ground height there; the Hips go down by the lower foot's (up by both, a little) and
## each leg reaches its own with two-bone IK, so on stairs each foot stands on a real tread.
## Locking: a foot that comes down is pinned where it landed (world space) until the clip lifts it or it would have
## to stretch too far. Removes what is left of the sliding after the speed match, and all of it when stopping,
## turning on the spot or blending.
func _feet(dt: float, k := 1.0) -> void:
	var g := Clips.globals(_out)
	var ft := Clips.feet(g)                     # [right, left]
	var to_world := skeleton.global_transform
	var to_local := to_world.affine_inverse()
	var e := 1.0 - exp(-18.0 * dt)
	var ahead := to_world.basis * Vector3(0, 0, -0.14)        # a swinging foot looks 14 cm ahead (over the nosing)
	var hz0: float = (g[Rig.HIPS] as Transform3D).origin.z
	for side in 2:
		var h := 0.0
		var fall := false
		if foot_ik:
			var fl: Vector3 = ft[side]
			fl.z = hz0 + (fl.z - hz0) * _warp          # where the (stride-warped) foot will come down
			var wf := to_world * fl
			var pinned: bool = foot_lock and _lock[side].on
			if pinned:                                # a pinned foot stands where it was pinned, not where the clip is
				wf = _lock[side].at
			h = _ground_at(wf, to_local)
			if not pinned and fl.y > 0.03 and speed > 0.2:
				h = maxf(h, _ground_at(wf + ahead, to_local))
			# Coming down onto a lower tread: the ground at once, so the Hips are low enough when the foot lands.
			fall = not pinned and fl.y < 0.06 and h < _gnd[side]
		# A pinned foot's ground does not move (only the person over it): no smoothing, so it stays on its tread.
		_gnd[side] = h if (foot_lock and _lock[side].on) or fall else lerpf(_gnd[side], h, e)
	# The Hips go down at once (or the lower foot could not reach its tread), back up more gently.
	var hips_to := clampf(minf(_gnd[0], _gnd[1]), -0.4, 0.25)
	_gnd_hips = lerpf(_gnd_hips, hips_to, (1.0 - exp(-45.0 * dt)) if hips_to < _gnd_hips else e)
	var pose_y := [(ft[0] as Vector3).y, (ft[1] as Vector3).y]     # sole heights in the clip (before the shift)
	if absf(_gnd_hips) > 0.001:
		Clips.set_off(_out, Clips.off(_out) + Vector3(0, _gnd_hips, 0))
		g = Clips.globals(_out)
		ft = Clips.feet(g)
	var so := Rig.soles(g)                      # [[heel, ball] left, [heel, ball] right]
	var hz: float = (g[Rig.HIPS] as Transform3D).origin.z
	for side in 2:
		var L: Dictionary = _lock[side]
		var pts: Array = so[1 - side]
		var kind := 0 if (pts[0] as Vector3).y <= (pts[1] as Vector3).y else 1
		var f: Vector3 = pts[kind]               # the sole point on the ground: heel, or the ball as the foot rolls
		var fy: float = pose_y[side]
		var target := f + Vector3(0, _gnd[side] - _gnd_hips, 0)
		target.y = maxf(target.y, SOLE_Y + float(_gnd[side]))    # never below the ground (blended gaits dip a sole)
		if _warp < 0.999:
			target.z = hz + (target.z - hz) * _warp
		if foot_lock and L.on and int(L.kind) != kind:
			# Rolling from heel to ball (or back): pin the new point where last frame's placement put it.
			L.at = (L.at as Vector3) + to_world.basis * (f - (pts[int(L.kind)] as Vector3))
		L.kind = kind
		if foot_lock:
			# Pinned when it comes down (PLANTED: sole within 1.5 cm of the floor; the Mixamo walks swing the foot low, so a
			# higher mark would pin it while still swinging); let go gradually as the clip lifts it (fully at 7 cm),
			# so the foot stays put while it is still on the ground.
			# Turning on the spot (Left / Right Turn 90) the stepping foot only shuffles 1-2 cm up: tighter marks.
			var on_y := PLANTED if _turn_w < 0.5 else 0.013
			var off_y := 0.07 if _turn_w < 0.5 else 0.016
			var rel := float(L.get("rel", 0.0))
			if not L.on and fy < on_y and absf(_vy) < 2.5 and rel <= 0.0:
				L.on = true
				L.at = to_world * target
				if foot_ik:
					# Every landing, not only once well onto a flight (_stair): the first and last steps of a flight,
					# where _stair is still small, would otherwise land straddling a nosing.
					if true:
						var hw: Vector3 = pts[0]
						var bw: Vector3 = pts[1]
						hw.z = hz + (hw.z - hz) * _warp
						bw.z = hz + (bw.z - hz) * _warp
						_onto_tread(L, to_world * hw, to_world * bw, to_world * target)
						var lt: Vector3 = to_local * (L.at as Vector3)      # this frame too: no jump the next
						target.x = lt.x
						target.z = lt.z
					_gnd[side] = _ground_at(L.at, to_local)       # the ground where it landed, from this frame on
					target.y = maxf(f.y + _gnd[side] - _gnd_hips, SOLE_Y + float(_gnd[side]))
			elif L.on and (fy > off_y or absf(_vy) >= 2.5):
				L.on = false
			L.w = (1.0 - smoothstep(maxf(off_y * 0.5, on_y), off_y, fy)) * k if L.on else 0.0
			if L.on:
				var at: Vector3 = to_local * (L.at as Vector3)
				at.y = minf(target.y, SOLE_Y + float(_gnd[side]) + 0.004)     # a planted foot rests on its ground
				if at.distance_to(target) > 0.3:
					# Pulled too far (the body set off or stopped at once): a quick shuffle step from where the foot
					# was to where the clip has it, lifted a little, instead of a jump or a slide.
					L.on = false
					L.w = 0.0
					L["rel"] = 1.0
					L["rel_at"] = L.at
				else:
					target = target.lerp(at, L.w)
			if not L.on and float(L.get("rel", 0.0)) > 0.0:
				var r := float(L.rel)
				var from: Vector3 = to_local * (L.rel_at as Vector3)
				from.y = target.y
				var e2 := smoothstep(0.0, 1.0, r)
				target = target.lerp(from, e2) + Vector3(0, 0.07 * sin(PI * (1.0 - r)), 0)
				L["rel"] = r - dt / 0.22
		else:
			L.on = false
			L.w = 0.0
		if foot_lock and L.on and foot_ik and (absf(_stair) > 0.05 or absf(float(_gnd[side]) - _gnd_hips) > 0.05):
			# Out of the leg's reach (the body has moved on up the stairs, or not yet down to a tread below it at the
			# head of a flight): the heel comes up and the foot leaves, as a short step from where it stood, instead of
			# hovering over its tread.
			var hip: Vector3 = (g[Rig.R_UPLEG if side == 0 else Rig.L_UPLEG] as Transform3D).origin
			var knee: Vector3 = (g[Rig.R_LEG if side == 0 else Rig.L_LEG] as Transform3D).origin
			if hip.distance_to(target) > hip.distance_to(knee) + knee.distance_to(f) - 0.02:
				L.on = false
				L.w = 0.0
				L["rel"] = 1.0
				L["rel_at"] = L.at
		if target.distance_squared_to(f) > 1e-8:
			_leg_ik(g, side, f, target)
			g = Clips.globals(_out)
			so = Rig.soles(g)
			# The leg's new angle can tip the other sole point under the ground: lift it back (once).
			# On stairs (or with the feet on two levels) each point is checked against the tread under it: heel and
			# ball can be on different treads.
			var p2: Array = so[1 - side]
			var lo: Vector3 = p2[0] if (p2[0] as Vector3).y <= (p2[1] as Vector3).y else p2[1]
			var lift := SOLE_Y + float(_gnd[side]) - lo.y
			if foot_ik and (absf(_stair) > 0.05 or absf(_gnd[0] - _gnd[1]) > 0.05):
				# Each point against its own tread only: a ball reaching out over a nosing (going down) is over the
				# lower tread, and lifting it to the heel's tread would lift the planted heel off its own.
				lift = -1.0
				for q in p2:
					var gy := _ground_at(to_world * (q as Vector3), to_local)
					if SOLE_Y + gy - (q as Vector3).y > lift:
						lift = SOLE_Y + gy - (q as Vector3).y
						lo = q
			if lift > 0.001:
				_leg_ik(g, side, lo, lo + Vector3(0, lift, 0))
				g = Clips.globals(_out)
				so = Rig.soles(g)
		var fs: Array = so[1 - side]
		feet_world[side] = to_world * ((fs[0] if (fs[0] as Vector3).y <= (fs[1] as Vector3).y else fs[1]) as Vector3)


## A foot coming down on stairs across a nosing (heel on one tread, ball on the next) is moved, as people do, onto the
## tread most of it is over: forward past the nosing or back short of it (3 cm clear), and pinned on its top.
func _onto_tread(L: Dictionary, heel: Vector3, ball: Vector3, contact: Vector3) -> void:
	# The foot lands pitched (heel strike), then rolls flat: test where the FLAT foot will reach, heel to toe.
	var a := Vector3(heel.x, 0, heel.z)
	var d := Vector3(ball.x - heel.x, 0, ball.z - heel.z)
	if d.length() < 0.03:
		d = -global_basis.z
		d.y = 0
	var dir := d.normalized()
	var len := FOOT_FLAT
	var toe := heel + dir * len
	var hh := _hit_y(heel)
	var hb := _hit_y(toe)
	if is_nan(hh) or is_nan(hb) or absf(hh - hb) < 0.04:
		return
	var lo := 0.0
	var hi := 1.0
	for i in 6:                              # where along heel -> toe the riser is
		var m := (lo + hi) * 0.5
		var y := _hit_y(heel + dir * (len * m))
		if not is_nan(y) and absf(y - hh) < 0.02:
			lo = m
		else:
			hi = m
	var u := (lo + hi) * 0.5
	# Fit the whole foot on one tread: back off the riser (heel's tread) or step up onto the next one.
	var shift := dir * (u * len + 0.03) if u < 0.5 else -dir * ((1.0 - u) * len + 0.03)
	var at: Vector3 = (L.at as Vector3) + shift
	var y2 := _hit_y(contact + shift)
	if not is_nan(y2):
		at.y = y2 + SOLE_Y
	L.at = at


## World height of the walkable ground (IK_MASK) under a point, from 0.5 m above the person down to 0.5 m below;
## NAN if nothing is there.
func _hit_y(w: Vector3) -> float:
	if not is_inside_tree() or get_world_3d() == null:
		return NAN
	var space := get_world_3d().direct_space_state
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = IK_MASK
		_ray.collide_with_areas = false
	var o := global_position
	_ray.from = Vector3(w.x, o.y + 0.5, w.z)
	_ray.to = Vector3(w.x, o.y - 0.5, w.z)
	var hit := space.intersect_ray(_ray)
	return NAN if hit.is_empty() else (hit.position as Vector3).y


## Ground height under a foot (model space y; 0 = the person's own floor level), from a ray down on IK_MASK. 0 when
## nothing is hit within 0.5 m up or down (headless tests, open air).
func _ground_at(w: Vector3, to_local: Transform3D) -> float:
	var y := _hit_y(w)
	if is_nan(y):
		return 0.0
	return clampf((to_local * Vector3(w.x, y, w.z)).y, -0.45, 0.45)


func _leg_ik(g: Array, side: int, f: Vector3, t: Vector3) -> void:
	Rig.leg_ik(_out, g, Rig.R_UPLEG if side == 0 else Rig.L_UPLEG, f, t)
