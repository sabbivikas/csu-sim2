extends Node
## A full-world exterior tour using public sidewalk and lot positions only.
## godot --headless --fixed-fps 60 --path . -- --notitle --server=off --econ-offline --tour=streets --tour-script=res://tools/life/test_streets_visit.gd
var main: Node
var which := "streets"
var out_dir := ""
var fails := 0

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	var component = main.features.downtown.part.get_node("Life/event_streets")
	for shot in [
		["2026-12-06T11:45", Vector2(-845,-954), "browns", "arriving", "tailgate_canopies"],
		["2026-12-06T11:45", Vector2(-1922,-317), "browns", "arriving", "gate_walkers"],
		["2026-12-06T13:05", Vector2(-1922,-317), "browns", "in_progress", "walking"],
		["2026-12-06T16:20", Vector2(-1922,-317), "browns", "departing", "gate_walkers"],
		["2026-12-06T17:00", Vector2(-1208,635), "rocket", "arriving", "gate_walkers"],
		["2026-10-03T12:00", Vector2(-848,855), "guardians", "arriving", "gate_walkers"],
		["2026-12-05T19:00", Vector2(-515,160), "playhouse_square", "arriving", "gate_walkers"],
		["2026-12-20T11:45", Vector2(-845,-954), "", "quiet", ""],
	]:
		Clock.set_local(shot[0])
		var pos := Vector3(shot[1].x,0.15,shot[1].y)
		main.player.frozen = true
		main.player.global_position = pos
		main.player.velocity = Vector3.ZERO
		var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + 2.0 * Vector3.DOWN,1)
		query.exclude = [main.player.get_rid()]
		for frame in 1200:
			await get_tree().physics_frame
			if not main.player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				break
		main.player.frozen = false
		for frame in 150:
			await get_tree().physics_frame
		if not main.player.is_on_floor():
			fails += 1
			printerr("No walkable ground at ",pos)
		var state: Dictionary = component.stats()
		print("STREET VISIT ",shot[0]," ",state.venue," ",state.phase," ",state.activity_counts)
		if state.venue != shot[2] or state.phase != shot[3] or (shot[4] != "" and state.activity_counts.get(shot[4],0) <= 0):
			fails += 1
		if shot[3] == "quiet" and (state.activity_counts.tailgate_canopies or state.activity_counts.featured_fans or state.simulated_attendance):
			fails += 1
	print("STREET VISITS ",fails," failures")
	get_tree().quit(1 if fails else 0)
