extends SceneTree
## godot --headless --script tools/food/test_hand_attachment.gd [-- --fbx=/absolute/path/to/walk.fbx]
## The optional source is a real Mixamo download. It is read directly and never imported into the project.
const Grip = preload("res://scripts/food/hand_attachment.gd")
const Person = preload("res://scripts/people/person.gd")
const Source = preload("res://tools/anim/retarget.gd")
const Props := preload("res://scripts/food/props.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	Person.Clips.sync_load = true
	var person := Person.new()
	root.add_child(person)
	person.set_process(false)
	person.rotation.y = 0.83
	person.position = Vector3(1,2,3)
	person.skeleton.get_parent_node_3d().scale = Vector3(0.84,1.075,0.99)
	var item := MeshInstance3D.new()
	person.add_child(item)
	var hand := Grip.new()
	var sk := person.skeleton
	var wrist := sk.find_bone("mixamorig_RightHand")
	var left := sk.find_bone("mixamorig_LeftHand")
	var endpoint := Grip.PALM
	for anim in ["carry_tray", "eat", "drink", "sit_drink"]:
		person.play(anim)
		for frame in 8:
			person._process(0.1)
			hand.follow(sk,item,"bag",0)
			var expected := sk.to_global(sk.get_bone_global_pose(wrist) * endpoint)
			check((item.global_transform * Vector3(0.045,0.105,0)).distance_to(expected) < 0.0001, anim + " bag grip")
			hand.follow(sk,item,"plate",0)
			check((item.global_transform * Vector3(0.104,-0.005,0)).distance_to(expected) < 0.0001, "plate rim")
			hand.follow(sk,item,"tray_burger",0)
			var midpoint := expected.lerp(sk.to_global(sk.get_bone_global_pose(left) * endpoint),0.5)
			check((item.global_transform * Vector3(0,-0.01,0)).distance_to(midpoint) < 0.0001, "tray midpoint")
			check(item.global_basis.y.is_equal_approx(Vector3.UP) and item.global_basis.get_scale().is_equal_approx(Vector3.ONE), "level metre-scale tray")
	for pair in [["eat","bite","bite"],["eat","sandwich","b_original"],["sit_drink","coffee","b_latte"],["drink","drink","b_lemonade"]]:
		item.mesh = Props.mesh(pair[2])
		person.play(pair[0])
		for i in 6:
			person.follow_food(item,pair[1],0.8)
			person._process(0.1)
		person._food_hand.refresh()
		var mouth := sk.to_global(sk.get_bone_global_pose(sk.find_bone("mixamorig_Head")) * (Grip.MOUTH - Grip.Rig.POS[Grip.Rig.HEAD]))
		var tip := Grip.contact_point(item.mesh, pair[1])
		check((item.global_transform * tip).distance_to(mouth) < 0.003, pair[0] + " reaches lips")
	check(Grip._hand_name("RightHand","right") and Grip._hand_name("mixamorig6:RightHand","right"), "humanoid and namespaced hand names")
	check(not Grip._hand_name("RightHandIndex1","right") and not Grip._hand_name("LeftHand","right"), "reject finger and opposite hand")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fbx="):
			await test_source(arg.trim_prefix("--fbx="), hand, item)
	person.free()
	Person.release()
	print("HAND ATTACHMENT failures: ", failures)
	quit(int(failures != 0))

func test_source(path: String, hand: Grip, item: MeshInstance3D) -> void:
	var src = Source.load_fbx(path)
	if not src:
		check(false, "load the supplied FBX")
		return
	root.add_child(src.root)
	var sk: Skeleton3D = src.skel
	var player: AnimationPlayer = src.root.find_children("*","AnimationPlayer",true,false)[0]
	var clip := player.find_animation(src.anim)
	player.play(clip)
	hand.follow(sk,item,"bag",0)
	var right: int = src.idx[Grip.Rig.R_HAND]
	check(right >= 0 and hand.right == right, "select source hand through the Mixamo source mapping")
	var first := item.global_position
	for fraction in [0.12,0.32,0.58,0.82]:
		player.seek(src.anim.length * fraction, true)
		await process_frame
		await process_frame
		var contact := item.global_transform * Vector3(0.045,0.105,0)
		check(contact.distance_to(sk.to_global(sk.get_bone_global_pose(right).origin)) < 0.0002, "post-animation hand signal")
	check(first.distance_to(item.global_position) > 0.005, "FBX changed the hand position")
	print("FBX ", sk.get_bone_name(right), ", ", sk.get_bone_count(), " bones, clip ", clip)
	src.free_all()
