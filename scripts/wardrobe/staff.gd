extends RefCounted
const Crowd := preload("res://scripts/people/crowd_mm.gd")


## A counter worker faces the first queue slot when the counter is staffed.
static func update(crowd, place: Dictionary, active: bool) -> void:
	var worker: int = place.get("styles_worker", 0)
	if not active or place.slots.is_empty():
		if worker:
			crowd.remove(worker)
			place.erase("styles_worker")
		return
	if worker:
		return
	var at: Vector3 = place.at
	var toward: Vector3 = place.slots[0] - at
	toward.y = 0
	if toward.length_squared() < 0.01:
		return
	toward = toward.normalized()
	var xf := Transform3D(Basis(Vector3.UP, atan2(-toward.x, -toward.z)), at - toward * 0.65)
	place.styles_worker = crowd.add(Crowd.wardrobe_look(hash(place.key), "shift"), xf, "talk")
