extends SceneTree
## Run from the project root. Add -- --shots in a windowed run to capture both presets.
const Bowl := preload("res://scripts/life/sports/bowl.gd")
const Player := preload("res://scripts/player.gd")
const Shelf := preload("res://scripts/life/commerce/catalog.gd")
const Calendar := preload("res://scripts/life/calendar.gd")
const FIXTURES := [["browns","2026-12-06T13:02"],["guardians","2026-10-03T13:02"],["rocket","2026-12-06T18:02"],["rocket","2026-12-11T19:02"]]
var errors := 0
var shots := false
var camera := Camera3D.new()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",label)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	root.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#bccfdb")
	camera.environment = env
	camera.fov = 67
	var desktop_fans := {}
	var calendar := Calendar.new()
	calendar.load_schedule(Shelf.read_file("schedules").games)
	for phone in [false,true]:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		if shots: root.size = Vector2i(390,844) if phone else Vector2i(1280,720)
		for fixture in FIXTURES:
			Clock.set_local(fixture[1])
			var now := int(Clock.unix())
			var game := calendar.current(fixture[0],now)
			check(not game.is_empty(),"scheduled fixture "+fixture[0])
			if game.is_empty(): continue
			var offers := Shelf.rows(fixture[0],game.id,true,now)
			var bowl := Bowl.new()
			root.add_child(bowl)
			bowl.build(fixture[0],game,"",offers,offers[0].id,phone)
			var z := bowl.front+21
			var eye := Vector3(-1.2,9.76,z-2.65)
			var target := Vector3(-11.3,10.05,z+3.72)
			if phone:
				eye = Vector3(-5.8,9.68,z-4.8)
				target = Vector3(-8.3,10.05,z+4.08)
			look(bowl,eye,target)
			bowl.update(now)
			check(bowl.has_node("ConcoursePeople"),"concession staff")
			check(bowl.seating.has_node("DistantRows") and bowl.seating.capacity>2500,"batched far stands")
			check(bowl.seating.chairs.multimesh.visible_instance_count<bowl.seating.capacity,"detail is local")
			var bay: Dictionary = bowl.sections[offers[0].id]
			if shots and game.team!="monsters": await capture(game.team,"concourse",phone)
			look(bowl,bay.seat+bay.facing*Vector3(1.55,1.85,2.15),bay.seat.lerp(Vector3.ZERO,0.17))
			bowl.update(now)
			var near := bowl.seating.chairs.multimesh
			check(near.visible_instance_count>8,game.team+" nearby chairs")
			var local_eye := bowl.to_local(camera.global_position)
			var expected := 0
			for cell: Array in bowl.seating.cells.values():
				for entry in cell:
					var pose: Transform3D = entry[0]
					if pose.origin.distance_to(local_eye)<=30.0: expected += 1
			check(expected==near.visible_instance_count,"30 m cutoff count")
			if DisplayServer.get_name()!="headless":
				var furthest := 0.0
				for i in near.visible_instance_count:
					furthest = maxf(furthest,near.get_instance_transform(i).origin.distance_to(local_eye))
				check(furthest<=30.02,"rendered chairs within 30 m")
			if shots: await capture(game.team,"stands",phone)
			var close_fans := 0
			for group in bowl.crowd: close_fans += group.multimesh.visible_instance_count
			if phone:
				check(close_fans>0 and close_fans<desktop_fans[game.team]*0.73,"reduced phone crowd")
			else: desktop_fans[game.team] = close_fans
			print(game.team," ",("phone" if phone else "desktop")," seats=",bowl.seating.capacity," nearby=",near.visible_instance_count," nearby fans=",close_fans)
			bowl.seating.update_view(Vector3(0,200,0),10)
			check(near.visible_instance_count==0,"far view has zero chair instances")
			var chair := Bowl.Kit.new()
			Bowl.Seating.chair(chair,Vector3.ZERO,Basis.IDENTITY,Color.WHITE,phone)
			var pan := AABB(chair.vertices[0],Vector3.ZERO)
			for i in 24: pan = pan.expand(chair.vertices[i])
			check(is_equal_approx(pan.size.x,0.48) and is_equal_approx(pan.size.z,0.46) and is_equal_approx(pan.end.y,0.46),"measured chair pan and height")
			if not phone:
				check_mounts(bowl)
				await route(bowl)
			bowl.free()
	print("CONCOURSES: ",errors," failures")
	quit(int(errors>0))

# Ray through the centre of every label. A panel face must be within 9 cm,
# even for a scoreboard or a rotated portal. Uses the rendered geometry.
func check_mounts(bowl: Bowl) -> void:
	var faces: PackedVector3Array = bowl.get_node("Architecture").mesh.get_faces()
	for label: Label3D in bowl.find_children("*","Label3D",false,false):
		var start := label.position+label.basis.z*0.001
		var end := start-label.basis.z*0.091
		var mounted := false
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(start,end,faces[i],faces[i+1],faces[i+2])!=null:
				mounted = true
				break
		check(mounted,bowl.venue+" backed lettering "+label.text)

func look(bowl: Bowl, eye: Vector3, target: Vector3) -> void:
	camera.look_at_from_position(bowl.to_global(eye),bowl.to_global(target))
	camera.make_current()

func capture(team: String, kind: String, phone: bool) -> void:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var folder := ProjectSettings.globalize_path("res://docs/life/screens/concourses")
	DirAccess.make_dir_recursive_absolute(folder)
	var fname := "%s/%s-%s-%s.jpg"%[folder,team,kind,"phone" if phone else "desktop"]
	var img := root.get_texture().get_image()
	check(img.get_size()==root.size,"capture resolution "+fname)
	check(img.save_jpg(fname,0.88)==OK,"saved "+fname)

func route(bowl: Bowl) -> void:
	var player := Player.new()
	root.add_child(player)
	player.indoor = true
	player.frozen = false
	player.collision_mask = Bowl.LAYER
	player.global_position = bowl.to_global(bowl.anchors.concourse+Vector3.UP*0.08)
	var z := bowl.front+21
	for local in [bowl.anchors.concessions,Vector3(0,8,z),Vector3(16.5,8,z-1),bowl.anchors.restroom,Vector3(16.5,8,z-1),bowl.sections[bowl.assigned].gate,bowl.anchors.exit]:
		var target := bowl.to_global(local)
		for frame in 620:
			var delta := target-player.global_position
			delta.y = 0
			if delta.length()<0.18: break
			player.drive = delta.normalized()*4
			await physics_frame
		player.drive = Vector3.ZERO
		check(player.global_position.distance_to(target)<0.6,bowl.venue+" walk "+str(local)+" actual "+str(bowl.to_local(player.global_position)))
	player.free()
