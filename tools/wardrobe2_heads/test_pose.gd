extends SceneTree
const Body := preload("res://scripts/people/body_mesh.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Anim := preload("res://scripts/people/anim.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Rig := preload("res://scripts/people/rig.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	Clips.sync_load = true
	Clips.request()
	var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc/cast.json"))
	var longest := 0.0
	var note := ""
	for profile in roster:
		var look := Crowd.wardrobe_look(profile.look_seed)
		for lod in [0, 1]:
			var mesh := Body.crowd_mesh(look, lod)
			var array := mesh.surface_get_arrays(0)
			var pose := Clips.new_pose()
			for code in ["sit_talk", "sit_eat", "crossed", "pockets"]:
				Clips.baked_pose(Anim.BAKED.find(code), 14, 32, pose)
				var mats := Rig.skin_matrices(pose)
				var moved := PackedVector3Array()
				var u: PackedVector2Array = array[Mesh.ARRAY_TEX_UV]
				var custom: PackedFloat32Array = array[Mesh.ARRAY_CUSTOM0]
				var p: PackedVector3Array = array[Mesh.ARRAY_VERTEX]
				for i in p.size():
					var o := i * 4
					var x := int(u[i].x)
					var y := int(u[i].y)
					var ids := [x % 32, x / 32, y % 32, y / 32]
					var weights := [1.0 - custom[o] - custom[o+1] - custom[o+2], custom[o], custom[o+1], custom[o+2]]
					var total := Vector3.ZERO
					for j in 4:
						total += (mats[ids[j]] * p[i]) * weights[j]
					moved.append(total)
				var faces: PackedInt32Array = array[Mesh.ARRAY_INDEX]
				for t in range(0, faces.size(), 3):
					for k in 3:
						var a := faces[t+k]
						var b := faces[t + (k + 1) % 3]
						var distortion := moved[a].distance_to(moved[b]) - p[a].distance_to(p[b])
						if distortion > longest:
							longest = distortion
							note = "%s %s %s %d" % [profile.id, look.top, code, lod]
	print("Crowd pose maximum edge extension %.3f m (%s)" % [longest, note])
	quit(0 if longest < .18 else 1)
