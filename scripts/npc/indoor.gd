extends "res://scripts/crowds/indoor.gd"
## Keep the existing teachers, class fill, working counters and seats in other buildings. In the
## modeled campus, give scheduled residents exclusive use of their physical chairs and serving line.
var reserved := {}


func _site(id: String, root: Node3D) -> Dictionary:
	var site := super._site(id, root)
	if site.get("npc_ready", false):
		return site
	site.npc_ready = true
	if reserved.is_empty():
		var population = main.features.crowds.outdoor
		for place in population.routes.places.values():
			if place.site.begins_with("home_") or place.site.begins_with("lawn"):
				continue
			for slot in place.slots:
				reserved[Vector3i((slot.p * 10).round())] = true
	for room in site.rooms:
		var keep := PackedInt32Array()
		for i in room.order:
			if not reserved.has(Vector3i((room.seats[i].pos * 10).round())):
				keep.append(i)
		room.order = keep
		for pl in room.places:
			if pl.key == "viking_marketplace":
				pl.slots = []  # the scheduled queue serves this counter
				pl.npc_line = true
	return site


func _queue_slots(pl: Dictionary, room: Dictionary, fl: Dictionary) -> void:
	if not pl.get("npc_line", false):
		super._queue_slots(pl, room, fl)


func _claimed(room: Dictionary, i: int) -> bool:
	return reserved.has(Vector3i((room.seats[i].pos * 10).round())) or super._claimed(room, i)


func _spawn(s: Dictionary) -> void:
	if not s.open:
		super._spawn(s)


func _new_goal(w: Dictionary, fl: Dictionary) -> void:
	var site: Dictionary = sites[w.site]
	var start := Vector2(w.pos.x, w.pos.z)
	var best := PackedVector3Array()
	for entry in site.entrances:
		var dest := _free_near(fl, Vector2(entry.x, entry.z))
		var path := _path(fl, start, dest)
		if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
			best = path
	w.pts = best
	w.k = 0
	w.leaving = true


func _fill(room: Dictionary, target: int, site: Dictionary) -> void:
	# wardrobe2: meal demand already uses the open counters, floor budget and actual chairs.
	if room.kind == "dining":
		super._fill(room, mini(target, room.order.size()), site)
		return
	var cap := 32 if room.kind in CLASS_KINDS else 12
	super._fill(room, mini(target, cap), site)


func _exit_cell(fl: Dictionary, site: Dictionary, from: Vector2) -> Vector2i:
	var best := Vector2i(-99999, 0)
	var distance := INF
	for e in site.entrances:
		var q := Vector2(e.x, e.z)
		var d := q.distance_squared_to(from)
		if d < distance:
			var candidate := _free_near(fl, q)
			if candidate.x != -99999:
				distance = d
				best = candidate
	return best


func _move(dt: float) -> void:
	for i in range(_walkers.size() - 1, -1, -1):
		var w: Dictionary = _walkers[i]
		if w.leaving and w.k >= w.pts.size():
			_remove_walker(w)
	super._move(dt)
