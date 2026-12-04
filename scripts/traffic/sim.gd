extends RefCounted
## The traffic simulation, ported rule for rule from the three.js game (src/traffic.js createTraffic().update and
## src/garageTraffic.js stepDriveway), on the network baked by tools/traffic/build_network.gd.
## Cars, vans, pickups, delivery trucks and city buses on the streets around campus, HealthLine buses on Euclid.
## Each moving vehicle follows a mapped road in its lane and turns onto a connecting road at the end along a curve.
## Rules of the road: one-way streets only the right way; a gap to the one ahead; stop at red lights (right on red
## after a full stop); signal before turning; brake for the player and for walkers in the path; buses use the
## median lane on Euclid and stop at the mapped HealthLine stations. Kinematic: no physics bodies.
## Changes from the old game (each recorded in docs/parts/traffic.md):
##   - HealthLine headways from RTA's current timetable (viewed 3 Dec 2026): 15 min from 5 am to 11 pm every day,
##     30 min overnight (the old game: 15 min weekdays 6 am-7 pm, else 30).
##   - Garages: cars go in while a garage fills (by the fullness rule below) and come out while it empties.

const Streets := preload("res://scripts/traffic/signals.gd")
const Vehicles := preload("res://scripts/traffic/vehicles.gd")

const MIX := [["sedan", 0.52], ["suv", 0.21], ["pickup", 0.12], ["van", 0.09], ["truck", 0.06]]
const CAR_PAINT := [0xe8e8e6, 0x1c1d21, 0x8a9096, 0x5c636b, 0x9c2b2b, 0x27406b, 0xbfc2c4, 0x2f4a3c, 0x7a1f24, 0xd0c8b4, 0xe8e8e6, 0x8a9096, 0x1c1d21]
const KINDS := ["sedan", "suv", "pickup", "van", "truck", "citybus", "healthline"]


class Veh:
	var kind := ""
	var k := 0                 # index in KINDS
	var bus := false
	var city := false
	var road := 0
	var dir := 1
	var at := 0.0
	var keen := 1.0
	var speed := 0.0
	var len := 4.5
	var half := 0.95
	var pull := 1.9
	var x := 0.0
	var z := 0.0
	var heading := 0.0
	var turn = null            # {x0,z0,cx,cz,x1,z1,t,side,bend,len}
	var nxt = null             # {none} or {b,dir,at,x1,z1,h1,side,bend}
	var served := ""
	var dwell := 0.0
	var doors := false
	var hold := false
	var active := false
	var rank := 0.0
	var wait := 0.0
	var rtor = null
	var stop_ref = null
	var stop_dist := 0.0
	var brake := false
	var drop := -1.0           # seconds left of a showtime drop-off, -1 none
	var dropped := false
	var shift := 0.0
	var paint := Color.WHITE
	var east := false
	var station = null         # the station dict a bus stands at
	var visit = null           # garage visit {gate, x, z, progress, waiting, leaving, park}
	var next_visit := 10.0
	var deck := 0.0            # how far down the garage ramp (old deckDrop)
	var bits := 0              # lamp bits for the shader
	var lag := 0.0             # time not yet simulated (far vehicles step every other frame)
	var gate_roll := -1        # the gate this car last decided about


var roads: Array
var links: Array
var signals: Array
var garages: Array
var dropoffs: PackedVector2Array
var fleet: Array = []
var events: Array = []         # {type: "chime"/"horn", x, z} for sound, drained by whoever listens
var stats := {"crossings": 0, "red_runs": 0, "right_on_red": 0, "bus_log": [], "garage_in": 0, "garage_out": 0}
var volume := 0.6
var show := 0.0
var hour := 12.0
var dow := 3
var clock := 0.0               # signal clock: the look_time the lamp shader cycles on (scripts/world/sky.gd)
var bus_t := 0.0
var cam := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var euclid := PackedInt32Array()
var chester := PackedInt32Array()
var gates: Array = []          # HealthLine entries [{b, dir, east}]
var due: Array = []
var first := true
var blink := 0.0
var bus_first := -1.0          # tests: seconds until the first bus each way (--bus-at)
var _road_head := PackedInt32Array()
var _next_in := PackedInt32Array()
const FAR := 320.0             # metres (Manhattan) from the camera beyond which a vehicle steps every other frame
var _frame := 0
var people := PackedVector2Array()   # who vehicles must not hit (the player, walkers), set each frame


func _init(net: Dictionary, phone: bool) -> void:
	rng.seed = 44115
	roads = net.roads
	links = net.links
	signals = net.signals
	garages = net.garages
	dropoffs = net.dropoffs
	for i in roads.size():
		if roads[i].euclid:
			euclid.append(i)
		if roads[i].chester:
			chester.append(i)
	var n_cars := 40 if phone else 120
	var n_city := (1 if phone else 3) if chester.size() else 0
	var n_bus := (3 if phone else 5) if euclid.size() else 0
	var kinds := []
	for i in n_cars:
		var x := (i + 0.5) / n_cars
		var kk := "sedan"
		for m in MIX:
			if x < m[1]:
				kk = m[0]
				break
			x -= m[1]
		kinds.append(kk)
	for i in n_city:
		kinds.append("citybus")
	for i in n_bus:
		kinds.append("healthline")
	for i in kinds.size():
		var v := Veh.new()
		v.kind = kinds[i]
		v.k = KINDS.find(v.kind)
		var sp: Array = Vehicles.SPEC[v.kind]
		v.len = sp[0]; v.half = sp[1]; v.pull = sp[2]
		v.bus = v.kind == "healthline"
		v.city = v.kind == "citybus"
		v.keen = 0.88 + rng.randf() * 0.24
		v.rank = 0.0 if v.bus else fmod(i * 0.6180339887, 1.0)
		var hex: int
		if v.bus:
			hex = 0xffffff
		elif v.city:
			hex = 0xe9eaec
		elif v.kind == "truck":
			hex = [0xe8e8e6, 0x27406b, 0x8a9096][rng.randi() % 3]
		else:
			hex = CAR_PAINT[rng.randi() % CAR_PAINT.size()]
		v.paint = Vehicles.lin(hex)
		fleet.append(v)
	_road_head.resize(roads.size())
	_next_in.resize(fleet.size())
	# HealthLine: where buses enter Euclid at the edge of the map, one entry eastbound and one westbound.
	var entries := []
	for b in euclid:
		var R: Dictionary = roads[b]
		for dir in ([R.o] if R.o else [1, -1]):
			var start_end := 0 if dir > 0 else 1
			var fed := false
			var l: PackedInt32Array = links[b][start_end]
			for i in range(0, l.size(), 2):
				if roads[l[i]].euclid and legal(l[i], 1 if l[i + 1] == 1 else -1):
					fed = true
			if fed:
				continue
			var p := pose(b, dir, 0.0 if dir > 0 else R.len, true)
			entries.append({"b": b, "dir": dir, "x": p.x, "east": sin(p.z) > 0})
	var e_east := entries.filter(func(e): return e.east)
	var e_west := entries.filter(func(e): return not e.east)
	e_east.sort_custom(func(a, b): return a.x < b.x)
	e_west.sort_custom(func(a, b): return a.x > b.x)
	if e_east.size():
		gates.append(e_east[0])
	if e_west.size():
		gates.append(e_west[0])
	for i in gates.size():
		due.append(40.0 + i * 450.0 + rng.randf() * 200.0)


func legal(b: int, dir: int) -> bool:
	return not roads[b].o or roads[b].o == dir


## Where a vehicle sits `at` metres along a road, travelling in `dir`: (x, z, heading). shift: metres to the kerb.
func pose(road: int, dir: int, at: float, bus: bool, shift := 0.0) -> Vector3:
	var R: Dictionary = roads[road]
	var seg: PackedFloat32Array = R.seg
	var p: PackedVector2Array = R.p
	var d := clampf(at, 0.0, R.len)
	var i := 0
	while i < seg.size() - 1 and d > seg[i]:
		d -= seg[i]
		i += 1
	var a := p[i]
	var b := p[i + 1]
	var l: float = seg[i] if seg[i] > 0.0 else 1.0
	var t := minf(1.0, d / l)
	var dx := (b.x - a.x) / l
	var dz := (b.y - a.y) / l
	if dir < 0:
		dx = -dx
		dz = -dz
	var lane: float
	if R.o:
		lane = (((-1.0 if bus else 1.0) * (R.w / 2.0 - R.w / R.lanes / 2.0)) if R.lanes >= 2 else 0.0) + shift
	else:
		lane = (2.0 if bus else maxf(1.6, R.w / 4.0 - (0.5 if R.parked else 0.0))) + shift
	return Vector3(a.x + (b.x - a.x) * t - dz * lane, a.y + (b.y - a.y) * t + dx * lane, atan2(dx, dz))


## Where the platform of each HealthLine station is (src/traffic.js stationSpots()).
func station_spots() -> Array:
	var out := []
	for i in roads.size():
		var R: Dictionary = roads[i]
		if not R.o:
			continue
		for st in R.stations:
			var p := pose(i, R.o, st.d, true)
			out.append({"name": st.name, "x": p.x, "z": p.y, "heading": p.z, "px": p.x + cos(p.z) * 2.75, "pz": p.y - sin(p.z) * 2.75})
	return out


## How busy the streets are, 0..1, for an hour (0..24) and a day of the week (0 Sunday .. 6 Saturday).
## The old game's rule (src/traffic.js volumeAt), not a traffic count.
static func volume_at(h: float, d: int) -> float:
	var K: Array
	if d == 0 or d == 6:
		K = [[0, 0.07], [6, 0.06], [9, 0.2], [12, 0.45], [15, 0.5], [18, 0.42], [21, 0.3], [24, 0.07]]
	else:
		K = [[0, 0.06], [5, 0.06], [6.5, 0.4], [7.5, 1], [8.8, 1], [10, 0.6], [15, 0.62], [16, 0.95], [17.8, 1], [18.6, 0.42], [19, 0.36], [21, 0.28], [23, 0.12], [24, 0.06]]
	var i := 0
	while i < K.size() - 2 and h >= K[i + 1][0]:
		i += 1
	return K[i][1] + (K[i + 1][1] - K[i][1]) * (h - K[i][0]) / (K[i + 1][0] - K[i][0])


## Playhouse Square showtimes: arriving about 7-7:30 pm, leaving about 10-10:30 pm (old rule). 0..1.
static func showtime_at(h: float) -> float:
	return maxf(0.0, maxf(1.0 - absf(h - 19.2) / 0.55, 1.0 - absf(h - 22.25) / 0.55))


## Seconds between HealthLine buses each way. RTA timetable effective 31 Mar 2024 (viewed 3 Dec 2026, stop
## Euclid & E 30): about every 15 minutes from about 5 am to about 11 pm on every day type, 30 minutes overnight.
static func headway_at(h: float, _d: int) -> float:
	return 900.0 if h >= 5.0 and h < 23.0 else 1800.0


## Parking fullness of a garage, 0..1, by hour and weekday. A RULE, not a measurement: a commuter campus fills from
## 7 am, peaks late morning, empties after 5 pm, with evening classes holding some; weekends light. South Garage
## (open 24/7, the only overnight visitor parking, CSU page viewed 3 Dec 2026) keeps more overnight. Prospect Garage
## is open 5 am-11:59 pm (CSU page viewed 3 Dec 2026).
static func fullness(code: String, h: float, d: int) -> float:
	var K: Array
	if d == 0 or d == 6:
		K = [[0, 0.04], [8, 0.05], [11, 0.15], [14, 0.2], [17, 0.15], [20, 0.1], [24, 0.04]]
	else:
		K = [[0, 0.04], [6, 0.05], [7, 0.15], [8, 0.45], [9.5, 0.75], [11, 0.9], [13, 0.92], [15, 0.8], [17, 0.55], [18.5, 0.4], [20.5, 0.3], [22, 0.12], [24, 0.04]]
	var i := 0
	while i < K.size() - 2 and h >= K[i + 1][0]:
		i += 1
	var f: float = K[i][1] + (K[i + 1][1] - K[i][1]) * (h - K[i][0]) / (K[i + 1][0] - K[i][0])
	if code == "SG":
		f = maxf(f, 0.12)
	if code == "PG" and h < 5.0:
		f = 0.0
	return f


## Is a garage taking cars now? Prospect Garage: 5 am to 11:59 pm (CSU, viewed 3 Dec 2026); others: always (no
## closing found for them; East and Central have permit and visitor rules this simulation does not model).
static func garage_open(code: String, h: float) -> bool:
	return not (code == "PG" and h < 5.0)


## How fast a garage fills (+) or empties (-), fraction per hour.
static func flow(code: String, h: float, d: int) -> float:
	return (fullness(code, minf(h + 0.25, 23.99), d) - fullness(code, maxf(h - 0.25, 0.0), d)) * 2.0


func light(sig: int, axis: int) -> int:
	return Streets.phase(clock, signals[sig].offset, axis)


func _free_at(x: float, z: float, gap: float) -> bool:
	for o in fleet:
		if o.active and absf(o.x - x) + absf(o.z - z) < gap + o.len / 2.0:
			return false
	return true


func _pick(list) -> int:
	return list[rng.randi() % list.size()]


## Put a vehicle on a road out of the camera's sight (or anywhere, on the first frame).
func spawn(v: Veh, anywhere: bool) -> bool:
	# Garages emptying: some cars come out of a garage mouth instead (they appear inside it, in the dark).
	if not anywhere and not v.city and v.kind != "truck" and garages.size() and rng.randf() < 0.5:
		var g: Dictionary = garages[rng.randi() % garages.size()]
		var out := -flow(g.code, hour, dow)
		if out > 0.0 and rng.randf() < minf(0.9, out * 3.0) and garage_open(g.code, hour) and _gate_free(g):
			var lane := pose(g.road, g.dir, g.at, false)
			_reset(v)
			v.road = g.road; v.dir = g.dir; v.at = g.at; v.active = true; v.speed = 0.0
			v.heading = atan2(-g.ux, -g.uz)
			v.visit = {"gate": g, "x": lane.x, "z": lane.y, "progress": 1.0, "waiting": 0.0, "leaving": true, "park": false}
			_visit_place(v, 1.0)
			stats.garage_out += 1
			return true
	for tries in 14:
		var hot := show > 0.2 and rng.randf() < 0.09 * show
		var b: int
		if v.city:
			b = _pick(chester)
		elif hot:
			b = _pick(euclid)
		elif rng.randf() < 0.15 + 0.3 * volume:
			b = _pick(euclid if rng.randf() < 0.6 or chester.is_empty() else chester)
		else:
			b = rng.randi() % roads.size()
		var R: Dictionary = roads[b]
		if R.euclid and R.w < 6:
			continue                                      # not in the bus lanes
		if hot:
			var west := false
			for q in R.p:
				if q.x < -330:
					west = true
			if not west:
				continue
		var dir: int = R.o if R.o else (1 if rng.randf() < 0.5 else -1)
		var at: float = rng.randf() * R.len if anywhere else (1.0 if dir > 0 else R.len - 1.0)
		var p := pose(b, dir, at, false)
		if not anywhere and Vector2(p.x - cam.x, p.y - cam.y).length() < 190.0:
			continue
		if not _free_at(p.x, p.y, 9.0):
			continue
		_reset(v)
		v.road = b; v.dir = dir; v.at = at; v.x = p.x; v.z = p.y; v.heading = p.z; v.active = true
		v.speed = R.limit * (0.6 if anywhere else 0.8)
		return true
	return false


func _reset(v: Veh) -> void:
	v.turn = null; v.nxt = null; v.served = ""; v.rtor = null; v.stop_ref = null; v.drop = -1.0; v.dropped = false
	v.shift = 0.0; v.wait = 0.0; v.visit = null; v.deck = 0.0; v.doors = false; v.hold = false; v.station = null; v.dwell = 0.0


func retire(v: Veh) -> void:
	v.active = false
	v.visit = null
	v.deck = 0.0
	v.turn = null
	v.nxt = null
	v.doors = false


func _send_bus(g: Dictionary) -> bool:
	for v in fleet:
		if v.bus and not v.active:
			var R: Dictionary = roads[g.b]
			var at: float = 0.5 if g.dir > 0 else R.len - 0.5
			var p := pose(g.b, g.dir, at, true)
			_reset(v)
			v.road = g.b; v.dir = g.dir; v.at = at; v.x = p.x; v.z = p.y; v.heading = p.z; v.active = true; v.speed = 7.0
			v.east = g.east
			return true
	return false


## Choose the road after this one a little before its end, so the turn can be signalled.
func plan(v: Veh) -> void:
	var end := 1 if v.dir > 0 else 0
	var l: PackedInt32Array = links[v.road][end]
	var nxt := []
	for i in range(0, l.size(), 2):
		if legal(l[i], 1 if l[i + 1] == 0 else -1):
			nxt.append([l[i], l[i + 1]])
	if v.bus:
		nxt = nxt.filter(func(n): return roads[n[0]].euclid)
		var lanes := nxt.filter(func(n): return roads[n[0]].w < 6)       # keep to the bus-only lanes where mapped
		if lanes.size():
			nxt = lanes
	elif v.city:
		var keep := nxt.filter(func(n): return roads[n[0]].chester)
		if keep.size():
			nxt = keep
	elif nxt.size() > 1 and rng.randf() < 0.6:                         # most drivers carry straight on
		var name: String = roads[v.road].name
		var same := nxt.filter(func(n): return name != "" and roads[n[0]].name == name)
		if same.size():
			nxt = same
	if nxt.is_empty():
		v.nxt = {"none": true, "side": 0, "bend": 0.0}
		return
	var pk: Array = nxt[rng.randi() % nxt.size()]
	var b: int = pk[0]
	var dir := 1 if pk[1] == 0 else -1
	var R: Dictionary = roads[b]
	var run := minf(7.0, R.len / 2.0)
	var at: float = run if dir > 0 else R.len - run
	var p1 := pose(b, dir, at, v.bus)
	var p0 := pose(v.road, v.dir, roads[v.road].len if v.dir > 0 else 0.0, v.bus)
	var d := atan2(sin(p1.z - p0.z), cos(p1.z - p0.z))                  # + is a left turn
	v.nxt = {"none": false, "b": b, "dir": dir, "at": at, "x1": p1.x, "z1": p1.y, "h1": p1.z,
		"side": 0 if absf(d) < 0.45 else (1 if d > 0 else -1), "bend": absf(d)}


## The end of a road: curve into the next one, or leave the map.
func arrive(v: Veh) -> void:
	if v.nxt == null:
		plan(v)
	var N: Dictionary = v.nxt
	v.nxt = null; v.rtor = null; v.stop_ref = null
	if N.none:
		if v.bus or v.rank > volume or not spawn(v, false):
			retire(v)
		return
	var s0 := sin(v.heading)
	var c0 := cos(v.heading)
	var s1 := sin(N.h1)
	var c1 := cos(N.h1)
	var det := s0 * c1 - c0 * s1
	var cx: float = (v.x + N.x1) / 2.0
	var cz: float = (v.z + N.z1) / 2.0
	if absf(det) > 0.2:
		var kk: float = ((N.x1 - v.x) * c1 - (N.z1 - v.z) * s1) / det
		if kk > 0 and kk < 40:
			cx = v.x + s0 * kk
			cz = v.z + c0 * kk
	v.turn = {"x0": v.x, "z0": v.z, "cx": cx, "cz": cz, "x1": N.x1, "z1": N.z1, "t": 0.0, "side": N.side, "bend": N.bend,
		"len": maxf(3.0, Vector2(cx - v.x, cz - v.z).length() + Vector2(N.x1 - cx, N.z1 - cz).length())}
	v.road = N.b; v.dir = N.dir; v.at = N.at; v.shift = 0.0


static func stop_for(limit: float, dist: float, decel: float) -> float:
	return minf(limit, sqrt(2.0 * decel * maxf(0.0, dist)))


func _gate_free(g: Dictionary) -> bool:
	for o in fleet:
		if o.visit != null and o.visit.gate == g:
			return false
	return true


func _visit_place(v: Veh, t: float) -> void:
	var g: Dictionary = v.visit.gate
	v.x = v.visit.x + (g.mx + g.ux * 6.0 - v.visit.x) * t
	v.z = v.visit.z + (g.mz + g.uz * 6.0 - v.visit.z) * t
	v.deck = -1.8 * t


## src/garageTraffic.js stepDriveway(), with the fullness rule deciding who goes in and who parks.
func _step_driveway(v: Veh, dt: float) -> bool:
	if v.visit == null:
		if v.bus or v.city or v.turn != null or v.drop >= 0.0 or v.kind == "truck" or bus_t < v.next_visit:
			return false
		var gate = null
		for g in garages:
			if g.road == v.road and g.dir == v.dir and absf(v.at - g.at) < 1.4:
				gate = g
				break
		if gate == null:
			v.gate_roll = -1
			return false
		var gi := garages.find(gate)
		if v.gate_roll == gi:
			return false
		v.gate_roll = gi                                          # one decision per pass
		var inflow := maxf(0.0, flow(gate.code, hour, dow))
		if not garage_open(gate.code, hour) or v.rank > 0.30 or rng.randf() > 0.15 + inflow * 3.0 or not _gate_free(gate):
			return false
		v.visit = {"gate": gate, "x": v.x, "z": v.z, "progress": 0.0, "waiting": 0.0, "leaving": false, "park": inflow > 0.05}
		stats.garage_in += 1
	var vis: Dictionary = v.visit
	var g: Dictionary = vis.gate
	var L: float = g.gap + 6.0
	if vis.progress >= 1.0 and not vis.leaving:
		vis.waiting += dt
		if vis.park and vis.waiting > 2.0:                        # parked for the day: out of the simulation
			retire(v)
			return true
		if vis.waiting > 12.0 + v.rank * 30.0:
			vis.leaving = true
	var lane := pose(v.road, v.dir, g.at, false)
	var blocked := false
	for p in people:
		if absf(v.x - p.x) + absf(v.z - p.y) < 3.6 and Vector2(v.x - p.x, v.z - p.y).length() < 2.6:
			blocked = true
	var merging := false
	if vis.leaving and vis.progress < 0.32:
		for o in fleet:
			if o != v and o.active and Vector2(o.x - lane.x, o.z - lane.y).length() < 8.0:
				merging = true
				break
	if not blocked and not merging:
		vis.progress = clampf(vis.progress + (-1.0 if vis.leaving else 1.0) * dt * 2.4 / L, 0.0, 1.0)
	var t: float = vis.progress
	_visit_place(v, t)
	var want := atan2(g.ux, g.uz) + (PI if vis.leaving else 0.0)
	v.heading += atan2(sin(want - v.heading), cos(want - v.heading)) * minf(1.0, dt * 4.0)
	v.speed = 0.0
	if t == 0.0 and vis.leaving:
		v.visit = null
		v.at = g.at
		v.deck = 0.0
		v.next_visit = bus_t + 180.0
	return true


func update(dt: float) -> void:
	show = showtime_at(hour)
	volume = minf(1.0, volume_at(hour, dow) + 0.05 * show)
	blink += dt
	var blink_on := fmod(blink, 0.8) < 0.4

	# Cars join and leave with the hour, always out of sight.
	for v in fleet:
		if v.bus:
			continue
		var wanted: bool = volume > 0.12 if v.city else v.rank <= volume
		if not v.active and wanted:
			spawn(v, first)
		elif v.active and not wanted and not first and v.visit == null and Vector2(v.x - cam.x, v.z - cam.y).length() > 230.0:
			retire(v)
	# The HealthLine timetable.
	bus_t += dt
	for i in gates.size():
		if bus_first >= 0.0:
			due[i] = bus_t + bus_first + i * 3.0
		if bus_t >= due[i]:
			due[i] = bus_t + (headway_at(hour, dow) if _send_bus(gates[i]) else 20.0)
	bus_first = -1.0

	# Vehicles on each road, for the gap check (no allocations: two int arrays).
	_road_head.fill(-1)
	for i in fleet.size():
		var o: Veh = fleet[i]
		if o.active:
			_next_in[i] = _road_head[o.road]
			_road_head[o.road] = i

	_frame += 1
	for vi in fleet.size():
		var v: Veh = fleet[vi]
		if not v.active:
			continue
		# Far from the camera (out of sight): every other frame, with the time saved up.
		if (vi + _frame) % 2 == 1 and absf(v.x - cam.x) + absf(v.z - cam.y) > FAR:
			v.lag += dt
			continue
		_step(v, dt + v.lag, blink_on)
		v.lag = 0.0
	if not first and rng.randf() < dt * 0.012 * volume:          # now and then, a horn somewhere
		var stuck := fleet.filter(func(o): return o.active and not o.bus and o.speed < 0.3)
		if stuck.size():
			var o: Veh = stuck[rng.randi() % stuck.size()]
			events.append({"type": "horn", "x": o.x, "z": o.z})
	if events.size() > 64:
		events = events.slice(events.size() - 64)
	first = false



func _step(v: Veh, dt: float, blink_on: bool) -> void:
	var R: Dictionary = roads[v.road]
	var cruise: float = R.limit * v.keen * (0.86 if v.bus or v.city else 1.0)
	var target := cruise
	var hazard := false
	var j := _road_head[v.road]
	while j >= 0:                                        # keep a gap to whoever is ahead in the same lane
		var o: Veh = fleet[j]
		j = _next_in[j]
		if o == v or o.dir != v.dir or (o.visit != null and o.visit.progress > 0.3) or (o.bus != v.bus and R.o and R.lanes >= 2):
			continue
		var ahead := (o.at - v.at) * v.dir
		if ahead > 0:
			var gap := ahead - (o.len + v.len) / 2.0 - 2.2
			if gap < 45:
				target = minf(target, sqrt(o.speed * o.speed + 2.0 * 2.2 * maxf(0.0, gap)))
	var to_end: float = R.len - v.at if v.dir > 0 else v.at
	if v.bus:                                             # stations: pull up, open the doors, wait, move on
		_bus_stations(v, R, to_end, cruise, dt)
		target = minf(target, _bus_target(v, R, to_end, cruise))
	if v.turn == null:
		if v.nxt == null and to_end < 42:
			plan(v)
		var nearest = null
		var nd := 1e9
		for c in R.stops:                                # red and yellow lights: stop at the bar
			var dist: float = (c.d - v.dir * (c.rad + 5.2) - v.at) * v.dir - v.len / 2.0
			if dist < -3 or dist > 70:
				continue
			var along: float = c.d if v.dir > 0 else R.len - c.d
			if along - c.rad - 5.2 < 30:
				continue
			var skip := false
			for o in R.stops:
				if o != c and (c.d - o.d) * v.dir > 0 and absf(c.d - o.d) < 34:
					skip = true
					break
			if skip:
				continue
			if dist < nd:
				nd = dist
				nearest = c
			if dist < -0.6 or v.rtor == c:
				continue
			var s := light(c.sig, c.axis)
			if s == 0 or (s == 1 and dist < v.speed * v.speed / 6.4):
				continue
			target = minf(target, stop_for(cruise, dist - 0.4, 2.6))
			# Right on red: after a full stop, if the way is clear and the turn is next on this road.
			if s == 2 and not v.bus and v.nxt != null and not v.nxt.none and v.nxt.side < 0 and v.speed < 0.2 and dist < 2.5 and to_end - dist < c.rad + 16:
				v.wait += dt
				if v.wait > 1.8 and _rtor_clear(v, c):
					v.rtor = c
					stats.right_on_red += 1
		if nearest != null:
			if v.stop_ref == nearest and v.stop_dist > 0 and nd <= 0:
				stats.crossings += 1
				if light(nearest.sig, nearest.axis) == 2 and v.rtor != nearest:
					stats.red_runs += 1
			v.stop_ref = nearest
			v.stop_dist = nd
		else:
			v.stop_ref = null
		if v.speed > 0.3:
			v.wait = 0.0
		# Showtime drop-offs: a car pulls in to the kerb by the theatres, hazards on, then moves off.
		if not v.bus and not v.city and R.euclid and show > 0.15 and not v.dropped and v.drop < 0.0:
			for p in dropoffs:
				if Vector2(p.x - v.x, p.y - v.z).length() < 22.0:
					v.dropped = true
					if rng.randf() < 0.5 * show:
						v.drop = 6.0 + rng.randf() * 5.0
					break
		if v.drop >= 0.0:
			target = minf(target, stop_for(cruise, 6.0 - v.shift * 6.0, 1.8))
			hazard = true
			v.shift = minf(0.9, v.shift + dt * 0.5)
			if v.speed < 0.2:
				v.drop -= dt
				if v.drop <= 0.0:
					v.drop = -1.0
		else:
			v.shift = maxf(0.0, v.shift - dt * 0.4)
	elif v.turn.bend > 0.35:
		target = minf(target, 4.5 if v.bus or v.city else 6.0)
	if v.nxt != null and not v.nxt.none and v.nxt.bend > 0.6:
		target = minf(target, stop_for(cruise, to_end + 2.0, 2.0) + 5.5)
	var sh := sin(v.heading)
	var ch := cos(v.heading)
	var hard := false
	var reach := v.len / 2.0 + 5.0 + v.speed * 1.6
	for p in people:                                      # brake for anyone in the lane ahead
		var fx := p.x - v.x
		var fz := p.y - v.z
		if absf(fx) + absf(fz) > reach + 4.0:
			continue
		var fwd := fx * sh + fz * ch
		if fwd < 0 or fwd > reach or absf(fx * ch - fz * sh) > v.half + (1.7 if v.turn != null else 0.9):
			continue
		target = minf(target, stop_for(cruise, fwd - v.len / 2.0 - 2.2, 4.5))
		hard = true
	var was := v.speed
	if target < v.speed:
		v.speed = maxf(target, v.speed - (8.0 if hard else 4.2) * dt)
	else:
		v.speed = minf(target, v.speed + v.pull * dt)
	v.brake = v.speed < was - 0.25 * dt or (v.speed < 0.15 and target < 0.5)

	if _step_driveway(v, dt):
		v.brake = true
		if not v.active:
			return
	elif v.turn != null:
		var T: Dictionary = v.turn
		T.t = minf(1.0, T.t + v.speed * dt / T.len)
		var a: float = 1.0 - T.t
		var b: float = T.t
		v.x = a * a * T.x0 + 2.0 * a * b * T.cx + b * b * T.x1
		v.z = a * a * T.z0 + 2.0 * a * b * T.cz + b * b * T.z1
		var tx: float = a * (T.cx - T.x0) + b * (T.x1 - T.cx)
		var tz: float = a * (T.cz - T.z0) + b * (T.z1 - T.cz)
		if absf(tx) + absf(tz) > 1e-4:
			v.heading = atan2(tx, tz)
		if T.t >= 1.0:
			v.turn = null
	else:
		v.at += v.speed * dt * v.dir
		if v.at > R.len or v.at < 0:
			if first:
				v.at = clampf(v.at, 0.0, R.len)
			else:
				arrive(v)
		if v.active and v.turn == null:
			var p := pose(v.road, v.dir, v.at, v.bus, v.shift)
			v.x = p.x
			v.z = p.y
			var turn := atan2(sin(p.z - v.heading), cos(p.z - v.heading))
			v.heading += turn if first or absf(turn) > 2.5 else turn * minf(1.0, dt * 4.0)
	if not v.active:
		return
	# Lamps: brake lights, turn signals, hazards, doors (headlights come from the shader).
	var side: int = 2 if hazard else (v.turn.side if v.turn != null else (v.nxt.side if v.nxt != null and not v.nxt.none and to_end < 36 else 0))
	v.bits = (1 if v.brake else 0) | (2 if (side > 0 or side == 2) and blink_on else 0) | (4 if (side < 0 or side == 2) and blink_on else 0) | (8 if v.doors else 0)


func _rtor_clear(v: Veh, c: Dictionary) -> bool:
	var J: Dictionary = signals[c.sig]
	for o in fleet:
		if o.active and o != v and o.road != v.road and o.speed > 1.5 and Vector2(o.x - J.x, o.z - J.z).length() < 17.0:
			return false
	for p in people:
		if Vector2(p.x - v.x, p.y - v.z).length() < 9.0:
			return false
	return true


## The stations a bus is about to reach: [station, distance] on this road and just into the next.
func _bus_ahead(v: Veh, R: Dictionary, to_end: float) -> Array:
	var out := []
	for st in R.stations:
		out.append([st, (st.d - v.at) * v.dir])
	if v.nxt != null and not v.nxt.none:
		var NR: Dictionary = roads[v.nxt.b]
		for st in NR.stations:
			var along: float = st.d if v.nxt.dir > 0 else NR.len - st.d
			out.append([st, to_end - 0.6 if along < 9 else to_end + along])
	return out


func _bus_target(v: Veh, R: Dictionary, to_end: float, cruise: float) -> float:
	var target := cruise
	for sd in _bus_ahead(v, R, to_end):
		var st: Dictionary = sd[0]
		var dist: float = sd[1]
		if st.name == v.served or dist < -11 or dist > 60:
			continue
		target = minf(target, stop_for(cruise, dist - 0.3, 1.5))
	return target


func _bus_stations(v: Veh, R: Dictionary, to_end: float, _cruise: float, dt: float) -> void:
	for sd in _bus_ahead(v, R, to_end):
		var st: Dictionary = sd[0]
		var dist: float = sd[1]
		if st.name == v.served or dist < -11 or dist > 60:
			continue
		if dist < 0.8 and v.speed < 0.3:
			if v.dwell == 0.0:
				if stats.bus_log.size() < 40:
					stats.bus_log.append({"t": snappedf(bus_t, 0.1), "station": st.name, "east": v.east})
				events.append({"type": "chime", "x": v.x, "z": v.z})
				v.station = st
			v.dwell += dt
			v.doors = (v.dwell > 0.8 and v.dwell < 11.0) or v.hold
			if v.dwell > 12.5 and not v.hold:
				v.served = st.name
				v.dwell = 0.0
				v.doors = false
				v.station = null
				events.append({"type": "chime", "x": v.x, "z": v.z})
