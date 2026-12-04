extends "res://scripts/world/elevator.gd"
## The 1900 Euclid Lofts elevator (tools/interiors/lofts.gd bakes it; scripts/features/home.gd calls it and shows its
## eight floor buttons). Same car, doors and timing as scripts/world/elevator.gd; only the "where is the player" tests
## are made in the elevator's own frame, because the building is not square to the world axes. In its frame the
## landing doors face local -x. It is in group "lofts_lift", not "lift": interiors.gd's panel has four buttons, this
## building has eight floors (listing: 8 storeys, elevator). Car, shaft and position: no reference.

func player_in_car(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < 1.05 and absf(l.z) < 1.05 and l.y > car.position.y - 0.4 and l.y < car.position.y + 2.3


func landing_near(p: Vector3) -> int:
	var l := to_local(p)
	if l.x > door_x - 0.05 or l.x < door_x - 2.4 or absf(l.z) > 1.4:
		return -1
	for i in stops.size():
		if absf(l.y - stops[i]) < 0.8:
			return i
	return -1
