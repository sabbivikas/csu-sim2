extends "res://tools/anim/tour.gd"
## Eight people at eight points of one gait cycle (clips only, no foot locking), filmed from the side:
##   godot --path . --resolution 1280x720 --script res://tools/anim/strip.gd -- walk|run|skate
## -> shots/anim/strip_<walk|run>.png
func _run() -> void:
	Clips.sync_load = true
	world = Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(sun)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var ps := []
	var which := "walk"
	if OS.get_cmdline_user_args().has("run"):
		which = "run"
	elif OS.get_cmdline_user_args().has("skate"):
		which = "skate"
	for i in 8:
		var p := _person(25 if which == "run" else 3, which, 6.5 if which == "run" else (3.0 if which == "skate" else 1.4))
		p.foot_lock = false
		p.global_position = Vector3(0, 0, -i * 0.9)
		p._cyc = i / 8.0
		ps.append(p)
	for i in 3:
		await process_frame
	cam.fov = 40
	cam.look_at_from_position(Vector3(6, 0.9, -3.15), Vector3(0, 0.8, -3.15))
	await _shot("strip_" + which)
	quit()
