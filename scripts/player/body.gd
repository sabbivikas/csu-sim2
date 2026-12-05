extends RefCounted
## The player's body poses that the shared rig's animations (scripts/people/anim.gd) do not have: riding the
## bike (pedalling), hanging from a ledge or a rope, crouching for a charge jump, gliding, leaning off a wall.
## Numbers from the old game's character.js update(): seated with hips 1.15 ± 0.42, knees 1.5 ± 0.5 turning with
## the pedals (2.2 rad per metre), hands on the bars (shoulders 1.05), lean 0.42, body 0.22 m back and 0.04 m up;
## hanging: arms straight up (3.0); charging: hips 0.95, knees 1.7, lean 0.3, 0.3 m lower. Gliding is new (the
## old game had no pose for it): arms out, legs trailing.
## Applied after person.gd has posed the skeleton each frame, blended in and out (rate 8 /s, old ease rates).
## Same rotation convention as anim.gd: +x on a leg or arm swings it forward, -x on the torso leans forward.

const Anim := preload("res://scripts/people/anim.gd")
const Rig := preload("res://scripts/people/rig.gd")

var w := {"ride": 0.0, "hang": 0.0, "crouch": 0.0, "glide": 0.0}
var pedal := 0.0
var _p := PackedFloat32Array()


func _init() -> void:
	_p.resize(Anim.N * 3 + 3)


func apply(person: Node3D, pl: CharacterBody3D, dt: float) -> void:
	var k := minf(1.0, dt * 8.0)
	w.ride += ((1.0 if pl.riding else 0.0) - w.ride) * k
	w.hang += ((1.0 if pl.toy in ["hang", "climb", "swing"] else 0.0) - w.hang) * minf(1.0, dt * 10.0)
	w.crouch += (pl.charge - w.crouch) * minf(1.0, dt * 12.0)
	w.glide += ((1.0 if pl.gliding else 0.0) - w.glide) * minf(1.0, dt * 6.0)
	if pl.riding:
		pedal = fmod(pedal + pl.dist_moved * 2.2, TAU)
	var sk: Skeleton3D = person.skeleton
	if sk == null:
		return
	var off := Vector3.ZERO
	if w.ride > 0.002:
		var s := sin(pedal)
		var c := cos(pedal)
		_set_pose(1.15 + 0.42 * s, 1.5 + 0.5 * c, 1.15 - 0.42 * s, 1.5 - 0.5 * c, 1.05, 1.05, -0.25, 0.42, 0.1)
		_blend(sk, w.ride)
		off += Vector3(0, 0.04, 0.22) * w.ride
	if w.hang > 0.002:
		_set_pose(0.15, 0.25, 0.05, 0.15, 3.0, 3.0, 0.0, 0.0, 0.08)
		_blend(sk, w.hang)
	if w.crouch > 0.002:
		_set_pose(0.95, 1.7, 0.95, 1.7, 0.3, 0.3, -0.6, 0.3, 0.1)
		_blend(sk, w.crouch)
		off.y -= 0.3 * w.crouch
	if w.glide > 0.002:
		_set_pose(-0.25, 0.35, -0.15, 0.25, 0.25, 0.25, -0.1, 0.35, 1.45)
		_blend(sk, w.glide)
	if off != Vector3.ZERO:
		sk.set_bone_pose_position(Anim.PELVIS, sk.get_bone_pose_position(Anim.PELVIS) + off)


## A whole-body target: hips forward, knee bends, shoulders forward, elbow bend (negative = forearm forward),
## forward lean, arms out to the side.
func _set_pose(hip_l: float, knee_l: float, hip_r: float, knee_r: float, sh_l: float, sh_r: float, elbow: float,
		lean: float, arm_out: float) -> void:
	_p.fill(0.0)
	_put(Anim.LEG_L, hip_l, 0.0)
	_put(Anim.LEG_R, hip_r, 0.0)
	_put(Anim.KNEE_L, -knee_l, 0.0)
	_put(Anim.KNEE_R, -knee_r, 0.0)
	_put(Anim.ARM_L, sh_l, -arm_out)
	_put(Anim.ARM_R, sh_r, arm_out)
	_put(Anim.ELBOW_L, -elbow, 0.0)
	_put(Anim.ELBOW_R, -elbow, 0.0)
	_put(Anim.TORSO, -lean, 0.0)


func _put(b: int, x: float, z: float) -> void:
	_p[b * 3] = x
	_p[b * 3 + 2] = z


## The pose is written for the old eleven-bone rig; rig.gd carries it onto the 22-bone skeleton (Rig.LEGACY).
var _qp := Rig.new_pose()


func _blend(sk: Skeleton3D, k: float) -> void:
	Rig.from_legacy_euler(_p, _qp)
	for ob in Anim.N:
		if ob == Anim.PELVIS or ob == Anim.HEAD:
			continue
		for part in Rig.LEGACY[ob]:
			var b: int = part[0]
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(Rig.q(_qp, b), k))
