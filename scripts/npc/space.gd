extends RefCounted
## Stable right of way. Seated and queuing people keep their reserved places. Walkers select a
## free shoulder relative to their direction of travel. No decision depends on the camera.
const GAP := .74
const Routes := preload("res://scripts/npc/routes.gd")


static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))


static func clear(bins: Dictionary, p: Vector3) -> bool:
	var key := cell(p)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for q in bins.get(key + Vector2i(dx, dz), []):
				if absf(p.y - q.y) < 1.3 and Vector2(p.x - q.x, p.z - q.z).length_squared() < GAP * GAP:
					return false
	return true


static func resolve(states: Array, players := PackedVector3Array()) -> void:
	var lines := {}
	for s in states:
		if s.has("lift"):
			if not lines.has(s.lift):
				lines[s.lift] = []
			lines[s.lift].append(s)
	for line in lines.values():
		line.sort_custom(func(a, b): return a.joined < b.joined)
		for rank in range(1, line.size()):
			var s: Dictionary = line[rank]
			s.p = Routes.sample(s.approach, maxf(0, s.distance - rank * .95), 0.0).p
	var bins := {}
	for moving in [false, true]:
		if moving:
			for player in players:
				var bucket := cell(player)
				if not bins.has(bucket):
					bins[bucket] = []
				bins[bucket].append(player)
		for s in states:
			if s.zone == "private" or (s.pace > .0) != moving:
				continue
			var p: Vector3 = s.p
			if not clear(bins, p):
				var forward := Vector3(sin(s.yaw), 0, cos(s.yaw))
				var side := Vector3(forward.z, 0, -forward.x)
				var found := false
				for back in 10:
					for shift in [0, .8, -.8, 1.55, -1.55]:
						var q: Vector3 = p - forward * (back * GAP) + side * float(shift)
						if clear(bins, q):
							s.p = q
							s.yielding = true
							found = true
							break
					if found:
						break
			var key := cell(s.p)
			if not bins.has(key):
				bins[key] = []
			bins[key].append(s.p)


## At corners two otherwise separated endpoints can swap sides. Find the closest simultaneous
## approach between samples. A person who would cut through another waits for the next sample.
static func prepare_motion(current: Array, following: Array) -> void:
	var bins := {}
	var pairs := []
	for i in current.size():
		var s: Dictionary = current[i]
		var start: Vector3 = s.p
		var end: Vector3 = following[i].p
		s.motion = Vector3.ZERO
		if s.zone == "private":
			continue
		if s.zone == following[i].zone and start.distance_squared_to(end) < 4:
			s.motion = end - start
		else:
			end = start
		var lo := cell((start.min(end) - Vector3.ONE * .37) / 3)
		var hi := cell((start.max(end) + Vector3.ONE * .37) / 3)
		var seen := {}
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				var key := Vector2i(x, z)
				if not bins.has(key):
					bins[key] = []
				for j in bins[key]:
					if not seen.has(j):
						pairs.append(Vector2i(j, i))
						seen[j] = true
				bins[key].append(i)
	var changed := true
	while changed:
		changed = false
		for pair in pairs:
			var a: Dictionary = current[pair.x]
			var b: Dictionary = current[pair.y]
			if b.motion == Vector3.ZERO:
				continue
			var dv: Vector3 = a.motion - b.motion
			if dv.length_squared() < .000001:
				continue
			var gap: Vector3 = a.p - b.p
			if minf(gap.y, gap.y + dv.y) >= 1.3 or maxf(gap.y, gap.y + dv.y) <= -1.3:
				continue
			var horizontal := Vector2(gap.x, gap.z)
			var speed := Vector2(dv.x, dv.z)
			var fraction := clampf(-horizontal.dot(speed) / maxf(speed.length_squared(), .000001), 0, 1)
			if (horizontal + speed * fraction).length_squared() < .73 * .73:
				# Stable right of way: the earlier resident proceeds and the later one waits.
				# Stopping both could leave a pair permanently nose-to-nose in a doorway.
				b.motion = Vector3.ZERO
				changed = true
