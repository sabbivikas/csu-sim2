extends Node
## Housing tour (housing agent, 4 Dec 2026; docs/overnight/housing.md): the new player flow and a lease from start to
## eviction, with checks and a few screenshots, at the real current time and weather (no --time).
##   godot --path . --resolution 1280x720 -- --tour=housing --tour-script=res://tools/test/housing_tour.gd \
##         --tour-out=shots/housing --econ-offline --onboarding
## Uses the offline economy (scripts/econ/econ.gd running scripts/econ/housing_rules.gd). The player's saved offline
## world is kept aside and put back at the end. Rent due and eviction are reached by moving the lease's dates back
## (the rules run on real unix time). Prints TOUR lines; writes <out>/tour_log.txt.
## --tour=flow: the same checks without screenshots or walking (quick).

var main: Node
var which := "housing"
var out_dir := "shots/housing"
var player: CharacterBody3D
var econ: Node
var housing: Node
var onboarding: Node
var _log: Array = []
var _fails := 0
var _saved := {}
var _shots := true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	econ = main.features.get("economy")
	housing = main.features.get("housing")
	onboarding = main.features.get("onboarding")
	_shots = which != "flow"
	_note("economy, housing and onboarding parts loaded", econ != null and housing != null and onboarding != null)
	if econ == null or housing == null:
		return _end()
	while main._playable_ms < 0:
		await get_tree().process_frame
	await _until(func(): return econ.mode != "", 15.0)
	_note("economy mode decided: %s" % econ.mode, econ.mode == "offline")
	if econ.mode != "offline":
		return _end()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	# Keep the player's own offline world: in memory and in a backup file (put back at the end, or at the start of
	# the next tour if this one crashed).
	var C = load("res://scripts/ui/common.gd")
	var bak: String = C.load_text("csu.econ.v1.tour_backup")
	if bak != "":
		C.save_text(econ.STORE, bak)
		var j = JSON.parse_string(bak)
		if j is Dictionary and j.get("world") is Dictionary:
			econ._world = j.world
	_saved = econ._world.duplicate(true)
	C.save_text("csu.econ.v1.tour_backup", JSON.stringify({"v": 1, "pid": econ._pid, "world": _saved}))
	var Econ = load("res://scripts/econ/econ.gd")
	econ._world.players[econ._pid] = Econ.new_player(econ._pid, "Tour", _now(), econ._data)
	econ._world.units = {}
	econ._world.groups = {}
	econ._set_state(Econ.state_for(econ._world, econ._pid))
	if onboarding:
		onboarding._shown_find = false
		onboarding._step = ""
	# 1. New player: origin, then "find housing first".
	_note("no lease yet: has_lease() false", not housing.has_lease())
	await _until(func(): return onboarding._panel.visible and onboarding._step == "origin", 20.0)
	_note("onboarding asks domestic or international", onboarding._panel.visible and onboarding._step == "origin")
	if _shots:
		await _snap("00_origin")
	onboarding._origin("international")
	await _until(func(): return str(econ.me().get("origin", "")) == "international", 5.0)
	_note("origin set to international (F-1)", str(econ.me().get("origin", "")) == "international")
	await _until(func(): return onboarding._panel.visible and onboarding._step == "find", 20.0)
	_note("onboarding says find housing first", onboarding._step == "find" and onboarding._chip.visible)
	if _shots:
		await _snap("01_find_housing")
	onboarding._panel.visible = false
	# 2. Residence Life, Euclid Commons 198.
	var office: Dictionary = {}
	for o in housing.offices:
		if o.kind == "campus" and o.get("inside", false):
			office = o
	_note("Residence Life office known", not office.is_empty())
	if office.is_empty():
		return _end()
	_place(office.at + Vector3(0, 0.3, 0), 0.0)
	await _wait(2.0)
	await _until(func(): return main.streamer.loaded.has("in_HOUSING_EC"), 30.0)
	_note("Euclid Commons interior streamed in", main.streamer.loaded.has("in_HOUSING_EC"))
	await _wait(1.0)
	_note("at Residence Life: at_office() == campus", housing.at_office() == "campus")
	if _shots:
		await _snap("02_residence_life")
	housing.open_listings("campus")
	await _wait(1.0)
	if _shots:
		await _snap("03_listings")
	# 3. Sign alone for a Fenn Tower quad.
	var money0: int = econ.money()
	housing._req("housing.sign", {"building": "fenn", "type": "quad"})
	await _until(func(): return housing.has_lease(), 5.0)
	_note("signed: has_lease() true, lease %s" % econ.me().get("lease", ""), housing.has_lease())
	_note("paid deposit $200 + first month $1,206.00", money0 - econ.money() == 20000 + 120600)
	var hm: Dictionary = housing.home()
	_note("home() gives the unit and a place inside it", not hm.is_empty() and hm.at != Vector3.ZERO)
	if _shots:
		await _snap("04_signed")
	housing.close()
	# 4. Fenn Tower: street door, lobby, the stair, the corridor, the unit.
	var door: Dictionary = {}
	for d in housing._json("res://world/manifest_parts/housing.json").get("doors", []):
		if d.get("building", "") == "fenn":
			door = d
	_place(housing._v3(door.street) + Vector3(0, 0.3, 0), 0.0)
	await _until(func(): return main.streamer.loaded.has("in_HOUSING_FENN"), 30.0)
	_note("Fenn Tower interior streamed in", main.streamer.loaded.has("in_HOUSING_FENN"))
	var path: Array = door.get("path", [])
	var lobby: Vector3 = housing._v3(door.lobby)
	_place(lobby + Vector3(0, 0.3, 0), _yaw_to(lobby, housing._v3(path[1])))
	await _wait(1.5)
	_note("in the lobby the player is inside (zones)", main.interiors.inside)
	if _shots:
		await _snap("05_fenn_lobby")
	var pts := []
	for i in range(1, path.size()):
		var q: Vector3 = housing._v3(path[i])
		pts.append(Vector2(q.x, q.z))
	await _walk(pts)
	_note("walked up the stair to the floor-2 corridor (y %.2f)" % player.global_position.y, player.global_position.y > 2.8)
	var hdoor: Vector3 = housing._v3(housing.homes["fenn:quad"].door)
	await _walk([Vector2(hdoor.x, hdoor.z)])
	_note("at the unit door on floor 2", player.global_position.distance_to(hdoor) < 1.0)
	if _shots:
		await _snap("06_corridor_door")
	await _walk([Vector2(hm.at.x, hm.at.z)])
	_note("walked into the unit", Vector2(player.global_position.x - hm.at.x, player.global_position.z - hm.at.z).length() < 0.6)
	await _wait(0.5)
	if _shots:
		await _snap("07_unit")
	# 5. Rent due: the first month is up.
	var h: Dictionary = econ._world.players[econ._pid].housing
	var shift: int = int(h.next_due) - _now() + 10
	_shift_lease(shift)
	econ._tick_all()
	await _wait(0.3)
	_note("rent due: owed $1,206.00", int(econ.me().housing.get("owed", 0)) == 120600 and econ.me().housing.status == "due")
	housing.open_listings("")
	if _shots:
		await _snap("08_rent_due")
	housing.close()
	# 6. Unpaid: late fee after 2 days, eviction a day later.
	_shift_lease(3 * 86400 + 20)
	econ._tick_all()
	await _wait(0.3)
	_note("evicted after the grace period and late fee", not housing.has_lease() and econ.me().housing.get("status", "") == "evicted")
	housing.open_listings("")
	if _shots:
		await _snap("09_evicted")
	housing.close()
	# 7. The Lofts: a 2-bedroom on floor 5 with a key through lofts.gd's corridor door 502.
	econ._world.players[econ._pid].money = 200000
	econ._world.players[econ._pid].housing.status = "none"
	econ._run_local("housing.sign", {"building": "lofts", "type": "2br", "unit": "lofts:2br:502"})
	_note("signed 1900 Euclid Lofts 502 (Apartment 301 stays unrentable)", str(econ.me().get("lease", "")) == "lofts:2br:502")
	var ld: Dictionary = {}
	for d in housing.unit_doors:
		if d.unit == "lofts:2br:502":
			ld = d
	if not ld.is_empty():
		_place(ld.out + Vector3(0, 0.3, 0), 0.0)
		await _until(func(): return main.streamer.loaded.has("in_HOUSING_LOFTS") and main.streamer.loaded.has("in_LOFTS_1900"), 30.0)
		await _wait(1.0)
		_note("key prompt at door 502", housing._prompt.visible and not housing._door.is_empty())
		housing._use()
		await _wait(1.0)
		_note("through door 502 into the apartment", player.global_position.distance_to(ld["in"]) < 1.0)
		if _shots:
			await _snap("10_lofts_502")
	_end()


func _shift_lease(s: int) -> void:
	var h: Dictionary = econ._world.players[econ._pid].housing
	for k in ["signed", "lease_end", "next_due", "owed_since", "reminded", "end_reminded"]:
		if int(h.get(k, 0)) != 0:
			h[k] = int(h[k]) - s


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _end() -> void:
	if not _saved.is_empty():
		econ._world = _saved
		econ._save()
		var path := ProjectSettings.globalize_path("user://csu.econ.v1.tour_backup.json")
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("TOUR done, %d checks failed" % _fails)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/tour_log_%s.txt" % [out_dir, which]), FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log) + "\n")
		f.close()
	get_tree().quit(1 if _fails > 0 else 0)


func _yaw_to(a: Vector3, b: Vector3) -> float:
	var d := b - a
	return atan2(-d.x, -d.z)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


func _note(what: String, ok: bool) -> void:
	var p := player.global_position if player else Vector3.ZERO
	var line := "TOUR %-4s %s  at (%.1f, %.2f, %.1f)" % ["ok" if ok else "FAIL", what, p.x, p.y, p.z]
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


func _walk(pts: Array, speed := 2.0) -> void:
	for q in pts:
		var t0 := Time.get_ticks_msec()
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.2:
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
			player.yaw = atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _snap(name: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, name]))
	print("TOUR shot %s" % name)
