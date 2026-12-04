extends RefCounted
## Motion-capture clips on the shared eleven-bone rig (assets/anim/clips.res, baked by tools/anim/bake.gd from
## Mixamo clips: see docs/overnight/anim.md). Loaded in a background thread the first time a person animates
## (after the title screen); until they arrive, and for anything they do not cover, anim.gd's procedural poses are
## used, so nothing waits on them.
##
## Poses here are "quat poses" (QP): PackedFloat32Array of N * 4 (x, y, z, w per bone, anim.gd BONES order) + 3
## (pelvis offset from its rest, metres). anim.gd's Euler poses convert with from_euler().
##
##   Clips.request()                     start loading (cheap to call every frame)
##   Clips.ready()                       true once loaded
##   Clips.sample("walk", t, out_qp)     the clip at time t (seconds, wraps for loops, clamps for one-shots)
##   Clips.info("walk")                  {length, speed, cycles, kind, fps}

const Anim := preload("res://scripts/people/anim.gd")

const PATH := "res://assets/anim/clips.res"
const QN := Anim.N * 4 + 3
const OFF := Anim.N * 4

static var _state := 0           # 0 not asked, 1 loading, 2 ready, 3 failed
static var _lib: AnimationLibrary
static var _decoded := {}        # name -> {data: PackedFloat32Array (frames x QN), n, fps, length, loop, speed, cycles, kind}
## Tests: load synchronously (headless scripts have no frames to wait for).
static var sync_load := false
## Emitted (through the static signal holder) once clips are usable: crowd_mm.gd re-bakes its bone texture.
static var on_ready: Array[Callable] = []


static func request() -> void:
	if _state != 0:
		return
	if "--anim-procedural" in OS.get_cmdline_user_args() or not ResourceLoader.exists(PATH):     # A/B benches
		_state = 3
		return
	if sync_load:
		_set_lib(load(PATH))
		return
	if ResourceLoader.load_threaded_request(PATH, "AnimationLibrary") == OK:
		_state = 1
	else:
		_state = 3


static func ready() -> bool:
	if _state == 1:
		match ResourceLoader.load_threaded_get_status(PATH):
			ResourceLoader.THREAD_LOAD_LOADED:
				_set_lib(ResourceLoader.load_threaded_get(PATH))
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_state = 3
	return _state == 2


static func _set_lib(r: Resource) -> void:
	_lib = r as AnimationLibrary
	_state = 2 if _lib else 3
	if _state == 2:
		Anim.clip_stride = [TAU / cycle_length("walk"), TAU / cycle_length("run")]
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
	for i in n:
		var t := minf(float(i) / fps, a.length)
		var o := i * QN
		var p := a.position_track_interpolate(0, t)
		for b in Anim.N:
			var q := a.rotation_track_interpolate(b + 1, t)
			data[o + b * 4] = q.x
			data[o + b * 4 + 1] = q.y
			data[o + b * 4 + 2] = q.z
			data[o + b * 4 + 3] = q.w
		data[o + OFF] = p.x
		data[o + OFF + 1] = p.y
		data[o + OFF + 2] = p.z
	var d := {"data": data, "n": n, "fps": fps, "length": a.length, "loop": loop, "speed": float(a.get_meta("speed", 0.0)),
		"cycles": int(a.get_meta("cycles", 0)), "kind": String(a.get_meta("kind", "loop"))}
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
	for bone in Anim.N:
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


# ---- quat pose helpers -----------------------------------------------------------------------------------------

static func new_pose() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(QN)
	for b in Anim.N:
		p[b * 4 + 3] = 1.0
	return p


## anim.gd Euler pose -> quat pose.
static func from_euler(e: PackedFloat32Array, out: PackedFloat32Array) -> void:
	for b in Anim.N:
		var q := Quaternion.from_euler(Vector3(e[b * 3], e[b * 3 + 1], e[b * 3 + 2]))
		out[b * 4] = q.x; out[b * 4 + 1] = q.y; out[b * 4 + 2] = q.z; out[b * 4 + 3] = q.w
	out[OFF] = e[Anim.N * 3]
	out[OFF + 1] = e[Anim.N * 3 + 1]
	out[OFF + 2] = e[Anim.N * 3 + 2]


static func q(p: PackedFloat32Array, b: int) -> Quaternion:
	return Quaternion(p[b * 4], p[b * 4 + 1], p[b * 4 + 2], p[b * 4 + 3])


static func set_q(p: PackedFloat32Array, b: int, v: Quaternion) -> void:
	p[b * 4] = v.x; p[b * 4 + 1] = v.y; p[b * 4 + 2] = v.z; p[b * 4 + 3] = v.w


static func off(p: PackedFloat32Array) -> Vector3:
	return Vector3(p[OFF], p[OFF + 1], p[OFF + 2])


static func set_off(p: PackedFloat32Array, v: Vector3) -> void:
	p[OFF] = v.x; p[OFF + 1] = v.y; p[OFF + 2] = v.z


## out = a blended toward b by k (normalised lerp per bone; out may be a or b).
static func blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float, out: PackedFloat32Array) -> void:
	if k <= 0.0:
		for i in QN:
			out[i] = a[i]
		return
	for bone in Anim.N:
		var o := bone * 4
		var s := 1.0 if a[o] * b[o] + a[o + 1] * b[o + 1] + a[o + 2] * b[o + 2] + a[o + 3] * b[o + 3] >= 0.0 else -1.0
		var x := a[o] + (b[o] * s - a[o]) * k
		var y := a[o + 1] + (b[o + 1] * s - a[o + 1]) * k
		var z := a[o + 2] + (b[o + 2] * s - a[o + 2]) * k
		var w := a[o + 3] + (b[o + 3] * s - a[o + 3]) * k
		var l := sqrt(x * x + y * y + z * z + w * w)
		out[o] = x / l; out[o + 1] = y / l; out[o + 2] = z / l; out[o + 3] = w / l
	for c in 3:
		out[OFF + c] = a[OFF + c] + (b[OFF + c] - a[OFF + c]) * k


## Blend only some bones of b over a (a mask: e.g. procedural arms over clip legs), in place in a.
static func blend_bones(a: PackedFloat32Array, b: PackedFloat32Array, bones: Array, k: float) -> void:
	for bone in bones:
		set_q(a, bone, q(a, bone).slerp(q(b, bone), k) if k < 1.0 else q(b, bone))


## Model-space bone transforms of a quat pose (rest rotations are identity).
static func globals(p: PackedFloat32Array) -> Array:
	var g: Array = []
	g.resize(Anim.N)
	for b in Anim.N:
		var par: int = Anim.PARENT[b]
		var lp: Vector3 = Anim.REST[b] - (Anim.REST[par] if par >= 0 else Vector3.ZERO)
		if b == Anim.PELVIS:
			lp += off(p)
		var tr := Transform3D(Basis(q(p, b)), lp)
		g[b] = (g[par] * tr) if par >= 0 else tr
	return g


## Skinning matrices (global * inverse rest) of a quat pose, for the crowd's baked texture.
static func skin_matrices(p: PackedFloat32Array) -> Array:
	var g := globals(p)
	var out: Array = []
	for b in Anim.N:
		out.append((g[b] as Transform3D) * Transform3D(Basis(), -Anim.REST[b]))
	return out


## The sole point under each ankle in model space ([right, left]), from globals().
const FOOT := [Vector3(0.094, 0.03, -0.04), Vector3(-0.094, 0.03, -0.04)]


static func feet(g: Array) -> Array:
	return [(g[Anim.KNEE_R] as Transform3D) * (FOOT[0] - Anim.REST[Anim.KNEE_R]),
		(g[Anim.KNEE_L] as Transform3D) * (FOOT[1] - Anim.REST[Anim.KNEE_L])]


# ---- the crowd's baked rows --------------------------------------------------------------------------------------

## Row `row` of anim.gd BAKED at frame f of `frames`, as a quat pose: the clips once loaded (walk and run over one
## gait cycle, idle and seated loops over the crowd's 8-second idle loop, anim.gd's arms for gestures, the sleep
## clip slowed), anim.gd's procedural pose otherwise (and for jump and floor sitting).
static func baked_pose(row: int, f: int, frames: int, out: PackedFloat32Array) -> void:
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
	var arms := [Anim.ARM_R, Anim.ELBOW_R, Anim.ARM_L, Anim.ELBOW_L, Anim.HEAD]
	match name:
		"walk", "run", "carry_tray_walk":
			var c := "run" if name == "run" else "walk"
			var d := _decode(c)
			sample(c, u * d.length / maxf(1.0, d.cycles), out)
			if name == "carry_tray_walk":
				blend_bones(out, proc, arms, 1.0)
		"sleep":                             # Laying Sleeping, slowed to two breaths over the 8-second loop (the
			if has("sleep"):                 # crowd's idle rows step at 4 frames a second: no fast motion)
				sample("sleep", fposmod(u * 2.0, 1.0) * _decode("sleep").length, out)
		"idle", "carry_tray", "queue_idle", "wave", "talk", "phone":
			sample("idle", u * _decode("idle").length, out)
			if name != "idle":
				blend_bones(out, proc, arms, 1.0)
		"sit", "sit_eat", "sit_phone", "sit_read", "sit_type", "sit_write", "sit_raise", "sit_talk":
			var c := "sit" if name in ["sit", "sit_talk"] else "sit_desk"
			sample(c, u * _decode(c).length, out)
			if name != "sit":
				blend_bones(out, proc, arms, 1.0)
