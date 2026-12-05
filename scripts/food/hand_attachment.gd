extends RefCounted
## A grip in the animated skeleton's coordinates. Keep serving surfaces level and
## preserve the metre scale of props even when the body has a nonuniform scale.
const Anim = preload("res://scripts/people/anim.gd")
const Clips = preload("res://scripts/people/clips.gd")
const HAND_REST := Vector3(0.209, 0.86, -0.01)
const MOUTH := Vector3(0, 1.58, -0.104)

var rig: Skeleton3D
var item: MeshInstance3D
var kind := ""
var lift := 0.0
var right := -1
var left := -1
var _version := -1
var _forearm := false
var _rest_orientation := Basis.IDENTITY

static func _hand_name(name: String, side: String) -> bool:
	var n := name.to_lower().replace("_","").replace(":","").replace(".","").replace("-","")
	if n.begins_with("mixamorig"):
		n = n.trim_prefix("mixamorig")
		while not n.is_empty() and n.left(1).is_valid_int():
			n = n.substr(1)
	return n in [side + "hand", "hand" + side.left(1), side.left(1) + "hand"]

func bind(skeleton: Skeleton3D) -> void:
	if rig == skeleton and is_instance_valid(rig) and rig.get_version() == _version:
		return
	if is_instance_valid(rig) and rig.skeleton_updated.is_connected(refresh):
		rig.skeleton_updated.disconnect(refresh)
	rig = skeleton
	right = -1
	left = -1
	_forearm = false
	if not is_instance_valid(rig):
		return
	_version = rig.get_version()
	for i in rig.get_bone_count():
		var name := String(rig.get_bone_name(i))
		if _hand_name(name, "right"): right = i
		if _hand_name(name, "left"): left = i
	if right < 0 and rig.get_bone_count() == Anim.N:
		# Only the published CSU skeleton has this known rest-space hand endpoint.
		_forearm = true
		for i in Anim.N:
			if rig.find_bone(Anim.BONES[i]) < 0:
				_forearm = false
				break
		if _forearm:
			right = rig.find_bone("elbowR")
			left = rig.find_bone("elbowL")
	if right >= 0:
		_rest_orientation = rig.get_bone_global_rest(right).basis.orthonormalized()
	rig.skeleton_updated.connect(refresh)

func follow(skeleton: Skeleton3D, mesh: MeshInstance3D, shape: String, remaining: float) -> void:
	bind(skeleton)
	item = mesh
	kind = shape
	lift = smoothstep(0.0, 0.38, remaining) * (1.0 - smoothstep(1.05, 1.75, remaining))
	if right < 0:
		item.hide()
		return
	item.show()
	refresh()

func _point(bone: int) -> Vector3:
	var pose := rig.get_bone_global_pose(bone)
	if _forearm:
		var rest := HAND_REST if bone == right else Vector3(-HAND_REST.x, HAND_REST.y, HAND_REST.z)
		return pose * (rig.get_bone_global_rest(bone).affine_inverse() * rest)
	return pose.origin

func _grip() -> Vector3:
	if kind in ["cup","coffee","drink","soda"]: return Vector3(0.031,0.062,0)
	if kind == "bag": return Vector3(0.045,0.105,0)
	if kind.begins_with("meal_") or kind in ["empty_plate","plate"]: return Vector3(0.104,-0.005,0)
	if kind == "box": return Vector3(0.073,0.018,0)
	if kind in ["fork","bite"]: return Vector3(0,0,0.025)
	return Vector3(0.035,0.018,0)

func _serving_basis() -> Basis:
	if kind in ["cup","coffee","soda","drink"]:
		return Basis(Vector3.RIGHT, lift * (0.20 if kind == "drink" else 0.74))
	if kind in ["fork","bite"]:
		return Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.4 * lift)
	if not _forearm and kind in ["sandwich","pastry","pizza","burger"]:
		return rig.get_bone_global_pose(right).basis.orthonormalized() * _rest_orientation.inverse()
	return Basis.IDENTITY

func refresh() -> void:
	if not is_instance_valid(item) or not item.visible or not is_instance_valid(rig) or right < 0:
		return
	var basis := rig.global_basis.orthonormalized() * _serving_basis()
	var hand := rig.to_global(_point(right))
	var grip := _grip()
	if kind == "tray" or kind.begins_with("tray_"):
		if left >= 0:
			hand = (hand + rig.to_global(_point(left))) * 0.5
			grip = Vector3(0,-0.01,0)
		else:
			grip = Vector3(0.17,-0.01,0)
	item.global_transform = Transform3D(basis, hand - basis * grip)

## The published rig has no wrist joint. During a bite or sip, reach the mesh's
## contact point to the animated head while keeping the elbow bent beside the ribs.
func reach_mouth(pose: PackedFloat32Array) -> void:
	if not _forearm or lift <= 0 or not is_instance_valid(item) or not item.visible:
		return
	var bones := Clips.globals(pose)
	var lip: Vector3 = bones[Anim.HEAD] * (MOUTH - Anim.REST[Anim.HEAD])
	var tip := Vector3(0,0.025,0.065)
	match kind:
		"fork", "bite": tip = Vector3(0,0.008,-0.102)
		"cup", "coffee", "soda": tip = Vector3(0,0.124,0.035)
		"drink": tip = Vector3(0.006,0.176,0)
	var to_grip := rig.global_basis.inverse() * (rig.global_basis.orthonormalized() * _serving_basis() * (_grip() - tip))
	var upper: Vector3 = Anim.REST[Anim.ELBOW_R] - Anim.REST[Anim.ARM_R]
	var lower: Vector3 = HAND_REST - Anim.REST[Anim.ELBOW_R]
	var shoulder: Vector3 = bones[Anim.ARM_R].origin
	var start: Vector3 = bones[Anim.ELBOW_R] * lower
	var target := start.lerp(lip + to_grip, lift)
	var axis := shoulder.direction_to(target)
	var d := clampf(shoulder.distance_to(target), absf(upper.length() - lower.length()) + 0.001,
			upper.length() + lower.length() - 0.001)
	var along := (upper.length_squared() - lower.length_squared() + d*d) / (2*d)
	var bend := Vector3(0.55,-1,0.30).slide(axis).normalized()
	var elbow := shoulder + axis * along + bend * sqrt(maxf(0, upper.length_squared() - along*along))
	var arm := Quaternion(upper.normalized(), shoulder.direction_to(elbow))
	var fore := Quaternion(lower.normalized(), elbow.direction_to(shoulder + axis*d))
	Clips.set_q(pose, Anim.ARM_R, bones[Anim.TORSO].basis.get_rotation_quaternion().inverse() * arm)
	Clips.set_q(pose, Anim.ELBOW_R, arm.inverse() * fore)
