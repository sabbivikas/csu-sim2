extends Node3D
## One person drawn with the shared rig: a Skeleton3D with the eleven bones of anim.gd and one skinned mesh built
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
## Animation (docs/overnight/anim.md): motion-capture clips (clips.gd, streamed in after start) for idle, walk,
## run, sitting, texting, phone calls, talking, looking around, getting up, sleep, the dances and the yawn, and
## NPC idle variety (Sad Idle, Warming Up); anim.gd's procedural poses for everything else (hand gestures and
## props, the wave, jumps) and until the clips arrive. Per person, a cheap
## layered controller instead of an AnimationTree: locomotion blend by ground speed with playback matched to the
## speed (feet do not slide), procedural arms over the clip legs, landing dip, stair lean, lean into turns, and
## foot locking (two-bone leg IK) while a foot is planted. The person measures its own motion (vertical speed,
## turn rate), so the player, NPCs, roommates and remote players all get it without extra calls.

const Look := preload("res://scripts/people/look.gd")
const Anim := preload("res://scripts/people/anim.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")
const Clips := preload("res://scripts/people/clips.gd")

## Beyond this distance from the camera the person is handed to a shared crowd_mm.gd (baked poses, low detail).
var lod_distance := 25.0
## Not drawn beyond this (metres).
var view_distance := 160.0
var indoor := false:
	set(v):
		if v == indoor:
			return
		indoor = v
		if _far_id != 0:       # move to the other shared crowd
			_set_far(false)
		if _mesh:
			_mesh.material_override = material(indoor)
			_prop.material_override = material(indoor)
var winter := false:
	set(v):
		if v != winter:
			winter = v
			_rebuild()
var look: Dictionary = {}
var anim := "idle"
var speed := 0.0

var skeleton: Skeleton3D
var _visual: Node3D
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


static func material(is_indoor: bool) -> ShaderMaterial:
	if not _mats.has(is_indoor):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/people_skin.gdshader")
		m.set_shader_parameter("indoor", is_indoor)
		_mats[is_indoor] = m
	return _mats[is_indoor]


static func shared_skin() -> Skin:
	if _skin == null:
		_skin = Skin.new()
		for b in Anim.N:
			_skin.add_named_bind(Anim.BONES[b], Transform3D(Basis(), -Anim.REST[b]))
	return _skin


func _init() -> void:
	_pose.resize(Anim.N * 3 + 3)
	_te.resize(Anim.N * 3 + 3)
	_rng.seed = get_instance_id()
	_toff = _rng.randf() * 60.0
	_next_variant = _rng.randf_range(7.0, 16.0)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	for b in Anim.N:
		skeleton.add_bone(Anim.BONES[b])
	for b in Anim.N:
		skeleton.set_bone_parent(b, Anim.PARENT[b])
		var local: Vector3 = Anim.REST[b] - (Anim.REST[Anim.PARENT[b]] if Anim.PARENT[b] >= 0 else Vector3.ZERO)
		skeleton.set_bone_rest(b, Transform3D(Basis(), local))
		skeleton.set_bone_pose_position(b, local)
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
		mi.material_override = material(indoor)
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
	for i in _out.size():
		_from[i] = _out[i]
	if was == "air" and now != "air":
		_land = clampf(-_vy_air / 6.0, 0.35, 1.0)      # harder landings dip further
	if now != was and (now in ["sit", "floor", "lie"] or was in ["sit", "floor", "lie"]):
		blend_time = maxf(blend_time, 0.5)              # sitting down and standing up take a moment
	_getup = 0.0 if (was == "floor" and now == "auto" and Clips.has("get_up")) else -1.0
	anim = a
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
	if not Anim.EMOTES.has(e):
		e = "wave"
	_emote = e
	_emote_last = e
	_emote_t = 0.0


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
	if not Anim.EMOTES.has(e):
		e = "wave"
	Clips.request()
	if _emote_clip(e):
		return Clips.info(e).length * float(EMOTE_PLAYS.get(e, 1))
	return float(Anim.EMOTES[e][0])


func _emote_clip(e: String) -> bool:
	return e in EMOTE_CLIP and Clips.ready() and Clips.has(e)


func emote() -> String:
	return _emote


func set_speed(v: float) -> void:
	speed = v


## Triangles of the mesh currently drawn (for budgets).
func triangles() -> int:
	return BodyMesh.triangles(_dressed(), maxi(_lod, 0))


func _dressed() -> Dictionary:
	return Look.winter_dress(look) if winter else look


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


func _set_prop() -> void:
	var g: String = Anim.ANIMS[anim][1]
	var kind: String = Anim.PROP.get(g, "")
	if _variant in ["text", "phone_call"] and _variant_w > 0.3:
		kind = "phone"
	if kind == _prop_kind:
		return
	_prop_kind = kind
	_prop.visible = kind != ""
	if kind != "":
		if not _props.has(kind):
			_props[kind] = BodyMesh.prop_mesh(kind)
		_prop.mesh = _props[kind]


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
			if dist < view_distance:
				var c: Node3D = _far_crowd()
				c.set_xform(_far_id, global_transform)
				c.set_anim(_far_id, anim)
				c.set_speed(_far_id, speed)
			return
	elif _far_id != 0:
		_set_far(false)
	_apply(dt)


## Skeletons are the expensive part (about 0.5 ms of render CPU each on the desktop bench, docs/parts/avatar.md):
## only the `max_near` people nearest the camera get one; the rest are drawn by the shared crowd even when close.
static var max_near := 8
## The player's own body: always a full skeleton, whatever the budget.
var always_near := false
var _dist := 0.0
var _near_ok := true
static var _all: Array = []
static var _ranked_frame := -1


func _enter_tree() -> void:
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


func _set_far(on: bool) -> void:
	if on and _far_id == 0:
		var c := _far_crowd()
		_far_id = c.add(_dressed(), global_transform, anim, speed)
		_mesh.visible = false
		_prop.visible = false
	elif not on and _far_id != 0:
		var c := _far_crowd()
		c.remove(_far_id)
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
var _land := 0.0                 # landing dip, 1 -> 0
var _land_t := 1.0
var _vy := 0.0                   # measured vertical speed (m/s), smoothed
var _vy_air := 0.0               # vertical speed while in the air (for the landing)
var _yaw_rate := 0.0
var _stair := 0.0                # -1 down .. +1 up
var _lpos := Vector3.ZERO
var _lyaw := 0.0
var _lock := [{"on": false, "w": 0.0, "at": Vector3.ZERO}, {"on": false, "w": 0.0, "at": Vector3.ZERO}]
## Last frame's planted-foot data for tests: world positions of the sole points.
var feet_world: Array = [Vector3.ZERO, Vector3.ZERO]

const ARMS := [Anim.ARM_R, Anim.ELBOW_R, Anim.ARM_L, Anim.ELBOW_L]
const ARMS_HEAD := [Anim.ARM_R, Anim.ELBOW_R, Anim.ARM_L, Anim.ELBOW_L, Anim.HEAD]
const UPPER := [Anim.ARM_R, Anim.ELBOW_R, Anim.ARM_L, Anim.ELBOW_L, Anim.HEAD, Anim.TORSO]
## Standing gestures the clips cover themselves (otherwise anim.gd's arms are laid over the clip's legs).
const CLIP_GESTURE := {"": "idle", "phone": "text", "talk": "talk", "lean_wall": "lean"}
## Emotes played from clips once loaded. Not "wave": Mixamo's Waving Gesture is a low two-handed gesture at the
## waist that does not read as a wave on our people (add "wave" here and run tools/anim/tour_emotes.gd -- --group=wave
## to see it), so the wave stays anim.gd's raised hand over the idle clip. The clip is still in clips.res.
const EMOTE_CLIP := ["dance1", "dance2", "dance3", "yawn"]
## How many times each emote clip plays (Bboy Hip Hop Move is 2.2 s: 4 times; the others are 7-8 s clips).
const EMOTE_PLAYS := {"dance3": 4}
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
	var k := 1.0 - exp(-10.0 * dt)
	_vy = lerpf(_vy, v.y, k)
	_yaw_rate = lerpf(_yaw_rate, clampf(dyaw, -8.0, 8.0), 1.0 - exp(-6.0 * dt))
	var legs: String = Anim.ANIMS[anim][0]
	if legs == "air":
		_vy_air = _vy
	var st := 0.0
	if legs == "auto" and speed > 0.3 and absf(_vy) > 0.25 and absf(_vy) < 4.0:
		st = clampf(_vy / maxf(speed, 0.5) * 1.6, -1.0, 1.0)     # slope of the path: stairs are about 30 degrees
	_stair = lerpf(_stair, st, 1.0 - exp(-5.0 * dt))
	if _land > 0.0:
		_land = maxf(0.0, _land - dt / 0.45)


func _apply(dt: float) -> void:
	var spec: Array = Anim.ANIMS[anim]
	var legs: String = spec[0]
	var g: String = spec[1]
	Anim.pose(anim, _phase, _t, speed, _pose)
	if legs == "air":
		_air(_pose)
	Clips.from_euler(_pose, _pq)
	if Clips.ready():
		_clip_layer(legs, g, dt)
	else:
		for i in Clips.QN:
			_qp[i] = _pq[i]
	_emote_layer(dt)
	if _blend < 1.0:
		Clips.blend(_from, _qp, smoothstep(0.0, 1.0, _blend), _out)
	else:
		for i in Clips.QN:
			_out[i] = _qp[i]
	_additive(legs)
	# Whole-body emotes and the stepping idle clips (Sad Idle, Warming Up) place the feet themselves: let go smoothly.
	var lock_k := 1.0 - smoothstep(0.0, 0.6, maxf(_emote_w, _variant_w if _variant in ["sad", "warm_up"] else 0.0))
	if foot_lock and legs == "auto" and lock_k > 0.0 and _getup < 0.0 and dt > 0.0:
		_feet(dt, lock_k)
	else:
		_lock[0].on = false
		_lock[1].on = false
		_lock[0].w = 0.0
		_lock[1].w = 0.0
	for b in Anim.N:
		skeleton.set_bone_pose_rotation(b, Clips.q(_out, b))
	skeleton.set_bone_pose_position(0, Anim.REST[0] + Clips.off(_out))


## Jumping and falling: tucked going up, legs reaching down and arms out coming down.
func _air(e: PackedFloat32Array) -> void:
	var f := clampf(-_vy / 5.0, 0.0, 1.0)
	e[Anim.LEG_L * 3] = lerpf(0.5, 0.22, f)
	e[Anim.LEG_R * 3] = lerpf(0.2, 0.32, f)
	e[Anim.KNEE_L * 3] = lerpf(-0.9, -0.3, f)
	e[Anim.KNEE_R * 3] = lerpf(-0.6, -0.45, f)
	e[Anim.ARM_L * 3] = lerpf(0.6, 0.35, f)
	e[Anim.ARM_R * 3] = lerpf(0.6, 0.35, f)
	e[Anim.ARM_L * 3 + 2] = lerpf(-0.35, -0.95, f)
	e[Anim.ARM_R * 3 + 2] = lerpf(0.35, 0.95, f)


## Clips for the legs and body; procedural arms where the gesture holds something or points.
func _clip_layer(legs: String, g: String, dt: float) -> void:
	match legs:
		"auto":
			_locomotion(g, dt)
			if not CLIP_GESTURE.has(g) or not Clips.has(CLIP_GESTURE[g]):
				Clips.blend_bones(_qp, _pq, ARMS_HEAD, 1.0)
			elif g == "phone" and speed > 0.3 and not Clips.has("walk_text"):
				Clips.blend_bones(_qp, _pq, ARMS_HEAD, 1.0)
		"sit":
			var c := "sit"
			if g == "talk":
				c = "sit_talk"
			elif g != "":
				c = "sit_desk"
			if not Clips.has(c):
				c = "sit"
			Clips.sample(c, _t + _toff, _qp)
			if g != "" and g != "talk":
				Clips.blend_bones(_qp, _pq, ARMS_HEAD, 1.0)
		"lie":
			if Clips.has("sleep"):                 # Laying Sleeping: on the back, head toward +Z, as _lying()
				Clips.sample("sleep", _t + _toff, _qp)
			else:
				for i in Clips.QN:
					_qp[i] = _pq[i]
		_:
			for i in Clips.QN:
				_qp[i] = _pq[i]


func _locomotion(g: String, dt: float) -> void:
	var s := speed
	var walk := "walk_text" if g == "phone" and s < 2.0 else "walk"
	var w_run := smoothstep(2.8, 3.8, s) if walk == "walk" else 0.0
	var w_move := smoothstep(0.05, 0.5, s)
	var stride := lerpf(Clips.cycle_length(walk), Clips.cycle_length("run"), w_run)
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
		if w_run > 0.0:
			_sample_cycle("run", _tb)
			Clips.blend(_ta, _tb, w_run, _ta)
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


func _emote_layer(dt: float) -> void:
	if _emote != "":
		_emote_t += dt
		var dur := emote_length(_emote)
		if (dur > 0.0 and _emote_t >= dur) or (speed > 0.6 and _emote_t > 0.3) or Anim.ANIMS[anim][0] in ["air", "lie"]:
			_emote = ""
	var want := 1.0 if _emote != "" else 0.0
	_emote_w = move_toward(_emote_w, want, dt / 0.45)      # eased in and out over 0.45 s (no jerk at the start)
	if _emote_w <= 0.0:
		return
	var e := _emote if _emote != "" else _emote_last     # fading out: the last emote's frame
	if e == "":
		return
	_emote_last = e
	var standing: bool = Anim.ANIMS[anim][0] == "auto"
	var whole: bool = Anim.EMOTES[e][1]
	if _emote_clip(e):
		# The clip (Hip Hop Dancing, Macarena Dance, Bboy Hip Hop Move, Yawn): the whole body when
		# standing, the upper body over a seat. Played from its start, held at the last frame while fading out.
		Clips.sample(e, minf(_emote_t, emote_length(e) - 0.001), _tb)
		whole = standing
	else:
		Anim.emote_pose(e, _emote_t, _te)
		Clips.from_euler(_te, _tb)
	var w := smoothstep(0.0, 1.0, _emote_w)
	if whole:
		Clips.blend(_qp, _tb, w, _qp)
	else:
		for b in UPPER if (e == "yawn" or _emote_clip(e)) else ARMS_HEAD:
			Clips.set_q(_qp, b, Clips.q(_qp, b).slerp(Clips.q(_tb, b), w))


## Small layers added on top: the landing dip, leaning into stairs and into turns.
func _additive(legs: String) -> void:
	if legs != "auto":
		return
	if _land > 0.0:
		var c := sin(PI * (1.0 - _land)) * _land_strength()
		_rot_x(Anim.LEG_L, 0.38 * c)
		_rot_x(Anim.LEG_R, 0.38 * c)
		_rot_x(Anim.KNEE_L, -0.7 * c)
		_rot_x(Anim.KNEE_R, -0.7 * c)
		_rot_x(Anim.TORSO, -0.18 * c)
		Clips.set_off(_out, Clips.off(_out) + Vector3(0, -0.12 * c, 0))
	if absf(_stair) > 0.02:
		if _stair > 0.0:          # up: lean in, lift the knees a little more
			_rot_x(Anim.TORSO, -0.14 * _stair)
			_rot_x(Anim.LEG_L, 0.12 * _stair)
			_rot_x(Anim.LEG_R, 0.12 * _stair)
			_rot_x(Anim.KNEE_L, -0.2 * _stair)
			_rot_x(Anim.KNEE_R, -0.2 * _stair)
		else:                     # down: sit back a little, soft knees
			_rot_x(Anim.TORSO, 0.06 * -_stair)
			_rot_x(Anim.KNEE_L, -0.15 * -_stair)
			_rot_x(Anim.KNEE_R, -0.15 * -_stair)
			Clips.set_off(_out, Clips.off(_out) + Vector3(0, -0.03 * -_stair, 0))
	var lean := clampf(_yaw_rate * speed * 0.035, -0.2, 0.2)
	if absf(lean) > 0.003:
		Clips.set_q(_out, Anim.PELVIS, Quaternion(Vector3.BACK, lean * 0.6) * Clips.q(_out, Anim.PELVIS))
		_rot_z(Anim.TORSO, lean * 0.4)


func _land_strength() -> float:
	return 1.0


func _rot_x(b: int, a: float) -> void:
	Clips.set_q(_out, b, Clips.q(_out, b) * Quaternion(Vector3.RIGHT, a))


func _rot_z(b: int, a: float) -> void:
	Clips.set_q(_out, b, Clips.q(_out, b) * Quaternion(Vector3.BACK, a))


## Foot locking: a foot that comes down is pinned where it landed (world space) until the clip lifts it or it
## would have to stretch too far; the leg follows with two-bone IK (hip, knee, sole point). Removes what is left
## of the sliding after the speed match, and all of it when stopping, turning on the spot or blending.
func _feet(dt: float, k := 1.0) -> void:
	var g := Clips.globals(_out)
	var ft := Clips.feet(g)
	var to_world := skeleton.global_transform
	var to_local := to_world.affine_inverse()
	for side in 2:
		var L: Dictionary = _lock[side]
		var f: Vector3 = ft[side]
		# Pinned when it comes down (sole under 4.8 cm); let go gradually as the clip lifts it (fully at 10 cm),
		# so the foot stays put while it is still on the ground.
		if not L.on and f.y < 0.048 and absf(_vy) < 0.6:
			L.on = true
			L.at = to_world * f
		elif L.on and (f.y > 0.10 or absf(_vy) >= 0.6):
			L.on = false
		L.w = (1.0 - smoothstep(0.05, 0.10, f.y)) * k if L.on else 0.0
		if L.on:
			var target: Vector3 = to_local * (L.at as Vector3)
			target.y = f.y
			if target.distance_to(f) > 0.3:         # pulled too far: let go and re-plant here
				L.at = to_world * f
				target = f
			if L.w > 0.0 and target.distance_squared_to(f) > 1e-8:
				_leg_ik(g, side, f, f.lerp(target, L.w))
				g = Clips.globals(_out)
				ft = Clips.feet(g)
		feet_world[side] = to_world * (ft[side] as Vector3)


func _leg_ik(g: Array, side: int, f: Vector3, t: Vector3) -> void:
	var lb := Anim.LEG_R if side == 0 else Anim.LEG_L
	var kb := Anim.KNEE_R if side == 0 else Anim.KNEE_L
	var gl: Transform3D = g[lb]
	var gk: Transform3D = g[kb]
	var gp: Transform3D = g[Anim.PELVIS]
	var h := gl.origin
	var k := gk.origin
	var a := h.distance_to(k)
	var b := k.distance_to(f)
	var ht := t - h
	var d := clampf(ht.length(), absf(a - b) + 0.001, a + b - 0.001)
	var u := ht.normalized()
	var u0 := (f - h).normalized()
	var ax := u0.cross((k - h) / a)
	if ax.length() < 1e-4:
		ax = gl.basis.x
	ax = (ax - u * ax.dot(u)).normalized()
	var alpha := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var k2 := h + Basis(ax, alpha) * u * a
	var q1 := Quaternion((k - h).normalized(), (k2 - h).normalized())
	var f1 := k2 + q1 * (f - k)
	var q2 := Quaternion((f1 - k2).normalized(), (h + u * d - k2).normalized())
	var gl2 := Basis(q1) * gl.basis
	var gk2 := Basis(q2 * q1) * gk.basis
	Clips.set_q(_out, lb, (gp.basis.inverse() * gl2).get_rotation_quaternion())
	Clips.set_q(_out, kb, (gl2.inverse() * gk2).get_rotation_quaternion())
