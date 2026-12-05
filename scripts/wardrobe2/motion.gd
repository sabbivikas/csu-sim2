extends Skeleton3D
## Four short secondary chains move detail vertices. Their anchors follow
## the animated Mixamo joints while leaving the shared 22-bone skin intact.
const Rig := preload("res://scripts/people/rig.gd")
const ANCHORS := [Rig.SPINE2, Rig.HIPS, Rig.HEAD, Rig.SPINE2]
const ROOTS := [
	Vector3(0, 1.475, -.095),
	Vector3(0, .964, 0),
	Vector3(0, 1.67, .065),
	Vector3(-.13, 1.44, -.070)
]
const LENGTH := [.14, .30, .17, .21]
var driver: Skeleton3D
var mesh: MeshInstance3D
var modified: ShaderMaterial
var source: ShaderMaterial
var spring := SpringBoneSimulator3D.new()


## Mixamo bind space. Hanging ends trail the head, and the outer volume of a
## curl moves slightly even above the nape. Hair touching the scalp stays pinned.
static func influence(chain: int, point: Vector3) -> float:
	if chain == 3:
		var scalp := (point - Vector3(0, 1.658, .008)) / Vector3(.113, .136, .115)
		var curl := .24 * smoothstep(1.08, 1.36, scalp.length()) * smoothstep(1.62, 1.72, point.y)
		var length_weight := smoothstep(0.0, .145, 1.605 - point.y)
		return maxf(curl, length_weight)
	var start: float = [0, 1.475, .965, 0, 1.44][chain]
	var span: float = [1, .14, .32, 1, .24][chain]
	return clampf((start - point.y) / span, 0, 1)


func setup(skeleton: Skeleton3D, target: MeshInstance3D) -> void:
	driver = skeleton
	mesh = target
	for j in 4:
		var first := get_bone_count()
		add_bone("Anchor%d" % j)
		add_bone("Cloth%d" % j)
		add_bone("Tip%d" % j)
		set_bone_parent(first + 1, first)
		set_bone_parent(first + 2, first + 1)
		set_bone_rest(first, Transform3D(Basis(), ROOTS[j]))
		set_bone_rest(first + 2, Transform3D(Basis(), Vector3.DOWN * LENGTH[j]))
	reset_bone_poses()
	add_child(spring)
	spring.set_setting_count(4)
	for j in 4:
		spring.set_root_bone(j, j * 3 + 1)
		spring.set_end_bone(j, j * 3 + 2)
		spring.set_stiffness(j, 9.0)
		spring.set_drag(j, .67)
		spring.set_gravity(j, .35)
	skeleton_updated.connect(_upload)


func follow(base_material: ShaderMaterial) -> void:
	if source != base_material:
		source = base_material
		modified = source.duplicate()
	mesh.material_override = modified
	for i in 4:
		var pose := driver.get_bone_global_pose(ANCHORS[i])
		set_bone_pose_position(i * 3, pose * (ROOTS[i] - Rig.POS[ANCHORS[i]]))
		set_bone_pose_rotation(i * 3, pose.basis.get_rotation_quaternion())


func _upload() -> void:
	if modified == null:
		return
	for i in 4:
		var anchor := get_bone_global_pose(i * 3)
		var travel: Vector3 = (
			get_bone_global_pose(i * 3 + 2).origin - anchor * (Vector3.DOWN * LENGTH[i])
		)
		modified.set_shader_parameter("wardrobe2_sway%d" % (i + 1), travel.limit_length(.032))
