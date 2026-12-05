extends "res://tools/test/physics_test.gd"
## polish: approach the actual streamed arena on foot, cross the concourse and return through the same door.
func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	var chunk: Node3D = (load("res://world/chunks/in_WC_arena.scn") as PackedScene).instantiate()
	var entry: Dictionary = chunk.get_meta("entrances")[0]
	chunk.free()
	var out := Vector3(entry.portal.z, 0, entry.portal.w).normalized()
	var street: Vector3 = entry.at + out * 2.0
	await _go(street, "in_WC_arena")
	player.global_position = street
	player.velocity = Vector3.ZERO
	player.frozen = false
	await _frames(6)
	var start := player.global_position
	if not await _leg(-out, 55.0) or not main.interiors.inside:
		print("TEST arena walk failed on entry after %.2f m" % player.global_position.distance_to(start))
		get_tree().quit(1)
		return
	if not await _leg(out, 55.0):
		print("TEST arena walk failed on exit")
		get_tree().quit(1)
		return
	player.drive = Vector3.ZERO
	await _frames(12)
	var passed: bool = not main.interiors.inside and player.global_position.distance_to(start) < 1.0
	print("TEST arena walk: 55 m in and 55 m out, returned outdoors: ", passed)
	get_tree().quit(0 if passed else 1)

func _leg(direction: Vector3, distance: float) -> bool:
	var start := player.global_position
	var previous := start
	player.drive = direction * 3.0
	for tick in 1500:
		await get_tree().physics_frame
		var current := player.global_position
		if current.distance_to(previous) > 0.2 or absf(current.y - start.y) > 0.6:
			return false
		if (current - start).dot(direction) >= distance:
			return true
		previous = current
	return false
