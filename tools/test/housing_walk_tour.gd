extends Node
## Walk-test every housing building from the street (owner's request, 4 Dec 2026): for each building with a street
## door in world/manifest_parts/housing.json, start 4 m outside on the pavement, walk through the street door into
## the lobby, up the stairs to the floor-2 corridor, to the model unit's door and into the unit. Checks that the
## player never gets stuck, ends up inside, and reaches each point; a lobby and a unit screenshot per building.
## 1900 Euclid Lofts is left out: its street door, lobby and lift are the existing Lofts building (home.gd), and its
## rented units open with a key (housing_tour.gd walks into 502).
##   godot --path . --resolution 1280x720 -- --tour=walk --tour-script=res://tools/test/housing_walk_tour.gd \
##         --tour-out=shots/housing_walk --server=off
## Prints TOUR lines and "WALK TOUR: N checks, M failed".

var main: Node
var which := "walk"
var out_dir := "shots/housing_walk"
var player: CharacterBody3D
var _fails := 0
var _checks := 0
var _stuck := false


func _ready() -> void:
	_run.call_deferred()


func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _run() -> void:
	player = main.player
	DirAccess.make_dir_recursive_absolute(_out(""))
	await _until(func(): return main._playable_ms >= 0, 60.0)
	var hb: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/housing.json"))
	var homes: Dictionary = hb.get("homes", {})
	for d in hb.get("doors", []):
		if not d.has("street"):
			continue
		var b := str(d.building)
		var street := _v3(d.street)
		var lobby := _v3(d.lobby)
		var out_dir_v := Vector3(street.x - lobby.x, 0, street.z - lobby.z).normalized()
		var start := street + out_dir_v * 4.0
		_place(start + Vector3(0, 0.3, 0), _yaw_to(start, lobby))
		var chunk: String = "in_HOUSING_" + {"fenn": "FENN", "ec": "EC", "edge": "EDGE", "langston": "LANGSTON", "lumen": "LUMEN",
			"towerpress": "TOWERPRESS", "grand": "GRAND", "ustudios": "USTUDIOS"}.get(b, b.to_upper())
		await _until(func(): return main.streamer.loaded.has(chunk), 40.0)
		await _wait(1.0)
		_note("%s: interior streamed in" % b, main.streamer.loaded.has(chunk))
		_stuck = false
		await _walk([Vector2(street.x, street.z), Vector2(lobby.x, lobby.z)])
		await _wait(0.8)
		_note("%s: walked in from the street door to the lobby" % b, not _stuck and _flat(player.global_position, lobby) < 1.0)
		_note("%s: inside (interior zone)" % b, bool(main.interiors.inside) if main.get("interiors") else true)
		await _snap("%s_1_lobby" % b)
		_stuck = false
		var pts := []
		for i in range(1, d.path.size()):
			var q := _v3(d.path[i])
			pts.append(Vector2(q.x, q.z))
		await _walk(pts)
		_note("%s: up the stairs to the floor-2 corridor (y %.2f)" % [b, player.global_position.y], not _stuck and player.global_position.y > 2.8)
		var home: Dictionary = {}
		for k in homes:
			if str(homes[k].building) == b:
				home = homes[k]
				break
		if home.is_empty():
			_note("%s: has a model unit" % b, false)
			continue
		_stuck = false
		var door := _v3(home.door)
		var at := _v3(home.at)
		await _walk([Vector2(door.x, door.z), Vector2(at.x, at.z)])
		await _wait(0.6)
		_note("%s: through the unit door into the unit" % b, not _stuck and _flat(player.global_position, at) < 0.6 and absf(player.global_position.y - at.y) < 0.5)
		await _snap("%s_2_unit" % b)
	print("WALK TOUR: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _yaw_to(a: Vector3, b: Vector3) -> float:
	var d := b - a
	return atan2(-d.x, -d.z)


func _place(p: Vector3, yaw: float) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.yaw = yaw


func _note(what: String, ok: bool) -> void:
	_checks += 1
	var p := player.global_position
	if not ok:
		_fails += 1
	print("TOUR %-4s %s  at (%.1f, %.2f, %.1f)" % ["ok" if ok else "FAIL", what, p.x, p.y, p.z])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _until(f: Callable, timeout: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < timeout * 1000.0:
		await get_tree().physics_frame


func _walk(pts: Array, speed := 2.0) -> void:
	var prev := Vector2(player.global_position.x, player.global_position.z)
	for q in pts:
		var t0 := Time.get_ticks_msec()
		var asides := 0
		var waits := 0
		while true:
			var p := player.global_position
			var d := Vector2(q.x - p.x, q.y - p.z)
			if d.length() < 0.08:        # on the line: unit doors leave 15 cm a side of the player's capsule
				break
			var bump := player.get_last_slide_collision()
			if bump and str(bump.get_collider().name).begins_with("Person") and d.length() < 0.9 and q == pts[-1]:
				break                    # someone is standing on the end spot: next to it is there
			if bump and str(bump.get_collider().name).begins_with("Person") and Time.get_ticks_msec() - t0 > 1500 and asides < 4:
				asides += 1
				# A passer-by in the way: step aside for a moment and go on (a person would).
				var side := Vector2(-d.y, d.x).normalized() * 1.5
				for f in 30:
					player.drive = Vector3(side.x, 0, side.y)
					await get_tree().physics_frame
				# Back onto the line from the last point before going on: a straight line from the side clipped a
				# door frame (University Studios, 4 Dec 2026).
				for f in 90:
					var bp := Vector2(player.global_position.x, player.global_position.z)
					var back := _closest_on(prev, q, bp) - bp
					if back.length() < 0.1:
						break
					player.drive = Vector3(back.normalized().x, 0, back.normalized().y) * 1.5
					await get_tree().physics_frame
				t0 = Time.get_ticks_msec() - 4000
				continue
			if Time.get_ticks_msec() - t0 > 9000 and waits < 3 and bump and str(bump.get_collider().name).begins_with("Person"):
				# Still held up by a passer-by after stepping aside (one stood in The Lumen's unit doorway, 4 Dec
				# 2026): stand still a moment and let them walk on, as a person would, then try again.
				waits += 1
				# Back off a step along the way we came first: face to face in a narrow entry (The Langston, 4 Dec
				# 2026) the walker waits for the player as the player waits for it.
				var bk := (prev - Vector2(p.x, p.z))
				if bk.length() > 0.1:
					bk = bk.normalized() * minf(1.2, bk.length())
					for f in 45:
						player.drive = Vector3(bk.x, 0, bk.y)
						await get_tree().physics_frame
				player.drive = Vector3.ZERO
				await _wait(2.5)
				t0 = Time.get_ticks_msec() - 4000
				continue
			if Time.get_ticks_msec() - t0 > 9000:
				var col := player.get_last_slide_collision()
				var hit := ""
				if col:
					hit = " against %s at (%.1f, %.2f, %.1f)" % [str(col.get_collider()), col.get_position().x, col.get_position().y, col.get_position().z]
				print("TOUR      stuck walking to (%.1f, %.1f)%s" % [q.x, q.y, hit])
				_stuck = true
				break
			var v := d.normalized() * minf(speed, d.length() * 4.0 + 0.3)
			player.drive = Vector3(v.x, 0, v.y)
			player.yaw = atan2(-v.x, -v.y)
			await get_tree().physics_frame
		player.drive = Vector3.ZERO
		prev = q
		if _stuck:
			break
	player.drive = Vector3.ZERO
	player.velocity = Vector3.ZERO


var _drawn := false


func _on_drawn() -> void:
	_drawn = true


func _snap(name: String) -> void:
	await _wait(0.6)
	# Wait for a drawn frame, but not for ever: a window that is covered or on another desktop stops drawing, and
	# frame_post_draw never came (two tours stalled at a screenshot, 4 Dec 2026). Then the last frame is saved.
	_drawn = false
	if not RenderingServer.frame_post_draw.is_connected(_on_drawn):
		RenderingServer.frame_post_draw.connect(_on_drawn)
	var t0 := Time.get_ticks_msec()
	while not _drawn and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().physics_frame
	if not _drawn:
		print("TOUR      no frame drawn for %s (window not drawing); saved the last one" % name)
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(_out(name + ".jpg"), 0.8)


func _closest_on(a: Vector2, b: Vector2, p: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(p, a, b)


## An absolute --tour-out stays where it is; a relative one is under the project. (An absolute path once got "res://"
## put in front, so shots landed in the project as private/tmp/... and went into the web build as textures.)
func _out(file: String) -> String:
	var d := out_dir if out_dir.is_absolute_path() else ProjectSettings.globalize_path("res://" + out_dir)
	return d.path_join(file) if file != "" else d
