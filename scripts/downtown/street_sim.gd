extends "res://scripts/traffic/sim.gd"
## Downtown traffic: the game's own traffic simulation (scripts/traffic/sim.gd, every rule of the road unchanged) on
## the downtown street network (scripts/downtown/street.res, baked by tools/downtown/bake_street.sh). What differs,
## because downtown is four times the area the campus network covers:
##   - only the streets within REACH of the camera carry vehicles: a vehicle that falls further behind is taken off
##     and put back on a street nearer by, out of sight (the campus crowd's walkers are kept near the same way);
##   - city buses keep to one mapped RTA route each (the network's "routes" per road; the campus rule keeps a bus
##     on Chester). Which routes: net.bus_routes, the routes that run now (research/downtown-*-streetlife.md).
##   - the HealthLine follows its mapped route: west along Euclid's bus lanes, round Public Square, back east.
## Labels: routes and streets verified as mapped; how many vehicles, and when, is the campus rule (volume_at).

const Life := preload("res://scripts/downtown/street_life.gd")

const REACH := 480.0           # metres from the camera: streets nearer than this carry traffic (drawn within 450)
const N_CITY := 8
const N_CARS := 150            # the campus fleet is 120 (40 on phones); here 150 (50)

var near := PackedInt32Array()         # roads within REACH
var near_main := PackedInt32Array()    # of those, the primary streets and the HealthLine's
var near_bus := PackedInt32Array()     # of those, the ones on a bus route
var cam_fwd := Vector2.ZERO            # which way the camera looks (unit, or zero when it looks straight down)
var route_of := {}                     # city bus -> route index
var asleep := true
var life: Dictionary = {}              # street.res meta "life": the hourly car flow, the HealthLine's and the buses' times
var real_hour := 12.0
var cap := 1.0                         # share of the hour's cars put out (street_traffic.gd lowers it under 58 fps)
var event_pressure := 0.0              # downtown-life: local arriving/departing traffic
var real_dow := 3
var buses_wanted := 0                  # city buses out now: from how many an hour the routes near the camera run
var near_routes := {}                  # route -> its roads within REACH
var net_routes: Array = []
var _route_w := {}                     # route -> buses an hour now
var _city: Array = []
var _near_t := 0.0
var _near_at := Vector2(INF, INF)
var _tries := [0, 0]                   # vehicles still to be put out this step: [cars, city buses] (see spawn)


func _init(net: Dictionary, phone: bool) -> void:
	super(net, phone)
	# The campus fleet has 3 city buses (1 on phones); downtown has a bus on most streets.
	var n_routes: int = (net.get("bus_routes", []) as Array).size()
	var have := 0
	for v in fleet:
		if v.city:
			have += 1
	if n_routes > 0 and not chester.is_empty():
		for i in maxi(0, (3 if phone else N_CITY) - have):
			var v := Veh.new()
			v.kind = "citybus"
			v.k = KINDS.find(v.kind)
			var sp: Array = Vehicles.SPEC[v.kind]
			v.len = sp[0]; v.half = sp[1]; v.pull = sp[2]
			v.city = true
			v.keen = 0.88 + rng.randf() * 0.24
			v.paint = Vehicles.lin(0xe9eaec)
			fleet.append(v)
	var cars := fleet.filter(func(v): return not v.bus and not v.city)
	var want: int = 50 if phone else N_CARS
	for i in maxi(0, want - cars.size()):
		var src: Veh = cars[(i * 5 + 2) % cars.size()]           # the same mix of models as the campus fleet
		var v := Veh.new()
		v.kind = src.kind
		v.k = src.k
		v.len = src.len; v.half = src.half; v.pull = src.pull
		v.keen = 0.88 + rng.randf() * 0.24
		v.rank = fmod((cars.size() + i) * 0.6180339887, 1.0)
		v.paint = Vehicles.lin(CAR_PAINT[rng.randi() % CAR_PAINT.size()])
		fleet.append(v)
	_next_in.resize(fleet.size())
	net_routes = net.get("bus_routes", [])
	var k := 0
	for v in fleet:
		if v.city and n_routes > 0:
			route_of[v] = (k * 7 + 3) % n_routes
			v.rank = float(k)                 # its turn: bus k is out while buses_wanted > k
			_city.append(v)
			k += 1


## Whether any part of the line p is within r of q.
static func _within(p: PackedVector2Array, q: Vector2, r: float) -> bool:
	for i in p.size() - 1:
		if Geometry2D.get_closest_point_to_segment(q, p[i], p[i + 1]).distance_to(q) <= r:
			return true
	return false


func _refresh_near() -> void:
	near.clear()
	near_main.clear()
	near_bus.clear()
	near_routes.clear()
	for i in roads.size():
		var R: Dictionary = roads[i]
		if (R.mid as Vector2).distance_to(cam) > REACH + float(R.reach):
			continue
		if float(R.reach) > 150.0 and not _within(R.p, cam, REACH):
			continue                    # a long piece (the Shoreway): its circle reaches far past the road itself,
			                            # and one such piece kept the whole simulation awake on campus (5 Dec 2026)
		near.append(i)
		if R.euclid or String(R.c).begins_with("primary"):
			near_main.append(i)
		if R.chester:
			near_bus.append(i)
			for r in R.routes:
				if not near_routes.has(r):
					near_routes[r] = PackedInt32Array()
				near_routes[r].append(i)
	_near_at = cam
	_bus_times()


## Buses an hour on each route near the camera, from the timetable band of the hour and the day (net.bus_routes
## hw: minutes between buses, 0 = not running), and how many city buses that puts on the streets in reach: a bus
## is in reach for about three minutes each way, so 7 an hour is about one bus in sight (a rule).
func _bus_times() -> void:
	_route_w.clear()
	var day := 0 if real_dow >= 1 and real_dow <= 5 else (1 if real_dow == 6 else 2)
	var b := Life.band(life, real_hour)
	var total := 0.0
	for r in near_routes:
		var hw := 30.0
		if r < net_routes.size() and net_routes[r].has("hw"):
			hw = float(net_routes[r].hw[day][b])
		if hw > 0.0:
			_route_w[r] = 60.0 / hw
			total += 60.0 / hw
	buses_wanted = mini(_city.size(), ceili(total / 7.0))


func _pick_route() -> int:
	var total := 0.0
	for r in _route_w:
		total += _route_w[r]
	if total <= 0.0:
		return -1
	var x := rng.randf() * total
	for r in _route_w:
		x -= _route_w[r]
		if x <= 0.0:
			return r
	return _route_w.keys()[0]


func _on_route(b: int, route: int) -> bool:
	return (roads[b].routes as PackedInt32Array).has(route)


## Put a vehicle on a street near the camera, out of its sight (or anywhere near, on the first frame).
func spawn(v: Veh, anywhere: bool) -> bool:
	if near.is_empty():
		return false
	if v.city:
		if v.rank >= buses_wanted:
			return false                                  # no bus due on the routes near here
		var r := _pick_route()                            # a route that runs now, the frequent ones more often
		if r < 0:
			return false
		route_of[v] = r
	# At most 3 cars and 2 city buses look for a place in one step (the streets fill at once on the first frame
	# all the same): at a rush every car still to come searched 14 streets a step, a third of the step's cost.
	if not anywhere:
		var k := 1 if v.city else 0
		if _tries[k] <= 0:
			return false
		_tries[k] -= 1
	for tries in 14:
		var b: int
		if v.city:
			b = _pick(near_routes[route_of[v]])
		elif not near_main.is_empty() and rng.randf() < 0.25 + 0.3 * volume:
			b = _pick(near_main)
		else:
			b = _pick(near)
		var R: Dictionary = roads[b]
		if not v.city and ((R.euclid and R.w < 6) or R.get("busonly", false)):
			continue                                      # not in the bus lanes
		var dir: int = R.o if R.o else (1 if rng.randf() < 0.5 else -1)
		var at: float = rng.randf() * R.len if anywhere else (1.0 if dir > 0 else R.len - 1.0)
		var p := pose(b, dir, at, false)
		var off := Vector2(p.x - cam.x, p.y - cam.y)
		var d := off.length()
		if d > REACH:
			continue
		if not anywhere and (d < 190.0 or (d < 420.0 and cam_fwd != Vector2.ZERO and off.dot(cam_fwd) > d * 0.5)):
			continue                                      # too near, or in view down a street
		if not _free_at(p.x, p.y, 9.0):
			continue
		_reset(v)
		v.road = b; v.dir = dir; v.at = at; v.x = p.x; v.z = p.y; v.heading = p.z; v.active = true
		v.speed = R.limit * (0.6 if anywhere else 0.8)
		return true
	return false


## The road after this one. Buses: the HealthLine keeps to its route and its lanes; a city bus keeps to its route
## where the route goes on (straight on rather than a turn back). Cars: the campus rule (most carry straight on),
## and never into a bus-only roadway.
func plan(v: Veh) -> void:
	var end := 1 if v.dir > 0 else 0
	var l: PackedInt32Array = links[v.road][end]
	var nxt := []
	for i in range(0, l.size(), 2):
		if legal(l[i], 1 if l[i + 1] == 0 else -1):
			nxt.append([l[i], l[i + 1]])
	if v.bus:
		nxt = nxt.filter(func(n): return roads[n[0]].euclid)
		var lanes := nxt.filter(func(n): return roads[n[0]].w < 6)
		if lanes.size():
			nxt = lanes
	elif v.city:
		var keep := nxt.filter(func(n): return route_of.has(v) and _on_route(n[0], route_of[v]))
		if keep.is_empty():
			keep = nxt.filter(func(n): return roads[n[0]].chester)
		if keep.size():
			nxt = keep
		if nxt.size() > 1 and rng.randf() < 0.8:
			var h := pose(v.road, v.dir, roads[v.road].len if v.dir > 0 else 0.0, false).z
			var best: Array = nxt[0]
			var bd := 4.0
			for n in nxt:
				var dir := 1 if n[1] == 0 else -1
				var h1 := pose(n[0], dir, 3.0 if dir > 0 else roads[n[0]].len - 3.0, false).z
				var turn := absf(wrapf(h1 - h, -PI, PI))
				if turn < bd:
					bd = turn
					best = n
			nxt = [best]
	else:
		nxt = nxt.filter(func(n): return not roads[n[0]].get("busonly", false) and not (roads[n[0]].euclid and roads[n[0]].w < 6))
		if nxt.size() > 1 and rng.randf() < 0.6:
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


## The campus rule's hour at which its streets are as busy as `vol` (0.06..1): scripts/traffic/sim.gd works its
## volume out from the hour, so downtown's own volume is handed to it as the hour of the weekday morning's rise
## (5 am to 7:30 am, 0.06 to 1) at which the campus rule gives that volume. Nothing else reads that hour here.
static func hour_for(vol: float) -> float:
	vol = clampf(vol, 0.06, 1.0)
	return 5.0 + (vol - 0.06) / 0.34 * 1.5 if vol <= 0.4 else 6.5 + (vol - 0.4) / 0.6


func update(dt: float) -> void:
	real_hour = hour
	real_dow = dow
	var vol := Life.cars(life, real_hour, real_dow)
	if vol >= 0.0:
		# never under 0.13: the campus rule takes the city buses off below 0.12, and downtown's run past 2 am
		hour = hour_for(maxf(0.13, minf(1.0, vol + 0.38 * event_pressure) * cap)) # downtown-life
		dow = 3
	_update(dt)
	if vol >= 0.0:
		# the HealthLine's own times: a bus just sent (the campus rule's 15 minutes) is re-timed to the band's headway
		var hw := Life.healthline(life, real_hour, real_dow)
		for i in due.size():
			if due[i] > bus_t + 890.0 and due[i] <= bus_t + 900.0 and absf(hw - 900.0) > 1.0:
				due[i] = bus_t + hw
	hour = real_hour
	dow = real_dow


func _update(dt: float) -> void:
	_near_t -= dt
	if _near_t <= 0.0 or cam.distance_to(_near_at) > 60.0:
		_near_t = 1.5
		_refresh_near()
	if near.is_empty():
		if not asleep:
			asleep = true
			for v in fleet:
				if v.active:
					retire(v)
		return
	if asleep:
		asleep = false
		first = true                       # fill the streets at once: nobody was looking
	var far := REACH + 160.0
	for v in fleet:
		if v.active and not v.bus and absf(v.x - cam.x) + absf(v.z - cam.y) > far and Vector2(v.x - cam.x, v.z - cam.y).length() > far:
			retire(v)                      # fell behind: back on a street nearer by (super.update spawns it)
		elif v.active and v.city and v.rank >= buses_wanted and Vector2(v.x - cam.x, v.z - cam.y).length() > 230.0:
			retire(v)                      # more buses out than the timetable has now
	_tries[0] = 3
	_tries[1] = 2
	super.update(dt)
