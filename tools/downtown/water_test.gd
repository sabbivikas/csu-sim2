extends Node
## The water's edge test (downtown stage 3): the player walks off a quay or the end of a pier into Lake Erie. Run in
## the whole game, headless:
##   godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-04T13:00 \
##       --tour=edge --tour-script=res://tools/downtown/water_test.gd
## Pass, for every case: the player cannot stand on the lake (never on a floor below the floating docks' decks),
## goes in, and the safety net (scripts/player.gd) puts it back on the ground or the dock it left.
## Then the gangways: from the quay down every ramp onto its floating dock and back up, without falling in.
## Prints TEST lines.

const LakeShape := preload("res://tools/downtown/lake_shape.gd")

const SPEED := 6.0
## [name, start on the ground (x, z), walk towards (x, z)]
const CASES := [
	["harbour quay towards the Mather", Vector2(-1820, -700), Vector2(-1909, -754)],
	["harbour quay, across the basin", Vector2(-1820, -700), Vector2(-1760, -640)],
	["the pier east of Voinovich Park, off its end", Vector2(-1570, -953), Vector2(-1660, -1090)],
	["a marina dock, off its side", Vector2(-1745, -794), Vector2(-1700, -700), LakeShape.DOCK_Y],
	["Voinovich Park, west into the lake", Vector2(-1710, -880), Vector2(-2300, -1000)],
]

var main: Node
var which := ""
var out_dir := ""
var player: CharacterBody3D
var _wall := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	var fails := 0
	for c in CASES:
		fails += await _case(c[0], c[1], c[2], c[3] if c.size() > 3 else 0.0)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/world.json"))
	var gangs: Array = LakeShape.gangways(world)
	for g in gangs:
		fails += await _gangway(g)
	print("TEST water edge DONE cases %d fails %d" % [CASES.size() + gangs.size(), fails])
	get_tree().quit(1 if fails > 0 else 0)


## Stand the player at a spot and wait for the ground there. False if there is none.
func _stand(from: Vector2, floor_y: float) -> bool:
	player.global_position = Vector3(from.x, floor_y + 0.3, from.y)
	player.velocity = Vector3.ZERO
	player.drive = Vector3.ZERO
	var waited := 0.0
	while waited < 20.0:
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
		if player.is_on_floor() and waited > 1.0:
			break
		if player.global_position.y < floor_y - 0.5:
			player.global_position = Vector3(from.x, floor_y + 0.3, from.y)
			player.velocity = Vector3.ZERO
	return player.is_on_floor()


## Walk towards a point until within 0.4 m of it, for at most `secs`.
func _walk_to(to: Vector2, secs: float) -> void:
	var t := 0.0
	while t < secs:
		var p := player.global_position
		var d := to - Vector2(p.x, p.z)
		if d.length() < 0.4:
			break
		var dir := d.normalized()
		player.drive = Vector3(dir.x, 0, dir.y) * 3.0
		await get_tree().physics_frame
		for i in player.get_slide_collision_count():
			var c := player.get_slide_collision(i)
			if c.get_normal().y < 0.5 and c.get_collider() is Node:
				_wall = "%s at (%.1f, %.2f, %.1f)" % [(c.get_collider() as Node).get_path(), c.get_position().x, c.get_position().y, c.get_position().z]
		t += 1.0 / Engine.physics_ticks_per_second
	player.drive = Vector3.ZERO
	for i in 20:
		await get_tree().physics_frame


func _gangway(g: Dictionary) -> int:
	var top: Vector2 = g.top
	var foot: Vector2 = g.foot
	var along := (foot - top).normalized()
	var name := "gangway at (%.0f, %.0f)" % [top.x, top.y]
	if not await _stand(top - along * 1.5, 0.0):
		print("TEST water %s: FAIL  no ground at its top" % name)
		return 1
	var falls0: int = player.falls.size()
	_wall = ""
	await _walk_to(foot + along * 2.0, 20.0)
	var down := player.global_position
	var down_ok: bool = player.is_on_floor() and absf(down.y - LakeShape.DOCK_Y) < 0.25
	await _walk_to(top - along * 1.5, 20.0)
	var up := player.global_position
	var up_ok: bool = player.is_on_floor() and absf(up.y) < 0.25
	var dry: bool = player.falls.size() == falls0
	var ok := down_ok and up_ok and dry
	if not down_ok and _wall != "":
		print("TEST water   last wall touched: %s" % _wall)
	print("TEST water %s: %s  down to (%.1f, %.2f, %.1f), back up to (%.1f, %.2f, %.1f)%s" % [name, "PASS" if ok else "FAIL",
		down.x, down.y, down.z, up.x, up.y, up.z, "" if dry else "; fell in"])
	return 0 if ok else 1


func _case(name: String, from: Vector2, to: Vector2, floor_y: float) -> int:
	player.global_position = Vector3(from.x, floor_y + 0.3, from.y)
	player.velocity = Vector3.ZERO
	player.drive = Vector3.ZERO
	var waited := 0.0
	while waited < 20.0:                       # until the ground here has streamed in and the player stands on it
		await get_tree().physics_frame
		waited += 1.0 / Engine.physics_ticks_per_second
		if player.is_on_floor() and waited > 1.0:
			break
		if player.global_position.y < floor_y - 0.5:
			player.global_position = Vector3(from.x, floor_y + 0.3, from.y)
			player.velocity = Vector3.ZERO
	if not player.is_on_floor():
		print("TEST water %s: FAIL  no ground at the start (%.0f, %.0f)" % [name, from.x, from.y])
		return 1
	var falls0: int = player.falls.size()
	var dir := (to - from).normalized()
	var t := 0.0
	var low_floor := false
	var left_at := Vector3.INF
	var lowest := 0.0
	while t < 120.0 and player.falls.size() == falls0:
		player.drive = Vector3(dir.x, 0, dir.y) * SPEED
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		var p := player.global_position
		lowest = minf(lowest, p.y)
		if player.is_on_floor():
			if p.y < LakeShape.DOCK_Y - 0.25:
				low_floor = true
			left_at = p
	player.drive = Vector3.ZERO
	for i in 30:
		await get_tree().physics_frame
	var p := player.global_position
	var went_in: bool = player.falls.size() > falls0
	var back_ok: bool = went_in and player.is_on_floor() and absf(p.y - floor_y) < 0.4
	var ok := went_in and back_ok and not low_floor
	print("TEST water %s: %s  walked %.0f m to the edge at (%.1f, %.1f), went in: %s, lowest %.2f m, put back at (%.1f, %.2f, %.1f)%s" % [
		name, "PASS" if ok else "FAIL", Vector2(left_at.x - from.x, left_at.z - from.y).length(), left_at.x, left_at.z, went_in, lowest, p.x, p.y, p.z,
		"; stood on something under the water" if low_floor else ""])
	return 0 if ok else 1
