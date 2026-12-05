extends RefCounted
## Paths reference the shipped campus geometry. All distances and sampling use world metres.
var places: Dictionary
var streets := {}
var links: Dictionary
var clearances: Array
var restricted: Array
var signals: Dictionary
var bridge := AStar3D.new()
var nodes := {}
var cache := {}


static func vector(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func points(a: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in a:
		out.append(vector(p))
	return out


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc/campus.json"))
	places = data.places
	# wardrobe2: give scheduled friends adjacent pairs across the room. Other physical
	# chairs remain available to background diners, including when the hall is busy.
	var seating := {"dining": 18, "retail": 8}
	for venue in seating:
		var chairs: Array = places[venue].slots
		var capacity: int = seating[venue]
		var shared := []
		for pair in mini(capacity / 2, chairs.size() / 2):
			var i := 2 * floori(pair * (chairs.size() / 2.0) / (capacity / 2))
			shared.append(chairs[i])
			shared.append(chairs[i + 1])
		if not shared.is_empty():
			places[venue].slots = shared
	clearances = data.clearances
	restricted = data.restricted
	signals = data.signals
	for p in places.values():
		for slot in p.slots:
			slot.p = vector(slot.p)
			slot.leg = points(slot.leg)
	for key in data.streets:
		streets[key] = points(data.streets[key])
	links = data.links
	for l in links.values():
		l.leg = points(l.leg)
		l.join = vector(l.join)
	for corridors in data.innerlink.values():
		for line in corridors:
			_connect(line)
	for line in data.bridges:
		_connect(line)


func _connect(line: Array) -> void:
	var prev := -1
	for p in line:
		var pos := Vector3(p[0], 4.6, p[1])
		if not nodes.has(pos):
			nodes[pos] = nodes.size()
			bridge.add_point(nodes[pos], pos)
		var id: int = nodes[pos]
		if prev >= 0 and prev != id:
			bridge.connect_points(prev, id)
		prev = id


func _street(a: String, b: String) -> PackedVector3Array:
	if a == b:
		return PackedVector3Array()
	var key := a + "|" + b if a < b else b + "|" + a
	var route: PackedVector3Array = streets[key]
	if a > b:
		route = route.duplicate()
		route.reverse()
	return route


static func length_of(line: PackedVector3Array) -> float:
	var length := 0.0
	for i in range(1, line.size()):
		length += line[i - 1].distance_to(line[i])
	return length


static func _leg(out: Dictionary, path: PackedVector3Array, zone: String, reverse := false) -> void:
	for n in path.size():
		var p := path[path.size() - 1 - n if reverse else n]
		if out.pts.is_empty():
			out.pts.append(p)
			out.dist.append(0.0)
			continue
		var prev: Vector3 = out.pts[-1]
		var d := prev.distance_to(p)
		if d < .012:
			continue
		out.pts.append(p)
		out.dist.append(out.dist[-1] + d)
		out.zones.append(zone)
		if absf(prev.y - p.y) > 2.0 and Vector2(prev.x - p.x, prev.z - p.z).length() < .1:
			out.lifts.append(out.dist[-2])


func _road_leg(out: Dictionary, a: String, b: String) -> void:
	if a == b:
		return
	var offset: float = out.dist[-1] if not out.dist.is_empty() else 0.0
	var key := a + "|" + b if a < b else b + "|" + a
	var road := _street(a, b)
	_leg(out, road, "outside")
	var length: float = out.dist[-1] - offset
	for gate in signals.get(key, []):
		var first: float = gate[0] if a < b else length - gate[1]
		var last: float = gate[1] if a < b else length - gate[0]
		out.gates.append([offset + maxf(0, first), offset + minf(length, last), gate[2], gate[3], gate[4], gate[5]])


static func zone(site: String) -> String:
	if site.begins_with("lawn") or site == "RC":
		return "outside"
	if site.begins_with("home_"):
		return "private"
	return "in_" + site


## 'via' contains only entrances open now. Leave and arrive via the nearest common part of the
## two indoor paths so a diner moving one place in line does not walk downstairs and back up.
func route(a: Dictionary, b: Dictionary, via: Array) -> Dictionary:
	var cache_key := "%s:%d/%s:%d/%s" % [a.place, a.seat, b.place, b.seat, ",".join(via)]
	if cache.has(cache_key):
		return cache[cache_key]
	var pa: Dictionary = places[a.place]
	var pb: Dictionary = places[b.place]
	var start: PackedVector3Array = pa.slots[a.seat].leg
	var end: PackedVector3Array = pb.slots[b.seat].leg
	var out := {
		"pts": PackedVector3Array(),
		"zones": PackedStringArray(),
		"dist": PackedFloat32Array(),
		"lifts": [],
		"gates": []
	}
	if a.place == "queue" and b.place == "queue":
		_leg(out, PackedVector3Array([start[-1], end[-1]]), zone(pa.site))
	elif pa.site == pb.site:
		var k := 0
		while k + 1 < mini(start.size(), end.size()) and start[k + 1].distance_squared_to(end[k + 1]) < .001:
			k += 1
		_leg(out, start.slice(k), zone(pa.site), true)
		_leg(out, end.slice(k), zone(pb.site))
	else:
		_leg(out, start, zone(pa.site), true)
		var road := _street(pa.site, pb.site)
		var best := length_of(road)
		var choice := []
		for entry in via:
			for exit in via:
				if entry == exit:
					continue
				var approach := _street(pa.site, entry)
				var leave := _street(exit, pb.site)
				var e: Dictionary = links[entry]
				var x: Dictionary = links[exit]
				var covered := bridge.get_point_path(nodes[e.join], nodes[x.join])
				if covered.size() < 2:
					continue
				var cost := (
					length_of(approach)
					+ length_of(leave)
					+ .22 * (length_of(e.leg) + length_of(covered) + length_of(x.leg))
				)
				if cost < best:
					best = cost
					choice = [approach, entry, covered, exit, leave]
		if choice.is_empty():
			_road_leg(out, pa.site, pb.site)
		else:
			_road_leg(out, pa.site, choice[1])
			_leg(out, links[choice[1]].leg, zone(choice[1]))
			_leg(out, choice[2], "innerlink")
			_leg(out, links[choice[3]].leg, zone(choice[3]), true)
			_road_leg(out, choice[3], pb.site)
		_leg(out, end, zone(pb.site))
	out.length = out.dist[-1] if not out.dist.is_empty() else 0.0
	# Daily plans hold their own references. Bound this across long-running sessions.
	if cache.size() >= 2048:
		cache.clear()
	cache[cache_key] = out
	return out


static func sample(path: Dictionary, distance: float, lane: float) -> Dictionary:
	var dist: PackedFloat32Array = path.dist
	var i := clampi(dist.bsearch(distance) - 1, 0, dist.size() - 2)
	var from: Vector3 = path.pts[i]
	var to: Vector3 = path.pts[i + 1]
	var delta := to - from
	var along := clampf((distance - dist[i]) / (dist[i + 1] - dist[i]), 0, 1)
	var p := from.lerp(to, along)
	var z: String = path.zones[i]
	var dir := delta.normalized()
	var right := Vector3(-dir.z, 0, dir.x)
	var offset := lane if z in ["outside", "innerlink"] else lane * .22
	var taper := clampf(minf(distance, path.length - distance), 0, 1)
	p += right * offset * taper
	return {"p": p, "yaw": atan2(dir.x, dir.z), "zone": z}
