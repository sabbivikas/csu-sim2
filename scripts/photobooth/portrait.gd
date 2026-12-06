extends SubViewport
## A private front-facing lens. The rig uses the game's actual dressed avatar meshes.
const Person := preload("res://scripts/people/person.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Anim := preload("res://scripts/people/anim.gd")
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
var actors := {}
var camera := Camera3D.new()

func _ready() -> void:
	size = Vector2i(640,480)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0,1.44,-3)
	camera.rotation.y = PI
	camera.size = 1.35
	var backdrop := Node3D.new()
	add_child(backdrop)
	var g := Geometry.new(backdrop)
	g.block(Vector3(0,1,1),Vector3(8,6,.1),Color("#b7a5dd"))
	for i in 31:
		var x := (i-15)*.2
		g.block(Vector3(x,1,.91),Vector3(.10,6,.035),Color("#cfb9e2") if i%2 else Color("#a29acc"))
	for i in 17:
		var x := fmod(i*1.413,5.8)-2.9
		var y := fmod(i*.893,2.5)+.12
		g.block(Vector3(x,y,.82), Vector3(.018,.13,.02),Color("#fff3f6"))
		g.block(Vector3(x,y,.82), Vector3(.09,.018,.02),Color("#fff3f6"))
	g.finish()

func arrange(people: Array, exposure := 0) -> void:
	var present := {}
	var count := people.size()
	camera.size = maxf(1.13,(count*.60+.58)*.75)
	camera.position.y = 1.41 if count<=2 else 1.37
	for i in count:
		var member: Dictionary = people[i]
		var id := int(member.id)
		present[id] = true
		var actor: Person = actors.get(id)
		if not actor:
			actor = Person.new()
			actor.indoor = true
			actor.always_near = true
			add_child(actor)
			actor.set_process(false)
			actors[id] = actor
		if actor.get_meta("wardrobe",{}) != member.look:
			actor.set_look(member.look)
			actor.set_meta("wardrobe", member.look.duplicate(true))
		actor.position.x = ((count-1)*.5-i)*.60
		actor.rotation.y = (.5*(count-1)-i)*.09
		_pose(actor,member.get("pose","still"),exposure)
	for id in actors.keys():
		if not present.has(id):
			actors[id].free()
			actors.erase(id)
	render_target_update_mode = SubViewport.UPDATE_ONCE

func _pose(actor: Person, pose: String, exposure: int) -> void:
	var e := PackedFloat32Array()
	e.resize(Anim.N*3+3)
	var t := .82+.13*exposure
	var face := actor._mesh
	for index in face.get_blend_shape_count():
		face.set_blend_shape_value(index,0.0)
	if pose == "silly":
		Anim.pose("laugh",0,t,0,e)
		e[Anim.HEAD*3+2] = -.24
		for expression in ["look_left","laugh","smile"]:
			var index := face.find_blend_shape_by_name(expression)
			if index>=0: face.set_blend_shape_value(index,1.0)
	elif pose == "still":
		Anim.pose("idle",0,t,0,e)
	elif pose == "jump":
		Anim.emote_pose("dance2",.72,e)
		e[Anim.N*3+1] = .18
		e[Anim.KNEE_R*3] = -.82
	elif pose == "heart":
		e[Anim.ARM_R*3] = .8
		e[Anim.ARM_L*3] = .8
		e[Anim.ARM_R*3+2] = .78
		e[Anim.ARM_L*3+2] = -.78
		e[Anim.ELBOW_R*3+2] = -2.30
		e[Anim.ELBOW_L*3+2] = 2.30
	else:
		Anim.emote_pose(pose,t,e)
	var q := Rig.new_pose()
	Rig.from_legacy_euler(e,q)
	for b in Rig.N:
		actor.skeleton.set_bone_pose_rotation(b,Rig.q(q,b))
	actor.skeleton.set_bone_pose_position(Rig.HIPS,Rig.POS[Rig.HIPS]+Rig.off(q))
