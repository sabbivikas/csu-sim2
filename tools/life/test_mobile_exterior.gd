extends SceneTree
## Native Compatibility renderer. Freeze one streamed frame and compare both render
## paths using the same clock, camera, pedestrians, weather, lights, settings and HUD.
const Exterior := preload("res://scripts/life/mobile_exterior.gd")
const SHELLS := {"browns":"dt_lm_stadium","guardians":"dt_lm_progressive_field","rocket":"dt_lm_rocket_arena"}
var game: Node
var failed := false
var out := ProjectSettings.globalize_path("res://shots/life/mobile-exterior/")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failed = true

func settle() -> void:
	for i in 4:
		await RenderingServer.frame_post_draw

func counters() -> Dictionary:
	return {"draws_3d":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		"triangles_3d":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"draws_total":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives_total":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}

func screenshot(path: String) -> void:
	check(root.get_texture().get_image().save_jpg(out+path,0.92)==OK,"save "+path)

func run() -> void:
	if DisplayServer.get_name()=="headless" or not "--phone" in OS.get_cmdline_user_args():
		printerr("Use the native renderer with --phone.")
		quit(2)
		return
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	var id: String = game._args.get("gate-test","")
	if not SHELLS.has(id):
		quit(2)
		return
	for i in 1200:
		if game._playable_ms>=0 and game.streamer.loaded.has(SHELLS[id]):
			break
		await process_frame
	check(game.streamer.loaded.has(SHELLS[id]),"loaded stadium")
	for i in 100:
		await process_frame
	paused = true
	var streamer: Node = game.streamer
	var shell: Node3D = streamer.loaded[SHELLS[id]]
	var cam: Camera3D = game.player.cam
	var eye := cam.global_position
	check(streamer.get_meta(Exterior.STATE,{}).get("id","")==id,"phone streaming hook activated the gate district")
	var transform_at_gate := cam.global_transform
	cam.global_position += Vector3.UP*120
	Exterior.update(streamer,cam.global_position)
	check(not streamer.has_meta(Exterior.STATE),"restored when camera entered elevated interior")
	cam.global_transform = transform_at_gate
	var prop: MeshInstance3D = shell.get_node("Props")
	var crown: MeshInstance3D = streamer.loaded.dt_far_city.get_node("Season_terminal_crown")
	var holiday_mesh := crown.mesh
	var holiday_material := crown.get_active_material(0)
	var seasonal_visibility := crown.visible
	var original := prop.mesh
	var material := prop.get_active_material(0)
	var collisions := shell.find_children("*","CollisionShape3D",true,false)
	check(not collisions.is_empty(),"source collision present")
	var labels := shell.find_children("*","Label3D",true,false)
	DirAccess.make_dir_recursive_absolute(out)
	await settle()
	var before := counters()
	screenshot(id+"-before.jpg")
	# A draw-call census via real visibility deltas, covering the whole active camera.
	var census := {}
	for key in streamer.loaded:
		var chunk: Node3D = streamer.loaded[key]
		if not chunk.visible:
			continue
		chunk.hide()
		await settle()
		var hidden := counters()
		chunk.show()
		var draws := int(before.draws_3d)-int(hidden.draws_3d)
		if draws>0:
			census[key] = [draws,int(before.triangles_3d)-int(hidden.triangles_3d)]
	Exterior.update(streamer,eye)
	await settle()
	check(prop.mesh != original and prop.get_active_material(0)==material,"installed indexed stadium mesh with original material")
	check(prop.mesh.surface_get_array_index_len(0)>0,"indexed surface")
	check(shell.find_children("*","CollisionShape3D",true,false)==collisions,"original colliders")
	check(shell.find_children("*","Label3D",true,false)==labels,"original signs")
	check(crown.mesh==holiday_mesh and crown.get_active_material(0)==holiday_material and crown.visible==seasonal_visibility,
		"holiday crown keeps its mesh, lighting material and current season state")
	var after := counters()
	screenshot(id+"-after.jpg")
	check(after.triangles_3d < .8 * before.triangles_3d,"at least 20 percent triangle headroom")
	check(after.draws_3d < before.draws_3d,"reduced draw calls")
	shell.hide()
	check(not prop.is_visible_in_tree(),"shell obeys streamer hide")
	shell.show()
	check(prop.is_visible_in_tree(),"shell obeys streamer restore")
	cam.global_position += Vector3(1500,0,0)
	Exterior.update(streamer,cam.global_position)
	cam.global_transform = transform_at_gate
	check(not streamer.has_meta(Exterior.STATE),"restored when leaving the stadium district")
	await settle()
	check(prop.mesh==original and prop.get_active_material(0)==material,"restored detailed shell")
	check(counters().triangles_3d==before.triangles_3d,"restored original triangle count")
	var venues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/venues.json"))
	var office: Array = venues[id].box_offices.values()[0].point
	cam.global_position = Vector3(office[0],3,office[2])
	Exterior.update(streamer,cam.global_position)
	check(streamer.get_meta(Exterior.STATE,{}).get("id","")==id,"ticket office included in gate district")
	cam.global_position += Vector3.UP*120
	Exterior.update(streamer,cam.global_position)
	cam.global_transform = transform_at_gate
	check(prop.mesh==original and not streamer.has_meta(Exterior.STATE),"office-to-interior restores shell")
	var row := {"venue":id,"player":str(game.player.global_position),"camera":str(eye),"camera_far_m":cam.far,"before":before,"after":after,
		"chunk_draws_and_triangles":census}
	var file := FileAccess.open(out+id+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(row,"  ")+"\n")
	print("GATE ",id," ",before," -> ",after," failures ",int(failed))
	quit(int(failed))
