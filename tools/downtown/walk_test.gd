extends Node
## The downtown walk test: the player walks a mapped route (data/downtown/walk_routes.json, tools/downtown/route.py)
## the way the keys would move it (player.drive), from campus to Public Square, on to the lake, round the Gateway
## district. Run in the whole game, headless:
##   godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-04T13:00 \
##       --tour=campus_to_lake --tour-script=res://tools/downtown/walk_test.gd --tour-out=DIR
## With a window (no --headless) and --strip=METRES it also saves a frame every METRES along the way
## (DIR/<route>_<nnn>.png), for the walk frame strips.
##
## Pass, for every step of the way:
##   - the safety net never fires (scripts/player.gd logs a fall: a hole in the ground or a way out of the world)
##   - there is ground within 0.4 m under the player's feet (a ray straight down, twice a second)
##   - the player's feet stay between -0.3 m and 1.2 m (streets are flat; a curb is 0.18 m)
##   - the player is never held up for more than 6 s by the map (a wall across the mapped way). Held up by a vehicle
##     or a person (stage 4: traffic stands at lights, and the walk pushes straight on) is counted apart, not a fail. A blocked spot is logged, the
##     player is put on the next point of the route, and the walk goes on, so one run finds every such spot.
## Prints TEST lines and writes DIR/<route>.json.

const SPEED := 6.0
const MASK := 1 | 4 | 16 | 32 | 64

var main: Node
var which := "campus_to_lake"
var out_dir := "shots/downtown/walk"
var player: CharacterBody3D


func _ready() -> void:
	_run.call_deferred()


func _abs(p: String) -> String:
	return p if p.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(p)


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/walk_routes.json"))
	var names: Array = all.routes.keys() if which == "all" else Array(which.split(","))
	var fails_total := 0
	for name in names:
		fails_total += await _walk(name, all.routes[name])
	print("TEST downtown walk DONE routes %d fails %d" % [names.size(), fails_total])
	get_tree().quit(1 if fails_total > 0 else 0)


func _walk(name: String, route: Dictionary) -> int:
	var pts := PackedVector3Array()
	for i in range(0, route.p.size(), 2):
		pts.append(Vector3(route.p[i], 0.0, route.p[i + 1]))
	var strip := float(main._args.get("strip", "0"))
	var res := {"route": name, "metres": 0.0, "falls": [], "holes": [], "blocked": [], "held": [], "y_min": INF, "y_max": -INF, "seconds": 0.0, "frames": 0}
	var falls0: int = player.falls.size()
	player.global_position = pts[0] + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	await _settle(pts[0])
	falls0 = player.falls.size()
	var t0 := Time.get_ticks_msec()
	var i := 1
	var since_ray := 0.0
	var stuck := 0.0
	var best := INF
	var walked := 0.0
	var next_shot := 0.0
	var shots := 0
	var last := player.global_position
	var sim_t := 0.0
	while i < pts.size():
		var p := player.global_position
		var to := Vector3(pts[i].x - p.x, 0, pts[i].z - p.z)
		var d := to.length()
		if d < 1.2:
			i += 1
			best = INF
			stuck = 0.0
			continue
		player.drive = to / d * SPEED
		if strip > 0.0:                   # for the frame strips the camera looks the way the walk is going
			player.yaw = lerp_angle(player.yaw, atan2(-to.x, -to.z), 0.04)
		await get_tree().physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		sim_t += dt
		p = player.global_position
		walked += Vector2(p.x - last.x, p.z - last.z).length()
		last = p
		res.y_min = minf(res.y_min, p.y)
		res.y_max = maxf(res.y_max, p.y)
		# held up?
		if d < best - 0.05:
			best = d
			stuck = 0.0
		else:
			stuck += dt
			if stuck > 6.0:
				var spot := {"at": [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)], "toward": [pts[i].x, pts[i].z], "left": snappedf(d, 0.1)}
				if _moving_thing_ahead(p, to / d):
					# stage 4: a vehicle standing at a light, or a person, is in the way (the walk pushes straight on
					# where a player would step round). Not a fault of the map: counted apart, the walk goes on.
					res.held.append(spot)
					print("HELD by traffic on %s at (%.1f, %.1f)" % [name, p.x, p.z])
				else:
					res.blocked.append(spot)
					print("BLOCKED on %s at (%.1f, %.1f), %.1f m short of point %d" % [name, p.x, p.z, d, i])
				player.global_position = pts[i] + Vector3(0, 0.3, 0)
				await _settle(pts[i])
				last = player.global_position
				stuck = 0.0
				best = INF
		since_ray += dt
		if since_ray >= 0.5:
			since_ray = 0.0
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.4, 0), MASK)
			q.exclude = [player.get_rid()]
			if player.get_world_3d().direct_space_state.intersect_ray(q).is_empty() and player.is_on_floor() == false and player.velocity.y < -0.5:
				res.holes.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)])
				print("HOLE on %s at (%.1f, %.2f, %.1f)" % [name, p.x, p.y, p.z])
		if strip > 0.0 and walked >= next_shot and DisplayServer.get_name() != "headless":
			next_shot += strip
			player.drive = Vector3.ZERO
			for k in 20:                  # let streaming and the camera settle for the frame
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			img.save_png(_abs(out_dir) + "/%s_%03d.png" % [name, shots])
			shots += 1
	player.drive = Vector3.ZERO
	for f in range(falls0, player.falls.size()):
		var a: Vector3 = player.falls[f].at
		res.falls.append([snappedf(a.x, 0.1), snappedf(a.y, 0.1), snappedf(a.z, 0.1)])
	res.metres = snappedf(walked, 1.0)
	res.seconds = snappedf(sim_t, 0.1)
	res.wall_seconds = (Time.get_ticks_msec() - t0) / 1000.0
	var y_bad: bool = res.y_min < -0.3 or res.y_max > 1.2
	var fails: int = res.falls.size() + res.holes.size() + res.blocked.size() + (1 if y_bad else 0)
	res["pass"] = fails == 0
	var f := FileAccess.open(_abs(out_dir) + "/%s.json" % name, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "\t"))
	f.close()
	print("TEST walk %s: %s  %.0f m in %.0f s game time; falls %d, holes %d, blocked %d, held by traffic %d, feet y %.2f to %.2f%s" % [
		name, "PASS" if fails == 0 else "FAIL", walked, sim_t, res.falls.size(), res.holes.size(), res.blocked.size(), res.held.size(), res.y_min, res.y_max,
		("; %d frames saved" % shots) if shots > 0 else ""])
	return fails


## Whether what holds the player up is a vehicle (the traffic's moving bodies) or a person (the crowd's bodies), not
## the map: rays ahead and to both sides at knee, waist and chest height.
func _moving_thing_ahead(p: Vector3, dir: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	for yaw in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var d := dir.rotated(Vector3.UP, yaw)
		for h in [0.4, 0.9, 1.4]:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, h, 0), p + Vector3(0, h, 0) + d * 2.0, MASK)
			q.exclude = [player.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit.collider is AnimatableBody3D or hit.collider is CharacterBody3D or (hit.collider is CollisionObject3D and (hit.collider.collision_layer & 32) != 0)):
				return true
	return false


## Wait until the ground under p has streamed in and the player stands on it.
func _settle(p: Vector3) -> void:
	player.drive = Vector3.ZERO
	var ground := false         # the start tile may still be streaming in: hold the player until there is ground
	for k in 1200:
		await get_tree().physics_frame
		if not ground:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -2.0, 0))
			q.exclude = [player.get_rid()]
			ground = not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
			player.global_position = p + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			continue
		if player.is_on_floor():
			return
		if player.global_position.y < -5.0:
			player.global_position = p + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
