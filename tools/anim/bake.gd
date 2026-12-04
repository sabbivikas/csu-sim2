extends SceneTree
## Bakes the Mixamo clips in assets/anim_src/ (local only, gitignored, .gdignore'd) onto the shared eleven-bone
## rig and saves them, compressed, to assets/anim/clips.res (an AnimationLibrary). See tools/anim/retarget.gd.
##   gtimeout 600 godot --headless --path . --script res://tools/anim/bake.gd
## Each Animation: track 0 = "Visual/Skeleton:pelvis" position (offset from the pelvis rest, metres), tracks 1..11 =
## rotation of each bone in anim.gd BONES order. Metadata: kind ("loco" | "loop" | "once"), speed (m/s at playback
## rate 1, locomotion), cycles (gait cycles in the clip; cycle 0 starts as the left foot lands), src (the Mixamo name).

const RT := preload("res://tools/anim/retarget.gd")
const Anim := preload("res://scripts/people/anim.gd")

## name: [file, kind, fps, mixamo name, options]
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
}
## Pelvis height while seated (anim.gd's procedural sit drops it 0.4 m): seated clips are shifted to match, so
## seats placed for the procedural pose still fit.
const SEAT_DROP := -0.40


func _init() -> void:
	var lib := AnimationLibrary.new()
	var report := []
	for name in CLIPS:
		var c: Array = CLIPS[name]
		var s := RT.load_fbx("res://assets/anim_src/%s.fbx" % c[0])
		if s == null:
			continue
		var k := RT.hip_scale(s)
		var L := s.anim.length
		var fps: int = c[2]
		var n := maxi(2, int(round(L * fps)))
		var frames: Array = []
		for i in n + 1:
			frames.append(RT.frame(s, minf(L, float(i) / fps), k))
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
		lib.add_animation(name, a)
		report.append("%s: %s %.2fs %d frames @%d fps kind=%s speed=%.3f cycles=%d" % [name, c[3], length, frames.size(), fps, kind, speed, cycles])
		s.free_all()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/anim"))
	var err := ResourceSaver.save(lib, "res://assets/anim/clips.res", ResourceSaver.FLAG_COMPRESS)
	for r in report:
		print(r)
	var f := FileAccess.open("res://assets/anim/clips.res", FileAccess.READ)
	print("saved clips.res err=%d bytes=%d" % [err, f.get_length() if f else -1])
	quit()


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
