extends SceneTree
## Bakes the Mixamo clips in assets/anim_src/ (local only, gitignored, .gdignore'd) onto the shared eleven-bone
## rig and saves them, compressed, to assets/anim/clips.res (an AnimationLibrary). See tools/anim/retarget.gd.
##   gtimeout 600 godot --headless --path . --script res://tools/anim/bake.gd                    # merge (default)
##   gtimeout 600 godot --headless --path . --script res://tools/anim/bake.gd -- --only=wave,sleep
##   gtimeout 600 godot --headless --path . --script res://tools/anim/bake.gd -- --fresh          # start empty
## Merge mode (the default) starts from the clips.res already there: a clip is re-baked only when its FBX is in
## assets/anim_src/ (and, with --only, named), every other clip in the library is kept exactly as it was. So a
## Mac with only some of the FBX files can add clips without dropping the rest. After saving, the kept clips are
## compared key by key with the file as it was before, and the bake fails (exit 1) if any changed or went missing.
## Each Animation: track 0 = "Visual/Skeleton:pelvis" position (offset from the pelvis rest, metres), tracks 1..11 =
## rotation of each bone in anim.gd BONES order. Metadata: kind ("loco" | "loop" | "once"), speed (m/s at playback
## rate 1, locomotion), cycles (gait cycles in the clip; cycle 0 starts as the left foot lands), src (the Mixamo name).

const RT := preload("res://tools/anim/retarget.gd")
const Anim := preload("res://scripts/people/anim.gd")
const PATH := "res://assets/anim/clips.res"

## name: [file, kind, fps, mixamo name, options]
## Options: seat (pelvis shifted to SEAT_DROP), calm (damp gestures), ground (lowest sole put on the floor),
## lie (lying: origin on the mattress top, head toward +Z, as anim.gd's procedural sleep), legs_in (radians: the
## thighs turned in, so a sleeper's feet stay on a single bed).
const CLIPS := {
	"idle": ["standing-idle", "loop", 15, "Idle", {}],
	"walk": ["walk", "loco", 30, "Walking", {}],
	"jog": ["jog", "loco", 30, "Jogging", {}],
	"run": ["run-forward", "loco", 30, "Unarmed Run Forward", {}],
	"walk_text": ["walking-texting", "loco", 30, "Walking While Texting", {}],
	"sit": ["seated-breathing", "loop", 15, "Sitting Idle", {"seat": true}],
	"sit_desk": ["seated-at-table", "loop", 15, "Seated Idle", {"seat": true}],
	"sit_talk": ["seated-talking", "loop", 10, "Sitting Talking", {"seat": true}],
	"phone_call": ["phone-call", "loop", 10, "Talking On A Cell Phone", {}],
	"text": ["standing-texting", "loop", 10, "Texting While Standing", {}],
	"look": ["looking-around", "once", 15, "Looking Around", {}],
	"lean": ["leaning", "loop", 15, "Leaning", {}],
	"get_up": ["get-up", "once", 30, "Getting Up", {}],
	"talk": ["arguing", "loop", 10, "Standing Arguing", {"calm": 0.55}],
	# Emotes, sleep and extra idle variety (4 Dec 2026, from "With Skin" downloads; the meshes are dropped).
	"wave": ["waving-gesture", "loop", 30, "Waving Gesture", {"ground": true}],
	"dance1": ["hip-hop-dancing", "loop", 30, "Hip Hop Dancing", {"ground": true}],
	"dance2": ["macarena-dance", "loop", 30, "Macarena Dance", {"ground": true}],
	"dance3": ["bboy-hip-hop-move", "loop", 30, "Bboy Hip Hop Move", {"ground": true}],
	"yawn": ["yawn", "once", 15, "Yawn", {"ground": true}],
	"sleep": ["laying-sleeping", "loop", 15, "Laying Sleeping", {"lie": true, "legs_in": 0.16}],
	"sad": ["sad-idle", "loop", 15, "Sad Idle", {"ground": true}],
	"warm_up": ["warming-up", "loop", 20, "Warming Up", {"ground": true}],
}
## Pelvis height while seated (anim.gd's procedural sit drops it 0.4 m): seated clips are shifted to match, so
## seats placed for the procedural pose still fit.
const SEAT_DROP := -0.40
## Lying: the pelvis this far above the origin (the mattress top), as anim.gd _lying().
const LIE_PELVIS := 0.11
## Sole height of the standing clips at rest (clips.gd FOOT.y): "ground" clips put their lowest sole here.
const SOLE := 0.03


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var fresh := "--fresh" in args
	var only := PackedStringArray()
	for a in args:
		if a.begins_with("--only="):
			only = a.substr(7).split(",", false)
	var before: AnimationLibrary = null
	if ResourceLoader.exists(PATH):
		before = ResourceLoader.load(PATH, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var lib := AnimationLibrary.new()
	var kept := []
	if before and not fresh:
		for name in before.get_animation_list():
			lib.add_animation(name, before.get_animation(name))
	var report := []
	var baked := []
	for name in CLIPS:
		if only.size() > 0 and not (name in only):
			continue
		var c: Array = CLIPS[name]
		var src := "res://assets/anim_src/%s.fbx" % c[0]
		if not FileAccess.file_exists(src):
			if not lib.has_animation(name):
				print("  %s: no %s and not in clips.res: skipped" % [name, src])
			continue
		var a := _bake(name, c, report)
		if a == null:
			continue
		if lib.has_animation(name):
			lib.remove_animation(name)
		lib.add_animation(name, a)
		baked.append(name)
	if before and not fresh:
		for name in before.get_animation_list():
			if not baked.has(String(name)):
				kept.append(String(name))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/anim"))
	var err := ResourceSaver.save(lib, PATH, ResourceSaver.FLAG_COMPRESS)
	for r in report:
		print(r)
	var f := FileAccess.open(PATH, FileAccess.READ)
	print("saved clips.res err=%d bytes=%d, baked %s, kept %d unchanged" % [err, f.get_length() if f else -1, baked, kept.size()])
	# Verify: every kept clip is still there and identical, key for key, to the file before this bake.
	var after := ResourceLoader.load(PATH, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var bad := []
	for name in kept:
		if after == null or not after.has_animation(name) or not _same(before.get_animation(name), after.get_animation(name)):
			bad.append(name)
	print("kept clips verified: %d/%d identical%s" % [kept.size() - bad.size(), kept.size(), (" CHANGED: %s" % [bad]) if bad.size() else ""])
	print("library: %s" % [after.get_animation_list() if after else []])
	quit(1 if bad.size() or err != OK else 0)


## Two animations sampled at every baked frame (and their metadata) give the same values.
static func _same(a: Animation, b: Animation) -> bool:
	if a.length != b.length or a.step != b.step or a.loop_mode != b.loop_mode or a.get_track_count() != b.get_track_count():
		return false
	for m in ["kind", "speed", "cycles", "src"]:
		if a.get_meta(m, null) != b.get_meta(m, null):
			return false
	var n := int(round(a.length / a.step)) if a.step > 0.0 else 30
	for i in n + 1:
		var t := minf(i * a.step, a.length)
		if not a.position_track_interpolate(0, t).is_equal_approx(b.position_track_interpolate(0, t)):
			return false
		for tr in range(1, a.get_track_count()):
			if a.track_get_path(tr) != b.track_get_path(tr):
				return false
			if not a.rotation_track_interpolate(tr, t).is_equal_approx(b.rotation_track_interpolate(tr, t)):
				return false
	return true


static func _bake(name: String, c: Array, report: Array) -> Animation:
	var s := RT.load_fbx("res://assets/anim_src/%s.fbx" % c[0])
	if s == null:
		return null
	var k := RT.hip_scale(s)
	var L := s.anim.length
	var fps: int = c[2]
	var n := maxi(2, int(round(L * fps)))
	var frames: Array = []
	for i in n + 1:
		frames.append(RT.frame(s, minf(L, float(i) / fps), k))
	s.free_all()
	var opts: Dictionary = c[4]
	var kind: String = c[1]
	var drift: Vector3 = frames[n][1] - frames[0][1]
	drift.y = 0.0
	var speed := 0.0
	var cycles := 0
	if kind != "once":
		for i in n + 1:             # remove root motion (in place); loops then close
			frames[i][1] -= drift * (float(i) / n)
	if kind == "loco":
		speed = drift.length() / L
		frames.resize(n)            # the last frame repeats the first
		var r := _align(frames)
		frames = r[0]
		cycles = r[1]
		var v_feet := _stance_speed(frames, fps)
		if speed < 0.05:
			speed = v_feet
		print("  %s: root speed %.3f m/s, stance foot speed %.3f m/s, %d cycles" % [name, drift.length() / L, v_feet, cycles])
	elif kind == "loop":
		frames.resize(n)
	if opts.get("seat", false):
		var mean := 0.0
		for f in frames:
			mean += (f[1] as Vector3).y
		mean /= frames.size()
		for f in frames:
			f[1] = Vector3(f[1].x, f[1].y - mean + SEAT_DROP, f[1].z)
	var extra := ""
	if opts.get("ground", false):    # the lowest sole over the clip on the floor (as the standing clips' soles)
		var lo := 9.0
		for f in frames:
			for p in RT.feet(RT.our_globals(f[0], f[1])):
				lo = minf(lo, (p as Vector3).y)
		var dy := SOLE - lo
		for f in frames:
			f[1] = (f[1] as Vector3) + Vector3(0, dy, 0)
		extra += " ground %+.3f" % dy
	if opts.get("lie", false):       # pelvis on the mattress top, centred over the origin
		var mean := Vector3.ZERO
		for f in frames:
			mean += f[1]
		mean /= frames.size()
		var dv := Vector3(-mean.x, -Anim.REST[Anim.PELVIS].y + LIE_PELVIS - mean.y, -mean.z)
		for f in frames:
			f[1] = (f[1] as Vector3) + dv
		extra += " lie %s" % dv
	if opts.has("legs_in"):
		var a: float = opts.legs_in
		for f in frames:
			f[0][Anim.LEG_R] = Quaternion(Vector3.BACK, -a) * (f[0][Anim.LEG_R] as Quaternion)
			f[0][Anim.LEG_L] = Quaternion(Vector3.BACK, a) * (f[0][Anim.LEG_L] as Quaternion)
	if opts.has("calm"):          # damp the gestures toward the clip's average pose (a calmer conversation)
		_calm(frames, float(opts.calm))
	var a := Animation.new()
	var length := float(frames.size()) / fps if kind != "once" else L
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if kind != "once" else Animation.LOOP_NONE
	a.step = 1.0 / fps
	var tp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tp, "Visual/Skeleton:pelvis")
	var tr := []
	for b in Anim.N:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Visual/Skeleton:" + Anim.BONES[b])
		tr.append(t)
	for i in frames.size():
		var t := float(i) / fps
		a.position_track_insert_key(tp, t, frames[i][1])
		for b in Anim.N:
			a.rotation_track_insert_key(tr[b], t, frames[i][0][b])
	a.set_meta("kind", kind)
	a.set_meta("speed", speed)
	a.set_meta("cycles", cycles)
	a.set_meta("src", c[3])
	a.compress()
	report.append("%s: %s %.2fs %d frames @%d fps kind=%s speed=%.3f cycles=%d%s" % [name, c[3], length, frames.size(), fps, kind, speed, cycles, extra])
	return a


## Rotate a gait loop so frame 0 is the left foot landing (its most forward point), and count the cycles.
static func _align(frames: Array) -> Array:
	var n := frames.size()
	var lz := PackedFloat32Array()
	for f in frames:
		lz.append(RT.feet(RT.our_globals(f[0], f[1]))[1].z)
	var mins := []
	for i in n:
		var p := lz[(i - 1 + n) % n]
		var q := lz[(i + 1) % n]
		var w := true
		for d in range(-4, 5):        # a clear minimum over +-4 frames
			if lz[(i + d + n) % n] < lz[i]:
				w = false
		if w and lz[i] <= p and lz[i] <= q:
			mins.append(i)
	var start: int = mins[0] if mins.size() > 0 else 0
	var out := []
	for i in n:
		out.append(frames[(start + i) % n])
	return [out, maxi(1, mins.size())]


## Median backward speed of a planted foot (within 1.2 cm of its lowest on two frames running), metres per second.
static func _stance_speed(frames: Array, fps: int) -> float:
	var n := frames.size()
	var ft := []
	var lo := [9.0, 9.0]
	for f in frames:
		var p: Array = RT.feet(RT.our_globals(f[0], f[1]))
		ft.append(p)
		for sd in 2:
			lo[sd] = minf(lo[sd], p[sd].y)
	var v := []
	for i in n:
		var j := (i + 1) % n
		for sd in 2:
			if ft[i][sd].y < lo[sd] + 0.012 and ft[j][sd].y < lo[sd] + 0.012:
				v.append((ft[j][sd].z - ft[i][sd].z) * fps)
	v.sort()
	return v[v.size() / 2] if v.size() > 0 else 0.0


static func _calm(frames: Array, k: float) -> void:
	var avg := []
	for b in Anim.N:
		var acc := Vector4.ZERO
		var q0: Quaternion = frames[0][0][b]
		for f in frames:
			var q: Quaternion = f[0][b]
			if q.dot(q0) < 0.0:
				q = -q
			acc += Vector4(q.x, q.y, q.z, q.w)
		acc = acc.normalized()
		avg.append(Quaternion(acc.x, acc.y, acc.z, acc.w))
	for f in frames:
		for b in [Anim.ARM_R, Anim.ELBOW_R, Anim.ARM_L, Anim.ELBOW_L, Anim.TORSO, Anim.HEAD]:
			f[0][b] = (avg[b] as Quaternion).slerp(f[0][b], k)
