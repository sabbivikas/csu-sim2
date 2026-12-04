extends RefCounted
## HealthLine riders (the people half of the old src/transit.js): people wait on the HealthLine platforms, get on
## when a bus stands at the platform with its doors open, and some get off and walk away over the nearest signal
## crossing (waiting for the walk light), out of sight. Owned and ticked by scripts/features/traffic.gd.
##
## Bodies: the crowds part's outdoor crowd (main.features["crowds"].out_crowd, a crowd_mm.gd MultiMesh crowd with
## wardrobe_look() shapes), so riders add no draw calls of their own and dress for winter with everyone else. If the
## crowds module is off, one crowd_mm.gd node of our own.
##
## Rules (placed by rule, no rider counts were found): people come to a platform at
##   rate/min = (0.1 + 0.9 * busy * (0.55 + 0.45 * class_change) + 0.7 * rush) * (0.55 at weekends)
## with busy and class_change from scripts/crowds/rules.gd (the campus crowd's clock) and rush from traffic's volume
## curve above 0.4 (weekday rush hours). About 1.2 a minute at a weekday class change, 0.15 a minute late at night;
## at most CAP on a platform. 0-6 get off a bus (more at class change and rush hour). Only platforms within ACTIVE
## metres of the camera have bodies; the others keep a count, so a platform you walk up to already has its riders.
## A bus waits (sim hold) for riders still getting on, up to 22 s at the platform.

const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const Rules := preload("res://scripts/crowds/rules.gd")
const Sim := preload("res://scripts/traffic/sim.gd")
const Vehicles := preload("res://scripts/traffic/vehicles.gd")

const ACTIVE := 200.0
const WALK := 1.3
const HALF_W := 1.275          # half the bus's width (vehicles.gd _healthline W / 2)
const DECK := 0.3              # platform top (tools/outdoor/transit.gd) = the low bus floor
const PLATFORM_END := 11.4     # the platform is 24 m long; people step up and down just inside the ends
const HOLD_MAX := 22.0

var tr: Node
var crowd: Node3D
var phone := false
var cap := 18
var platforms: Array = []
var buses: Array = []
var stats := {"waiting": 0, "walking": 0, "boarded": 0, "alighted": 0, "rate": 0.0, "active": 0}
var force_hour := -1.0

var _rng := RandomNumberGenerator.new()
var _rate := 0.0
var _clock_t := 0.0
var _first := true
var _frame := 0
var _t := 0.0
var _seed := 0


func setup(traffic: Node, c: Node3D, is_phone: bool) -> void:
	tr = traffic
	crowd = c
	phone = is_phone
	cap = 9 if phone else 18
	_rng.seed = 6150
	for v in tr.sim.fleet:
		if v.bus:
			buses.append(v)
	for S in tr.station_spots:
		var h: float = S.heading
		var xf := Transform3D(Basis(Vector3.UP, h), Vector3(S.px, 0.0, S.pz))
		var P := {"name": S.name, "xf": xf, "x": S.x, "z": S.z, "riders": [], "virtual": 0.0, "active": false,
			"next_in": 0.0, "bus": null, "visit_t": 0.0, "out_n": 0, "out_done": 0, "board_go": false,
			"spots": [], "cross": -1, "end": 1.0, "mid": Vector3.ZERO, "kerbs": []}
		_spots(P)
		_link_crossing(P)
		platforms.append(P)


## Standing spots spread along the platform, thicker round the shelter, not in a line; and the six bench seats.
func _spots(P: Dictionary) -> void:
	var out: Array = P.spots
	for b in [-1.5, 1.5]:
		for s in [-0.6, 0.0, 0.6]:
			out.append({"l": Vector3(0.62, DECK, b + s), "sit": true, "used": false})
	var tries := 0
	while out.size() < 6 + 30 and tries < 600:
		tries += 1
		var along := clampf(_rng.randfn(0.0, 4.6), -10.5, 10.5)
		var o := _rng.randf_range(-0.62, 0.3)
		if absf(along) < 2.8 and o > 0.15:          # the benches
			continue
		if absf(absf(along) - 7.5) < 0.5 and o > 0.1:   # the sign post and the ticket machine
			continue
		var l := Vector3(o, DECK, along)
		var ok := true
		for q in out:
			if not q.sit and Vector2(q.l.x - l.x, q.l.z - l.z).length() < 0.75:
				ok = false
				break
		if ok:
			out.append({"l": l, "sit": false, "used": false})


## The signal crossing over Euclid nearest one end of the platform: riders come and go that way.
func _link_crossing(P: Dictionary) -> void:
	var xf: Transform3D = P.xf
	var fwd := xf.basis * Vector3(0, 0, 1)
	var best := 45.0
	for i in tr.crossings.size():
		var c: Dictionary = tr.crossings[i]
		var a: Vector2 = c.a
		var b: Vector2 = c.b
		var u := (b - a).normalized()
		if absf(u.dot(Vector2(fwd.x, fwd.z))) > 0.5:
			continue                                  # runs along Euclid, not across it
		for e in [-1.0, 1.0]:
			var ep := xf * Vector3(0, 0, e * 12.0)
			var q := Geometry2D.get_closest_point_to_segment(Vector2(ep.x, ep.z), a, b)
			var d := q.distance_to(Vector2(ep.x, ep.z))
			if d < best:
				best = d
				P.cross = i
				P.end = e
				P.mid = Vector3(q.x, 0.0, q.y)
				var away := (b - a).normalized()
				P.kerbs = [Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(-away.x, 0, -away.y), Vector3(away.x, 0, away.y)]


func _clock() -> void:
	var n := Rules.now()
	var h: float = n.h if force_hour < 0.0 else force_hour
	var model = null
	var school = tr.main.features.get("school")
	if school and "model" in school and "ready_" in school and school.ready_:
		model = school.model
	var busy := Rules.busy_at(h)
	var cc := Rules.class_change(h, n.dow, model)
	var rush := maxf(0.0, Sim.volume_at(h, n.dow) - 0.4) / 0.6
	var weekend: bool = n.dow == 0 or n.dow == 6
	_rate = (0.1 + 0.9 * busy * (0.55 + 0.45 * cc) + 0.7 * rush) * (0.55 if weekend else 1.0)
	stats.rate = snappedf(_rate, 0.01)
	if _first:
		_first = false
		var head := Sim.headway_at(h, n.dow) / 60.0
		for P in platforms:
			P.virtual = minf(cap, _rate * head * _rng.randf_range(0.25, 1.0))


func tick(dt: float, cam: Camera3D, hidden: bool) -> void:
	if crowd == null or cam == null:
		return
	_t += dt
	_frame += 1
	_clock_t -= dt
	if _clock_t <= 0.0:
		_clock_t = 1.0
		_clock()
	var cp := cam.global_position
	var waiting := 0
	var walking := 0
	var active := 0
	for P in platforms:
		var d := Vector2(P.xf.origin.x - cp.x, P.xf.origin.z - cp.z).length()
		var bus = _bus_at(P)
		if hidden or d > ACTIVE + 30.0:
			if P.active:
				_deactivate(P)
			P.virtual = minf(cap, P.virtual + _rate / 60.0 * dt)
			if bus != null:
				P.virtual = 0.0            # out of sight: everyone waiting got on
			continue
		if not P.active:
			if d > ACTIVE:
				P.virtual = minf(cap, P.virtual + _rate / 60.0 * dt)
				continue
			_activate(P)
		active += 1
		_platform(P, bus, dt, cam)
		for r in P.riders:
			if r.mode == "walk" or r.mode == "delay":
				walking += 1
			else:
				waiting += 1
	stats.waiting = waiting
	stats.walking = walking
	stats.active = active


func _bus_at(P: Dictionary):
	for v in buses:
		if v.active and v.station != null and absf(v.x - P.x) + absf(v.z - P.z) < 14.0:
			return v
	return null


func _activate(P: Dictionary) -> void:
	P.active = true
	P.next_in = _rng.randf_range(1.0, 60.0 / maxf(_rate, 0.05))
	var n := mini(roundi(P.virtual), cap)
	for i in n:
		var s := _free_spot(P)
		if s < 0:
			break
		var r := _new_rider(P, P.xf * P.spots[s].l)
		_settle(P, r, s)
	P.virtual = 0.0


func _deactivate(P: Dictionary) -> void:
	var n := 0
	for r in P.riders:
		if r.then == "wait" or r.mode in ["stand", "sit"]:
			n += 1
		crowd.remove(r.id)
	P.riders.clear()
	for s in P.spots:
		s.used = false
	P.virtual = float(n)
	P.active = false
	if P.bus != null:
		P.bus.hold = false
		P.bus = null


func _new_rider(P: Dictionary, at: Vector3) -> Dictionary:
	_seed += 1
	var r := {"id": crowd.add(CrowdMM.wardrobe_look(52000 + _seed), Transform3D(Basis(), at), "walk", 0.0),
		"pos": at, "yaw": 0.0, "way": [], "wi": 0, "gate": -1, "then": "wait", "mode": "walk", "spot": -1,
		"face": 0.0, "delay": 0.0, "ext": 0, "door": -1, "sway": _rng.randf() * TAU, "on": Vector3.ZERO}
	P.riders.append(r)
	return r


func _free_spot(P: Dictionary) -> int:
	var free := []
	var seats := []
	for i in P.spots.size():
		if not P.spots[i].used:
			(seats if P.spots[i].sit else free).append(i)
	if seats.size() > 0 and (free.is_empty() or _rng.randf() < 0.3):
		return seats[_rng.randi() % seats.size()]
	if free.is_empty():
		return -1
	return free[_rng.randi() % free.size()]


## A rider stops at their spot: sits on the bench, or stands (on a phone, idle, or talking), facing up the street
## the bus comes from, the platform edge, or anywhere.
func _settle(P: Dictionary, r: Dictionary, s: int) -> void:
	var xf: Transform3D = P.xf
	var spot: Dictionary = P.spots[s]
	spot.used = true
	r.spot = s
	r.pos = xf * spot.l
	var f: Vector3
	var anim: String
	if spot.sit:
		f = xf.basis * Vector3(-1, 0, 0)
		anim = "sit_phone" if _rng.randf() < 0.6 else "sit"
		r.mode = "sit"
	else:
		var k := _rng.randf()
		if k < 0.45:
			f = xf.basis * Vector3(-0.35, 0, -1).rotated(Vector3.UP, _rng.randf_range(-0.5, 0.5))
		elif k < 0.75:
			f = xf.basis * Vector3(-1, 0, 0).rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
		else:
			f = Vector3(1, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		var a := _rng.randf()
		anim = "phone" if a < 0.42 else ("idle" if a < 0.8 else ("queue_idle" if a < 0.9 else "talk"))
		r.mode = "stand"
	r.face = atan2(f.x, f.z)
	r.yaw = r.face
	crowd.set_anim(r.id, anim)
	crowd.set_speed(r.id, 0.0)
	_put(r)


func _put(r: Dictionary) -> void:
	crowd.set_xform(r.id, Transform3D(Basis(Vector3.UP, r.yaw + PI), r.pos))


func _platform(P: Dictionary, bus, dt: float, cam: Camera3D) -> void:
	# Someone new comes to the platform now and then, from beyond the far kerb of the crossing.
	P.next_in -= dt
	if P.next_in <= 0.0:
		P.next_in = -log(1.0 - _rng.randf() * 0.98) * 60.0 / maxf(_rate, 0.05)
		if P.riders.size() < cap + 6:
			if not _arrive(P, cam):
				P.next_in = 2.0
	# The bus at the platform.
	if bus != null and P.bus == null:
		P.bus = bus
		P.visit_t = 0.0
		P.out_done = 0
		P.board_go = false
		var busy := clampf(_rate / 1.3, 0.0, 1.0)
		P.out_n = _rng.randi_range(0, 1 + roundi(5.0 * busy))
		if phone:
			P.out_n = mini(P.out_n, 3)
	if P.bus != null and (bus == null or bus != P.bus):
		P.bus.hold = false
		P.bus = null
		for r in P.riders:              # the bus went without them: back to a spot to wait for the next one
			if r.then == "board":
				_to_spot(P, r)
	if P.bus != null and P.bus.doors:
		var v = P.bus
		P.visit_t += dt
		while P.out_done < P.out_n and P.visit_t > 0.3 + floorf(P.out_done / 3.0) * 1.1 + 0.25 * (P.out_done % 3):
			_alight(P, v, P.out_done % 3)
			P.out_done += 1
		if not P.board_go and P.visit_t > 0.6 + ceilf(P.out_n / 3.0) * 1.1:
			P.board_go = true
			_board_all(P, v)
		var still := false
		for r in P.riders:
			if r.then == "board":
				still = true
				break
		v.hold = still and v.dwell < HOLD_MAX
	for r in P.riders.duplicate():
		_step(P, r, dt, cam)
	if _frame % 3 == 0:
		_fidget(P, cam)


## A new rider walks in over the crossing; false if they would appear in view (try again shortly).
func _arrive(P: Dictionary, cam: Camera3D) -> bool:
	var s := _free_spot(P)
	if s < 0:
		return true
	var xf: Transform3D = P.xf
	var way := []
	var gate := -1
	var start: Vector3
	if P.cross >= 0:
		var k := _rng.randi() % 2
		var kerb: Vector3 = P.kerbs[k]
		var away: Vector3 = P.kerbs[2 + k]
		var walk_on := _side(away) * (1.0 if _rng.randf() < 0.5 else -1.0)     # along the pavement
		start = kerb + away * _rng.randf_range(2.0, 3.5) + walk_on * 16.0
		way = [kerb + away * 1.5 + walk_on * 1.5, kerb + _side(away) * _rng.randf_range(-1.0, 1.0), P.mid, xf * Vector3(-0.2, 0.0, P.end * 12.6), xf * Vector3(-0.2, DECK, P.end * PLATFORM_END)]
		gate = 2
	else:
		var e := 1.0 if _rng.randf() < 0.5 else -1.0
		start = xf * Vector3(-0.2, 0.0, e * 26.0)
		way = [xf * Vector3(-0.2, 0.0, e * 12.6), xf * Vector3(-0.2, DECK, e * PLATFORM_END)]
	if start.distance_to(cam.global_position) < 50.0 and cam.is_position_in_frustum(start + Vector3(0, 1, 0)):
		return false
	var r := _new_rider(P, start)
	way.append(xf * P.spots[s].l)
	P.spots[s].used = true
	r.spot = s
	r.way = way
	r.gate = gate
	r.then = "wait"
	crowd.set_speed(r.id, WALK)
	return true


func _side(u: Vector3) -> Vector3:
	return Vector3(-u.z, 0, u.x)


func _door_world(v, door: int, out: float) -> Vector3:
	var h: float = v.heading
	var b := Basis(Vector3.UP, h)
	return Vector3(v.x, DECK, v.z) + b * Vector3(out, 0.0, Vehicles.HL_DOORS[door])


## Someone gets off through a door and walks away: along the platform, over the crossing, on out of sight.
func _alight(P: Dictionary, v, door: int) -> void:
	var xf: Transform3D = P.xf
	var at := _door_world(v, door, HALF_W - 0.5)
	var r := _new_rider(P, at)
	var step := _door_world(v, door, HALF_W + 0.8)
	var lp := xf.affine_inverse() * step
	var way := [step, xf * Vector3(lp.x + _rng.randf_range(-0.1, 0.4), DECK, lp.z + P.end * 2.0)]
	if P.cross >= 0:
		var k := _rng.randi() % 2
		var kerb: Vector3 = P.kerbs[k]
		var away: Vector3 = P.kerbs[2 + k]
		way.append_array([xf * Vector3(-0.2, DECK, P.end * PLATFORM_END), xf * Vector3(-0.2, 0.0, P.end * 12.6), P.mid + _side(away) * _rng.randf_range(-0.8, 0.8),
			kerb + _side(away) * _rng.randf_range(-1.0, 1.0)])
		# then along the pavement one way or the other (not on into the buildings)
		r.on = _side(away) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var p: Vector3 = kerb + away * _rng.randf_range(2.0, 3.5) + r.on * 2.0
		way.append_array([p, p + r.on * 10.0])
		r.gate = 5
	else:
		way.append_array([xf * Vector3(-0.2, DECK, P.end * PLATFORM_END), xf * Vector3(-0.2, 0.0, P.end * 20.0)])
	r.way = way
	r.then = "leave"
	r.mode = "walk"
	crowd.set_speed(r.id, WALK * _rng.randf_range(0.95, 1.15))
	stats.alighted += 1


## Everyone waiting on the platform heads for the nearest door; each door takes one at a time.
func _board_all(P: Dictionary, v) -> void:
	var queue := [0.0, 0.0, 0.0]
	var list := []
	for r in P.riders:
		if r.then == "wait" and r.mode in ["stand", "sit"]:
			list.append(r)
	list.sort_custom(func(a, b): return _door_dist(v, a.pos) < _door_dist(v, b.pos))
	for r in list:
		_send_to_door(P, v, r, queue)


func _door_dist(v, p: Vector3) -> float:
	var best := INF
	for i in Vehicles.HL_DOORS.size():
		best = minf(best, _door_world(v, i, HALF_W).distance_to(p))
	return best


func _send_to_door(P: Dictionary, v, r: Dictionary, queue: Array) -> void:
	var best := 0
	var bd := INF
	for i in Vehicles.HL_DOORS.size():
		var d: float = _door_world(v, i, HALF_W).distance_to(r.pos) + queue[i] * 1.2
		if d < bd:
			bd = d
			best = i
	r.door = best
	r.delay = queue[best] * 0.9 + _rng.randf() * 0.3
	queue[best] += 1.0
	if r.spot >= 0:
		P.spots[r.spot].used = false
		r.spot = -1
	r.way = [_door_world(v, best, HALF_W + 0.55 + minf(queue[best], 3.0) * 0.1), _door_world(v, best, HALF_W - 0.7)]
	r.wi = 0
	r.gate = -1
	r.then = "board"
	r.mode = "delay"
	if r.delay <= 0.0:
		r.mode = "walk"
		crowd.set_anim(r.id, "walk")
		crowd.set_speed(r.id, WALK)


func _to_spot(P: Dictionary, r: Dictionary) -> void:
	var s := _free_spot(P)
	if s < 0:
		s = 6
	P.spots[s].used = true
	r.spot = s
	r.way = [P.xf * P.spots[s].l]
	r.wi = 0
	r.then = "wait"
	r.mode = "walk"
	crowd.set_anim(r.id, "walk")
	crowd.set_speed(r.id, WALK)


func _step(P: Dictionary, r: Dictionary, dt: float, cam: Camera3D) -> void:
	match r.mode:
		"delay":
			r.delay -= dt
			if r.delay <= 0.0:
				r.mode = "walk"
				crowd.set_anim(r.id, "walk")
				crowd.set_speed(r.id, WALK)
			return
		"walk":
			pass
		_:
			return
	if r.wi >= r.way.size():
		_done(P, r, cam)
		return
	if r.wi == r.gate and P.cross >= 0 and not tr.walk_ok(P.cross):
		if crowd._people[r.id].speed > 0.0:
			crowd.set_speed(r.id, 0.0)
			crowd.set_anim(r.id, "phone" if _rng.randf() < 0.4 else "idle")
		return
	if crowd._people[r.id].speed == 0.0:
		crowd.set_anim(r.id, "walk")
		crowd.set_speed(r.id, WALK)
	var to: Vector3 = r.way[r.wi]
	var d := Vector2(to.x - r.pos.x, to.z - r.pos.z)
	var l := d.length()
	var s: float = WALK * dt
	if l <= s:
		r.pos = to
		r.wi += 1
	else:
		var u := d / l
		var y: float = r.pos.y + (to.y - r.pos.y) * minf(1.0, s / maxf(l, 0.6))
		r.pos = Vector3(r.pos.x + u.x * s, y, r.pos.z + u.y * s)
		var want := atan2(u.x, u.y)
		r.yaw += wrapf(want - r.yaw, -PI, PI) * minf(1.0, dt * 8.0)
	_put(r)


func _done(P: Dictionary, r: Dictionary, cam: Camera3D) -> void:
	match r.then:
		"wait":
			if r.spot < 0:
				r.spot = _free_spot(P)
				if r.spot < 0:
					r.spot = 6
			if P.bus != null and P.bus.doors and P.board_go:
				_settle(P, r, r.spot)
				_send_to_door(P, P.bus, r, [0.0, 0.0, 0.0])
			else:
				_settle(P, r, r.spot)
		"board":
			_remove(P, r)
			stats.boarded += 1
		"leave":
			# Out of sight (or far off): gone. In view: walk on a little further, at most a few times.
			var seen: bool = r.pos.distance_to(cam.global_position) < 70.0 and cam.is_position_in_frustum(r.pos + Vector3(0, 1, 0))
			if seen and r.ext < 4:
				r.ext += 1
				var a: Vector3 = r.way[r.way.size() - 2]
				var b: Vector3 = r.way[r.way.size() - 1]
				var u: Vector3 = r.on if r.on != Vector3.ZERO else (b - a).normalized()
				u.y = 0.0
				r.way.append(b + u * 10.0)
			else:
				_remove(P, r)


func _remove(P: Dictionary, r: Dictionary) -> void:
	if r.spot >= 0 and r.then != "leave":
		P.spots[r.spot].used = false
	crowd.remove(r.id)
	P.riders.erase(r)


## Standing riders shift their weight and look about a little (as the campus crowd's door groups do).
func _fidget(P: Dictionary, cam: Camera3D) -> void:
	if P.xf.origin.distance_to(cam.global_position) > 45.0:
		return
	for r in P.riders:
		if r.mode == "stand":
			r.yaw = r.face + sin(_t * 0.3 + r.sway) * 0.3
			_put(r)


func clear() -> void:
	for P in platforms:
		if P.active:
			_deactivate(P)
