extends "res://tools/food/test_counter_flow.gd"
## Native close-ups from the running game. Start with the same disposable profile
## and offline switches as test_counter_flow.gd. Pass --hand-shots to save PNGs.
const Grip := preload("res://scripts/food/hand_attachment.gd")
const Rig := preload("res://scripts/people/rig.gd")

func _run() -> void:
	var profile := OS.get_environment("CSU_TEST_PROFILE").simplify_path()
	if not profile.is_absolute_path() or not ProjectSettings.globalize_path("user://").begins_with(profile + "/"):
		_fail("Use a disposable profile")
		return
	for arg in ["--server=off", "--econ-offline", "--weather=off", "--time=2026-12-04T12:15"]:
		if not OS.get_cmdline_user_args().has(arg):
			_fail("Missing switch " + arg)
			return
	if DisplayServer.get_name() == "headless":
		_fail("A rendered viewport is required")
		return
	print("Starting rendered meal tour")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	main = current_scene
	food = main.features.food
	economy = main.features.economy
	if not await _wait_for(func(): return main._playable_ms >= 0, "playable scene", 90): return
	if economy.mode != "offline":
		_fail("Expected local checkout")
		return
	for meal in [["market_0", "b_tso", "fork"], ["chick_fil_a", "b_original", "sandwich"], ["starbucks", "b_latte", "latte"]]:
		if not await _consume(meal[0], meal[1], meal[2]): return
	if not await _seated_bite(): return
	print("RENDERED MEALS PASS")
	quit()

func _consume(venue: String, id: String, label: String) -> bool:
	print("Approaching ", venue)
	var anchor: Array = Catalog.Locations.ALL[venue]
	var outward: Vector3 = anchor[1]
	var visitor: Vector3 = anchor[0] + outward * 1.5
	visitor.y = maxf(0.10, visitor.y - 1.0)
	main.player.global_position = visitor
	main.player.velocity = Vector3.ZERO
	main.player.heading = Vector3.FORWARD.signed_angle_to(outward, Vector3.UP)
	if not await _wait_for(func(): return food.nearby == venue and food.button.is_visible_in_tree(), venue): return false
	food.button.pressed.emit()
	for row in Catalog.items(venue):
		if row[2] == id:
			for choice in food.choices.get_children():
				if choice is Button and choice.text.begins_with(str(row[0]) + " ") and not choice.disabled:
					choice.pressed.emit()
					break
			break
	if not await _wait_for(func(): return food.carried_kind == id and not food.button.disabled, id + " pickup"): return false
	var person = main.features.player_extras.person
	var sk: Skeleton3D = person.skeleton
	var hand = person._food_hand
	if hand.right != sk.find_bone("mixamorig_RightHand"):
		_fail("Equipped serving is missing its named hand")
		return false
	print("Equipped ", id)
	var original := root.get_camera_3d()
	var cam := Camera3D.new()
	main.add_child(cam)
	var center: Vector3 = person.to_global(Vector3(0,1.42,0))
	cam.global_position = center + person.global_basis * Vector3(1.05,0.12,-0.95)
	cam.look_at(center, Vector3.UP)
	cam.fov = 38
	cam.make_current()
	food.button.pressed.emit()
	if not await _wait_for(func(): return food.bite_time > 0.38 and food.bite_time < 1.0, "bite or sip peak"): return false
	main._hud_layer.hide()
	await process_frame
	RenderingServer.force_draw(false)
	var held: MeshInstance3D = food.carried
	var head := sk.get_bone_global_pose(sk.find_bone("mixamorig_Head"))
	var mouth := sk.to_global(head * (Grip.MOUTH - Rig.POS[Rig.HEAD]))
	var palm := sk.to_global(sk.get_bone_global_pose(hand.right) * Grip.PALM)
	var contact := held.to_global(Grip.contact_point(held.mesh, hand.kind))
	var gap := mouth.distance_to(contact)
	var grip_error := palm.distance_to(held.to_global(hand._grip()))
	if not held.is_visible_in_tree() or not person.is_visible_in_tree() or not cam.is_position_in_frustum(contact) or gap > 0.006 or grip_error > 0.002:
		_fail("%s visible=%s mouth gap %.4f m, hand gap %.4f m" % [label, held.is_visible_in_tree(), gap, grip_error])
		return false
	if OS.get_cmdline_user_args().has("--hand-shots"):
		var out := SHOTS + "/food/mixamo"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
		if root.get_texture().get_image().save_png(out + "/" + label + ".png") != OK:
			_fail("Failed to save " + label)
			return false
	print("RENDERED ", label, " ", person.anim, " lip gap m=", gap, " palm gap m=", grip_error)
	main._hud_layer.show()
	original.make_current()
	cam.queue_free()
	return await _wait_for(func(): return food.bite_time <= 0 and not held.visible and food.meal().is_empty(), "meal finished")

# Match a live Marketplace diner's uploaded MultiMesh instance row to the
# uploaded fork. Read its head transform from that same row of the shader atlas.
func _seated_bite() -> bool:
	var indoor = main.features.crowds.indoor
	var diners = indoor._food
	var crowd = indoor.crowd
	main.player.global_position = Vector3(-40.0, 4.7, 32.0)
	main.player.velocity = Vector3.ZERO
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 44
	var focus_id := -1
	var deadline := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		for hand in diners._hands:
			var p: Dictionary = hand.person
			if p.xf.origin.y < 4 or p.xf.origin.y > 6: continue # Marketplace floor
			if focus_id < 0:
				focus_id = hand.id
				var axis: Basis = p.xf.basis
				var target: Vector3 = p.xf.origin + Vector3.UP * 1.12
				cam.global_position = target + axis * Vector3(0.86, 0.27, -0.72)
				cam.look_at(target, Vector3.UP)
				cam.reset_physics_interpolation()
				cam.make_current()
				main._hud_layer.hide()
				print("Observing ", hand.room.num, " at ", p.xf.origin, " camera ", cam.global_position)
				break
			if hand.id != focus_id: continue
			var row: int = p.get("grip_pose", -1)
			if row < 0 or row % crowd.FRAMES != 11 or int(p.row) != hand.row: continue
			var shape: Dictionary = crowd._shapes[p.shape]
			var slot: int = shape.near_ids.find(hand.id)
			if slot < 0 or int(shape.buf_n[slot * crowd.STRIDE + 12]) != row: continue
			var batch: Dictionary = diners._batches.get("bite", {})
			if batch.is_empty(): continue
			var copy: int = batch.copies.find(p.grip_xf)
			if copy < 0 or copy >= batch.mm.visible_instance_count: continue
			var fork: Transform3D = batch.mm.get_instance_transform(copy)
			var atlas: Image = crowd._mat.get_shader_parameter("bones").get_image()
			var mouth := Vector3.ZERO
			for axis in 3:
				var c := atlas.get_pixel(Rig.HEAD * 3 + axis, row)
				mouth[axis] = Vector3(c.r, c.g, c.b).dot(Grip.MOUTH) + c.a
			mouth = p.xf * (mouth * p.scale)
			var gap := mouth.distance_to(fork * diners.FORK_TIP)
			if gap > 0.008:
				_fail("Rendered diner's fork is %.4f m from lips" % gap)
				return false
			if not cam.is_position_in_frustum(mouth): continue
			RenderingServer.force_draw(false)
			if OS.get_cmdline_user_args().has("--hand-shots"):
				if root.get_texture().get_image().save_png(SHOTS + "/food/mixamo/seated-fork.png") != OK:
					_fail("Failed to save the seated diner")
					return false
			print("RENDERED seated diner atlas row ", row, " lip gap m=", gap)
			return true
	_fail("No rendered seated fork reached the bite frame")
	return false
