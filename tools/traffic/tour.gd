extends Node
## Traffic screenshots and checks (windowed):
##   godot --path . --resolution 1280x720 -- --tour=traffic --tour-script=res://tools/traffic/tour.gd \
##       --tour-out=shots/traffic --time=2026-12-03T08:05 --bus-at=1 --traffic-log
## Takes: Euclid at rush hour, a HealthLine bus standing at a station with its doors open, a queue at a red
## light, a car turning into a garage mouth. Prints TOUR lines (what was found, where) and a TRAFFIC summary.
## --tour=riders: HealthLine riders only (scripts/traffic/riders.gd): people waiting at the platform the next bus
## reaches, getting off, getting on, and walking away over the crossing:
##   godot --path . --resolution 1280x720 -- --tour=riders --tour-script=res://tools/traffic/tour.gd \
##       --tour-out=shots/healthline_riders --time=2026-12-02T12:20 --bus-at=1 --tour-tag=1220

var main: Node
var which := "traffic"
var out_dir := "shots/traffic"
var cam: Camera3D
var tr: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	if not main.features.has("traffic"):
		print("TOUR FAIL traffic feature not loaded")
		get_tree().quit(1)
		return
	tr = main.features["traffic"]
	get_tree().create_timer(420.0).timeout.connect(func(): print("TOUR FAIL timeout"); get_tree().quit(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	cam = Camera3D.new()
	cam.far = 16000.0
	cam.near = 0.25
	cam.fov = 55.0
	main.add_child(cam)
	cam.current = true
	main.streamer.target = cam
	main.player.frozen = true
	for s in tr.station_spots:
		print("TOUR station %s at (%.1f, %.1f) heading %.2f" % [s.name, s.px, s.pz, s.heading])
	if which == "riders":
		await _riders()
		get_tree().quit()
		return
	# 1. Euclid at rush hour, from above the street near the Student Center.
	await _look(Vector3(-60, 14, 95), Vector3(60, 0, 75), 4.0)
	await _snap("01_euclid_rush_hour")
	# 2. A HealthLine bus at a station, doors open.
	var found := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000:
		for b in tr.buses_at_stations():
			if b.doors:
				found = b
		if found:
			break
		await get_tree().create_timer(0.5).timeout
	if found:
		var v = _vehicle_near(found.x, found.z)
		var h: float = v.heading
		var side := Vector3(cos(h), 0, -sin(h))       # the platform (median) side of the bus
		var fwd := Vector3(sin(h), 0, cos(h))
		var at := Vector3(found.x, 0, found.z)
		print("TOUR bus at station %s (%.1f, %.1f)" % [found.name, found.x, found.z])
		await _look(at + side * 8.0 + fwd * 13.0 + Vector3(0, 3.0, 0), at - fwd * 3.0 + Vector3(0, 1.4, 0), 1.0)
		await _snap("02_healthline_at_station")
	else:
		print("TOUR FAIL no bus stood at a station with open doors in 240 s")
	# 3. A queue at a red light: the signal with the most vehicles standing within 45 m on a red approach.
	var best := -1
	var best_n := 0
	var best_dir := Vector2.ZERO
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and best_n < 3:
		for si in tr.signals.size():
			var S: Dictionary = tr.signals[si]
			var n := 0
			var dsum := Vector2.ZERO
			for v in tr.sim.fleet:
				if v.active and v.speed < 0.2 and v.stop_ref != null and v.stop_ref.sig == si and tr.light(si, v.stop_ref.axis) == 2:
					if Vector2(v.x - S.x, v.z - S.z).length() < 60.0:
						n += 1
						dsum += Vector2(v.x - S.x, v.z - S.z)
			if n > best_n:
				best_n = n
				best = si
				best_dir = dsum.normalized()
		await get_tree().create_timer(0.5).timeout
	if best >= 0:
		var S: Dictionary = tr.signals[best]
		var c := Vector3(S.x, 0, S.z)
		var back := Vector3(best_dir.x, 0, best_dir.y)
		var right := Vector3(-back.z, 0, back.x)
		print("TOUR red queue of %d at signal %d (%.1f, %.1f)" % [best_n, best, S.x, S.z])
		await _look(c - back * 6.0 + right * 14.0 + Vector3(0, 9, 0), c + back * 22.0, 0.6)
		await _snap("03_red_light_queue")
	else:
		print("TOUR FAIL no queue at a red light found")
	# 4. A garage mouth with a car going in or out (else the Central Garage mouth on E 21st).
	var gv = null
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		for v in tr.sim.fleet:
			if v.active and v.visit != null and v.visit.progress > 0.15 and v.visit.progress < 0.7:
				gv = v
				break
		if gv != null:
			break
		await get_tree().create_timer(0.2).timeout
	var g: Dictionary = gv.visit.gate if gv != null else tr.sim.garages[0]
	var mouth := Vector3(g.mx, 0, g.mz)
	var u := Vector3(g.ux, 0, g.uz)
	var r := Vector3(-u.z, 0, u.x)
	print("TOUR garage %s mouth (%.1f, %.1f), car %s" % [g.code, g.mx, g.mz, "moving" if gv != null else "none in 90 s"])
	await _look(mouth - u * 9.0 + r * 6.0 + Vector3(0, 3.2, 0), mouth + Vector3(0, 1, 0), 0.4)
	await _snap("04_garage_entrance")
	print("TOUR summary %s stats %s" % [JSON.stringify(tr.counts()), JSON.stringify(tr.sim.stats)])
	get_tree().quit()


## HealthLine riders: the platform the first bus will reach next; waiting, alighting, boarding, walking away.
func _riders() -> void:
	var R = tr.riders
	if R == null:
		print("TOUR FAIL no riders (riders.gd not set up)")
		return
	var tag := String(main._args.get("tour-tag", ""))
	var pre := tag + "_" if tag != "" else ""
	var fails := 0
	var P = null
	var bus = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 200000 and P == null:
		for v in R.buses:
			if not v.active or v.station != null:
				continue
			var fwd := Vector2(sin(v.heading), cos(v.heading))
			for Q in R.platforms:
				var d := Vector2(Q.x - v.x, Q.z - v.z)
				if absf(wrapf(Q.xf.basis.get_euler().y - v.heading, -PI, PI)) < 0.4 and d.dot(fwd) > 60.0 and d.length() < 220.0:
					P = Q
					bus = v
					break
			if P != null:
				break
		await get_tree().create_timer(0.25).timeout
	if P == null:
		print("TOUR FAIL no bus approached a platform in 200 s")
		return
	var xf: Transform3D = P.xf
	print("TOUR riders platform %s (%.1f, %.1f), crossing %d, rate %.2f/min" % [P.name, xf.origin.x, xf.origin.z, P.cross, R.stats.rate])
	# 1. Waiting.
	await _look(xf * Vector3(6.0, 2.6, 13.0), xf * Vector3(-0.4, 0.9, -1.0), 2.0)
	var n := 0
	for r in P.riders:
		if r.mode in ["stand", "sit"]:
			n += 1
	print("TOUR riders waiting %d (%d bodies at the platform, rate %.2f/min)" % [n, P.riders.size(), R.stats.rate])
	if n < 2:
		print("TOUR FAIL fewer than 2 riders waiting")
		fails += 1
	await _snap(pre + "01_waiting")
	# 2. The bus pulls in and opens its doors: people get off.
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000 and not (P.bus != null and P.bus.doors):
		await get_tree().process_frame
	if P.bus == null:
		print("TOUR FAIL the bus did not stop at %s" % P.name)
		return
	if P.out_n == 0:
		P.out_n = 3
		print("TOUR riders nobody was getting off: 3 set for the shot")
	var out0: int = R.stats.alighted
	var board0: int = R.stats.boarded
	cam.look_at_from_position(xf * Vector3(5.5, 2.4, 11.0), xf * Vector3(-1.4, 1.1, 1.5))
	while P.bus != null and P.visit_t < 2.2:
		await get_tree().process_frame
	await _snap(pre + "02_alighting")
	# 3. Boarding.
	while P.bus != null and P.visit_t < 1.6 + ceilf(P.out_n / 3.0) * 1.1 + 2.2:
		await get_tree().process_frame
	await _snap(pre + "03_boarding")
	var held := 0.0
	while P.bus != null:
		held = maxf(held, P.bus.dwell)
		await get_tree().process_frame
	print("TOUR riders bus left after %.1f s at the platform: %d got off, %d got on (all platforms in range)" % [held, R.stats.alighted - out0, R.stats.boarded - board0])
	if R.stats.alighted - out0 < 1:
		print("TOUR FAIL nobody got off")
		fails += 1
	if R.stats.boarded - board0 < mini(n, 1):
		print("TOUR FAIL nobody got on")
		fails += 1
	var left := 0
	for r in P.riders:
		if r.then == "board":
			left += 1
	if left > 0:
		print("TOUR FAIL %d riders still boarding after the bus left" % left)
		fails += 1
	# 4. The people who got off walk away over the crossing.
	if P.cross >= 0:
		var m: Vector3 = P.mid
		var fwd := xf.basis * Vector3(0, 0, P.end)
		cam.look_at_from_position(m - fwd * 14.0 + xf.basis * Vector3(9.0, 0, 0) + Vector3(0, 6.5, 0), m + fwd * 2.0 + Vector3(0, 0.5, 0))
		var tw := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tw < 30000:     # until someone who got off is on the crossing
			var on := false
			for r in P.riders:
				if r.then == "leave" and r.wi >= 4:
					on = true
			if on:
				break
			await get_tree().process_frame
		await get_tree().create_timer(1.5).timeout
		await _snap(pre + "04_walking_away")
	var w := 0
	for r in P.riders:
		if r.then == "leave":
			w += 1
	print("TOUR riders after: %d walking away, stats %s" % [w, JSON.stringify(R.stats)])
	print("TOUR riders %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))


func _side3(u: Vector3) -> Vector3:
	return Vector3(-u.z, 0, u.x)


func _vehicle_near(x: float, z: float):
	for v in tr.sim.fleet:
		if v.active and Vector2(v.x - x, v.z - z).length() < 0.5:
			return v
	return tr.sim.fleet[0]


func _look(from: Vector3, to: Vector3, settle: float) -> void:
	cam.look_at_from_position(from, to)
	var planned: Array = main.streamer.ids_near(from, 300.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and not main.streamer.is_ready(planned.filter(func(id): return not id.begins_with("in_"))):
		await get_tree().process_frame
	await get_tree().create_timer(settle).timeout


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var p := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name])
	get_viewport().get_texture().get_image().save_png(p)
	print("TOUR shot ", p)
