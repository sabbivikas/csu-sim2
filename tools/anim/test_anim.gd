extends SceneTree
## Animation checks (docs/overnight/anim.md, DESIGN.md "Animation"). Headless; simulates people frame by frame at
## 60 Hz:
##   gtimeout 900 godot --headless --path . --script res://tools/anim/test_anim.gd
## The clip library (22-bone Mixamo rig, under 3 MB), soles never below the floor and knees never bending backward
## in any clip, speed-matched walk / jog / sprint, foot slide per step (sole point within 1.5 cm of the floor,
## world space) with foot locking off (clips + speed match only) and on, starting, stopping, turning on the spot,
## sitting down and standing up, jump / fall / land, stairs with foot IK on real treads (layer 128, never the ramp
## on 64), sleep, emotes, the crowd's rows and the cost per person.
## Prints PASS/FAIL lines and the numbers; exits 1 on a failure.

const Anim := preload("res://scripts/people/anim.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Person := preload("res://scripts/people/person.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const AvatarF := preload("res://scripts/features/avatar.gd")
const PlayerS := preload("res://scripts/player.gd")
const DT := 1.0 / 60.0
## A foot is planted while its lowest sole point is within 1.5 cm of the floor (rig.gd sole points sit at 8 mm).
const PLANTED := 0.023
const SOLE := 0.008

var fails := 0
var numbers := []


func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1


## The player's own body (features/avatar.gd) takes its speed from how far the player moved this frame: a sprint
## (player.gd SPRINT) and a bike sprint read as moving, at their speed; a teleport (tour, elevator, respawn) reads 0.
func _avatar_speed_checks() -> void:
	for fps: float in [30.0, 60.0, 144.0]:
		var dt := 1.0 / fps
		for v: float in [PlayerS.WALK, PlayerS.SPRINT, PlayerS.BIKE_SPRINT]:
			var got: float = AvatarF.move_speed(Vector3(v * dt, 0, 0), dt)
			check("avatar speed at %.1f m/s, %d fps: %.2f" % [v, fps, got], absf(got - v) < 0.01)
		check("avatar teleport 40 m in one frame at %d fps reads 0" % fps, AvatarF.move_speed(Vector3(40, 0, 0), dt) == 0.0)
		check("avatar teleport 2 m up an elevator in one frame at %d fps reads 0" % fps, AvatarF.move_speed(Vector3(0.1, 2.0, 0), dt) == 0.0)
	# Other players (net.gd): snapshots every 100 ms on the relay's clock, about a second of them.
	for v: float in [PlayerS.WALK, PlayerS.SPRINT, PlayerS.BIKE_SPRINT]:
		var snaps := []
		for i in 11:
			snaps.append([i * 0.1, v * i * 0.1, 0.0, 0.0, 0.0, 0.0])
		var got: float = AvatarF.snap_speed(snaps)
		check("remote player at %.1f m/s reads %.2f" % [v, got], absf(got - v) < 0.01)
	var jit := []                    # relay jitter: steps alternate between none and double
	for i in 11:
		jit.append([i * 0.1, PlayerS.SPRINT * 0.1 * (i - i % 2), 0.0, 0.0, 0.0, 0.0])
	check("remote sprint with jittered snapshots reads %.2f (> 6)" % AvatarF.snap_speed(jit), AvatarF.snap_speed(jit) > 6.0)
	var tele := []                   # standing, then a 60 m teleport, then standing
	for i in 11:
		tele.append([i * 0.1, 0.0 if i < 5 else 60.0, 0.0, 0.0, 0.0, 0.0])
	check("remote teleport while standing reads %.2f (idle, not a sprint)" % AvatarF.snap_speed(tele), AvatarF.snap_speed(tele) < 0.15)
	var tele_run := []               # sprinting through an elevator hop: still the sprint
	for i in 11:
		tele_run.append([i * 0.1, PlayerS.SPRINT * i * 0.1, 0.0 if i < 5 else 8.0, 0.0, 0.0, 0.0])
	check("remote sprint through a teleport step reads %.2f (sprint)" % AvatarF.snap_speed(tele_run), absf(AvatarF.snap_speed(tele_run) - PlayerS.SPRINT) < 0.01)
	var dt60 := 1.0 / 60.0
	var p := Person.new()
	p.set_speed(AvatarF.move_speed(Vector3(PlayerS.SPRINT * dt60, 0, 0), dt60))
	check("a sprinting body plays the sprint, not idle (speed %.2f; person.gd blends to the full sprint from 6 m/s)" % p.speed, p.speed >= 6.0)
	p.free()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var size := FileAccess.open(Clips.PATH, FileAccess.READ).get_length()
	check("clips.res %d bytes (< 3 MB)" % size, size < 3 * 1024 * 1024)
	numbers.append("clips.res bytes: %d" % size)
	CrowdMM.bone_texture()
	var tex_before := CrowdMM._bake().get_data()
	Clips.sync_load = true
	var tl := Time.get_ticks_usec()
	Clips.request()
	numbers.append("load clips.res (sync, desktop): %.1f ms" % ((Time.get_ticks_usec() - tl) / 1000.0))
	check("clips loaded", Clips.ready())
	check("crowd bone texture re-baked from the clips", CrowdMM._clips_baked and CrowdMM._bake().get_data() != tex_before)
	var tb := Time.get_ticks_usec()
	CrowdMM._bake()
	numbers.append("re-bake crowd bone texture from clips: %.1f ms (once, when the clips arrive)" % ((Time.get_ticks_usec() - tb) / 1000.0))
	_clip_checks()
	_speed_checks()
	_avatar_speed_checks()
	# Foot slide.
	for lock in [false, true]:
		for spd in [1.4, 2.3, 3.5, 6.5]:
			var r := _walk(spd, 0.0, lock, 5.0)
			numbers.append("slide %s %.1f m/s straight: max %.1f cm, mean %.1f cm over %d steps; lowest sole %.3f m; knees %s" % ["locked" if lock else "clip  ", spd, r.max * 100, r.mean * 100, r.steps, r.low, "ok" if r.knees else "BACKWARD"])
			if lock:
				check("slide %.1f m/s < 3 cm per step (max %.1f cm over %d steps)" % [spd, r.max * 100, r.steps], r.max < 0.03 and r.steps >= 4)
				check("%.1f m/s: no sole below the floor (lowest %.3f m), knees never backward" % [spd, r.low], r.low > -0.005 and r.knees)
		var t := _walk(1.4, PI / 2.0, lock, 4.0)
		numbers.append("slide %s 1.4 m/s turning 90 deg/s: max %.1f cm, mean %.1f cm over %d steps" % ["locked" if lock else "clip  ", t.max * 100, t.mean * 100, t.steps])
		if lock:
			check("slide while walking a curve < 3 cm (max %.1f cm)" % (t.max * 100), t.max < 0.03)
		var st := _start_stop(lock)
		numbers.append("slide %s start (0 -> 1.4 m/s) and stop: max %.1f cm over %d plants; start clip %.2f, stop clip %.2f" % ["locked" if lock else "clip  ", st.max * 100, st.steps, st.start_w, st.stop_w])
		if lock:
			check("start and stop: Start / Stop Walking used (weights %.2f, %.2f), slide < 3 cm (max %.1f cm), knees ok" % [st.start_w, st.stop_w, st.max * 100],
				st.start_w > 0.9 and st.stop_w > 0.9 and st.max < 0.03 and st.knees)
		var tu := _turn(lock)
		numbers.append("slide %s turning 90 deg on the spot: max %.1f cm over %d plants; turn clip %.2f" % ["locked" if lock else "clip  ", tu.max * 100, tu.steps, tu.turn_w])
		if lock:
			check("turn on the spot: Left Turn 90 used (%.2f), slide < 3 cm (max %.1f cm), knees ok" % [tu.turn_w, tu.max * 100], tu.turn_w > 0.9 and tu.max < 0.03 and tu.knees)
	await _stairs()
	await _scenes()
	await _crowd_emotes()
	_cost()
	print("\n".join(numbers))
	print("FAILS %d" % fails)
	Person.release()
	quit(1 if fails > 0 else 0)


## Knees bend forward only: in each thigh's own frame the ankle is never in front of the thigh's line (1 degree).
static func knees_ok(g: Array) -> bool:
	return _Track.knees_ok(g)


func _clip_checks() -> void:
	var qp := Clips.new_pose()
	var want := ["idle", "walk", "jog", "run", "walk_text", "catwalk", "stairs_up", "start_walk", "stop_walk", "turn_l",
		"turn_r", "jump", "fall", "land", "text", "tray", "button", "door_in", "door_out", "sit", "sit_alt", "sit_desk",
		"typing", "writing", "ask", "stand_to_sit", "sit_to_stand", "wave", "dance1", "dance2", "dance3", "yawn", "sleep",
		"sad", "warm_up", "sit_talk", "phone_call", "look", "lean", "get_up", "talk", "skate"]
	var missing := []
	for n in want:
		if not Clips.has(n):
			missing.append(n)
	check("all %d clips in clips.res (missing %s)" % [want.size(), missing], missing.is_empty())
	# Every frame of every clip: finite, knees forward, no sole below the floor (lying, falling and the floor get-up
	# excepted: no floor under them).
	var finite := true
	var bad_knee := []
	var below := []
	var lowest := {}
	for n in want:
		if not Clips.has(n):
			continue
		var d := Clips.info(n)
		var lo := 9.0
		var knee := true
		for i in int(d.n):
			Clips.sample(n, float(i) / d.fps, qp)
			for v in qp:
				finite = finite and is_finite(v)
			var g := Clips.globals(qp)
			for f in Clips.feet(g):
				lo = minf(lo, (f as Vector3).y)
			knee = knee and knees_ok(g)
		lowest[n] = lo
		if not knee:
			bad_knee.append(n)
		# Not floor clips: lying, in the air, getting up off the floor, and stairs_up (it climbs real 23 cm steps; only
		# its upper body is used, over the walk's legs and the foot IK).
		if lo < -0.003 and not (n in ["sleep", "fall", "jump", "land", "get_up", "stairs_up"]):
			below.append("%s %.3f" % [n, lo])
	check("clip samples finite", finite)
	check("no clip puts a sole below the floor (%s)" % [below], below.is_empty())
	check("no clip bends a knee backward (%s)" % [bad_knee], bad_knee.is_empty())
	for n in ["idle", "walk", "jog", "run", "wave", "dance1", "dance2", "dance3", "yawn", "sad", "warm_up", "text"]:
		if lowest.has(n):
			check("%s: lowest sole %.3f m (on the floor: %.3f +- 0.01)" % [n, lowest[n], SOLE], absf(lowest[n] - SOLE) < 0.01)
	Clips.sample("sit", 1.0, qp)
	check("sit: Hips offset %.2f (-0.40)" % Clips.off(qp).y, absf(Clips.off(qp).y + 0.4) < 0.03)
	Clips.sample("skate", 0.0, qp)
	var glide := Clips.feet(Clips.globals(qp))
	Clips.sample("skate", 0.5, qp)
	var push := Clips.feet(Clips.globals(qp))
	check("skate: alternating sideways push, not a walking stride", absf((push[0] as Vector3).x - (glide[0] as Vector3).x) + absf((push[1] as Vector3).x - (glide[1] as Vector3).x) > 0.08)
	check("skate: baked in the near and far animation sets", Anim.BAKED.has("skate") and Anim.ANIMS.has("skate"))
	var sizes := []
	var lib: AnimationLibrary = Clips._lib
	for n in lib.get_animation_list():
		var a := lib.get_animation(n)
		sizes.append("%s %.1fs" % [n, a.length])
	numbers.append("clips: %s" % ", ".join(sizes))


## Speeds: the gaits' own speeds and the speed blend at the brief's marks (walk 1.4, jog 3.5, sprint 6.5 m/s).
func _speed_checks() -> void:
	for n in ["walk", "jog", "run", "stairs_up"]:
		var d := Clips.info(n)
		numbers.append("%s clip: %.3f m/s at rate 1, %.2f m per gait cycle, %.2f s per cycle" % [n, d.speed, Clips.cycle_length(n), d.length / maxf(1, d.cycles)])
	var p := _person()
	var cad := []
	for spd in [1.4, 3.5, 6.5]:
		p.play("walk" if spd < 3.0 else "run", 0.01)
		p.set_speed(spd)
		var c0: float = p._cyc
		_step(p, 60)
		var cps := fposmod(p._cyc - c0, 6.0)        # gait cycles in one second
		cad.append("%.1f m/s: %.2f cycles/s (%.0f steps/min)" % [spd, cps, cps * 120.0])
	numbers.append("cadence: %s" % ", ".join(cad))
	p.queue_free()


func _person() -> Node3D:
	var p: Node3D = Person.new()
	p.always_near = true
	root.add_child(p)
	p.set_process(false)          # stepped by hand at 60 Hz
	return p


func _step(p: Node3D, n: int) -> void:
	for i in n:
		p._process(DT)


## Walk at `spd` for `secs`, turning at `turn` rad/s; returns the _Track result.
func _walk(spd: float, turn: float, lock: bool, secs: float) -> Dictionary:
	var p := _person()
	p.foot_lock = lock
	p.play("walk" if spd < 3.0 else "run", 0.01)
	p.set_speed(spd)
	var heading := 0.0
	var pos := Vector3.ZERO
	var tr := _Track.new()
	var n := int(secs / DT)
	for i in n:
		heading += turn * DT
		pos += Basis(Vector3.UP, heading) * Vector3(0, 0, -1) * spd * DT
		p.global_transform = Transform3D(Basis(Vector3.UP, heading), pos)
		p._process(DT)
		if i > 60:                 # skip the first second (blend in)
			tr.add(p)
	p.queue_free()
	return tr.result()


## Stand 1 s, set off as the player does (speed eases up at grip 9) to 1.4 m/s, walk 2 s, let go (eases to 0),
## stand 2 s. Returns the _Track result plus the most the start and stop clips weighed.
func _start_stop(lock: bool) -> Dictionary:
	var p := _person()
	p.foot_lock = lock
	p.play("idle", 0.01)
	var spd := 0.0
	var pos := Vector3.ZERO
	var tr := _Track.new()
	var sw := 0.0
	var pw := 0.0
	for i in 360:
		var want := 1.4 if i >= 60 and i < 180 else 0.0
		spd += (want - spd) * minf(1.0, DT * 9.0)
		if spd < 0.01 and want == 0.0:
			spd = 0.0
		p.play("walk" if spd > 0.15 else "idle", 0.15)
		pos += Vector3(0, 0, -1) * spd * DT
		p.set_speed(spd)
		p.global_transform = Transform3D(Basis(), pos)
		p._process(DT)
		sw = maxf(sw, p._start_w)
		pw = maxf(pw, p._stop_w)
		if i >= 30:
			tr.add(p)
	p.queue_free()
	var r := tr.result()
	r["start_w"] = sw
	r["stop_w"] = pw
	return r


## Standing, the node turns 90 degrees to the left at 2.5 rad/s, then stands. Returns the _Track result plus the
## turn clip's largest weight.
func _turn(lock: bool) -> Dictionary:
	var p := _person()
	p.foot_lock = lock
	p.play("idle", 0.01)
	p.set_speed(0.0)
	_step(p, 60)
	var tr := _Track.new()
	tr.planted = 0.013          # Left Turn 90 shuffles: the stepping foot only rises 1-2 cm
	var yaw := 0.0
	var tw := 0.0
	for i in 150:
		if yaw < PI / 2.0:
			yaw = minf(PI / 2.0, yaw + 2.5 * DT)
		p.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
		p._process(DT)
		tw = maxf(tw, p._turn_w)
		tr.add(p)
	p.queue_free()
	var r := tr.result()
	r["turn_w"] = tw
	return r


## Foot slide: the contact point of each foot (its lower sole point, heel or ball) is followed in world space while
## the foot is on the ground (within 1.5 cm); its ground drift is summed frame by frame (a roll from heel to ball is
## not a slide: the drift continues from the new point), and a step's slide is the farthest it got.
class _Track:
	var planted := PLANTED
	var acc := [Vector2.ZERO, Vector2.ZERO]
	var prev := [null, null]
	var kind := [0, 0]
	var cur := [0.0, 0.0]
	var down := [false, false]
	var worst := 0.0
	var sum := 0.0
	var steps := 0
	var low := 9.0
	var knees := true

	func add(p: Node3D) -> void:
		var g := Clips.globals(p._out)
		var so := Rig.soles(g)
		knees = knees and knees_ok(g)
		var xf: Transform3D = p.skeleton.global_transform
		for foot in 2:
			var h: Vector3 = so[foot][0]
			var b: Vector3 = so[foot][1]
			low = minf(low, (xf * h).y - p.global_position.y)
			low = minf(low, (xf * b).y - p.global_position.y)
			var k := 0 if h.y <= b.y else 1
			var m: Vector3 = so[foot][k]
			var w: Vector3 = xf * m
			if m.y < planted:
				if down[foot] and prev[foot] != null and kind[foot] == k:
					acc[foot] += Vector2(w.x - prev[foot].x, w.z - prev[foot].z)
					cur[foot] = maxf(cur[foot], (acc[foot] as Vector2).length())
				down[foot] = true
				prev[foot] = w
				kind[foot] = k
			elif down[foot]:
				worst = maxf(worst, cur[foot])
				sum += cur[foot]
				steps += 1
				cur[foot] = 0.0
				acc[foot] = Vector2.ZERO
				prev[foot] = null
				down[foot] = false

	static func knees_ok(g: Array) -> bool:
		for up in [Rig.L_UPLEG, Rig.R_UPLEG]:
			var th: Transform3D = g[up]
			var d: Vector3 = th.basis.orthonormalized().inverse() * ((g[up + 2] as Transform3D).origin - (g[up + 1] as Transform3D).origin)
			if d.z < -0.018 * d.length():
				return false
		return true

	func result() -> Dictionary:
		for f in 2:                  # a foot still down at the end counts too
			if down[f]:
				worst = maxf(worst, cur[f])
				sum += cur[f]
				steps += 1
		return {"max": worst, "mean": sum / maxf(1, steps), "steps": steps, "low": low, "knees": knees}


## Stairs (17 cm rise, 28 cm treads, 10 steps): solid treads on layer 128, a smooth ramp through the nosings on 64.
## The person rides the ramp line (as the player's capsule does); foot IK must put each planted foot on a tread,
## never on the ramp, and the Ascending Stairs clip plays going up.
func _stairs() -> void:
	const RISE := 0.17
	const RUN := 0.28
	var body := StaticBody3D.new()
	body.collision_layer = 128
	body.collision_mask = 0
	for i in 10:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.4, (i + 1) * RISE, RUN)
		cs.shape = bx
		cs.position = Vector3(0, (i + 1) * RISE / 2.0, -(i + 0.5) * RUN)
		body.add_child(cs)
	var floor_cs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(6, 0.2, 6)
	floor_cs.shape = fb
	floor_cs.position = Vector3(0, -0.1, 2.5)
	var flo := StaticBody3D.new()
	flo.collision_layer = 1
	flo.add_child(floor_cs)
	var ramp := StaticBody3D.new()
	ramp.collision_layer = 64
	var rc := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	var L := sqrt(pow(11 * RUN, 2) + pow(11 * RISE, 2))
	rb.size = Vector3(1.4, 0.05, L)
	rc.shape = rb
	ramp.add_child(rc)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, atan2(RISE, RUN)), Vector3(0, 5.5 * RISE - 0.025, RUN - 5.5 * RUN))
	for b in [body, flo, ramp]:
		root.add_child(b)
	await physics_frame
	await physics_frame
	var top := func(z: float) -> float:
		if z > 0.0:
			return 0.0
		return minf(10.0, floorf(-z / RUN) + 1.0) * RISE
	var ramp_y := func(z: float) -> float:
		return clampf(RISE * (1.0 - z / RUN), 0.0, 10.0 * RISE)
	for dir in [1, -1]:
		var p := _person()
		p.play("walk", 0.01)
		var spd := 0.7
		p.set_speed(spd)
		var z := 1.5 if dir == 1 else -10.0 * RUN + 0.2
		var worst := 0.0
		var through := 0.0
		var plants := 0
		var up_w := 0.0
		var knees := true
		var basis := Basis() if dir == 1 else Basis(Vector3.UP, PI)
		for i in int(4.8 / spd / DT):
			z -= dir * spd * DT
			if (dir == 1 and z < -10.0 * RUN + 0.2) or (dir == -1 and z > 1.5):
				break
			p.global_transform = Transform3D(basis, Vector3(0, ramp_y.call(z), z))
			p._process(DT)
			var g := Clips.globals(p._out)
			knees = knees and knees_ok(g)
			if z < -0.3 and z > -10.0 * RUN + 0.3:
				for s in 2:
					var L2: Dictionary = p._lock[s]
					if L2.on and L2.w > 0.95:
						var w: Vector3 = p.feet_world[s]
						var e: float = w.y - SOLE - top.call(w.z)
						worst = maxf(worst, absf(e))
						through = minf(through, e)
						plants += 1
		var name := "up" if dir == 1 else "down"
		numbers.append("stairs %s: %d planted foot-frames, worst sole to tread %.1f cm, deepest below a tread %.1f cm" % [name, plants, worst * 100, -through * 100])
		check("stairs %s: planted feet on the treads (worst %.1f cm, %d foot-frames), never through one (%.1f cm), knees ok" % [name, worst * 100, plants, -through * 100],
			plants > 20 and worst < 0.03 and through > -0.015 and knees)    # enough planted frames to judge (fewer since out-of-reach feet are released, 4 Dec)
		p.queue_free()
	for b in [body, flo, ramp]:
		b.queue_free()
	# The stairs clip: going up blends Ascending Stairs in; the torso leans in.
	var q := _person()
	q.play("walk", 0.01)
	q.set_speed(0.7)
	var pos := Vector3.ZERO
	for i in 120:
		pos += Vector3(0, 0.42, -0.7) * DT
		q.global_position = pos
		q._process(DT)
	check("stairs up: rising factor %.2f (Ascending Stairs blended in), torso leans in (%.2f rad)" % [q._stair, _torso_pitch(q)], q._stair > 0.5 and _torso_pitch(q) < -0.05)
	for i in 120:
		pos += Vector3(0, -0.42, -0.7) * DT
		q.global_position = pos
		q._process(DT)
	check("stairs down: %.2f (the walk with shorter steps)" % q._stair, q._stair < -0.5)
	q.queue_free()
	await process_frame


func _scenes() -> void:
	var p := _person()
	var pos := Vector3.ZERO
	# Jump, fall, land (clips): the Jump clip's tuck at the top, Falling Idle on a long fall, Falling To Landing.
	p.set_speed(0.0)
	p.play("idle", 0.01)
	_step(p, 30)
	p.play("jump", 0.12)
	var apex_knee := 0.0
	var fall_seen := false
	for i in 60:
		pos.y += (5.2 - 14.0 * i * DT) * DT
		p.global_position = pos
		p._process(DT)
		if i == 22:              # near the top
			var g := Clips.globals(p._out)
			apex_knee = _knee_bend(g, 0)
	check("jump: knees bent in the air at the top (%.2f rad)" % apex_knee, apex_knee > 0.4)
	p.play("idle", 0.15)
	var dip := 0.0
	for i in 40:
		p._process(DT)
		dip = minf(dip, Clips.off(p._out).y)
	check("land: Falling To Landing (land weight %.2f), Hips dip %.3f m" % [p._land_cw, dip], dip < -0.1)
	_step(p, 60)
	# A long fall: Falling Idle.
	p.play("jump", 0.1)
	var fw := 0.0
	for i in 90:
		pos.y += (0.5 - 9.8 * i * DT) * DT
		p.global_position = pos
		p._process(DT)
	var qf := Clips.new_pose()
	Clips.sample("fall", p._air_t, qf)
	var diff := 0.0
	for b in [Rig.L_UPLEG, Rig.R_ARM, Rig.SPINE1]:
		diff = maxf(diff, Clips.q(p._out, b).angle_to(Clips.q(qf, b)))
	check("falling for 1.5 s: Falling Idle (largest bone difference %.2f rad)" % diff, diff < 0.25)
	p.play("idle", 0.15)
	pos.y = 0.0
	p.global_position = pos
	_step(p, 90)
	# Sit down (Stand To Sit), eat, stand up (Sit To Stand).
	p.play("sit_eat", 0.2)
	var lo_y := 0.0
	var mid_y := 9.0
	for i in 150:
		p._process(DT)
		if i == 30:
			mid_y = Clips.off(p._out).y
	var sit_y: float = Clips.off(p._out).y
	check("sit down: Stand To Sit (Hips %.2f m after 0.5 s), then seated (Hips %.2f m, -0.40)" % [mid_y, sit_y], mid_y > -0.3 and absf(sit_y + 0.4) < 0.06)
	p.play("idle", 0.2)
	_step(p, 30)
	var rise_y: float = Clips.off(p._out).y
	_step(p, 120)
	check("stand up: Sit To Stand (Hips %.2f m after 0.5 s, %.2f m at the end)" % [rise_y, Clips.off(p._out).y], rise_y < -0.2 and Clips.off(p._out).y > -0.06)
	# Typing, writing, a raised hand: their own seated clips.
	for a in [["sit_type", "typing"], ["sit_write", "writing"], ["sit_raise", "ask"]]:
		p.play(a[0], 0.01)
		_step(p, 200)
		var cq := Clips.new_pose()
		Clips.sample(a[1], p._t + p._toff, cq)
		var e := Clips.q(p._out, Rig.R_FOREARM).angle_to(Clips.q(cq, Rig.R_FOREARM))
		check("%s plays %s (right forearm %.3f rad off)" % [a[0], a[1], e], e < 0.05)
	p.play("idle", 0.01)
	_step(p, 200)
	# Floor sitting, then getting up with the clip.
	p.play("sit_floor", 0.2)
	_step(p, 60)
	p.play("idle", 0.2)
	_step(p, 30)
	var fl_y: float = Clips.off(p._out).y
	_step(p, 180)
	check("get up from the floor: clip used (%.2f m low after 0.5 s, %.2f m at the end)" % [fl_y, Clips.off(p._out).y], fl_y < -0.3 and Clips.off(p._out).y > -0.08)
	# Sleep.
	p.play("sleep", 0.2)
	_step(p, 60)
	var g := Clips.globals(p._out)
	var head: Transform3D = g[Rig.HEAD]
	var face: Vector3 = -head.basis.z
	var low := 9.0
	for b in Rig.N:
		low = minf(low, (g[b] as Transform3D).origin.y)
	var hips_y: float = (g[Rig.HIPS] as Transform3D).origin.y
	check("sleep: lying face up (%.2f), head toward +Z (%.2f m), Hips %.2f m, no joint under the mattress (%.2f m)" % [face.y, head.origin.z, hips_y, low],
		face.y > 0.5 and head.origin.z > 0.4 and absf(hips_y - 0.11) < 0.06 and low > -0.02 and head.origin.y < 0.4)
	p.play("idle", 0.2)
	_step(p, 60)
	# Emotes.
	for e in ["wave", "dance1", "dance2", "dance3"]:
		p.play_emote(e)
		var moved := 0.0
		var last := Clips.new_pose()
		var hand_up := -9.0
		for i in 120:
			p._process(DT)
			for k in Clips.QN:
				moved += absf(p._out[k] - last[k])
				last[k] = p._out[k]
			var gg := Clips.globals(p._out)
			hand_up = maxf(hand_up, Rig.carry(gg, Rig.R_HAND, Rig.HAND_END[1]).y)
		check("emote %s plays (motion %.1f, right hand up to %.2f m)" % [e, moved, hand_up], moved > 3.0 and (e != "wave" or hand_up > 1.6))
		p.stop_emote()
		_step(p, 30)
	# The wave (Waving): the right hand over the head, swinging side to side.
	p.play_emote("wave")
	var swings := 0
	var last_side := 0
	var hand_hi := 9.0
	for i in int(2.6 / DT):
		p._process(DT)
		var gw := Clips.globals(p._out)
		var hand := Rig.carry(gw, Rig.R_HAND, Rig.HAND_END[1])
		var el := (gw[Rig.R_FOREARM] as Transform3D).origin
		var tm := i * DT
		if tm > 0.7 and tm < 1.9:
			hand_hi = minf(hand_hi, hand.y - (gw[Rig.HEAD] as Transform3D).origin.y)
			var side := 1 if hand.x > el.x else -1
			if last_side != 0 and side != last_side:
				swings += 1
			last_side = side
	check("wave: the hand above the head (lowest %+.2f m) and swinging side to side (%d crossings in 1.2 s)" % [hand_hi, swings], hand_hi > 0.0 and swings >= 3)
	_step(p, 30)
	check("emote_length wave %.1f s, dance %.1f s" % [p.emote_length("wave"), p.emote_length("dance")], p.emote_length("wave") > 1.0 and p.emote_length("dance") > 4.0)
	var lens := []
	var ok_len := true
	for e in ["dance1", "dance2", "dance3", "yawn", "wave"]:
		var want: float = Clips.info(e).length * float(Clips.EMOTE_PLAYS.get(e, 1))
		lens.append("%s %.2f" % [e, p.emote_length(e)])
		ok_len = ok_len and absf(p.emote_length(e) - want) < 0.01
	check("emote lengths from the clips (%s)" % ", ".join(lens), ok_len)
	# A dance clip drives the whole body: the pose matches the clip's frame (fully blended in after 1 s).
	p.play_emote("dance2")
	_step(p, 60)
	var cq := Clips.new_pose()
	Clips.sample("dance2", p._emote_t, cq)
	var err := 0.0
	for b in [Rig.SPINE1, Rig.R_ARM, Rig.L_FOREARM, Rig.L_UPLEG]:
		err = maxf(err, Clips.q(p._out, b).angle_to(Clips.q(cq, b)))
	check("dance2 plays the Macarena Dance clip (largest bone difference %.3f rad)" % err, err < 0.05)
	p.stop_emote()
	_step(p, 60)
	p.play_emote("dance2")
	_step(p, 20)
	p.set_speed(1.4)
	p.play("walk")
	_step(p, 30)
	check("an emote stops when the person walks off", p.emote() == "")
	p.set_speed(0.0)
	p.play("idle")
	_step(p, 60)
	# Moments: pushing a button (arms over the legs, for its length).
	p.play_emote("button")
	_step(p, 30)
	check("moment: button push plays (%s, %.1f s)" % [p.emote(), p.emote_length("button")], p.emote() == "button" and p.emote_length("button") > 2.0)
	_step(p, 240)
	check("moment ends by itself", p.emote() == "")
	# Carrying a tray: Box Idle's arms over the walk.
	p.play("carry_tray", 0.01)
	p.set_speed(1.2)
	_step(p, 60)
	var cb := Clips.new_pose()
	Clips.sample("tray", p._t + p._toff, cb)
	var te := Clips.q(p._out, Rig.R_FOREARM).angle_to(Clips.q(cb, Rig.R_FOREARM))
	check("carry_tray: Box Idle arms over the walk (right forearm %.3f rad off)" % te, te < 0.05)
	p.set_speed(0.0)
	p.play("idle", 0.01)
	# Idle variety: an NPC standing long enough does something else.
	var npc := _person()
	npc.always_near = false
	npc.play("idle", 0.01)
	var seen := {}
	for i in 60 * 90:
		npc._process(DT)
		if npc._variant != "":
			seen[npc._variant] = true
		if npc._emote != "":
			seen[npc._emote] = true
	check("idle variety over 90 s: %s" % [seen.keys()], seen.size() >= 2)
	npc.queue_free()
	p.queue_free()
	await process_frame


## Knee bend (radians) of the left (0) or right (1) leg in globals g.
static func _knee_bend(g: Array, side: int) -> float:
	var up := Rig.L_UPLEG if side == 0 else Rig.R_UPLEG
	var a: Vector3 = (g[up + 1] as Transform3D).origin - (g[up] as Transform3D).origin
	var b: Vector3 = (g[up + 2] as Transform3D).origin - (g[up + 1] as Transform3D).origin
	return a.angle_to(b)


func _torso_pitch(p: Node3D) -> float:
	var g := Clips.globals(p._out)
	var up: Vector3 = (g[Rig.SPINE2] as Transform3D).basis.y
	return -atan2(-up.z, up.y)        # negative = leaning forward (toward -Z)


## CPU per animated person per frame (headless: animation and IK only, no drawing).
func _cost() -> void:
	var ps := []
	for i in 30:
		var p := _person()
		p.play(["walk", "idle", "sit_type", "phone"][i % 4], 0.01)
		p.set_speed(1.4 if i % 4 == 0 else 0.0)
		ps.append(p)
	var t0 := Time.get_ticks_usec()
	var pos := Vector3.ZERO
	for f in 300:
		pos.z -= 1.4 * DT
		for i in ps.size():
			var p: Node3D = ps[i]
			if i % 4 == 0:
				p.global_position = pos + Vector3(i, 0, 0)
			p._process(DT)
	var us := float(Time.get_ticks_usec() - t0) / (300.0 * ps.size())
	numbers.append("cost: %.0f us of CPU per near person per frame (clips + layers + foot IK, 30 people)" % us)
	check("near person animation under 150 us a frame (%.0f us)" % us, us < 150.0)
	for p in ps:
		p.queue_free()


## Far people emote: crowd_mm.gd's emote rows (dances, wave, yawn, Sad Idle, Warming Up), set directly or by a
## far person.gd; idle crowd people do variety by themselves.
func _crowd_emotes() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var img: Image = CrowdMM._bake()
	var rows := Anim.BAKED.size() * CrowdMM.FRAMES + CrowdMM.emote_rows()
	check("crowd texture: %d rows (%d emote rows, %d KB of them), row index under 2048" % [img.get_height(), CrowdMM.emote_rows(), CrowdMM.emote_rows() * Anim.N * 3 * 16 / 1024],
		img.get_height() == rows and rows < 2048)
	numbers.append("crowd bone texture: %d x %d RGBA float = %d KB (emote rows %d KB)" % [img.get_width(), img.get_height(), img.get_data().size() / 1024, CrowdMM.emote_rows() * Anim.N * 3 * 16 / 1024])
	# Each emote row differs from the standing idle (the clip is really baked in).
	var data := img.get_data().to_float32_array()
	var w := Anim.N * 12
	var ok := true
	for s in CrowdMM.EMOTE_SEGS.size():
		var base: int = CrowdMM._seg_base[s]
		var n: int = CrowdMM.EMOTE_SEGS[s][1]
		var diff := 0.0
		for f in [n / 4, n / 2]:
			for k in w:
				diff = maxf(diff, absf(data[(base + f) * w + k] - data[(f % CrowdMM.FRAMES) * w + k]))
		ok = ok and diff > 0.05
	check("every emote row differs from the idle row", ok)
	var c: Node3D = CrowdMM.new()
	c.variety = false
	root.add_child(c)
	c.set_process(false)
	var id: int = c.add(CrowdMM.wardrobe_look(3), Transform3D(Basis(), Vector3(0, 0, -40)), "idle", 0.0)
	c._process(DT)
	var r0 := _drawn_row(c)
	c.set_emote(id, "dance2")
	var rows_seen := {}
	for i in 60:
		c._process(DT)
		rows_seen[_drawn_row(c)] = true
	var s2: int = CrowdMM._seg_index["dance2"]
	var lo: int = CrowdMM._seg_base[s2]
	var in_seg := true
	for r in rows_seen:
		in_seg = in_seg and r >= lo and r < lo + CrowdMM.EMOTE_SEGS[s2][1]
	check("crowd set_emote dance2: drawn from its rows (%d frames seen in 1 s, idle row %d)" % [rows_seen.size(), r0], in_seg and rows_seen.size() >= 10)
	c.set_speed(id, 1.4)
	c.set_anim(id, "walk")
	c._process(DT)
	check("crowd emote stops when walking off", c.emote(id) == "" and _drawn_row(c) < Anim.BAKED.size() * CrowdMM.FRAMES)
	c.set_speed(id, 0.0)
	c.set_anim(id, "idle")
	c.set_emote(id, "wave")
	for i in int(3.0 / DT):
		c._process(DT)
	check("crowd one-shot wave ends by itself", c.emote(id) == "")
	c.variety = true
	var seen := {}
	for i in 60 * 120:
		c._process(DT)
		if c.emote(id) != "":
			seen[c.emote(id)] = true
	check("crowd idle variety over 120 s: %s" % [seen.keys()], seen.size() >= 1)
	c.queue_free()
	# A far person.gd (beyond lod_distance) shows its emote through the shared crowd.
	await process_frame
	var p: Node3D = Person.new()
	root.add_child(p)
	p.set_process(false)
	p.global_position = Vector3(0, 0, -45)
	p.play("idle", 0.01)
	p._process(DT)
	p.play_emote("dance1")
	for i in 30:
		p._process(DT)
	var fc: Node3D = p._far_crowd() if p._far_id != 0 else null
	var shown: String = fc.emote(p._far_id) if fc else "(not far)"
	check("far person dancing is drawn by the crowd's dance1 rows (%s)" % shown, shown == "dance1")
	p.stop_emote()
	p._process(DT)
	check("far person's emote stops in the crowd too", fc != null and fc.emote(p._far_id) == "")
	p.queue_free()
	cam.queue_free()


## The texture row the crowd's first person is drawn with (its upload buffer: instance 0, custom.r).
func _drawn_row(c: Node3D) -> int:
	for key in c._shapes:
		var s: Dictionary = c._shapes[key]
		var buf: PackedFloat32Array = s.buf_f if s.far.visible else s.buf_n
		if (s.far.visible or s.near.visible) and buf.size() >= 16:
			return int(buf[12] + 0.5)
	return -1
