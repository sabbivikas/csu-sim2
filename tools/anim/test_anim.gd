extends SceneTree
## Animation checks (Phase 0, docs/overnight/anim.md). Headless; simulates people frame by frame at 60 Hz:
##   gtimeout 600 godot --headless --path . --script res://tools/anim/test_anim.gd
## Walk, run, stop, turn, stairs, sit, sleep, emotes, jump/land, get-up; foot slide per step (sole point under the
## ankle, world space, while the foot is planted) with foot locking off (clips + speed match only) and on.
## Prints PASS/FAIL lines and the numbers; exits 1 on a failure.

const Anim := preload("res://scripts/people/anim.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Person := preload("res://scripts/people/person.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const DT := 1.0 / 60.0

var fails := 0
var numbers := []


func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1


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
	var finite := true
	var qp := Clips.new_pose()
	for n in ["idle", "walk", "jog", "run", "walk_text", "sit", "sit_desk", "sit_talk", "phone_call", "text", "look", "lean", "get_up", "talk"]:
		check("clip " + n, Clips.has(n))
		var d := Clips.info(n)
		for i in 20:
			Clips.sample(n, d.length * i / 20.0, qp)
			for v in qp:
				finite = finite and is_finite(v)
	check("clip samples finite", finite)
	# Clips added 4 Dec 2026 (emotes, sleep, idle variety): present and finite.
	for n in ["wave", "dance1", "dance2", "dance3", "yawn", "sleep", "sad", "warm_up"]:
		check("clip " + n, Clips.has(n))
		if not Clips.has(n):
			continue
		var d := Clips.info(n)
		var lo := 9.0
		for i in 20:
			Clips.sample(n, d.length * i / 20.0, qp)
			for v in qp:
				finite = finite and is_finite(v)
			for f in Clips.feet(Clips.globals(qp)):
				lo = minf(lo, (f as Vector3).y)
		if n != "sleep":
			check("%s: lowest sole %.3f m (on the ground)" % [n, lo], absf(lo - 0.03) < 0.02)
	check("new clip samples finite", finite)
	for n in ["walk", "run"]:
		var d := Clips.info(n)
		numbers.append("%s clip: %.3f m/s at rate 1, %.2f m per gait cycle" % [n, d.speed, Clips.cycle_length(n)])
	# Retarget sanity: soles on the ground in walk / idle; seated pelvis where seats expect it.
	for n in ["walk", "idle"]:
		var lo := 9.0
		var d := Clips.info(n)
		for i in 40:
			Clips.sample(n, d.length * i / 40.0, qp)
			var ft := Clips.feet(Clips.globals(qp))
			lo = minf(lo, minf(ft[0].y, ft[1].y))
		check("%s: lowest sole %.3f m (ground 0.03 +- 0.02)" % [n, lo], absf(lo - 0.03) < 0.02)
	Clips.sample("sit", 1.0, qp)
	check("sit: pelvis offset %.2f (-0.40)" % Clips.off(qp).y, absf(Clips.off(qp).y + 0.4) < 0.03)

	# Foot slide.
	for lock in [false, true]:
		for spd in [1.2, 1.4, 2.3, 6.5]:
			var r := _walk(spd, 0.0, lock, 5.0)
			numbers.append("slide %s %.1f m/s straight: max %.1f cm, mean %.1f cm over %d steps" % ["locked" if lock else "clip  ", spd, r.max * 100, r.mean * 100, r.steps])
			if lock:
				check("slide %.1f m/s %s < 3 cm (max %.1f cm)" % [spd, "locked" if lock else "clip", r.max * 100], r.max < 0.03 and r.steps >= 4)
		var t := _walk(1.4, PI / 2.0, lock, 4.0)
		numbers.append("slide %s 1.4 m/s turning 90 deg/s: max %.1f cm, mean %.1f cm over %d steps" % ["locked" if lock else "clip  ", t.max * 100, t.mean * 100, t.steps])
		if lock:
			check("slide while turning < 3 cm (max %.1f cm)" % (t.max * 100), t.max < 0.03)
		var s := _stop(lock)
		numbers.append("slide %s stopping from 2.3 m/s: max %.1f cm over %d plants" % ["locked" if lock else "clip  ", s.max * 100, s.steps])
		if lock:
			check("slide while stopping < 3 cm (max %.1f cm)" % (s.max * 100), s.max < 0.03)

	await _scenes()
	_cost()
	print("\n".join(numbers))
	print("FAILS %d" % fails)
	Person.release()
	quit(1 if fails > 0 else 0)


func _person() -> Node3D:
	var p: Node3D = Person.new()
	p.always_near = true
	root.add_child(p)
	p.set_process(false)          # stepped by hand at 60 Hz
	return p


func _step(p: Node3D, n: int) -> void:
	for i in n:
		p._process(DT)


## Walk at `spd` for `secs`, turning at `turn` rad/s; returns {max, mean, steps} slide per planted phase.
func _walk(spd: float, turn: float, lock: bool, secs: float) -> Dictionary:
	var p := _person()
	p.foot_lock = lock
	p.play("walk" if spd < 4.0 else "run", 0.01)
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


## Walk at 2.3 m/s, then let go of the key as the player does (speed eases to 0 at grip 9), then stand.
func _stop(lock: bool) -> Dictionary:
	var p := _person()
	p.foot_lock = lock
	p.play("walk", 0.01)
	var spd := 2.3
	var pos := Vector3.ZERO
	var tr := _Track.new()
	for i in 240:
		if i >= 120:
			spd += (0.0 - spd) * minf(1.0, DT * 9.0)
			if spd < 0.15:
				p.play("idle", 0.2)
		pos += Vector3(0, 0, -1) * spd * DT
		p.set_speed(spd)
		p.global_transform = Transform3D(Basis(), pos)
		p._process(DT)
		if i >= 110:
			tr.add(p)
	p.queue_free()
	return tr.result()


class _Track:
	var start := [null, null]
	var worst := 0.0
	var sum := 0.0
	var steps := 0
	var cur := [0.0, 0.0]

	func add(p: Node3D) -> void:
		var g := Clips.globals(p._out)
		var ft := Clips.feet(g)
		for s in 2:
			var w: Vector3 = p.skeleton.global_transform * (ft[s] as Vector3)
			var planted: bool = ft[s].y < 0.045
			if planted:
				if start[s] == null:
					start[s] = w
					cur[s] = 0.0
				var d := Vector2(w.x - start[s].x, w.z - start[s].z).length()
				cur[s] = maxf(cur[s], d)
			elif start[s] != null:
				worst = maxf(worst, cur[s])
				sum += cur[s]
				steps += 1
				start[s] = null

	func result() -> Dictionary:
		return {"max": worst, "mean": sum / maxf(1, steps), "steps": steps}


func _scenes() -> void:
	var p := _person()
	# Stairs: up at 1.2 m/s with a 0.6 m/s climb (steps 17 cm / 28 cm), then down.
	p.play("walk", 0.01)
	p.set_speed(1.2)
	var pos := Vector3.ZERO
	for i in 120:
		pos += Vector3(0, 0.7, -1.2) * DT
		p.global_position = pos
		p._process(DT)
	var up: float = p._stair
	var lean_up := _torso_pitch(p)
	for i in 120:
		pos += Vector3(0, -0.7, -1.2) * DT
		p.global_position = pos
		p._process(DT)
	check("stairs up: lean in (stair %.2f, torso %.2f rad)" % [up, lean_up], up > 0.5 and lean_up < -0.05)
	check("stairs down: stair %.2f" % p._stair, p._stair < -0.5)
	numbers.append("stairs: up factor %.2f torso %.2f rad; down factor %.2f" % [up, lean_up, p._stair])
	# Jump, fall, land.
	p.set_speed(0.0)
	p.play("idle", 0.01)
	_step(p, 30)
	p.play("jump", 0.12)
	for i in 50:
		pos.y += (5.2 - 14.0 * i * DT) * DT
		p.global_position = pos
		p._process(DT)
	var air_arm: float = Clips.q(p._out, Anim.ARM_R).get_euler().z
	p.play("idle", 0.15)
	_step(p, 8)
	var dip: float = Clips.off(p._out).y
	check("jump: arms out falling (%.2f rad) and a landing dip (%.3f m)" % [air_arm, dip], air_arm > 0.4 and dip < -0.04)
	_step(p, 60)
	# Sit down, eat, stand up.
	p.play("sit_eat", 0.2)
	_step(p, 60)
	var sit_y: float = Clips.off(p._out).y
	check("sit_eat: pelvis %.2f m, arms procedural" % sit_y, absf(sit_y + 0.4) < 0.06)
	p.play("idle", 0.2)
	_step(p, 60)
	check("stand up: pelvis %.2f m" % Clips.off(p._out).y, Clips.off(p._out).y > -0.06)
	# Floor sitting, then getting up with the clip.
	p.play("sit_floor", 0.2)
	_step(p, 60)
	p.play("idle", 0.2)
	_step(p, 30)
	var mid_y: float = Clips.off(p._out).y
	_step(p, 180)
	check("get up from the floor: clip used (%.2f m low after 0.5 s, %.2f m at the end)" % [mid_y, Clips.off(p._out).y], mid_y < -0.3 and Clips.off(p._out).y > -0.08)
	# Sleep.
	p.play("sleep", 0.2)
	_step(p, 60)
	var g := Clips.globals(p._out)
	var head_y: float = (g[Anim.HEAD] as Transform3D).origin.y
	check("sleep: lying (head %.2f m above the mattress)" % head_y, head_y < 0.4)
	var face: Vector3 = -(g[Anim.HEAD] as Transform3D).basis.z
	var head_z: float = (g[Anim.HEAD] as Transform3D).origin.z
	var pel_y: float = (g[Anim.PELVIS] as Transform3D).origin.y
	var lo_y := 9.0
	for b in Anim.N:
		lo_y = minf(lo_y, (g[b] as Transform3D).origin.y)
	check("sleep clip: face up (%.2f), head toward +Z (%.2f m), pelvis %.2f m and no joint under the mattress (%.2f m)" % [face.y, head_z, pel_y, lo_y],
		face.y > 0.5 and head_z > 0.4 and absf(pel_y - 0.11) < 0.06 and lo_y > -0.02)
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
			hand_up = maxf(hand_up, ((gg[Anim.ELBOW_R] as Transform3D) * Vector3(0, -0.3, 0)).y)
		check("emote %s plays (motion %.1f, right hand up to %.2f m)" % [e, moved, hand_up], moved > 3.0 and (e != "wave" or hand_up > 1.45))
		p.stop_emote()
		_step(p, 30)
	check("emote_length wave %.1f s, dance %.1f s" % [p.emote_length("wave"), p.emote_length("dance")], p.emote_length("wave") > 1.0 and p.emote_length("dance") > 4.0)
	var lens := []
	var ok_len := true
	for e in ["dance1", "dance2", "dance3", "yawn"]:
		var want: float = Clips.info(e).length * (4.0 if e == "dance3" else 1.0)
		lens.append("%s %.2f" % [e, p.emote_length(e)])
		ok_len = ok_len and absf(p.emote_length(e) - want) < 0.01
	check("emote lengths from the clips (%s)" % ", ".join(lens), ok_len)
	# A dance clip drives the whole body: the pose matches the clip's frame (fully blended in after 1 s).
	p.play_emote("dance2")
	_step(p, 60)
	var cq := Clips.new_pose()
	Clips.sample("dance2", p._emote_t, cq)
	var err := 0.0
	for b in [Anim.TORSO, Anim.ARM_R, Anim.ELBOW_L, Anim.LEG_L]:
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


func _torso_pitch(p: Node3D) -> float:
	var g := Clips.globals(p._out)
	var up: Vector3 = (g[Anim.TORSO] as Transform3D).basis.y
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
