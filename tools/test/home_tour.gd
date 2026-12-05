extends Node
## A walk through 1900 Euclid Lofts and apartment 301 (tools/interiors/lofts.gd, scripts/features/home.gd), driven
## like the keys would (player.drive), with checks and screenshots.
##   godot --path . --resolution 1280x720 -- --tour=day --tour-script=res://tools/test/home_tour.gd \
##         --tour-out=shots/home --time=2026-12-03T14:00
##   ... --tour=night --time=2026-12-03T23:55     (roommates asleep, the city at night through the windows)
## Prints TOUR lines; writes <out>/tour_log_<which>.txt.

var main: Node
var which := "day"
var out_dir := "shots/home"
var player: CharacterBody3D
var interiors: Node
var home: Node
var _log: Array = []
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	home = main.features.get("home")
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_od())
	# Stand on the pavement by the street door while the interior streams in.
	var c: Vector3 = Vector3(-187.77, 0.3, 136.5)
	_place(c + Vector3(-0.14, 0, -2.5), 0.0)
	var t0 := Time.get_ticks_msec()
	while home.root == null and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	_note("lofts chunk loaded", home.root != null)
	if home.root == null:
		return _end()
	if which == "night":
		await _night()
	else:
		await _day()
	_end()


func _end() -> void:
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(_od().path_join("tour_log_%s.txt" % which), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit()


func W(u: float, y: float, v: float) -> Vector3:
	return home.W(u, y, v)


func P2(u: float, v: float) -> Vector2:
	var p: Vector3 = home.W(u, 0, v)
	return Vector2(p.x, p.z)


func _day() -> void:
	var H: float = home.H
	var Y3: float = home.Y3
	# 1. In from the pavement, walked.
	_place(W(0, 0.3, -3.5), home.yaw_of(0, 1))      # past the street-door zone (v -3.2 to 0.25)
	await _wait(1.0)
	await _snap("00_street_door")
	_note("outside before the door", not interiors.inside)
	await _walk([P2(0, 0.0), P2(0, 2.5)])
	_note("walked in through the street door (collision switched)", interiors.inside)
	await _walk([P2(0.3, 3.5)], 1.4, home.yaw_of(0, 1))
	await _snap("01_lobby_walk")
	await _cam_snap("02_lobby", W(1.2, 1.65, 1.0), W(-1.0, 1.4, 12.0), 70.0)
	await _cam_snap("03_lobby_elevator", W(-2.5, 1.6, 3.0), W(4.0, 1.2, 8.0), 70.0)
	# 2. The stair to floor 2.
	await _walk([P2(-2.5, 5.8), P2(-4.9, 5.8), P2(-4.9, 6.4)])
	_note("on the stair landing, floor 1", absf(player.global_position.y - 0.0) < 0.3)
	await _walk([P2(-4.9, 10.9)], 1.4)
	_note("half landing (%.2f m)" % (H / 2.0), absf(player.global_position.y - H / 2.0) < 0.35)
	await _walk([P2(-6.3, 10.9), P2(-6.3, 8.5)], 1.4)
	await _snap("04_stair")
	await _walk([P2(-6.3, 6.0), P2(-5.0, 5.8)], 1.4)
	_note("up the stair to floor 2 (%.2f m)" % H, absf(player.global_position.y - H) < 0.3)
	# 3. The elevator to floor 3.
	await _walk([P2(-3.0, 5.8), P2(2.8, 7.3)])
	var lift: Node3D = home.lift
	_note("at the elevator landing, floor 2", lift.landing_near(player.global_position) == 1)
	await _wait(0.3)
	_note("prompt says call", home.prompt.visible and home.prompt.text.contains("Call"))
	home._use()
	await _until(func(): return lift.at == 1 and lift.state == "open", 40.0)
	await _walk([P2(5.3, 7.3)], 1.4)
	await _wait(0.4)
	_note("in the car; eight floor buttons shown", lift.player_in_car(player.global_position) and home.lift_bar.visible)
	home._ride(7)
	await _until(func(): return lift.car.position.y > H * 4.0, 30.0)
	await _snap("05_elevator_riding")
	await _until(func(): return lift.at == 7 and lift.state == "open", 40.0)
	_note("elevator to floor 8 (%.2f m)" % (7 * H), absf(player.global_position.y - 7 * H) < 0.3)
	home._ride(2)
	await _until(func(): return lift.at == 2 and lift.state == "open", 40.0)
	_note("elevator back to floor 3 (%.2f m)" % Y3, absf(player.global_position.y - Y3) < 0.3)
	# 4. The floor 3 corridor.
	await _walk([P2(2.8, 7.3), P2(-2.0, 12.9), P2(-8.0, 13.0)])
	await _cam_snap("06_corridor_floor3", W(-5.0, Y3 + 1.6, 13.0), W(-31.0, Y3 + 1.2, 13.0), 65.0)
	await _walk([P2(-21.5, 13.0)])
	await _wait(0.8)
	# In past the island: its stools (and whoever sits on one) are solid since the physics round (3 Dec 2026).
	await _walk([P2(-21.5, 11.0), P2(-21.9, 10.2), P2(-21.9, 9.4)])
	var z: Dictionary = interiors._zone(player.global_position)
	_note("in apartment 301 (%s)" % String(z.get("text", "")).substr(0, 40), String(z.get("text", "")).begins_with("Apartment 301"))
	_note("roommates drawn", home._mates_node != null and home._mates_node.visible)
	_note("outdoors drawn for the windows", interiors.outdoor_on)
	await _snap("07_apt_walk")
	await _cam_snap("08_apt_hall_kitchen", W(-24.6, Y3 + 1.7, 1.2), W(-18.0, Y3 + 0.8, 10.5), 75.0)
	await _cam_snap("09_apt_hall_from_door", W(-21.6, Y3 + 1.7, 11.3), W(-21.0, Y3 + 1.0, 0.5), 75.0)
	await _cam_snap("10_bedroom1", W(-27.2, Y3 + 1.9, 4.1), W(-30.5, Y3 + 0.8, 1.0), 80.0)
	await _cam_snap("11_bedroom2", W(-27.2, Y3 + 1.9, 8.1), W(-30.5, Y3 + 0.8, 5.0), 80.0)
	await _cam_snap("12_bathroom1", W(-25.6, Y3 + 1.7, 9.3), W(-30.5, Y3 + 0.6, 9.3), 85.0)
	await _cam_snap("13_fireplace", W(-20.2, Y3 + 1.5, 3.6), W(-18.0, Y3 + 0.7, 0.8), 70.0)
	# 5. A window view: the real city at this height, looking north up East 19th / across Euclid.
	await _walk([P2(-23.2, 9.0), P2(-23.2, 6.0), P2(-23.4, 1.3)])      # clear of the sofa's back and the corner bed
	await _cam_snap("14_window_view_north", W(-23.8, Y3 + 1.6, 1.0), W(-23.8, Y3 + 1.0, -60.0), 70.0)
	await _cam_snap("15_window_view_west", W(-30.2, Y3 + 1.6, 2.05), W(-90.0, Y3 - 2.0, 2.05), 70.0)
	# 6. The sofa and the TV.
	await _walk([P2(-21.0, 4.0), P2(-21.0, 5.2)])
	await _wait(0.3)
	_note("prompt says sit", home.prompt.visible and home.prompt.text.contains("Sit"))
	home._use()
	await _wait(1.5)
	_note("seated, TV bar shown", home.seated and home.tv_bar.visible)
	await _snap("16_sofa_tv_cam_rhodes")
	home.tune(1)
	await _wait(1.2)
	await _snap("17_sofa_tv_cam_euclid")
	await _euclid_cam_check()
	home.tune(1)
	await _wait(1.2)
	await _snap("18_sofa_tv_cam_krenzler")
	home.tune(1)
	await _wait(1.0)
	_note("weather channel", home.channels[home.channel].kind == "weather")
	await _snap("19_sofa_tv_weather")
	home.tune(1)
	await _wait(1.0)
	_note("live channel card on desktop", home.channels[home.channel].kind == "stream")
	await _snap("20_sofa_tv_live_card")
	home.stand()
	await _wait(0.5)
	_note("stood up", not home.seated and player.cam.current)
	await _cam_snap("21_roommates_day", W(-18.3, Y3 + 2.2, 2.0), W(-23.0, Y3 + 0.6, 7.5), 80.0)


func _night() -> void:
	var Y3: float = home.Y3
	_place(W(-21.0, Y3 + 0.1, 9.5), home.yaw_of(0, -1))
	interiors.set_inside(true)
	home._hour_override = 23.9
	# Everyone heads to bed (two owls stay up until 1 am, as in lofts.js); wait for the sleepers to lie down.
	await _until(func(): return home.mates.filter(func(m): return m.doing == "sleep" and m.lie > 0.95).size() >= 5, 60.0)
	var asleep: int = home.mates.filter(func(m): return m.doing == "sleep" and m.lie > 0.95).size()
	_note("roommates asleep at 11:54 pm: %d of 7 (5 expected; 2 night owls up until 1 am)" % asleep, asleep == 5)
	await _cam_snap("30_night_bedroom1", W(-27.2, Y3 + 1.9, 4.1), W(-30.0, Y3 + 0.6, 1.4), 85.0)
	await _cam_snap("31_night_bedroom2", W(-27.2, Y3 + 1.9, 8.1), W(-30.0, Y3 + 0.6, 5.5), 85.0)
	await _cam_snap("32_night_hall", W(-24.6, Y3 + 1.7, 1.2), W(-18.0, Y3 + 0.8, 10.5), 75.0)
	await _cam_snap("33_night_window", W(-23.8, Y3 + 1.6, 1.0), W(-23.8, Y3 + 0.5, -60.0), 70.0)
	home._hour_override = 1.5
	await _until(func(): return home.mates.filter(func(m): return m.doing == "sleep" and m.lie > 0.95).size() >= 7, 60.0)
	var all: int = home.mates.filter(func(m): return m.doing == "sleep" and m.lie > 0.95).size()
	_note("all seven asleep at 1:30 am: %d" % all, all == 7)
	await _cam_snap("34_night_all_asleep", W(-27.2, Y3 + 1.9, 4.1), W(-30.0, Y3 + 0.6, 1.4), 85.0)
	home._hour_override = 7.5
	await _until(func(): return home.mates.filter(func(m): return m.doing == "sleep").size() == 0, 30.0)
	_note("up at 7:30 am", home.mates.filter(func(m): return m.doing == "sleep").size() == 0)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


func _note(what: String, ok: bool) -> void:
	var p := player.global_position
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
			if d.length() < 0.15:
				break
			if Time.get_ticks_msec() - t0 > 9000:
				var col := player.get_last_slide_collision()
				var hit := ""
				if col:
					hit = " against %s at (%.1f, %.2f, %.1f)" % [str(col.get_collider()), col.get_position().x, col.get_position().y, col.get_position().z]
				_note("stuck walking to (%.1f, %.1f)%s" % [q.x, q.y, hit], false)
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = yaw if yaw != null else atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.6)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_od().path_join(name + ".png"))
	print("TOUR shot %s" % name)


func _cam_snap(name: String, eye: Vector3, look: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 16000.0
	cam.fov = fov
	main.add_child(cam)
	cam.look_at_from_position(eye, look)
	cam.current = true
	await _snap(name)
	cam.queue_free()
	if home.seated and home._sofa_cam:
		home._sofa_cam.current = true
	else:
		player.cam.current = true


## The Euclid Avenue channel: its camera has a clear view (no wall within 80 m), and the street with its traffic and
## the HealthLine is in the picture. Saves the TV feed itself as 17b_tv_euclid_feed.png.
func _euclid_cam_check() -> void:
	var cam: Camera3D = home._cam
	var ch: Dictionary = home.channels[home.channel]
	_note("Euclid channel tuned (%s)" % ch.get("name", ""), String(ch.get("name", "")).contains("Euclid"))
	await RenderingServer.frame_post_draw
	home._cam_vp.get_texture().get_image().save_png(_od().path_join("17b_tv_euclid_feed.png"))
	var eye := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + fwd * 80.0))
	_note("Euclid cam: clear view ahead from (%.0f, %.0f, %.0f)%s" % [eye.x, eye.y, eye.z, "" if hit.is_empty() else " hit at %s" % str(hit.position)], hit.is_empty() and eye.y > 6.0)
	var tr = main.features.get("traffic")
	if tr == null:
		_note("traffic module loaded", false)
		return
	var cars := 0
	var buses := 0
	for k in tr._mmi.size():
		var mmi: MultiMeshInstance3D = tr._mmi[k]
		if mmi == null or mmi.multimesh == null:
			continue
		var mm := mmi.multimesh
		for i in mm.visible_instance_count:
			var p: Vector3 = mmi.global_transform * mm.get_instance_transform(i).origin
			if p.distance_to(eye) < 300.0 and cam.is_position_in_frustum(p):
				if k == 6:                 # scripts/traffic/sim.gd KINDS: index 6 is the HealthLine
					buses += 1
				else:
					cars += 1
	var stations := 0
	for st in tr.station_spots:
		if cam.is_position_in_frustum(Vector3(st.x, 1.0, st.z)) and Vector3(st.x, 1.0, st.z).distance_to(eye) < 300.0:
			stations += 1
	_note("Euclid cam shows traffic (%d vehicles, %d HealthLine buses) and %d HealthLine platform(s)" % [cars + buses, buses, stations], cars + buses >= 3 and stations >= 1)


## An absolute --tour-out stays where it is; a relative one is under the project (an absolute path once got "res://"
## put in front, so shots landed in the project and went into the web build as textures).
func _od() -> String:
	return out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path("res://" + out_dir)
