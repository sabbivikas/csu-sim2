extends Node
## Loose things to push in the Student Center atrium (parity row "Student Center atrium (baked) with loose things to
## push", the old game's src/physics.js): a few RigidBody3D chairs and bins baked into in_SC_hall
## (tools/interiors/student_center.gd, meta "loose"). Godot's own physics (Jolt) replaces the old Rapier build.
##   - They sleep, frozen, until the player is inside within WAKE_M of them on floor 1, and freeze again (put back
##     where they started) once the player is AWAY_M away, so nothing simulates elsewhere.
##   - They sit on collision layer 5 (value 16). While near them the player's mask also takes that layer, so the
##     capsule bumps into them; the camera's spring arm never does (it keeps mask 4).
##   - The player's capsule does not push rigid bodies by itself: each physics frame the slide collisions with them
##     become an impulse at the contact, in proportion to walking speed and the thing's mass (as physics.js did).
## Args: --loose-debug prints wake/sleep and pushes.

const CHUNK := "in_SC_hall"
const LOOSE_BIT := 16
const WAKE_M := 14.0
const AWAY_M := 30.0
const PUSH := 0.06               # impulse per (m/s of walking) per kg

var main: Node
var _bodies: Array = []          # [RigidBody3D]
var _home: Array = []            # [Transform3D]
var _awake := false
var _debug := false
var _t := 0.0


func setup(m: Node) -> void:
	main = m
	_debug = main._args.has("loose-debug") if "_args" in main else false
	main.streamer.chunk_loaded.connect(_on_chunk)


func _on_chunk(id: String) -> void:
	if id != CHUNK:
		return
	var root: Node = main.streamer.loaded[id]
	_bodies.clear()
	_home.clear()
	_awake = false
	for n in root.get_meta("loose", []):
		var b := root.get_node_or_null(NodePath(n)) as RigidBody3D
		if b:
			b.freeze = true
			_bodies.append(b)
			_home.append(b.global_transform)


func _physics_process(_delta: float) -> void:
	if _bodies.is_empty() or not is_instance_valid(_bodies[0]):
		return
	var pl: CharacterBody3D = main.player
	if pl == null:
		return
	_t += _delta
	if _t > 0.25:
		_t = 0.0
		_wake_or_sleep(pl)
	if not _awake:
		return
	var sp := Vector2(pl.velocity.x, pl.velocity.z).length()
	if sp < 0.2:
		return
	for i in pl.get_slide_collision_count():
		var c := pl.get_slide_collision(i)
		var b := c.get_collider() as RigidBody3D
		if b == null or not (b in _bodies):
			continue
		var dir := Vector3(pl.velocity.x, 0, pl.velocity.z).normalized()
		var at := c.get_position()
		at.y = maxf(at.y, pl.global_position.y + 0.45)       # push at hip height, so a bin rocks and a chair tips
		b.apply_impulse(dir * PUSH * sp * b.mass, at - b.global_position)
		if _debug:
			print("LOOSE push %s %.2f m/s" % [b.name, sp])


func _wake_or_sleep(pl: CharacterBody3D) -> void:
	var p := pl.global_position
	var d := INF
	for b in _bodies:
		d = minf(d, (b.global_position - p).length())
	var inside: bool = main.interiors.inside
	var near := inside and p.y < 2.0 and d < WAKE_M
	if near and not _awake:
		_awake = true
		for b in _bodies:
			b.freeze = false
			b.sleeping = false
		if _debug:
			print("LOOSE awake (%.1f m)" % d)
	elif _awake and (not inside or d > AWAY_M or p.y > 3.0):
		_awake = false
		for i in _bodies.size():
			var b: RigidBody3D = _bodies[i]
			b.freeze = true
			if d > AWAY_M or not inside:
				b.global_transform = _home[i]
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
		if _debug:
			print("LOOSE asleep")
	if _awake:
		for i in _bodies.size():                              # fell through or out of reach: back home
			var b: RigidBody3D = _bodies[i]
			if b.global_position.y < -2.0:
				b.global_transform = _home[i]
				b.linear_velocity = Vector3.ZERO


## For tests: the loose bodies and how far each has moved from home.
func moved() -> Array:
	var out := []
	for i in _bodies.size():
		out.append((_bodies[i].global_position - _home[i].origin).length())
	return out
