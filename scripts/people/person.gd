extends Node3D
## One person drawn with the shared rig: a Skeleton3D with the eleven bones of anim.gd and one skinned mesh built
## from a look (body_mesh.gd), so a person is one draw call (two while holding a prop). Used for the player,
## other players, roommates, teachers and anyone close; crowds far away use crowd_mm.gd instead.
##
##   var p = preload("res://scripts/people/person.gd").new()
##   p.set_look(look)            # a look Dictionary (look.gd); winter = true dresses it for winter
##   p.play("walk")              # anim.gd ANIMS: idle walk run jump sit sit_eat carry_tray queue_idle wave ...
##   p.set_speed(1.4)            # m/s over the ground: drives the stride (feet do not slide) and idle/walk/run
##   p.indoor = true             # lit like the rooms around it instead of by the sun
## The node's origin is between the feet; it faces -Z.

const Look := preload("res://scripts/people/look.gd")
const Anim := preload("res://scripts/people/anim.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")

## Beyond this distance from the camera the person is handed to a shared crowd_mm.gd (baked poses, low detail).
var lod_distance := 25.0
## Not drawn beyond this (metres).
var view_distance := 160.0
var indoor := false:
	set(v):
		if v == indoor:
			return
		indoor = v
		if _far_id != 0:       # move to the other shared crowd
			_set_far(false)
		if _mesh:
			_mesh.material_override = material(indoor)
			_prop.material_override = material(indoor)
var winter := false:
	set(v):
		if v != winter:
			winter = v
			_rebuild()
var look: Dictionary = {}
var anim := "idle"
var speed := 0.0

var skeleton: Skeleton3D
var _visual: Node3D
var _mesh: MeshInstance3D
var _prop: MeshInstance3D
var _lod := -1
var _phase := 0.0
var _t := 0.0
var _pose := PackedFloat32Array()
var _from := PackedFloat32Array()
var _out := PackedFloat32Array()
var _blend := 1.0
var _blend_time := 0.2
var _prop_kind := ""

static var _skin: Skin
static var _mats := {}
static var _props := {}


## Drop the shared resources (skin, materials, props). Call at shutdown: static variables are otherwise freed
## after the rendering server has gone, which prints RID errors at exit.
static func release() -> void:
	_skin = null
	_mats.clear()
	_props.clear()
	_crowds.clear()
	_all.clear()
	preload("res://scripts/people/crowd_mm.gd").release()


static func material(is_indoor: bool) -> ShaderMaterial:
	if not _mats.has(is_indoor):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/people_skin.gdshader")
		m.set_shader_parameter("indoor", is_indoor)
		_mats[is_indoor] = m
	return _mats[is_indoor]


static func shared_skin() -> Skin:
	if _skin == null:
		_skin = Skin.new()
		for b in Anim.N:
			_skin.add_named_bind(Anim.BONES[b], Transform3D(Basis(), -Anim.REST[b]))
	return _skin


func _init() -> void:
	_pose.resize(Anim.N * 3 + 3)
	_from.resize(Anim.N * 3 + 3)
	_out.resize(Anim.N * 3 + 3)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	for b in Anim.N:
		skeleton.add_bone(Anim.BONES[b])
	for b in Anim.N:
		skeleton.set_bone_parent(b, Anim.PARENT[b])
		var local: Vector3 = Anim.REST[b] - (Anim.REST[Anim.PARENT[b]] if Anim.PARENT[b] >= 0 else Vector3.ZERO)
		skeleton.set_bone_rest(b, Transform3D(Basis(), local))
		skeleton.set_bone_pose_position(b, local)
	_visual.add_child(skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Body"
	_prop = MeshInstance3D.new()
	_prop.name = "Prop"
	_prop.visible = false
	for mi in [_mesh, _prop]:
		skeleton.add_child(mi)
		mi.skin = shared_skin()
		mi.skeleton = NodePath("..")
		mi.material_override = material(indoor)
		mi.visibility_range_end = view_distance
		mi.custom_aabb = AABB(Vector3(-0.8, -0.2, -0.8), Vector3(1.6, 2.4, 1.6))
	if look.is_empty():
		look = Look.defaults()


func _ready() -> void:
	_rebuild()
	_apply()


func set_look(l: Dictionary) -> void:
	look = Look.clean(l)
	_rebuild()


func play(a: String, blend_time := 0.2) -> void:
	if a == anim or not Anim.ANIMS.has(a):
		return
	_from = _out.duplicate()
	anim = a
	_blend = 0.0
	_blend_time = maxf(blend_time, 0.001)
	_set_prop()


func set_speed(v: float) -> void:
	speed = v


## Triangles of the mesh currently drawn (for budgets).
func triangles() -> int:
	return BodyMesh.triangles(_dressed(), maxi(_lod, 0))


func _dressed() -> Dictionary:
	return Look.winter_dress(look) if winter else look


func _rebuild() -> void:
	if not is_inside_tree() and _lod < 0:
		return
	var l := _dressed()
	var lod := 0
	_mesh.mesh = BodyMesh.person_mesh(l, lod)
	if _far_id != 0:
		_far_crowd().set_look(_far_id, l)
	var w := 1.0
	var d := 0.99
	match l.body:
		"broad": w = 1.16; d = 1.1
		"f": w = 0.91
		"slim": w = 0.84
	var h := 1.075 if l.height == "tall" else (0.92 if l.height == "short" else 1.0)
	_visual.scale = Vector3(w, h, d)
	_lod = lod


func _set_prop() -> void:
	var g: String = Anim.ANIMS[anim][1]
	var kind: String = Anim.PROP.get(g, "")
	if kind == _prop_kind:
		return
	_prop_kind = kind
	_prop.visible = kind != ""
	if kind != "":
		if not _props.has(kind):
			_props[kind] = BodyMesh.prop_mesh(kind)
		_prop.mesh = _props[kind]


func _process(dt: float) -> void:
	_t = fmod(_t + dt, Anim.LOOP * 100.0)
	_phase = fmod(_phase + speed * dt * Anim.stride_rate(speed), TAU)
	_blend = minf(1.0, _blend + dt / _blend_time)
	var cam := get_viewport().get_camera_3d()
	if cam and is_visible_in_tree():
		var dist := cam.global_position.distance_to(global_position)
		_dist = dist
		_rank_all()
		var far := (dist > lod_distance or not _near_ok) and not always_near
		if far != (_far_id != 0):
			_set_far(far)
		if far:
			if dist < view_distance:
				var c: Node3D = _far_crowd()
				c.set_xform(_far_id, global_transform)
				c.set_anim(_far_id, anim)
				c.set_speed(_far_id, speed)
			return
	elif _far_id != 0:
		_set_far(false)
	_apply()


## Skeletons are the expensive part (about 0.5 ms of render CPU each on the desktop bench, docs/parts/avatar.md):
## only the `max_near` people nearest the camera get one; the rest are drawn by the shared crowd even when close.
static var max_near := 8
## The player's own body: always a full skeleton, whatever the budget.
var always_near := false
var _dist := 0.0
var _near_ok := true
static var _all: Array = []
static var _ranked_frame := -1


func _enter_tree() -> void:
	_all.append(self)


static func _rank_all() -> void:
	var f := Engine.get_process_frames()
	if f - _ranked_frame < 8 and f >= _ranked_frame:      # re-ranked every 8 frames
		return
	_ranked_frame = f
	_all.sort_custom(func(a, b): return a._dist < b._dist)
	var n := 0
	for p in _all:
		p._near_ok = n < max_near
		if not p.always_near:
			n += 1


## Far away a person is drawn by a shared crowd (crowd_mm.gd: baked poses, one draw call per body shape) instead
## of its own skeleton, which costs far more per person in this renderer (docs/parts/avatar.md, measured).
var _far_id := 0
static var _crowds := {}


func _far_crowd() -> Node3D:
	var key := "%d|%d" % [int(indoor), get_viewport().get_instance_id()]
	var c = _crowds.get(key)
	if c == null or not is_instance_valid(c):
		c = preload("res://scripts/people/crowd_mm.gd").new()
		c.name = "PeopleFar"
		c.indoor = indoor
		c.lod_distance = 0.0           # everything it draws is already far: low detail only
		var host: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
		host.add_child(c)
		_crowds[key] = c
	return c


func _set_far(on: bool) -> void:
	if on and _far_id == 0:
		var c := _far_crowd()
		_far_id = c.add(_dressed(), global_transform, anim, speed)
		_mesh.visible = false
		_prop.visible = false
	elif not on and _far_id != 0:
		var c := _far_crowd()
		c.remove(_far_id)
		_far_id = 0
		_mesh.visible = true
		_prop.visible = _prop_kind != ""


func _exit_tree() -> void:
	_all.erase(self)
	if _far_id != 0:
		_set_far(false)


func _apply() -> void:
	Anim.pose(anim, _phase, _t, speed, _pose)
	if _blend < 1.0:
		Anim.mix(_from, _pose, smoothstep(0.0, 1.0, _blend), _out)
	else:
		for i in _pose.size():
			_out[i] = _pose[i]
	for b in Anim.N:
		skeleton.set_bone_pose_rotation(b, Anim.quat(_out, b))
	skeleton.set_bone_pose_position(0, Anim.REST[0] + Vector3(_out[Anim.N * 3], _out[Anim.N * 3 + 1], _out[Anim.N * 3 + 2]))
