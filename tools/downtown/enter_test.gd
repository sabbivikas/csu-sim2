extends Node
## The downtown walk-in test (stage 4): every street door of every downtown interior (world/chunks/in_DT_*.scn),
## walked by the player the way the keys would move it, in the whole game, headless:
##   godot --headless --fixed-fps 60 --path . -- --notitle --server=off --tour=doors \
##       --tour-script=res://tools/downtown/enter_test.gd          (tools/downtown/enter.sh runs it, guarded)
## For each door, on a Tuesday at 12:30 pm, a Friday at 7:30 pm and a Monday at 3 am:
##   - the player walks from 2.5 m outside the door to 2.5 m inside. It must get in exactly when the place is open
##     (scripts/features/hours.gd on the door's "hours" key; a door with no key is always open)
##   - once in: the game says the player is inside, the feet are on the floor (within 0.3 m of the door's level)
##   - then it walks back out, which must always work (a place that shuts never locks anyone in)
## This is the check that the building's shell opens where the interior stands (tools/downtown/shells.gd, switched by
## scripts/downtown/downtown.gd) and that the shop front and the patio leave the door clear.
## And one walk right through a building: from Public Square under the Terminal Tower's middle portico arch, through
## the portico hall, round the elevator core, across Tower Court and out of its door onto Prospect Avenue (the points
## are in the tower's own frame, as tools/downtown/landmarks/terminal_tower.gd: a along the front, b towards the Square).
## Prints TEST lines and "TEST downtown doors DONE doors N fails F".

const TIMES := ["2026-12-08T12:30", "2026-12-04T19:30", "2026-12-07T03:00"]
const REACH := 2.5
const TT_O := Vector2(-1559.7, 467.7)
const TT_U := Vector2(0.99689, 0.07879)
const TT_N := Vector2(0.07879, -0.99689)
const TT_ROUTE := [[0, 31.5], [0, 22], [7.7, 19], [7.7, 13], [8.1, 0], [8.1, -13.5], [8, -18], [0, -30], [0, -45], [0, -51.5]]

var main: Node
var which := "doors"
var out_dir := "shots/downtown/enter"
var player: CharacterBody3D
var fails := 0
var doors := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	var hm = main.features.get("hours")
	var list := []
	for c in main.streamer.manifest.chunks:
		if String(c.id).begins_with("in_DT_"):
			list.append(c)
	if list.is_empty():
		print("TEST doors: FAIL no downtown interior in the manifest")
		fails += 1
	for c in list:
		for when in TIMES:
			Clock.set_local(when)
			var id := String(c.id)
			if not await _park(Vector3(float(c.cx), 80.0, float(c.cz)), id):
				print("TEST doors: FAIL %s did not load" % id)
				fails += 1
				continue
			var root: Node3D = main.streamer.loaded[id]
			var ents: Array = root.get_meta("entrances", [])
			if ents.is_empty():
				print("TEST doors: FAIL %s has no street door" % id)
				fails += 1
			for i in ents.size():
				var e: Dictionary = ents[i]
				var por: Vector4 = e.portal
				var n := Vector3(por.z, 0, por.w).normalized()
				var door := Vector3(por.x, float(e.at.y), por.y)
				if _in_zone(root, door + n * REACH) and not _in_zone(root, door - n * REACH):
					n = -n                                    # n points out of the building
				var key := String(e.get("hours", ""))
				var want: bool = true if key == "" or hm == null else hm.is_open(key)
				var where := "%s door %d (%.0f, %.0f) %s" % [id, i, door.x, door.z, when]
				doors += 1
				var got := await _walk(door + n * REACH, door - n * REACH)
				if got != want:
					_fail("%s: %s, but the place is %s (hours key '%s'); stopped at %s" % [where, "got in" if got else "kept out", "open" if want else "closed", key, str(player.global_position)])
					continue
				if not got:
					print("TEST doors: ok   %s: closed, kept out" % where)
					continue
				var feet := player.global_position.y
				if not main.interiors.inside:
					_fail("%s: got in, but the game does not count the player as inside" % where)
					continue
				if absf(feet - door.y) > 0.3:
					_fail("%s: got in, but the feet are at y %.2f (door level %.2f)" % [where, feet, door.y])
					continue
				if not await _walk(door - n * REACH, door + n * REACH):
					_fail("%s: got in, could not walk back out; stopped at %s" % [where, str(player.global_position)])
					continue
				print("TEST doors: ok   %s: in and out" % where)
	if main.streamer.manifest.chunks.any(func(c): return String(c.id) == "in_DT_tower_city"):
		Clock.set_local(TIMES[0])
		await _park(Vector3(TT_O.x, 80.0, TT_O.y), "in_DT_tower_city")
		var pts := []
		for q in TT_ROUTE:
			var w: Vector2 = TT_O + TT_U * float(q[0]) + TT_N * float(q[1])
			pts.append(Vector3(w.x, 0.0, w.y))
		var ok := true
		var was_in := false
		doors += 1
		for i in range(1, pts.size()):
			var got := await _walk(pts[i - 1] if i == 1 else player.global_position, pts[i], 0)
			was_in = was_in or main.interiors.inside
			if not got or player.global_position.y < -0.2 or player.global_position.y > 0.5:
				_fail("Terminal Tower passage: stopped at %s on the way to point %d %s" % [str(player.global_position), i, str(pts[i])])
				ok = false
				break
		if ok and not was_in:
			_fail("Terminal Tower passage: walked through, but the game never counted the player as inside")
		elif ok:
			print("TEST doors: ok   Terminal Tower passage: Public Square to Prospect Avenue, %d points" % pts.size())
	print("TEST downtown doors DONE doors %d fails %d" % [doors, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _fail(what: String) -> void:
	fails += 1
	print("TEST doors: FAIL " + what)


func _in_zone(root: Node, p: Vector3) -> bool:
	for z in root.get_meta("zones", []):
		if p.y > float(z.y0) - 0.6 and p.y < float(z.y1) and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), z.poly):
			return true
	return false


## Hold the player high over p until chunk id and everything round it has streamed in.
func _park(p: Vector3, id: String) -> bool:
	player.frozen = true
	player.drive = Vector3.ZERO
	player.global_position = p
	player.velocity = Vector3.ZERO
	var n := 0
	while n < 2400:
		await get_tree().physics_frame
		n += 1
		if main.streamer.loaded.has(id) and main.streamer._queue.is_empty() and main.streamer._pending.is_empty() and n > 30:
			break
	for i in 10:
		await get_tree().physics_frame
	return main.streamer.loaded.has(id)


## Drive from a to b at walking speed; true if the player ends within 1 m of b.
func _walk(a: Vector3, b: Vector3, wait := 24) -> bool:
	if wait > 0 or player.frozen:
		player.global_position = a + Vector3(0, 0.1, 0)
	player.frozen = false
	player.velocity = Vector3.ZERO
	for i in wait:                                        # gates take a tick to see which side the player is on
		await get_tree().physics_frame
	for f in 900:
		var d := Vector2(b.x - player.global_position.x, b.z - player.global_position.z)
		if d.length() < 0.3:
			break
		var v := d.normalized() * 2.3
		player.drive = Vector3(v.x, 0, v.y)
		await get_tree().physics_frame
	player.drive = Vector3.ZERO
	for i in 6:
		await get_tree().physics_frame
	return Vector2(b.x - player.global_position.x, b.z - player.global_position.z).length() < 1.0
