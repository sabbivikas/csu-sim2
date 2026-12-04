extends "res://scripts/world/elevator.gd"
## An elevator in a class building (tools/interiors/class_buildings.gd). The same car, doors and timing as
## scripts/world/elevator.gd (owned by the realism agent, unchanged); only the two "where is the player" tests are
## made in the elevator's own frame, so a shaft can stand at any angle (the class buildings are not square to the
## world axes). In its frame the landing doors face local -x, as in Berkman.

func player_in_car(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < 1.15 and absf(l.z) < 1.15 and l.y > car.position.y - 0.4 and l.y < car.position.y + 2.3


func landing_near(p: Vector3) -> int:
	var l := to_local(p)
	if l.x > door_x - 0.05 or l.x < door_x - 2.4 or absf(l.z) > 1.4:
		return -1
	for i in stops.size():
		if absf(l.y - stops[i]) < 0.8:
			return i
	return -1
