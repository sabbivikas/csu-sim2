extends "res://tools/build_world.gd"
## Build one downtown landmark on its own, without touching the baked world:
##   godot --headless --path . --script res://tools/downtown/landmarks/try.gd -- <name>
## writes res://world_try/dt_lm_<name>.scn. Look at it in the game with the world around it:
##   tools/shot.sh shots/downtown/lm/<name>_a.png 1280x720 -- --server=off --extra=res://world_try/dt_lm_<name>.scn \
##       --time=2026-12-04T13:00 --cam=x,y,z,tx,ty,tz
## (world metres; y up). The OSM buildings the landmark replaces are already left out of the baked tiles once the
## landmark is listed in index.json and the downtown bake has run.
const LM := preload("res://tools/downtown/landmarks/lm.gd")


func _bake() -> void:
	var name: String = OS.get_cmdline_user_args()[0]
	for n in ["facade"]:
		mats[n] = load("res://world/materials/%s.res" % n)
	mats["glass"] = load("res://world/materials/skybridges_glass.tres")
	var t0 := Time.get_ticks_msec()
	var lm = LM.new(self, name)
	load("res://tools/downtown/landmarks/%s.gd" % name).new().build(lm)
	var root := Node3D.new()
	root.name = "try_dt_lm_" + name
	var aabb: AABB = lm.emit(root, mats)
	var tris := 0
	for c in root.get_children():
		if c is MeshInstance3D:
			tris += c.mesh.get_faces().size() / 3
	_own(root, root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world_try"))
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://world_try/dt_lm_%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
	print("built %s in %d ms: %d triangles, box %s to %s, %d nodes" % [name, Time.get_ticks_msec() - t0, tris, aabb.position, aabb.end, root.get_child_count()])
	root.free()
	quit()
