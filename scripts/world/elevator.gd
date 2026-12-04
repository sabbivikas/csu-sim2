extends Node3D
## An elevator baked by tools/build_interiors.gd (Berkman Hall, step 3b): a car you stand in (AnimatableBody3D, so
## the player rides it) and one landing door a floor. Call it from a landing (E) or pick a floor inside (1 to 4).
## Doors fold aside when the car is at that floor; the car moves at up to 1.6 m/s, easing in and out.
## Where the elevators are and what they look like: no reference (no plan or photo of Berkman's cores was found).

const SPEED := 1.6
const ACCEL := 1.0
const DOOR_TIME := 0.9
const DWELL := 5.0               # doors stay open this long after arriving, then close (the car waits there)

@export var stops := PackedFloat32Array()
@export var names := PackedStringArray()
@export var door_x := -1.2      # landing doors' x, relative to the shaft centre

var at := 0                      # floor index the car is at (or last left)
var target := 0
var state := "open"              # open, closing, moving, opening, shut
var vel := 0.0
var car: AnimatableBody3D
var doors: Array = []
var door_open := PackedFloat32Array()
var _t := 0.0


func _ready() -> void:
	car = get_node("Car")
	for i in stops.size():
		doors.append(get_node("Door%d" % i))
		door_open.append(0.0)
	car.position.y = stops[0]
	door_open[0] = 1.0
	_apply_doors()


## Send the car to floor i (0-based). Called from a landing or from the panel inside.
func call_to(i: int) -> void:
	if i < 0 or i >= stops.size():
		return
	target = i
	if i == at and state in ["open", "opening"]:
		_t = 0.0                 # hold the doors
	elif i == at and state in ["shut", "closing"]:
		state = "opening"
	elif state in ["open", "shut"]:
		state = "closing"


func moving() -> bool:
	return state == "moving"


## The floor the car is nearest right now (for the display).
func floor_now() -> int:
	var best := 0
	for i in stops.size():
		if absf(stops[i] - car.position.y) < absf(stops[best] - car.position.y):
			best = i
	return best


func player_in_car(p: Vector3) -> bool:
	var l := p - global_position
	return absf(l.x) < 1.15 and absf(l.z) < 1.15 and l.y > car.position.y - 0.4 and l.y < car.position.y + 2.3


## The floor whose landing p is standing at (in front of the doors), or -1.
func landing_near(p: Vector3) -> int:
	var l := p - global_position
	if l.x > door_x - 0.05 or l.x < door_x - 2.4 or absf(l.z) > 1.4:
		return -1
	for i in stops.size():
		if absf(l.y - stops[i]) < 0.8:
			return i
	return -1


func _physics_process(d: float) -> void:
	match state:
		"open":
			_t += d
			if target != at:
				state = "closing"
			elif _t > DWELL:
				state = "closing"
		"closing":
			door_open[at] = maxf(door_open[at] - d / DOOR_TIME, 0.0)
			if door_open[at] <= 0.0:
				state = "moving" if target != at else "shut"
				vel = 0.0
		"shut":
			if target != at:
				state = "moving"
				vel = 0.0
		"moving":
			var goal := stops[target]
			var y := car.position.y
			var dist := absf(goal - y)
			var want := minf(SPEED, sqrt(2.0 * ACCEL * dist))
			vel = move_toward(vel, want, ACCEL * d * 2.0)
			var step := minf(vel * d, dist)
			if dist < 0.003 or (step >= dist and vel < 0.2):
				car.position.y = goal
				at = target
				vel = 0.0
				state = "opening"
			else:
				car.position.y = y + signf(goal - y) * maxf(step, 0.002)
		"opening":
			door_open[at] = minf(door_open[at] + d / DOOR_TIME, 1.0)
			if door_open[at] >= 1.0:
				state = "open"
				_t = 0.0
	_apply_doors()


## A landing door folds towards its +z edge as it opens; its collision is off once it is mostly open.
func _apply_doors() -> void:
	for i in doors.size():
		var dn: StaticBody3D = doors[i]
		var o: float = door_open[i]
		var s := 1.0 - 0.92 * o
		var m: Node3D = dn.get_node("Mesh")      # the mesh folds; the body is never scaled
		m.scale = Vector3(1.0, 1.0, s)
		m.position.z = (1.0 - s) * 0.55
		var sh: CollisionShape3D = dn.get_node("Shape")
		sh.disabled = o > 0.6
