extends RefCounted
## A grip in the animated skeleton's coordinates. Keep serving surfaces level and
## preserve the metre scale of props even when the body has a nonuniform scale.
const Rig := preload("res://scripts/people/rig.gd")
# The Mixamo hand bone starts at the wrist; the grip is halfway down the palm.
const PALM := Vector3(0, -0.052, -0.006)
const MOUTH := Vector3(0, 1.582, -0.100) # front of the modelled lower lip in body_mesh.gd

var rig: Skeleton3D
var item: MeshInstance3D
var kind := ""
var lift := 0.0
var right := -1
var left := -1
var _version := -1
var _contact_mesh: Mesh
var _contact := Vector3.ZERO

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
	if not is_instance_valid(rig):
		return
	_version = rig.get_version()
	for i in rig.get_bone_count():
		var name := String(rig.get_bone_name(i))
		if _hand_name(name, "right"): right = i
		if _hand_name(name, "left"): left = i
	rig.skeleton_updated.connect(refresh)

func follow(skeleton: Skeleton3D, mesh: MeshInstance3D, shape: String, remaining: float) -> void:
	bind(skeleton)
	if mesh.mesh != _contact_mesh or kind != shape:
		_contact_mesh = mesh.mesh
		_contact = contact_point(_contact_mesh, shape)
	item = mesh
	kind = shape
	lift = smoothstep(0.0, 0.38, remaining) * (1.0 - smoothstep(1.05, 1.75, remaining))
	if right < 0:
		item.hide()
		return
	item.show()
	refresh()

func _point(bone: int) -> Vector3:
	# Imported source rigs can have different scale and local joint axes.
	return rig.get_bone_global_pose(bone) * (PALM if _campus_rig() else Vector3.ZERO)

func _campus_rig() -> bool:
	return rig.get_bone_count() == Rig.N and right == Rig.R_HAND and left == Rig.L_HAND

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

## Solve the shoulder and forearm after clip blending. The prop stays at the palm
## while its rim or fork tip meets the moving head at the top of the gesture.
func reach_mouth(pose: PackedFloat32Array) -> void:
	if lift <= 0 or not is_instance_valid(item) or not item.visible or not _campus_rig():
		return
	var bones := Rig.globals(pose)
	var lip := Rig.carry(bones, Rig.HEAD, MOUTH)
	var to_grip := rig.global_basis.inverse() * (rig.global_basis.orthonormalized() * _serving_basis() * (_grip() - _contact))
	var start: Vector3 = bones[Rig.R_HAND] * PALM
	reach(pose, bones, start.lerp(lip + to_grip, lift))

static func reach(pose: PackedFloat32Array, bones: Array, target: Vector3) -> Vector3:
	var upper := Rig.local_rest(Rig.R_FOREARM)
	# Preserve this frame's wrist bend, including the offset from wrist to palm.
	var lower := Rig.local_rest(Rig.R_HAND) + Rig.q(pose, Rig.R_HAND) * PALM
	var shoulder: Vector3 = bones[Rig.R_ARM].origin
	var axis := shoulder.direction_to(target)
	var d := clampf(shoulder.distance_to(target), absf(upper.length() - lower.length()) + 0.001,
			upper.length() + lower.length() - 0.001)
	var along := (upper.length_squared() - lower.length_squared() + d*d) / (2*d)
	var bend := Vector3(0.55,-1,0.30).slide(axis).normalized()
	var elbow := shoulder + axis * along + bend * sqrt(maxf(0, upper.length_squared() - along*along))
	var hand := shoulder + axis*d
	var arm := Quaternion(upper.normalized(), shoulder.direction_to(elbow))
	var fore := Quaternion(lower.normalized(), elbow.direction_to(hand))
	Rig.set_q(pose, Rig.R_ARM, bones[Rig.R_SHOULDER].basis.get_rotation_quaternion().inverse() * arm)
	Rig.set_q(pose, Rig.R_FOREARM, arm.inverse() * fore)
	return hand

## Use an actual surface point. A straw can stand several centimetres above a cup,
## and a paper liner or plate can extend beyond a sandwich.
static func contact_point(mesh: Mesh, shape: String) -> Vector3:
	if shape in ["fork", "bite"]: return Vector3(0, 0.008, -0.102)
	if not mesh or mesh.get_surface_count() == 0: return Vector3.ZERO
	var bounds := mesh.get_aabb()
	var drink := shape in ["cup", "drink", "coffee", "soda"]
	var minimum_y := bounds.end.y - 0.003 if drink else bounds.position.y + bounds.size.y * 0.45
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var best := Vector3.ZERO
	var score := -INF
	for v in vertices:
		if v.y < minimum_y: continue
		var toward_face := v.z - absf(v.x) * 0.35
		if toward_face > score:
			score = toward_face
			best = v
	return best
