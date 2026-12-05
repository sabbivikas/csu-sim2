extends Node
## A scripted walk through Berkman Hall for tests and screenshots (--tour=bh, --tour-out=DIR). It drives the
## player like the keys would (player.drive), so every step is real: in through the street door, along the floor 1
## corridor, up the north stair to floor 2, the north elevator to floor 3, along the floor 3 corridor, the elevator
## to floor 4, into BH 405. It prints a TOUR line at each step (with the player's height) and saves screenshots.
## Run windowed (not --headless) so there are pictures:
##   godot --path . -- --tour=bh --tour-out=shots/step3b --time=2026-12-03T14:00

var main: Node
var which := "bh"
var out_dir := "shots/tour"
var player: CharacterBody3D
var interiors: Node
var _log: Array = []
var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	interiors = main.interiors
	while main._playable_ms < 0 or not main.streamer.loaded.has("in_BH"):
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_od())
	var bh: Node3D = main.streamer.loaded["in_BH"]
	var e: Dictionary = bh.get_meta("entrances")[0]
	var lift: Node3D = bh.get_node("Lift_N")
	# 1. In from the street: start on the pavement outside the door, walk east into the lobby.
	var at: Vector3 = e.at
	_place(at + Vector3(-2.0, 0.3, 0.0), -PI / 2.0)
	await _wait(1.5)
	_note("street, outside the door", interiors.inside == false)
	await _walk([Vector2(at.x + 3.0, at.z), Vector2(36.5, at.z)])
	_note("in the lobby (walked in, collision switched)", interiors.inside)
	await _snap("01_lobby_walked_in")
	# 2. Floor 1: through the lobby's north opening, along the north corridor to the main corridor and the stair.
	await _walk([Vector2(38.5, -90.0), Vector2(38.5, -97.8), Vector2(69.0, -97.8), Vector2(70.2, -99.19), Vector2(73.0, -99.19)])
	_note("floor 1 stair landing", absf(player.global_position.y - 0.0) < 0.3)
	# 3. Up the stair: flight 1 north on the east half, the mid landing, flight 2 south on the west half.
	await _walk([Vector2(74.3, -99.5), Vector2(74.3, -101.2)], 1.4, 0.0)
	await _snap("02_stair_flight_up")
	await _walk([Vector2(74.3, -103.9), Vector2(72.9, -103.9)])
	_note("stair mid landing (2.3 m)", absf(player.global_position.y - 2.3) < 0.3)
	player.yaw = PI
	await _walk([Vector2(72.9, -101.5)], 1.4, PI)
	await _snap("03_stair_flight_2")
	await _walk([Vector2(72.9, -99.3)], 1.4, PI)
	_note("floor 2 stair landing (4.6 m)", absf(player.global_position.y - 4.6) < 0.3)
	# 4. The elevator, floor 2 to floor 3.
	await _walk([Vector2(71.6, -99.19), Vector2(71.0, -96.0)])
	_note("at the floor 2 elevator landing", interiors._lift == lift and interiors._lift_floor == 1)
	interiors._use()
	await _until(func(): return lift.at == 1 and lift.state == "open", 30.0)
	_note("elevator arrived at floor 2, doors open", lift.at == 1)
	await _walk([Vector2(73.4, -96.0)], 1.4, PI / 2.0)
	player.yaw = PI / 2.0
	await _wait(0.5)
	_note("in the car", interiors._lift == lift and interiors._lift_floor < 0)
	interiors.ride(2)
	await _until(func(): return lift.car.position.y > 6.6, 20.0)
	_note("riding, between floors 2 and 3 (car %.2f m)" % lift.car.position.y, player.global_position.y > 6.4)
	await _snap("04_elevator_riding")
	await _until(func(): return lift.at == 2 and lift.state == "open", 20.0)
	_note("arrived at floor 3 (8.8 m), doors open", absf(player.global_position.y - 8.8) < 0.3)
	await _snap("05_elevator_arrived_floor3")
	# 5. Floor 3: out of the car and south along the main corridor.
	await _walk([Vector2(70.2, -96.0), Vector2(70.2, -66.0)], 2.0, PI)
	await _snap("06_floor3_corridor")
	_note("floor 3 corridor", absf(player.global_position.y - 8.8) < 0.3)
	# 6. Back to the elevator, up to floor 4, into BH 405.
	await _walk([Vector2(70.2, -95.0), Vector2(71.0, -96.0)], 2.0)
	interiors._use()
	await _until(func(): return lift.at == 2 and lift.state == "open", 20.0)
	await _walk([Vector2(73.4, -96.0)], 1.4, PI / 2.0)
	await _wait(0.4)
	interiors.ride(3)
	await _until(func(): return lift.at == 3 and lift.state == "open", 30.0)
	_note("arrived at floor 4 (13.0 m)", absf(player.global_position.y - 13.0) < 0.3)
	await _walk([Vector2(70.2, -96.0), Vector2(70.2, -75.85), Vector2(67.0, -75.85), Vector2(64.2, -75.3)], 2.0)
	player.yaw = 0.0
	await _wait(0.6)
	_note("in BH 405, floor 4", interiors._zone(player.global_position).get("text", "").begins_with("BH 405"))
	await _snap("07_floor4_classroom_405")
	var cam := Camera3D.new()                   # a fixed camera in the back corner, for the whole room
	main.add_child(cam)
	cam.fov = 70.0
	cam.look_at_from_position(Vector3(67.6, 15.4, -75.0), Vector3(62.0, 13.6, -86.0))
	cam.current = true
	await _snap("08_floor4_classroom_405_wide")
	cam.queue_free()
	player.cam.current = true
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(_od().path_join("tour_log.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()
	get_tree().quit()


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


## Walk through points (x, z) at speed; face the way of travel unless a yaw is given.
func _walk(pts: Array, speed := 2.0, yaw = null) -> void:
	for q in pts:
		var t0 := Time.get_ticks_msec()
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.15 or Time.get_ticks_msec() - t0 > 20000:
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = yaw if yaw != null else atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		if Time.get_ticks_msec() - t0 > 20000:
			_note("stuck walking to (%.1f, %.1f)" % [q.x, q.y], false)
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _od().path_join(name + ".png")
	img.save_png(path)
	_log.append("SHOT %s" % path)
	print("SHOT ", path)


## An absolute --tour-out stays where it is; a relative one is under the project (an absolute path once got "res://"
## put in front, so shots landed in the project and went into the web build as textures).
func _od() -> String:
	return out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path("res://" + out_dir)
