extends RefCounted
## Motion-capture clips on the people's 22-bone Mixamo skeleton (rig.gd; assets/anim/clips.res, baked by
## tools/anim/bake.gd from Mixamo clips bone for bone). Loaded in a background thread the first time a person animates
## (after the title screen); until they arrive, and for anything they do not cover, anim.gd's procedural poses are
## used, so nothing waits on them.
##
## Poses here are "quat poses" (QP, rig.gd): Rig.N * 4 (x, y, z, w per bone, Rig.BONES order) + 3 (Hips offset
## from its rest, metres). anim.gd's eleven-bone Euler poses convert with from_euler().
##
##   Clips.request()                     start loading (cheap to call every frame)
##   Clips.ready()                       true once loaded
##   Clips.sample("walk", t, out_qp)     the clip at time t (seconds, wraps for loops, clamps for one-shots)
##   Clips.info("walk")                  {length, speed, cycles, kind, fps}

const Anim := preload("res://scripts/people/anim.gd")
const Rig := preload("res://scripts/people/rig.gd")

const PATH := "res://assets/anim/clips.res"
static var motion_path := "" if OS.has_feature("web") else PATH # wardrobe2: available after Play
const QN := Rig.QN
const OFF := Rig.OFF
## Track paths in clips.res: "Visual/Skeleton:mixamorig_Hips" position, then one rotation track per Rig bone.
const TRACK_PREFIX := "Visual/Skeleton:"

static var _state := 0           # 0 not asked, 1 loading, 2 ready, 3 failed
static var _lib: AnimationLibrary
static var _decoded := {}        # name -> {data: PackedFloat32Array (frames x QN), n, fps, length, loop, speed, cycles, kind}
## Tests: load synchronously (headless scripts have no frames to wait for).
static var sync_load := false
## Emitted (through the static signal holder) once clips are usable: crowd_mm.gd re-bakes its bone texture.
static var on_ready: Array[Callable] = []


static func request() -> void:
	if _state != 0 or motion_path.is_empty():
		return
	if "--anim-procedural" in OS.get_cmdline_user_args() or not ResourceLoader.exists(motion_path):     # A/B benches
		_state = 3
		return
	if sync_load:
		_set_lib(load(motion_path))
		return
	if ResourceLoader.load_threaded_request(motion_path, "AnimationLibrary") == OK:
		_state = 1
	else:
		_state = 3


static func ready() -> bool:
	if _state == 1:
		match ResourceLoader.load_threaded_get_status(motion_path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_set_lib(ResourceLoader.load_threaded_get(motion_path))
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_state = 3
	return _state == 2


static func _set_lib(r: Resource) -> void:
	_lib = r as AnimationLibrary
	_state = 2 if _lib else 3
	if _state == 2:
		Anim.clip_stride = [TAU / cycle_length("standard_walk" if has("standard_walk") else "walk"), TAU / cycle_length("run")]
		for cb in on_ready:
			if cb.is_valid():
				cb.call()


## Forget everything (shutdown, tests).
static func release() -> void:
	Anim.clip_stride = [0.0, 0.0]
	_lib = null
	_decoded.clear()
	_state = 0
	on_ready.clear()


static func has(name: String) -> bool:
	return _state == 2 and _lib.has_animation(name)


static func info(name: String) -> Dictionary:
	return _decode(name)


## Decoded once per clip on first use: the compressed tracks are read at each baked frame into a flat array, so
## sampling is two array reads and a blend instead of twelve track lookups.
static func _decode(name: String) -> Dictionary:
	if _decoded.has(name):
		return _decoded[name]
	var a: Animation = _lib.get_animation(name)
	var fps := roundi(1.0 / a.step) if a.step > 0.0 else 30
	var loop := a.loop_mode != Animation.LOOP_NONE
	var n := int(round(a.length * fps)) + (0 if loop else 1)
	var data := PackedFloat32Array()
	data.resize(n * QN)
	# Tracks by bone name; a clip still in the old eleven-bone layout (pelvis, torso, ...) is carried over with
	# Rig.from_legacy_quat.
	var rot := PackedInt32Array()
	rot.resize(Rig.N)
	rot.fill(-1)
	var pos_t := -1
	var legacy := a.find_track(NodePath(TRACK_PREFIX + "pelvis"), Animation.TYPE_POSITION_3D) >= 0
	var old := PackedFloat32Array()
	if legacy:
		old.resize(Rig.LEGACY_N * 4 + 3)
		pos_t = a.find_track(NodePath(TRACK_PREFIX + "pelvis"), Animation.TYPE_POSITION_3D)
		for ob in Rig.LEGACY_N:
			rot.set(ob, a.find_track(NodePath(TRACK_PREFIX + Anim.BONES[ob]), Animation.TYPE_ROTATION_3D))
	else:
		pos_t = a.find_track(NodePath(TRACK_PREFIX + Rig.BONES[Rig.HIPS]), Animation.TYPE_POSITION_3D)
		for b in Rig.N:
			rot.set(b, a.find_track(NodePath(TRACK_PREFIX + Rig.BONES[b]), Animation.TYPE_ROTATION_3D))
	var tmp := Rig.new_pose()
	for i in n:
		var t := minf(float(i) / fps, a.length)
		var o := i * QN
		var p := a.position_track_interpolate(pos_t, t) if pos_t >= 0 else Vector3.ZERO
		if legacy:
			for ob in Rig.LEGACY_N:
				var q := a.rotation_track_interpolate(rot[ob], t) if rot[ob] >= 0 else Quaternion()
				old[ob * 4] = q.x; old[ob * 4 + 1] = q.y; old[ob * 4 + 2] = q.z; old[ob * 4 + 3] = q.w
			old[Rig.LEGACY_N * 4] = p.x; old[Rig.LEGACY_N * 4 + 1] = p.y; old[Rig.LEGACY_N * 4 + 2] = p.z
			Rig.from_legacy_quat(old, tmp)
			for c in QN:
				data[o + c] = tmp[c]
			continue
		for b in Rig.N:
			var q := a.rotation_track_interpolate(rot[b], t) if rot[b] >= 0 else Quaternion()
			data[o + b * 4] = q.x
			data[o + b * 4 + 1] = q.y
			data[o + b * 4 + 2] = q.z
			data[o + b * 4 + 3] = q.w
		data[o + OFF] = p.x
		data[o + OFF + 1] = p.y
		data[o + OFF + 2] = p.z
	var d := {"data": data, "n": n, "fps": fps, "length": a.length, "loop": loop, "speed": float(a.get_meta("speed", 0.0)),
		"cycles": int(a.get_meta("cycles", 0)), "kind": String(a.get_meta("kind", "loop")), "legacy": legacy}
	for m in a.get_meta_list():          # the rest of bake.gd's metadata: dist, yaw, turn, lift, touch, join, ...
		if not d.has(m):
			d[m] = a.get_meta(m)
	_decoded[name] = d
	return d


## The clip at time t into out (QN floats). Loops wrap, one-shots hold their last frame.
static func sample(name: String, t: float, out: PackedFloat32Array) -> void:
	var d := _decode(name)
	var n: int = d.n
	var f: float = t * d.fps
	var i0: int
	var i1: int
	var k: float
	if d.loop:
		f = fposmod(f, float(n))
		i0 = int(f)
		i1 = (i0 + 1) % n
		k = f - i0
	else:
		f = clampf(f, 0.0, float(n - 1))
		i0 = mini(int(f), n - 1)
		i1 = mini(i0 + 1, n - 1)
		k = f - i0
	var data: PackedFloat32Array = d.data
	var a := i0 * QN
	var b := i1 * QN
	for bone in Rig.N:
		var o := bone * 4
		var ax := data[a + o]; var ay := data[a + o + 1]; var az := data[a + o + 2]; var aw := data[a + o + 3]
		var bx := data[b + o]; var by := data[b + o + 1]; var bz := data[b + o + 2]; var bw := data[b + o + 3]
		if ax * bx + ay * by + az * bz + aw * bw < 0.0:
			bx = -bx; by = -by; bz = -bz; bw = -bw
		var x := ax + (bx - ax) * k
		var y := ay + (by - ay) * k
		var z := az + (bz - az) * k
		var w := aw + (bw - aw) * k
		var l := sqrt(x * x + y * y + z * z + w * w)
		out[o] = x / l; out[o + 1] = y / l; out[o + 2] = z / l; out[o + 3] = w / l
	for c in 3:
		out[OFF + c] = data[a + OFF + c] + (data[b + OFF + c] - data[a + OFF + c]) * k


## Metres covered per gait cycle of a locomotion clip at playback rate 1.
static func cycle_length(name: String) -> float:
	var d := _decode(name)
	return d.speed * d.length / maxf(1.0, d.cycles)


# ---- quat pose helpers (rig.gd) ---------------------------------------------------------------------------------

static func new_pose() -> PackedFloat32Array:
	return Rig.new_pose()


## anim.gd Euler pose (old eleven-bone layout) -> quat pose on the rig.
static func from_euler(e: PackedFloat32Array, out: PackedFloat32Array) -> void:
	Rig.from_legacy_euler(e, out)


static func q(p: PackedFloat32Array, b: int) -> Quaternion:
	return Rig.q(p, b)


static func set_q(p: PackedFloat32Array, b: int, v: Quaternion) -> void:
	Rig.set_q(p, b, v)


static func off(p: PackedFloat32Array) -> Vector3:
	return Rig.off(p)


static func set_off(p: PackedFloat32Array, v: Vector3) -> void:
	Rig.set_off(p, v)


static func blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float, out: PackedFloat32Array) -> void:
	Rig.blend(a, b, k, out)


static func blend_bones(a: PackedFloat32Array, b: PackedFloat32Array, bones: Array, k: float) -> void:
	Rig.blend_bones(a, b, bones, k)


static func globals(p: PackedFloat32Array) -> Array:
	return Rig.globals(p)


static func skin_matrices(p: PackedFloat32Array) -> Array:
	return Rig.skin_matrices(p)


## The lowest sole point of each foot in model space ([right, left], as the old FOOT order), from globals().
static func feet(g: Array) -> Array:
	var f := Rig.feet(g)
	return [f[1], f[0]]


## How many times an emote clip plays (Waving is a 0.53 s loop: 5 waves; Bboy Hip Hop Move is 2.2 s: 4 times; the
## others are 7-8 s clips played once).
const EMOTE_PLAYS := {"wave": 5, "dance3": 4}


# ---- the crowd's baked rows --------------------------------------------------------------------------------------

## An emote at t seconds as a whole-body quat pose, for the crowd's emote rows (crowd_mm.gd EMOTE_SEGS): the clip
## when it is loaded (dances, yawn, Sad Idle, Warming Up, the wave), else anim.gd's procedural one. The wave (Mixamo
## Waving: one raised hand) and the procedural yawn move the upper body only: they are laid over the standing idle.
static func emote_frame(name: String, t: float, out: PackedFloat32Array) -> void:
	if _state == 2 and has(name) and name == "wave" and has("idle"):
		sample("idle", fposmod(t, _decode("idle").length), out)
		var w := new_pose()
		sample("wave", t, w)
		blend_bones(out, w, Rig.UPPER, 1.0)
		return
	if _state == 2 and has(name):
		sample(name, t, out)
		return
	var e := PackedFloat32Array()
	e.resize(Anim.N * 3 + 3)
	if _state == 2:
		sample("idle", fposmod(t, _decode("idle").length), out)
	else:
		Anim.pose("idle", 0.0, t, 0.0, e)
		from_euler(e, out)
	if not Anim.EMOTES.has(name):         # Sad Idle, Warming Up before the clips arrive: standing
		return
	Anim.emote_pose(name, t, e)
	var ep := new_pose()
	from_euler(e, ep)
	if Anim.EMOTES[name][1]:
		for i in QN:
			out[i] = ep[i]
	else:
		blend_bones(out, ep, Rig.UPPER, 1.0)


## Seconds an emote row covers (a clip's length once loaded, anim.gd's procedural length otherwise).
static func emote_seconds(name: String) -> float:
	if _state == 2 and has(name):
		return float(_decode(name).length) * float(EMOTE_PLAYS.get(name, 1))
	return float(Anim.EMOTES[name][0]) if Anim.EMOTES.has(name) else Anim.LOOP

## Row `row` of anim.gd BAKED at frame f of `frames`, as a quat pose: the clips once loaded (walk and run over one
## gait cycle, idle and seated loops over the crowd's 8-second idle loop, typing / writing / a raised hand from their
## seated clips, the wave from Waving over the idle, the jump at the top of Jump, the sleep clip slowed; anim.gd's
## arms where a prop is held, so the crowd's props, built for those arms, stay in the hands), anim.gd's procedural
## pose otherwise (and for floor sitting).
static func baked_pose(row: int, f: int, frames: int, out: PackedFloat32Array) -> void:
	if Anim.BAKED[row] == "ride":
		Rig.copy(Rig.new_pose(), out)
		preload("res://scripts/player/body.gd").ride_pose(Vector3.ONE, TAU * f / frames, out)
		return
	var args: Array = Anim.baked_args(row, f, frames)
	var e := PackedFloat32Array()
	e.resize(Anim.N * 3 + 3)
	Anim.pose(args[0], args[1], args[2], args[3], e)
	from_euler(e, out)
	if _state != 2:
		return
	var name: String = Anim.BAKED[row]
	var u := float(f) / frames
	var proc := out.duplicate()
	var arms := Rig.ARMS_HEAD
	match name:
		"walk", "run", "carry_tray_walk":
			var c := "run" if name == "run" else "walk"
			if c == "walk" and has("standard_walk"):
				c = "standard_walk"
			var d := _decode(c)
			sample(c, u * d.length / maxf(1.0, d.cycles), out)
			if name == "carry_tray_walk":
				blend_bones(out, proc, arms, 1.0)
		"sleep":                             # Laying Sleeping, slowed to two breaths over the 8-second loop (the
			if has("sleep"):                 # crowd's idle rows step at 4 frames a second: no fast motion)
				sample("sleep", fposmod(u * 2.0, 1.0) * _decode("sleep").length, out)
		"jump":
			if has("jump"):
				var d := _decode("jump")
				sample("jump", lerpf(float(d.get("lift", 0.8)), float(d.get("touch", 1.3)), 0.45), out)
		"wave":
			sample("idle", u * _decode("idle").length, out)
			if has("wave"):
				var w := new_pose()
				sample("wave", u * Anim.LOOP, w)
				blend_bones(out, w, Rig.UPPER, 1.0)
		"idle", "carry_tray", "queue_idle", "talk", "phone":
			sample("idle", u * _decode("idle").length, out)
			if name != "idle":
				blend_bones(out, proc, arms, 1.0)
		"sit", "sit_talk", "sit_type", "sit_write", "sit_raise":
			var c: String = {"sit": "sit", "sit_talk": "sit", "sit_type": "typing", "sit_write": "writing", "sit_raise": "ask"}[name]
			if not has(c):
				c = "sit_desk"
			sample(c, u * _decode(c).length, out)
			if name == "sit_talk":
				blend_bones(out, proc, arms, 1.0)
		"sit_eat", "sit_phone", "sit_read":
			sample("sit_desk", u * _decode("sit_desk").length, out)
			blend_bones(out, proc, arms, 1.0)
