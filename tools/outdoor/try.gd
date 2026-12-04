extends SceneTree
## Build one outdoor module on its own, for trying it out without rebuilding the world:
##   godot --headless --path . --script res://tools/outdoor/try.gd -- <module>
## writes res://world_try/<module>.scn (everything the module made, every tile in one scene). Then look at it in the
## game with the normal world around it:
##   tools/shot.sh shots/tmp/<module>_x.png 1280x720 -- --extra=res://world_try/<module>.scn --time=... --cam=...
const Outdoor := preload("res://tools/outdoor/outdoor.gd")


func _init() -> void:
	var m: String = OS.get_cmdline_user_args()[0]
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var o := Outdoor.new(world)
	var t0 := Time.get_ticks_msec()
	load("res://tools/outdoor/%s.gd" % m).new().build(o)
	print("built %s in %d ms" % [m, Time.get_ticks_msec() - t0])
	var root := Node3D.new()
	root.name = "try_" + m
	for key in o.tile_keys():
		var t := Node3D.new()
		t.name = "t_%d_%d" % [key.x, key.y]
		root.add_child(t)
		o.emit(key, t)
	_own(root, root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world_try"))
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://world_try/%s.scn" % m, ResourceSaver.FLAG_COMPRESS)
	print("saved res://world_try/%s.scn (%d tiles)" % [m, o.tile_keys().size()])
	root.free()
	quit()


func _own(root: Node, n: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(root, c)
