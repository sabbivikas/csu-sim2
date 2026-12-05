extends SceneTree
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Look := preload("res://scripts/people/look.gd")
const Body := preload("res://scripts/people/body_mesh.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Anim := preload("res://scripts/people/anim.gd")
const Rig := preload("res://scripts/people/rig.gd")

func _init() -> void:
	var failed := 0
	var cast: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc/cast.json"))
	for person in cast:
		var design: Dictionary = Crowd.resident_designs[person.id]
		if design.name != person.name or design.gender != person.gender:
			failed += 1
		for place in ["", "rec", "shift", "library"]:
			var look := Look.clean(Crowd.resident_look(person, place))
			for key in design.look:
				if look[key] != design.look[key]:
					printerr(person.id, " invalid or changed field ",key)
					failed += 1
	var pose := Clips.new_pose()
	Clips.baked_pose(Anim.BAKED.find("sit_floor"),0,32,pose)
	var mats := Rig.skin_matrices(pose)
	var lowest := INF
	var highest := -INF
	for build in Look.ids("body"):
		for shoe in Look.ids("shoes"):
			var look := Look.defaults()
			look.body = build
			look.shoes = shoe
			for lod in 2:
				var r := Body.raw(look,lod)
				var contact := INF
				for i in r.pos.size():
					if r.region[i] not in [Anim.LEG_R,Anim.LEG_L,Anim.KNEE_R,Anim.KNEE_L]:
						continue
					var p := Vector3.ZERO
					for j in 4:
						p += (mats[r.bi[4*i+j]] * r.pos[i])*r.bw[4*i+j]
					contact = minf(contact,p.y)
				lowest = minf(lowest,contact)
				highest = maxf(highest,contact)
				if contact < -.012 or contact > .035:
					printerr(build," ",shoe," ",lod," contact ",contact)
					failed += 1
	print("Resident identities ",cast.size(),", seated lower-body contact ",lowest," to ",highest," metres, failures ",failed)
	quit(1 if failed else 0)
