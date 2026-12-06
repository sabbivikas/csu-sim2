extends SceneTree
## Bakes the Mixamo clips in assets/anim_src/ (local only, gitignored, .gdignore'd) onto the people's 22-bone Mixamo
## skeleton (scripts/people/rig.gd) and saves them, compressed, to assets/anim/clips.res (an AnimationLibrary).
## See tools/anim/retarget.gd for the bone-for-bone retarget.
##   gtimeout 900 godot --headless --path . --script res://tools/anim/bake.gd                    # merge (default)
##   gtimeout 900 godot --headless --path . --script res://tools/anim/bake.gd -- --only=wave,sleep
##   gtimeout 900 godot --headless --path . --script res://tools/anim/bake.gd -- --fresh          # start empty
##   ... -- --drop=jog_old                                                                        # remove clips
## Merge mode (the default) starts from the clips.res already there: a clip is re-baked only when its FBX is in
## assets/anim_src/ (and, with --only, named); every other clip in the library is kept exactly as it was (clips with
## no source on this Mac stay in the old eleven-bone layout, which clips.gd converts when it loads them). After
## saving, the kept clips are compared key by key with the file as it was before, and the bake fails (exit 1) if any
## changed or went missing.
##
## Each Animation: "Visual/Skeleton:mixamorig_Hips" position (offset from the Hips rest, metres, root motion taken
## out), then one rotation track per Rig.BONES bone. Metadata:
##   kind    "loco" (a gait loop the game plays by distance) | "loop" | "once"
##   speed   m/s at playback rate 1 (loco); cycles: gait cycles in the clip (cycle 0 starts as the left foot lands)
##   src     the Mixamo name
##   climb   stairs: m/s up (+) or down (-) at rate 1
##   dist    once-clips that travel: metres covered up to each baked frame (PackedFloat32Array); the game plays them
##           by the distance the person really moved (start, stop), so the feet do not slide
##   turn    turn clips: radians turned (+ = to the left); yaw: radians turned up to each baked frame
##   lift, touch  jump / land: seconds at which the feet leave and meet the ground
##   join    start_walk: seconds at which it is up to walking pace; join_cyc: the walk clip's gait phase there (0..1)
##   brake   stop_walk: seconds at which it starts to slow down

const RT := preload("res://tools/anim/retarget.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Clips := preload("res://scripts/people/clips.gd")
const PATH := "res://assets/anim/clips.res"

## name: [file, kind, fps, mixamo name, options]
## Options: seat (seated: Hips mean SEAT_DROP below rest, over the origin), ground (lowest sole on the floor),
## ground_first / ground_last (that frame's lowest sole on the floor), end_origin (the last frame's Hips over the
## origin), centre (mean Hips over the origin), lie (lying, as anim.gd's procedural sleep), legs_in (radians: thighs
## turned in), calm (damp gestures), travel (take a once-clip's forward travel out, keep it as "dist"), turn (take
## the turn out, keep "yaw"), climb (a stairs loop: the climb comes out with the forward drift), air (jump: the Hips
## height held while in the air), land (record the touch-down).
const CLIPS := {
	# Locomotion (in place): walk, jog and sprint, blended by speed; texting and catwalk walkers; stairs.
	"walk": ["unarmed-walk-forward", "loco", 30, "Unarmed Walk Forward", {}],
	"standard_walk": ["standard-walk", "loco", 30, "Standard Walk", {}],
	"jog": ["jogging", "loco", 30, "Jogging", {}],
	"run": ["running-2", "loco", 30, "Running", {}],
	"walk_text": ["walking-while-texting", "loco", 30, "Walking While Texting", {}],
	"catwalk": ["catwalk-walk-forward", "loco", 30, "Catwalk Walk Forward", {}],
	"stairs_up": ["ascending-stairs", "loco", 30, "Ascending Stairs", {"climb": true}],
	# Not "Descending Stairs": in Mixamo's in-place version both feet stay on one level while the Hips sink 0.48 m
	# over the clip (a squat, not a descent). Going down, person.gd plays the walk slowed, with foot IK on the treads.
	# Starting, stopping, turning on the spot.
	"start_walk": ["start-walking", "once", 30, "Start Walking", {"travel": true, "ground": true}],
	"stop_walk": ["stop-walking", "once", 30, "Stop Walking", {"travel": true, "ground": true}],
	"turn_l": ["left-turn-90", "once", 30, "Left Turn 90", {"turn": true, "travel": true, "ground": true}],
	"turn_r": ["right-turn-90", "once", 30, "Right Turn 90", {"turn": true, "travel": true, "ground": true}],
	# Jumping and falling.
	"jump": ["jump", "once", 30, "Jump", {"ground": true, "air": true}],
	"fall": ["falling-idle", "loop", 30, "Falling Idle", {"centre": true}],
	"land": ["falling-to-landing", "once", 30, "Falling To Landing", {"ground": true, "land": true}],
	# Standing.
	"idle": ["standing-idle", "loop", 15, "Standing Idle", {"ground": true}],
	"text": ["texting-while-standing", "loop", 10, "Texting While Standing", {"ground": true}],
	"tray": ["box-idle", "loop", 15, "Box Idle", {"ground": true}],
	"button": ["button-pushing", "once", 30, "Button Pushing", {"ground": true}],
	"door_in": ["opening-door-inwards", "once", 20, "Opening Door Inwards", {"travel": true, "ground": true}],
	"door_out": ["open-door-outwards", "once", 20, "Open Door Outwards", {"travel": true, "ground": true}],
	# Sitting.
	"sit": ["sitting-idle", "loop", 15, "Sitting Idle", {"seat": true}],
	"sit_alt": ["sitting", "loop", 15, "Sitting", {"seat": true}],
	"sit_desk": ["seated-idle", "loop", 15, "Seated Idle", {"seat": true}],
	"typing": ["typing", "loop", 10, "Typing", {"seat": true}],
	"writing": ["writing", "loop", 15, "Writing", {"seat": true}],
	"ask": ["asking-question", "loop", 15, "Asking Question", {"seat": true}],
	"stand_to_sit": ["stand-to-sit", "once", 30, "Stand To Sit", {"ground_first": true, "end_origin": true}],
	"sit_to_stand": ["sit-to-stand", "once", 30, "Sit To Stand", {"ground_last": true, "end_origin": true}],
	# Emotes, sleep and idle variety.
	"wave": ["waving", "loop", 30, "Waving", {"ground": true}],
	"dance1": ["hip-hop-dancing", "loop", 30, "Hip Hop Dancing", {"ground": true}],
	"dance2": ["macarena-dance", "loop", 30, "Macarena Dance", {"ground": true}],
	"dance3": ["bboy-hip-hop-move", "loop", 30, "Bboy Hip Hop Move", {"ground": true}],
	"yawn": ["yawn", "once", 15, "Yawn", {"ground": true}],
	"sleep": ["laying-sleeping", "loop", 15, "Laying Sleeping", {"lie": true, "legs_in": 0.16}],
	"sad": ["sad-idle", "loop", 15, "Sad Idle", {"ground": true}],
	"warm_up": ["warming-up", "loop", 20, "Warming Up", {"ground": true}],
}
## Hips height while seated, from rest (anim.gd's procedural sit drops the pelvis 0.4 m): seated clips are shifted
## to match, so seats placed for the procedural pose still fit.
const SEAT_DROP := -0.40
## Lying: the Hips this far above the origin (the mattress top), as anim.gd _lying().
const LIE_HIPS := 0.11
## Height of rig.gd's sole points standing at rest (HEEL, BALL): "ground" puts the clip's lowest sole point here.
const SOLE := 0.008
## Old eleven-bone standing clips converted to 22 bones in place (their converted feet dipped under the floor).
const LEGACY_FIX := ["talk", "look", "lean", "phone_call"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var fresh := "--fresh" in args
	var only := PackedStringArray()
	var drop := PackedStringArray()
	for a in args:
		if a.begins_with("--only="):
			only = a.substr(7).split(",", false)
		if a.begins_with("--drop="):
			drop = a.substr(7).split(",", false)
	var before: AnimationLibrary = null
	if ResourceLoader.exists(PATH):
		before = ResourceLoader.load(PATH, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var lib := AnimationLibrary.new()
	if before and not fresh:
		for name in before.get_animation_list():
			if not (String(name) in drop):
				lib.add_animation(name, before.get_animation(name))
	var report := []
	var baked := []
	var walk_frames: Array = []
	var order: Array = CLIPS.keys()           # the walk first: start_walk's hand-over phase is measured on it
	order.erase("walk")
	order.push_front("walk")
	for name in order:
		var c: Array = CLIPS[name]
		var src := "res://assets/anim_src/%s.fbx" % c[0]
		var wanted: bool = only.size() == 0 or name in only
		if not wanted and not (name == "walk" and "start_walk" in only):
			continue
		if not FileAccess.file_exists(src):
			if not lib.has_animation(name):
				print("  %s: no %s and not in clips.res: skipped" % [name, src])
			continue
		var r := _bake(name, c, report, walk_frames)
		if r.is_empty():
			continue
		if name == "walk":
			walk_frames = r[1]
		if not wanted:
			continue
		if lib.has_animation(name):
			lib.remove_animation(name)
		lib.add_animation(name, r[0])
		baked.append(name)
	baked.append_array(_convert_legacy(lib, report))
	var kept := []
	if before and not fresh:
		for name in before.get_animation_list():
			if not baked.has(String(name)) and not (String(name) in drop):
				kept.append(String(name))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/anim"))
	var err := ResourceSaver.save(lib, PATH, ResourceSaver.FLAG_COMPRESS)
	for r in report:
		print(r)
	var f := FileAccess.open(PATH, FileAccess.READ)
	print("saved clips.res err=%d bytes=%d, baked %s, kept %d unchanged %s" % [err, f.get_length() if f else -1, baked, kept.size(), kept])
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
		for tr in a.get_track_count():
			if a.track_get_path(tr) != b.track_get_path(tr) or a.track_get_type(tr) != b.track_get_type(tr):
				return false
			if a.track_get_type(tr) == Animation.TYPE_POSITION_3D:
				if not a.position_track_interpolate(tr, t).is_equal_approx(b.position_track_interpolate(tr, t)):
					return false
			elif not a.rotation_track_interpolate(tr, t).is_equal_approx(b.rotation_track_interpolate(tr, t)):
				return false
	return true


## A frame [quats, hips offset] -> its sole points [left, right] (model space).
static func _feet(f: Array) -> Array:
	return Rig.feet(Rig.globals(RT.to_pose(f)))


## A frame -> its ankles (Foot bone origins) [left, right]: smooth, unlike the lowest sole point (heel or ball).
static func _ankles(f: Array) -> Array:
	var g := Rig.globals(RT.to_pose(f))
	return [(g[Rig.L_FOOT] as Transform3D).origin, (g[Rig.R_FOOT] as Transform3D).origin]


static func _lowest(frames: Array) -> float:
	var lo := 9.0
	for f in frames:
		for p in _feet(f):
			lo = minf(lo, (p as Vector3).y)
	return lo


static func _shift(frames: Array, d: Vector3) -> void:
	for f in frames:
		f[1] = (f[1] as Vector3) + d


static func _mean_off(frames: Array) -> Vector3:
	var m := Vector3.ZERO
	for f in frames:
		m += f[1]
	return m / frames.size()

## Frames [quats, hips offset] at fps -> a compressed Animation (Hips position + a rotation track per bone) with metas.
static func _anim(frames: Array, fps: int, loop: bool, metas: Dictionary) -> Animation:
	var a := Animation.new()
	a.length = float(frames.size()) / fps if loop else float(frames.size() - 1) / fps
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	a.step = 1.0 / fps
	var tp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tp, "Visual/Skeleton:" + Rig.BONES[Rig.HIPS])
	var tr := []
	for b in Rig.N:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Visual/Skeleton:" + Rig.BONES[b])
		tr.append(t)
	for i in frames.size():
		var t := float(i) / fps
		a.position_track_insert_key(tp, t, frames[i][1])
		for b in Rig.N:
			a.rotation_track_insert_key(tr[b], t, frames[i][0][b])
	for m in metas:
		a.set_meta(m, metas[m])
	a.compress()
	return a


## Lift soles under the floor in every frame (Rig.lift_soles); returns the most it lifted.
static func _lift_frames(frames: Array) -> float:
	var most := 0.0
	for f in frames:
		var p := RT.to_pose(f)
		most = maxf(most, Rig.lift_soles(p, SOLE))
		for b in Rig.N:
			f[0][b] = Rig.q(p, b)
	return most


## The old eleven-bone clips still in clips.res (talk, look, lean, phone_call: no Mixamo source here) carried over to
## the 22 bones once (Rig.from_legacy_quat, as Clips does when loading them), with soles under the floor lifted.
static func _convert_legacy(lib: AnimationLibrary, report: Array) -> Array:
	var done := []
	Clips._lib = lib
	Clips._decoded = {}
	for name in LEGACY_FIX:
		if not lib.has_animation(name):
			continue
		var a := lib.get_animation(name)
		if a.find_track(NodePath("Visual/Skeleton:pelvis"), Animation.TYPE_POSITION_3D) < 0:
			continue
		var d: Dictionary = Clips._decode(name)
		var data: PackedFloat32Array = d.data
		var frames := []
		for i in int(d.n):
			var o := i * Rig.QN
			var qs := []
			for b in Rig.N:
				qs.append(Quaternion(data[o + b * 4], data[o + b * 4 + 1], data[o + b * 4 + 2], data[o + b * 4 + 3]))
			frames.append([qs, Vector3(data[o + Rig.OFF], data[o + Rig.OFF + 1], data[o + Rig.OFF + 2])])
		var lifted := _lift_frames(frames)
		var metas := {}
		for m in a.get_meta_list():
			metas[m] = a.get_meta(m)
		var b2 := _anim(frames, int(d.fps), bool(d.loop), metas)
		lib.remove_animation(name)
		lib.add_animation(name, b2)
		done.append(name)
		report.append("%s: legacy eleven-bone clip -> 22 bones, %d frames @%d fps, feet lifted %.3f" % [name, frames.size(), d.fps, lifted])
	Clips._lib = null
	Clips._decoded = {}
	return done



## Returns [Animation, frames], or [] when the source cannot be read.
static func _bake(name: String, c: Array, report: Array, walk_frames: Array) -> Array:
	var s := RT.load_fbx("res://assets/anim_src/%s.fbx" % c[0])
	if s == null:
		return []
	var L := s.anim.length
	var fps: int = c[2]
	var n := maxi(2, int(round(L * fps)))
	var frames: Array = []
	for i in n + 1:
		frames.append(RT.frame(s, minf(L, float(i) / fps)))
	s.free_all()
	var opts: Dictionary = c[4]
	var kind: String = c[1]
	var speed := 0.0
	var cycles := 0
	var meta := {}
	var extra := ""
	var drift: Vector3 = frames[n][1] - frames[0][1]
	if not opts.get("climb", false):
		drift.y = 0.0
	if kind != "once":
		for i in n + 1:             # root motion out (in place); loops then close
			frames[i][1] -= drift * (float(i) / n)
		frames.resize(n)            # the last frame repeats the first
	if opts.get("turn", false):
		var yaw := _strip_turn(frames)
		meta["yaw"] = yaw
		meta["turn"] = yaw[yaw.size() - 1]
		extra += " turn %+.0f deg" % rad_to_deg(yaw[yaw.size() - 1])
	if opts.get("travel", false):
		var dist := _strip_travel(frames)
		meta["dist"] = dist
		extra += " travel %.2f m" % dist[dist.size() - 1]
	if kind == "loco":
		var r := _align(frames)
		frames = r[0]
		cycles = r[1]
		var stance := _stance_speed(frames, fps)
		var root_speed := Vector2(drift.x, drift.z).length() / L
		speed = root_speed if root_speed > 0.05 else stance
		extra += " stance %.3f m/s root %.3f m/s" % [stance, root_speed]
		if opts.get("climb", false):
			meta["climb"] = drift.y / L
			extra += " climb %+.2f m/s" % (drift.y / L)
	if opts.get("seat", false):
		var m := _mean_off(frames)
		_shift(frames, Vector3(-m.x, SEAT_DROP - m.y, -m.z))
		# Mixamo's chair is lower than ours: a foot that would go through the floor is lifted (leg IK, knee bends more).
		extra += " feet lifted %.3f" % _lift_frames(frames)
	if opts.get("ground", false) or (kind == "loco" and not opts.get("climb", false)):
		var dy := SOLE - _lowest(frames)
		_shift(frames, Vector3(0, dy, 0))
		extra += " ground %+.3f" % dy
	if opts.get("climb", false):     # stairs: the lowest sole of the planted foot at frame 0 on the floor
		_shift(frames, Vector3(0, SOLE - _lowest([frames[0]]), 0))
	if opts.get("ground_first", false):
		_shift(frames, Vector3(0, SOLE - _lowest([frames[0]]), 0))
	if opts.get("ground_last", false):
		_shift(frames, Vector3(0, SOLE - _lowest([frames[frames.size() - 1]]), 0))
	if opts.get("end_origin", false):
		var e: Vector3 = frames[frames.size() - 1][1]
		_shift(frames, Vector3(-e.x, 0, -e.z))
		extra += " hips %s -> %s" % [(frames[0][1] as Vector3).snapped(Vector3.ONE * 0.01), (frames[frames.size() - 1][1] as Vector3).snapped(Vector3.ONE * 0.01)]
	if opts.get("centre", false):
		var m := _mean_off(frames)
		_shift(frames, Vector3(-m.x, 0, -m.z))
	if opts.get("air", false):
		var r := _hold_air(frames, fps)
		meta["lift"] = r[0]
		meta["touch"] = r[1]
		extra += " lift %.2fs touch %.2fs" % [r[0], r[1]]
	if opts.get("land", false):
		var t := _touch(frames, fps)
		meta["touch"] = t
		extra += " touch %.2fs" % t
	if opts.get("lie", false):       # Hips on the mattress top, centred over the origin
		var m := _mean_off(frames)
		var dv := Vector3(-m.x, -Rig.POS[Rig.HIPS].y + LIE_HIPS - m.y, -m.z)
		_shift(frames, dv)
		extra += " lie %s" % dv
	if opts.has("legs_in"):
		var a: float = opts.legs_in
		for f in frames:
			f[0][Rig.R_UPLEG] = Quaternion(Vector3.BACK, -a) * (f[0][Rig.R_UPLEG] as Quaternion)
			f[0][Rig.L_UPLEG] = Quaternion(Vector3.BACK, a) * (f[0][Rig.L_UPLEG] as Quaternion)
	if opts.has("calm"):
		_calm(frames, float(opts.calm))
	if name == "start_walk" and walk_frames.size() > 0:
		var r := _join(frames, fps, meta["dist"], walk_frames)
		meta["join"] = r[0]
		meta["join_cyc"] = r[1]
		extra += " join %.2fs at walk phase %.2f" % [r[0], r[1]]
	if name == "stop_walk":
		var dist: PackedFloat32Array = meta["dist"]
		var k0 := mini(10, dist.size() - 1)
		var v0 := (dist[k0] - dist[0]) * fps / k0
		var b := 0
		for i in range(6, dist.size()):       # where it has slowed to 80 % of its walking pace
			if (dist[i] - dist[i - 1]) * fps < 0.8 * v0:
				b = i
				break
		meta["brake"] = float(b) / fps
		extra += " brake %.2fs (pace %.2f m/s)" % [float(b) / fps, v0]
	var metas := {"kind": kind, "speed": speed, "cycles": cycles, "src": c[3]}
	metas.merge(meta)
	var a := _anim(frames, fps, kind != "once", metas)
	var length := a.length
	report.append("%s: %s %.2fs %d frames @%d fps kind=%s speed=%.3f cycles=%d%s" % [name, c[3], length, frames.size(), fps, kind, speed, cycles, extra])
	return [a, frames]


## Rotate a gait loop so frame 0 is the left foot landing (its most forward point, -Z), and count the cycles.
static func _align(frames: Array) -> Array:
	var n := frames.size()
	var lz := PackedFloat32Array()
	for f in frames:
		lz.append(_ankles(f)[0].z)
	var mins := []
	for i in n:
		var w := lz[(i - 1 + n) % n] > lz[i]
		for d in range(-6, 7):        # a clear minimum over +-6 frames (0.2 s at 30 fps)
			if lz[(i + d + n) % n] < lz[i]:
				w = false
		if w:
			mins.append(i)
	var start: int = mins[0] if mins.size() > 0 else 0
	var out := []
	for i in n:
		out.append(frames[(start + i) % n])
	return [out, maxi(1, mins.size())]


## Median backward speed of the planted foot (the lower one, on frames where it is clearly the lower: 3 cm), from
## its ankle, metres per second. Works for stairs too, where the planted foot sinks as the climb is taken out.
static func _stance_speed(frames: Array, fps: int) -> float:
	var n := frames.size()
	var ft := []
	var an := []
	for f in frames:
		ft.append(_feet(f))
		an.append(_ankles(f))
	var v := []
	for i in n:
		var j := (i + 1) % n
		for sd in 2:
			var o := 1 - sd
			if ft[i][sd].y < ft[i][o].y - 0.03 and ft[j][sd].y < ft[j][o].y - 0.03:
				v.append((an[j][sd].z - an[i][sd].z) * fps)
	v.sort()
	return v[v.size() / 2] if v.size() > 0 else 0.0


## Centred moving average (`half` frames each side, the ends held).
static func _smooth(v: Array, half: int) -> Array:
	var out := []
	var n := v.size()
	for i in n:
		var acc = v[0] * 0.0
		for d in range(-half, half + 1):
			acc += v[clampi(i + d, 0, n - 1)]
		out.append(acc / float(2 * half + 1))
	return out


## Take a once-clip's travel out: the Hips' smoothed ground path is subtracted (the sway is kept), and the distance
## covered up to each frame is returned.
static func _strip_travel(frames: Array) -> PackedFloat32Array:
	var path := []
	for f in frames:
		var o: Vector3 = f[1]
		path.append(Vector3(o.x, 0, o.z))
	var sm := _smooth(path, 12)
	var dist := PackedFloat32Array()
	var acc := 0.0
	for i in frames.size():
		if i > 0:
			acc += ((sm[i] as Vector3) - (sm[i - 1] as Vector3)).length()
		dist.append(acc)
		frames[i][1] = (frames[i][1] as Vector3) - ((sm[i] as Vector3) - (sm[0] as Vector3))
	return dist


## Take a turn clip's turn out (the person node turns itself): each frame is turned back about the vertical by the
## Hips' smoothed heading so far, so a planted foot stays put in the world while the node turns under it.
static func _strip_turn(frames: Array) -> PackedFloat32Array:
	var raw := []
	var last := 0.0
	var unwrap := 0.0
	for i in frames.size():
		var fw: Vector3 = Basis(frames[i][0][Rig.HIPS] as Quaternion) * Vector3(0, 0, -1)
		var y := atan2(-fw.x, -fw.z)
		unwrap = y if i == 0 else unwrap + wrapf(y - last, -PI, PI)
		last = y
		raw.append(unwrap)
	var sm := _smooth(raw, 6)
	var y0: float = sm[0]
	var yaw := PackedFloat32Array()
	for i in frames.size():
		var d: float = (sm[i] as float) - y0
		yaw.append(d)
		var r := Quaternion(Vector3.UP, -d)
		frames[i][0][Rig.HIPS] = r * (frames[i][0][Rig.HIPS] as Quaternion)
		frames[i][1] = r * (frames[i][1] as Vector3)
	return yaw


## Jump: when the feet leave the ground and meet it again; in between, the Hips height is eased from its lift value
## to its touch value (the person node does the rising and falling).
static func _hold_air(frames: Array, fps: int) -> Array:
	var n := frames.size()
	var lift := -1
	var touch := n - 1
	for i in n:
		var ft := _feet(frames[i])
		var lo := minf(ft[0].y, ft[1].y)
		if lift < 0 and lo > SOLE + 0.04:
			lift = i
		elif lift >= 0 and lo < SOLE + 0.02:
			touch = i
			break
	if lift < 0:
		return [0.0, 0.0]
	var y0: float = frames[lift][1].y
	var y1: float = frames[touch][1].y
	for i in range(lift, touch):
		var u := float(i - lift) / maxf(1.0, touch - lift)
		var o: Vector3 = frames[i][1]
		frames[i][1] = Vector3(o.x, lerpf(y0, y1, u), o.z)
	return [float(lift) / fps, float(touch) / fps]


## Landing: the first frame a foot comes within 2 cm of the floor.
static func _touch(frames: Array, fps: int) -> float:
	for i in frames.size():
		var ft := _feet(frames[i])
		if minf(ft[0].y, ft[1].y) < SOLE + 0.02:
			return float(i) / fps
	return 0.0


## start_walk: the frame where it is up to walking pace (90 % of its pace at the end), and the walk clip's gait phase
## that matches it best (both feet relative to the Hips).
static func _join(frames: Array, fps: int, dist: PackedFloat32Array, walk: Array) -> Array:
	var n := frames.size()
	var v_end := (dist[n - 1] - dist[n - 11]) * fps / 10.0
	var j := n - 1
	for i in range(10, n):
		if (dist[i] - dist[i - 10]) * fps / 10.0 > 0.9 * v_end:
			j = i
			break
	var fj := _feet(frames[j])
	var hj: Vector3 = frames[j][1]
	var best := 0
	var err := 1e9
	for k in walk.size():
		var fw := _feet(walk[k])
		var hw: Vector3 = walk[k][1]
		var e := 0.0
		for sd in 2:
			var a: Vector3 = (fj[sd] as Vector3) - hj
			var b: Vector3 = (fw[sd] as Vector3) - hw
			e += Vector2(a.z - b.z, a.y - b.y).length_squared()
		if e < err:
			err = e
			best = k
	return [float(j) / fps, float(best) / walk.size()]


## Damp the upper body's gestures toward the clip's average pose by k (0 = held still, 1 = unchanged).
static func _calm(frames: Array, k: float) -> void:
	var avg := []
	for b in Rig.N:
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
		for b in Rig.UPPER:
			f[0][b] = (avg[b] as Quaternion).slerp(f[0][b], k)
