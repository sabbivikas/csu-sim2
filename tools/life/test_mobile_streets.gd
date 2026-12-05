extends SceneTree
## godot --headless --path . -s tools/life/test_mobile_streets.gd
## Real street network and vehicle nodes, deterministic camera and process intervals.
const Campus := preload("res://scripts/features/traffic.gd")
const Traffic := preload("res://scripts/downtown/street_traffic.gd")
const Rail := preload("res://scripts/downtown/street_rail.gd")
const Walk := preload("res://scripts/downtown/street_crowd.gd")

class World extends Node:
	var _args := {}
	var features := {}
	var _hud_scale := 1.0
	var _hud_layer := CanvasLayer.new()
	var interiors := {"outdoor_on":true,"inside":false}
	var streamer := {"starting":false,"phone":true} # main's polish reads streamer.phone in traffic.gd
	var player := Node3D.new()
	var mobile := true
	func _is_phone() -> bool:
		return mobile

class District extends Node:
	var street_crowd
	var street_rail

class Museum extends Node:
	var _rooms: Node

const Riders := preload("res://scripts/life/streets/event_riders.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := World.new()
	root.add_child(world)
	world.add_child(world.player)
	world.add_child(world._hud_layer)
	var district := District.new()
	world.add_child(district)
	var life := Node.new()
	life.name = "Life"
	district.add_child(life)
	var museum := Museum.new()
	museum.name = "museum"
	life.add_child(museum)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(-1181, 2, 614)
	cam.current = true
	world.player.position = cam.position - Vector3.UP * 2
	await process_frame
	var data := load("res://scripts/downtown/street.res")
	var traffic := Traffic.new()
	district.add_child(traffic)
	traffic.set_process(false)
	traffic.set_physics_process(false)
	Clock.set_local("2026-12-06T17:15")
	traffic.setup(world, data.get_meta("net"), data.get_meta("life"))
	check(traffic.draw == 195 and traffic.park_draw == 130, "phone ranges")
	for i in 30:
		traffic._process(1.0/60)
	check(not traffic.sim.asleep and not traffic.counts().is_empty(), "live Rocket gate fleet")
	# Put a real car behind the player, then turn the camera. The collision
	# pool and walker crossing lookup must continue to see the car behind the player.
	for v in traffic.sim.fleet:
		v.active = false
	var car = traffic._batch[0][0]
	car.active = true
	car.x = cam.position.x
	car.z = cam.position.z + 12
	traffic._draw(cam)
	traffic._physics_process(1.0/60)
	check(traffic._mmi[0].multimesh.visible_instance_count == 0, "no draw for rear vehicle")
	check(traffic.blocks(car.x,car.z) and traffic._bodies[0].position.y > 0, "rear vehicle remains solid")
	cam.rotation.y = PI
	traffic._draw(cam)
	check(traffic._mmi[0].multimesh.visible_instance_count == 1, "turn reveals same car")
	var rail := Rail.new()
	district.add_child(rail)
	rail.set_process(false)
	rail.set_physics_process(false)
	rail.setup(world, data.get_meta("rail"), data.get_meta("life"))
	rail._process(0.1)
	# Place the test clock on an above-ground stretch of an actual route.
	var line: Dictionary = rail.lines.filter(func(l): return l.hidden.is_empty() and l.len > 160).front()
	rail.lines.assign([line])
	var head: float = line.legs[0].t1 * 0.5
	line.base = Clock.unix() - head
	var center := rail._at(line, rail.where(line, head).x - float(rail.SPEC[line.model].len) * 0.5)
	var gate_eye := cam.position
	cam.position = Vector3(center.x, 2, center.y + 30)
	cam.rotation.y = 0
	world.player.position = Vector3(center.x,0,center.y)
	rail._process(0.05)
	check(not rail.cars_now.is_empty() and rail._mmi[line.model].multimesh.visible_instance_count > 0, "scheduled train in view")
	cam.rotation.y = PI
	rail._process(0.05)
	rail._physics_process(0.05)
	check(not rail.cars_now.is_empty() and rail._bodies[0].position.y > 0 and rail._mmi[line.model].multimesh.visible_instance_count == 0, "rear train remains solid and informs road traffic")
	cam.position = gate_eye
	world.player.position = gate_eye - Vector3.UP * 2
	var shared := Crowd.new()
	world.add_child(shared)
	shared.set_process(false)
	traffic.riders = Riders.new()
	traffic.riders.setup(traffic, shared, true)
	var platform: Dictionary = traffic.riders.platforms[0]
	cam.position = platform.xf.origin + Vector3.UP * 2
	world.player.position = platform.xf.origin
	traffic._mobile_riders(0.1, cam, false)
	check(traffic.riders.stats.active > 0, "nearby platform uses normal service")
	cam.position = gate_eye
	world.player.position = gate_eye - Vector3.UP * 2
	var walk := Walk.new()
	district.add_child(walk)
	walk.main = world
	walk.phone = true
	walk.paths = [PackedVector2Array([Vector2.ZERO,Vector2.ONE])]
	var rider_frame: int = traffic.riders._frame
	var before: int = traffic.sim._frame
	var bus_before: float = traffic.sim.bus_t
	cam.set_cull_mask_value(1,false)
	for i in 120:
		traffic._process(1.0/60)
		traffic._physics_process(1.0/60)
		rail._process(1.0/60)
		walk.tick_dt(1.0/60,true,false)
	var steps: int = traffic.sim._frame - before
	var service_seconds: float = traffic.sim.bus_t - bus_before
	check(steps >= 9 and steps <= 11 and absf(service_seconds-2) < 0.21, "hidden simulation advances bus service on coarse steps")
	check(not traffic._mmi[0].visible and not traffic._park_mmi[0].visible and traffic._near_spots.is_empty(), "bowl hides moving and parked submissions")
	check(traffic._bodies[0].position.y < -50 and walk._indoors, "street collisions and walkers leave isolated bowl")
	check(traffic.riders.stats.active == 0 and traffic.riders._frame-rider_frame <= 5, "hidden riders switch to virtual arrivals")
	check(rail.asleep and rail.cars_now.is_empty() and not rail._mmi.red.visible, "rail presentation sleeps")
	cam.set_cull_mask_value(1,true)
	world.player.position.y = 125
	museum._rooms = museum
	traffic._process(0.1)
	check(traffic._street_hidden, "stacked Rock Hall with ordinary camera mask")
	museum._rooms = null
	world.player.position.y = 0
	world.interiors.inside = true
	traffic._process(0.1)
	check(not traffic._street_hidden and traffic._park_at == Vector2(cam.position.x, cam.position.z), "window view wakes traffic")
	var desktop := Traffic.new()
	world.mobile = false
	district.add_child(desktop)
	desktop.setup(world, data.get_meta("net"), data.get_meta("life"))
	check(desktop.draw == 450 and desktop.park_draw == 260, "desktop ranges")
	world.mobile = true
	world.interiors.inside = false
	var campus := Campus.new()
	world.add_child(campus)
	campus.setup(world)
	for i in 120:
		campus._process(1.0/60)
	check(campus._mobile_remote and not campus.is_physics_processing() and not campus._mmi[0].visible, "Rocket gate is beyond campus draw and collision reach")
	check(absf(campus.sim.bus_t-2) < 0.21, "remote campus timetable keeps advancing")
	world.player.position = Vector3.ZERO
	campus._process(0.1)
	check(not campus._mobile_remote and campus.is_physics_processing(), "player in reach retains campus collision even with detached camera")
	cam.position = Vector3.ZERO
	cam.set_cull_mask_value(1,false)
	campus._process(0.1)
	check(campus._mobile_remote, "private arena layer suppresses campus even inside network bounds")
	cam.set_cull_mask_value(1,true)
	campus._process(0.1)
	check(not campus._mobile_remote and campus._mmi[0].visible, "return restores campus presentation")
	print("MOBILE STREETS: ", steps, " hidden fleet steps in 120 frames, ", snappedf(service_seconds,.001), " bus seconds; ", failures, " failures")
	world.free()
	Crowd.release()
	quit(1 if failures else 0)
