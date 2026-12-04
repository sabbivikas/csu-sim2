extends Node
## Walk-throughs of the library and the West / East Garages (tools/interiors/library.gd, garages.gd), every step
## walked by driving the player like the keys would. Run windowed so there are pictures:
##   godot --path . --resolution 1280x720 -- --tour=wg --tour-script=res://tools/test/library_tour.gd \
##         --tour-out=shots/library --time=2026-12-03T14:00
## Tours: wg (West Garage: in at the E 17th entrance, up the ramp to level 2, through the Innerlink access door to
## the Business bridge), eg (East Garage: in from Chester, the elevator to level 3, through the access door and down
## the stair to the Recreation Center bridge), lib (library: in from the plaza; on floors 1 to 3 the stacks, carrels,
## computer lab and a study room; on floor 2 through the Innerlink doorway into Berkman Hall's corridor and back; the
## elevator to 3; the closed floor 4), night (the access door locked at 1 am), libplan (debug: a top-down picture of
## each library floor).

var main: Node
var which := "wg"
var out_dir := "shots/library"
var player: CharacterBody3D
var interiors: Node
var _log: Array = []
var _fails := 0
var P := preload("res://tools/interiors/lg_parts.gd")
var _frame: Transform3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	var id: String = {"wg": "in_G_WG", "eg": "in_G_EG", "lib": "in_LB_MSL", "night": "in_G_WG", "shots": "in_LB_MSL", "libplan": "in_LB_MSL"}[which]
	# --inside-at makes play wait for Berkman's chunk (main.gd); wait for this tour's chunk instead.
	while "in_BH" in main._spawn_ids:
		main._spawn_ids.erase("in_BH")
	if not id in main._spawn_ids:
		main._spawn_ids.append(id)
	main.streamer.must = main._spawn_ids
	var t0 := Time.get_ticks_msec()
	while (main._playable_ms < 0 or not main.streamer.loaded.has(id)) and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
		if Engine.get_process_frames() % 300 == 0:
			print("TOUR waiting for ", main._spawn_ids.filter(func(c): return not main.streamer.loaded.has(c)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	var n: Node3D = main.streamer.loaded.get(id)
	_note("chunk %s loaded" % id, n != null)
	if n == null:
		_finish()
		return
	_frame = n.get_node("Frame").transform
	match which:
		"wg": await _wg(n)
		"eg": await _eg(n)
		"lib": await _lib(n)
		"night": await _night(n)
		"libplan": await _libplan(n)
	_finish()


func _finish() -> void:
	_note("done: %d failed" % _fails, _fails == 0)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_%s_log.txt" % [out_dir, which]), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log) + "\n")
		f.close()
	get_tree().quit()


## Local (garage or library frame) to world.
func L(x: float, z: float) -> Vector2:
	var q := _frame * Vector3(x, 0, z)
	return Vector2(q.x, q.z)


func L3(x: float, y: float, z: float) -> Vector3:
	return _frame * Vector3(x, y, z)


func _yaw_to(dx: float, dz: float) -> float:
	var d := _frame.basis * Vector3(dx, 0, dz)
	return atan2(-d.x, -d.z)


func _wg(n: Node3D) -> void:
	var lift: Node3D = n.get_node("Frame/Lift_WG")
	# 1. Street, outside the E 17th vehicle entrance, then walk in.
	var out := L(-22.5, 0.0)       # west of the vehicle entrance zone (its edge is 0.2 m from L(-21, 0))
	_place(Vector3(out.x, 0.3, out.y), _yaw_to(1, 0))
	interiors.set_inside(false)
	await _wait(1.5)
	_note("street, outside the vehicle entrance", not interiors.inside)
	await _walk([L(-15.0, 0.0)])
	_note("walked in through the vehicle entrance", interiors.inside)
	await _walk([L(-12.5, 1.0)])
	player.yaw = _yaw_to(1, 0.5)
	await _snap("wg_01_entrance_clearance")
	_note("garage shell cut away while on a deck", not main.features.library._shell.is_empty())
	# Look back at the clearance bar from inside.
	player.yaw = _yaw_to(-1, 0)
	await _walk([L(-9.0, 0.0)], 2.0, _yaw_to(-1, 0))
	await _snap("wg_02_clearance_sign")
	# 2. Level 1 aisle, the south crossover, up the ramp to level 2.
	await _walk([L(-8.85, 34.0), L(2.35, 40.0), L(2.35, 31.0)])
	_note("at the foot of the ramp, level 1", absf(player.global_position.y - 0.0) < 0.3)
	await _walk([L(2.35, 16.0)], 2.0)
	await _snap("wg_03_ramp")
	await _walk([L(2.35, -6.0)], 2.0)
	_note("top of the ramp, level 2 (4.6 m)", absf(player.global_position.y - 4.6) < 0.3)
	await _walk([L(2.35, -40.5), L(8.2, -40.5), L(8.2, 0.0), L(8.2, 40.0)], 3.0)
	_note("level 2, south crossover", absf(player.global_position.y - 4.6) < 0.3)
	player.yaw = _yaw_to(-0.4, 1)
	await _walk([L(5.36, 42.0)], 1.5, _yaw_to(0, 1))
	await _snap("wg_04_access_door_level2")
	# 3. Through the access door (open: 2 pm) into the Innerlink stub.
	var door: Node3D = n.get_node("Frame/Door_WG_IL")
	_note("access door unlocked at 2 pm", not door.get_meta("blocked", false))
	await _walk([L(5.36, 44.3)], 1.4, _yaw_to(0, 1))
	await _wait(1.0)
	await _snap("wg_05_access_door_open")
	await _walk([L(5.36, 45.0)], 1.0, _yaw_to(0, 1))
	_note("in the access doorway (the stub's end wall is in in_WG until the integration patch)", player.global_position.distance_to(L3(5.36, 4.6, 45.0)) < 0.6)
	# 4. The elevator: back to the core and down to level 1.
	await _walk([L(5.36, 41.0), L(12.4, 41.0), L(12.4, 35.3)], 2.0)
	_note("at the level 2 elevator landing", interiors._lift == lift and interiors._lift_floor == 1)
	interiors._use()
	await _until(func(): return lift.at == 1 and lift.state == "open", 40.0)
	await _walk([L(15.6, 35.3)], 1.4)
	await _wait(0.4)
	_note("in the car", interiors._lift == lift and interiors._lift_floor < 0)
	interiors.ride(3)
	await _until(func(): return lift.at == 3 and lift.state == "open", 40.0)
	_note("rode up to level 4 (roof, 11.0 m)", absf(player.global_position.y - 11.0) < 0.3)
	await _walk([L(12.0, 35.3), L(8.2, 30.0)], 2.0)
	player.yaw = _yaw_to(0, -1)
	await _snap("wg_06_roof")


func _eg(n: Node3D) -> void:
	var lift: Node3D = n.get_node("Frame/Lift_EG")
	var out := L(1.78, -39.0)
	_place(Vector3(out.x, 0.3, out.y), _yaw_to(0, 1))
	interiors.set_inside(false)
	await _wait(1.5)
	_note("Chester Ave, outside the vehicle entrance", not interiors.inside)
	await _walk([L(1.78, -32.0)])
	_note("walked in", interiors.inside)
	await _walk([L(1.78, -26.0)])
	player.yaw = _yaw_to(0, -1)
	await _walk([L(1.78, -31.0)], 1.0, _yaw_to(0, -1))
	await _snap("eg_01_clearance_sign")
	# The elevator to level 3.
	await _walk([L(9.0, -28.0), L(12.0, -23.1), L(13.4, -23.1)], 2.0)
	_note("at the level 1 elevator landing", interiors._lift == lift and interiors._lift_floor == 0)
	interiors._use()
	await _until(func(): return lift.at == 0 and lift.state == "open", 40.0)
	await _walk([L(16.2, -23.1)], 1.4)
	await _wait(0.4)
	interiors.ride(2)
	await _until(func(): return lift.at == 2 and lift.state == "open", 40.0)
	_note("rode to level 3 (6.0 m)", absf(player.global_position.y - 6.0) < 0.3)
	await _walk([L(12.0, -23.1), L(7.7, -24.0), L(7.7, -30.5), L(-9.45, -30.5), L(-9.45, 29.5)], 3.0)
	player.yaw = _yaw_to(-1, 0)
	await _walk([L(-10.5, 29.5)], 1.0, _yaw_to(-1, 0))
	await _snap("eg_02_access_door_level3")
	var door: Node3D = n.get_node("Frame/Door_EG_IL")
	_note("access door unlocked at 2 pm", not door.get_meta("blocked", false))
	await _walk([L(-12.0, 29.5), L(-13.5, 29.5)], 1.4, _yaw_to(-1, 0))
	await _wait(0.8)
	await _snap("eg_03_access_vestibule")
	await _walk([L(-15.4, 29.5), L(-16.2, 29.5)], 1.4, _yaw_to(-1, 0))
	_note("down the stair to the bridge level (4.6 m)", absf(player.global_position.y - 4.6) < 0.3)


func _night(n: Node3D) -> void:
	# 1 am: the access door is locked from the garage side, open from the Innerlink side (egress).
	var door: Node3D = n.get_node("Frame/Door_WG_IL")
	var p := L(5.36, 41.0)
	_place(Vector3(p.x, 4.9, p.y), _yaw_to(0, 1))
	interiors.set_inside(true)
	await _wait(2.0)
	_note("access door blocked from the garage at 1 am", door.get_meta("blocked", false))
	await _walk([L(5.36, 44.5)], 1.2, _yaw_to(0, 1))
	_note("could not walk through (stopped before the door)", player.global_position.distance_to(L3(5.36, 4.6, 44.9)) > 0.2 and _local(player.global_position).z < 44.7)
	await _snap("wg_07_access_locked_night")


## Debug: a top-down orthographic picture of each library floor (lib_plan_f1..f3.png), to check the layout.
func _libplan(n: Node3D) -> void:
	var p := L(-10.0, 0.0)
	_place(Vector3(p.x, 0.3, p.y), 0.0)
	interiors.set_inside(true)
	await _wait(2.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 108.0
	cam.far = 200.0
	add_child(cam)
	main.features.library.set_process(false)
	for f in 3:
		var y: float = [0.0, 4.6, 8.6][f]
		for i in 4:
			n.get_node("Frame/F%d" % (i + 1)).visible = i == f
		var c := L3(-10.0, 0.0, 0.0)
		cam.global_transform = Transform3D(Basis(Vector3.UP, _frame.basis.get_euler().y) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(c.x, y + 3.0, c.z))
		cam.near = 0.05
		cam.current = true
		await _snap("lib_plan_f%d" % (f + 1))
	cam.current = false


func _local(p: Vector3) -> Vector3:
	return _frame.affine_inverse() * p


func _lib(n: Node3D) -> void:
	var lift: Node3D = n.get_node("Frame/Lift_MSL")
	var feat: Node = main.features.library
	# 1. The south plaza, in through the library entrance (2 pm Thursday: open).
	var out := L(6.5, 28.5)
	_place(Vector3(out.x, 0.3, out.y), _yaw_to(0, -1))
	interiors.set_inside(false)
	await _wait(1.5)
	_note("south plaza, outside the library entrance", not interiors.inside)
	var door: Node3D = n.get_node("Frame/Door_MSL_main")
	_note("entrance unlocked at 2 pm", not door.get_meta("blocked", false))
	await _walk([L(6.5, 25.0)], 1.4, _yaw_to(0, -1))
	await _snap("lib_01_entrance")
	await _walk([L(6.5, 21.0)], 2.0)
	_note("inside the library, floor 1", interiors.inside)
	# 1b. The two doorways the library bake leaves in the tower core's floor 1 walls (data/classbuildings_joins.json
	# "other".RT) into Rhodes Tower's stair and elevators (in_CB_RT): walk a metre in through each and back out.
	await _until(func(): return main.streamer.loaded.has("in_CB_RT"), 20.0)
	# The south doorway is Rhodes Tower's elevator: call it, step into the car.
	await _walk([L(6.5, 10.5), L(-0.25, 9.0), L(-0.25, 7.1)], 2.0, _yaw_to(0, -1))
	var rl = interiors._lift
	_note("at Rhodes Tower's elevator in the core's south doorway (floor 1)", rl != null and rl != lift)
	await _snap("lib_01b_f1_rt_core_south_door")
	if rl != null and rl != lift:
		interiors._use()
		await _until(func(): return rl.state == "open", 40.0)
	await _walk([L(-0.25, 5.4)], 1.4)
	_note("through the core's south doorway into Rhodes Tower's elevator car (floor 1)", _local(player.global_position).z < 6.0)
	await _walk([L(-0.25, 9.0), L(6.5, 9.0), L(6.5, 4.67), L(2.8, 4.67)], 2.0)
	_note("through the core's east doorway into Rhodes Tower (floor 1)", _local(player.global_position).x < 3.6)
	await _snap("lib_01c_f1_rt_core_east_door")
	await _walk([L(6.5, 4.67), L(6.5, 10.5)], 2.0)
	# 2. Floor 1 ("Connect on 1"): help desk, textbook shelving, group study rooms, computers, the LCLC lab, carrels.
	await _walk([L(6.5, 10.5), L(-6.0, 10.5), L(-6.0, -6.0)], 3.0)
	player.yaw = _yaw_to(1, -1)
	await _snap("lib_02_f1_help_desk")
	_note("floor 1 shows only F1", n.get_node("Frame/F1").visible and not n.get_node("Frame/F2").visible)
	await _walk([L(6.0, -8.0), L(6.0, -17.0), L(1.2, -17.0), L(1.2, -19.3)], 2.5)
	player.yaw = _yaw_to(0.25, -1)
	await _snap("lib_03_f1_stacks_textbook_center")
	await _walk([L(1.2, -17.0), L(-3.0, -16.0), L(-9.0, -15.6), L(-20.0, -15.6)], 2.5)
	player.yaw = _yaw_to(-0.35, -1)
	await _snap("lib_04_f1_group_study_rooms")
	await _walk([L(-20.0, -18.9)], 1.2, _yaw_to(0, -1))
	_note("walked into group study room RT 100C (a study room)", feat.is_study_spot(player.global_position))
	await _snap("lib_05_f1_group_room_inside")
	await _walk([L(-20.0, -15.6), L(-31.5, -15.6), L(-37.0, -15.6), L(-37.0, -10.0)], 2.5)
	player.yaw = _yaw_to(-1, 0.15)
	await _snap("lib_06_f1_learning_commons_computers")
	await _walk([L(-37.2, 13.5), L(-41.6, 13.5), L(-41.6, 17.0)], 2.5)
	player.yaw = _yaw_to(-1, 0.6)
	await _snap("lib_07_f1_lclc_computer_lab")
	await _walk([L(-41.6, 13.5), L(-54.0, 13.5), L(-54.0, 0.0)], 2.5)
	player.yaw = _yaw_to(-1, -0.35)
	await _snap("lib_08_f1_carrels")
	# 3. The stair to floor 2.
	await _walk([L(-54.0, 7.0), L(-37.2, 7.0), L(-6.0, 7.0), L(11.5, 8.0), L(11.5, 6.15), L(14.2, 6.15), L(16.4, 5.6), L(16.4, -0.3), L(14.1, -0.3), L(14.1, 5.8), L(14.1, 6.15), L(11.0, 6.15)], 2.5)
	_note("up the stair to floor 2 (4.6 m)", absf(player.global_position.y - 4.6) < 0.3)
	await _wait(0.5)
	_note("floor 2 shows only F2", n.get_node("Frame/F2").visible and not n.get_node("Frame/F1").visible)
	# 4. Floor 2 ("Concentrate on 2"): the A-F stacks, the north carrels, the locked carrel rooms, the Math Emporium.
	await _walk([L(9.0, 7.6), L(-4.8, 7.6), L(-4.8, -1.6), L(-4.8, -15.8)], 2.5)
	player.yaw = _yaw_to(-1, 0)
	await _snap("lib_09_f2_stacks_a_f")
	player.yaw = _yaw_to(-0.5, 1)
	await _snap("lib_10_f2_stack_end_labels")
	_note("the stacks are not a study spot", not feat.is_study_spot(player.global_position))
	await _walk([L(-4.8, -22.95)], 2.0)
	player.yaw = _yaw_to(-1, -0.15)
	await _snap("lib_11_f2_carrels")
	await _walk([L(-46.8, -22.95), L(-52.5, -22.8)], 3.0)
	player.yaw = _yaw_to(-1, 0.6)
	await _snap("lib_12_f2_locked_study_rooms")
	await _walk([L(-46.8, -22.8), L(-46.8, -8.0), L(-46.1, -7.6), L(-46.1, 7.9), L(-40.85, 7.9), L(-40.85, 10.0)], 2.5)
	player.yaw = _yaw_to(-0.6, 1)
	await _snap("lib_13_f2_math_emporium")
	# 5. Through the Innerlink doorway into Berkman Hall's floor 2 corridor, and back.
	# Out of the Math Emporium's door, then north through the gap in the desks east of its walls (solid since the physics round, 3 Dec 2026).
	await _walk([L(-40.85, 7.9), L(-27.0, 7.9), L(-27.0, 11.6), L(-12.0, 11.6), L(3.0, 11.6), L(3.0, 22.8), L(39.0, 23.2)], 3.0)
	var ild: Node3D = n.get_node("Frame/Door_MSL_IL2")
	_note("Innerlink door open at 2 pm (library hours)", not ild.get_meta("blocked", false))
	player.yaw = _yaw_to(1, 0)
	await _wait(0.8)
	await _snap("lib_14_f2_innerlink_door")
	await _walk([L(44.0, 23.2), L(59.0, 23.2)], 2.0)
	await _walk([Vector2(40.0, -62.3), Vector2(42.8, -62.3), Vector2(42.8, -51.4), Vector2(66.0, -51.4), Vector2(70.2, -51.4)], 2.5)
	var bz: Dictionary = interiors._zone(player.global_position)
	_note("in Berkman Hall's floor 2 Innerlink corridor (zone: %s)" % String(bz.get("text", "none")).substr(0, 40),
		player.global_position.distance_to(Vector3(70.2, 4.6, -51.4)) < 0.6 and String(bz.get("text", "")).begins_with("Berkman Hall, floor 2"))
	await _walk([Vector2(66.0, -51.4)], 1.5)
	player.yaw = PI / 2.0
	await _snap("lib_15_berkman_passage_to_library")
	await _walk([Vector2(42.8, -51.4), Vector2(42.8, -62.3), Vector2(37.5, -62.3), L(52.0, 23.2)], 2.5)
	player.yaw = _yaw_to(-1, 0)
	await _snap("lib_16_passage_back_to_library")
	await _walk([L(44.0, 23.2), L(39.0, 23.2)], 2.0)
	await _wait(0.5)
	_note("back in the library, floor 2 (F2 drawn, library zone)", absf(player.global_position.y - 4.6) < 0.3 and n.get_node("Frame/F2").visible
		and String(interiors._zone(player.global_position).get("text", "")).begins_with("Michael Schwartz Library (Rhodes Tower), floor 2"))
	# 6. The elevator to floor 3.
	await _walk([L(3.0, 22.8), L(3.0, 11.6), L(-4.8, 7.6), L(-5.0, -1.0), L(-5.0, 0.1)], 3.0)
	_note("at the floor 2 elevator landing", interiors._lift == lift and interiors._lift_floor == 1)
	interiors._use()
	await _until(func(): return lift.at == 1 and lift.state == "open", 40.0)
	await _walk([L(-2.9, 0.1)], 1.4)
	await _wait(0.4)
	interiors.ride(2)
	await _until(func(): return lift.at == 2 and lift.state == "open", 40.0)
	_note("rode to floor 3 (8.6 m)", absf(player.global_position.y - 8.6) < 0.3)
	# 7. Floor 3 ("Create & Collaborate on 3"): M-N stacks, video conference rooms, carrels, the Writers' Lab.
	await _walk([L(-6.0, 0.1), L(-5.0, -1.0), L(-5.0, -15.8)], 2.5)
	player.yaw = _yaw_to(-1, 0)
	await _snap("lib_17_f3_stacks_m_n")
	_note("the stacks are not a study spot", not feat.is_study_spot(L3(-20.0, 8.7, -12.0)))
	_note("floor 3 tables are a study spot (school hook)", feat.is_study_spot(L3(-30.0, 8.7, 7.0)))
	await _walk([L(0.1, -15.0), L(0.1, -17.5)], 2.0)
	player.yaw = _yaw_to(-0.3, -1)
	await _snap("lib_18_f3_video_conference_rooms")
	await _walk([L(0.1, -20.6)], 1.2, _yaw_to(0, -1))
	_note("in video conference room RT 305 I (a study room)", feat.is_study_spot(player.global_position))
	await _snap("lib_19_f3_group_room_inside")
	await _walk([L(0.1, -17.5), L(0.1, -15.0), L(20.0, -13.2)], 2.5)
	player.yaw = _yaw_to(1, 0)
	await _snap("lib_20_f3_carrels")
	await _walk([L(18.4, -8.0), L(18.4, 4.9), L(30.0, 4.9), L(30.0, 14.2), L(31.3, 15.5), L(31.3, 20.55), L(33.2, 20.55)], 2.5)
	player.yaw = _yaw_to(1, 0.2)
	await _snap("lib_21_f3_writers_lab")
	# 8. The stair to floor 4: closed for construction, a hoarding past the landing.
	await _walk([L(31.3, 20.55), L(31.3, 15.5), L(30.0, 14.2), L(30.0, 4.9), L(18.4, 4.9), L(18.4, -2.0), L(11.5, -2.0), L(11.5, 6.15), L(14.2, 6.15), L(16.4, 5.6), L(16.4, -0.3), L(14.1, -0.3), L(14.1, 5.8), L(14.1, 6.15), L(11.6, 6.15)], 2.0)
	_note("up the stair to floor 4 (12.6 m)", absf(player.global_position.y - 12.6) < 0.3)
	await _walk([L(10.4, 4.2)], 1.0)
	player.yaw = _yaw_to(-1, 0.05)
	await _snap("lib_22_f4_closed")
	await _push(L(2.0, 5.0), 4.0)
	_note("the hoarding stops you (floor 4 closed)", _local(player.global_position).x > 9.2)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


func _note(what: String, ok: bool) -> void:
	var p := player.global_position if player else Vector3.ZERO
	var line := "TOUR %-4s %s  at (%.1f, %.2f, %.1f)  t=%.1fs" % ["ok" if ok else "FAIL", what, p.x, p.y, p.z, Time.get_ticks_msec() / 1000.0]
	if not ok:
		_fails += 1
	_log.append(line)
	print(line)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(f: Callable, timeout: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < timeout * 1000.0:
		await get_tree().physics_frame


func _walk(pts: Array, speed := 2.0, yaw = null) -> void:
	for q in pts:
		var t0 := Time.get_ticks_msec()
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.15 or Time.get_ticks_msec() - t0 > 25000:
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = yaw if yaw != null else atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		if Time.get_ticks_msec() - t0 > 25000:
			var col := player.get_last_slide_collision()
			var hit := ""
			if col:
				var cn: Node = col.get_collider()
				hit = " against %s at (%.1f, %.2f, %.1f)" % [str(cn.get_path()) if cn else "?", col.get_position().x, col.get_position().y, col.get_position().z]
			_note("stuck walking to (%.1f, %.1f)%s" % [q.x, q.y, hit], false)
			break
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


## Drive towards q for s seconds (expecting to be stopped by a wall); no failure if it does not get there.
func _push(q: Vector2, s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		var p := player.global_position
		var d := Vector2(q.x - p.x, q.y - p.z).normalized() * 2.0
		player.drive = Vector3(d.x, 0, d.y)
		player.yaw = atan2(-d.x, -d.y)
		await get_tree().physics_frame
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)
