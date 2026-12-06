extends RefCounted
## The player's body poses that the shared rig's animations (scripts/people/anim.gd) do not have: riding the
## bike (pedalling), hanging from a ledge or a rope, crouching for a charge jump, gliding, leaning off a wall.
## Riders reach the saddle, pedals and grips using the same IK pose as remote riders.
## The extra actions retain their eleven-bone poses mapped onto the Mixamo rig.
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
		pedal = fmod(pedal + pl.ground_speed * dt * 2.2, TAU)
	var sk: Skeleton3D = person.skeleton
	if sk == null:
		return
	var off := Vector3.ZERO
	if w.ride > 0.002:
		ride(sk, person._visual.scale, pedal, w.ride)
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


## Fit the rider to the saddle, crank and grips in bike space. Solve in
## the unscaled skeleton's space so each body reaches the same bicycle.
func ride(sk: Skeleton3D, scale: Vector3, phase: float, weight: float) -> void:
	var pose := Rig.new_pose()
	ride_pose(scale, phase, pose)
	for bone in Rig.N:
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(Rig.q(pose, bone), weight))
	sk.set_bone_pose_position(Rig.HIPS, sk.get_bone_pose_position(Rig.HIPS).lerp(Rig.POS[Rig.HIPS] + Rig.off(pose), weight))


static func ride_pose(scale: Vector3, phase: float, pose: PackedFloat32Array) -> void:
	var hips := Vector3(0, 1.04, 0.22) / scale
	Rig.set_off(pose, hips - Rig.POS[Rig.HIPS])
	Rig.set_q(pose, Rig.HIPS, Quaternion(Vector3.RIGHT, -0.78))
	Rig.set_q(pose, Rig.NECK, Quaternion(Vector3.RIGHT, 0.45))
	var globals := Rig.globals(pose)
	for side in 2:
		var sign_x := -1.0 if side == 0 else 1.0
		var leg := Rig.L_UPLEG if side == 0 else Rig.R_UPLEG
		var crank := phase + PI * side
		# The ankle is above and behind the ball of the foot on the pedal.
		var ankle := Vector3(sign_x * 0.13, 0.42 + 0.15 * cos(crank), 0.10 - 0.15 * sin(crank)) / scale
		Rig.leg_ik(pose, globals, leg, globals[leg + 2].origin, ankle)
		var shin := Rig.q(pose, Rig.HIPS) * Rig.q(pose, leg) * Rig.q(pose, leg + 1)
		Rig.set_q(pose, leg + 2, shin.inverse())
		var arm := Rig.L_ARM if side == 0 else Rig.R_ARM
		var grip := Vector3(sign_x * 0.23, 1.01, -0.34) / scale
		_reach_grip(pose, globals, arm, grip, sign_x)


static func _reach_grip(pose: PackedFloat32Array, globals: Array, arm: int, grip: Vector3, side: float) -> void:
	var start: Vector3 = globals[arm].origin
	var reach := grip - start
	var direction := reach.normalized()
	var upper := Rig.local_rest(arm + 1).length()
	var lower := Rig.local_rest(arm + 2).length()
	var distance := clampf(reach.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var along := (upper * upper + distance * distance - lower * lower) / (2.0 * distance)
	var pole := Vector3(side * 0.35, 0, 1).slide(direction).normalized()
	var elbow := start + direction * along + pole * sqrt(maxf(0, upper * upper - along * along))
	var shoulder_rotation := Quaternion(Vector3.DOWN, (elbow - start).normalized())
	var forearm_rotation := Quaternion(Vector3.DOWN, (start + direction * distance - elbow).normalized())
	var parent_rotation: Quaternion = globals[arm - 1].basis.get_rotation_quaternion()
	Rig.set_q(pose, arm, parent_rotation.inverse() * shoulder_rotation)
	Rig.set_q(pose, arm + 1, shoulder_rotation.inverse() * forearm_rotation)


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
