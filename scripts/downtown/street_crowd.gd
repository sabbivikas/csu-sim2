extends "res://scripts/crowds/outdoor.gd"
## Downtown's people on foot (stage 4): the game's own outdoor crowd (scripts/crowds/outdoor.gd: a pool of walkers
## kept near the camera on baked footpaths, waiting at signals, standing in groups at doors, sitting on benches),
## on downtown's footways (scripts/downtown/street.res "nav", baked by tools/downtown/bake_street.sh) and with
## downtown's clock instead of the campus timetable:
##   - how many are out follows the hour and the day (street_life.gd people(): an office district, busiest at
##     lunch on a weekday, a second rise at the evening rush, quiet at night; weekends follow the afternoon);
##   - near a venue on an event day (a game at the arena, the ballpark or the stadium, the Public Square tree
##     lighting...) the streets fill before and after it (street_life.gd events);
##   - busier streets get more of the walkers: East 4th, Euclid, Public Square (street_life.gd weight()).
## The walkers share the campus crowd's body shapes (features/crowds.gd out_crowd: no new draw calls) and its
## solid bodies. The pool sleeps while the camera is away from every downtown footway (all the time on campus).
## While Public Square's rink is open some of the pool's walkers skate on it (skaters.gd; --dt-skaters=off leaves
## them out, --dt-skaters=N forces N of them whatever the hour).
## Labels: footways verified as mapped; the numbers are a rule (no count of people was used), see the report.

const Life := preload("res://scripts/downtown/street_life.gd")
const StreetTraffic := preload("res://scripts/downtown/street_traffic.gd")
const Skaters := preload("res://scripts/downtown/skaters.gd")

var _indoors := false          # the outdoor world is hidden: the pool is put away
var life: Dictionary = {}
var traffic: Node
var asleep := false
var level := 0.0               # 0..1: how busy it is here and now (before the frame-rate cap)
var cap := 1.0                 # 0..1: lowered while the frame rate is under 58 (as scripts/npc/density.gd)
var _fps_t := 0.0
var _fps_n := 0
var _steady := 0
var _zone_t := 0.0
var _pool := PackedVector2Array()      # every (path, at) sample within SPAWN of the camera's grid cell
var _pool_cell := Vector2i(1 << 20, 0)
var _events: Array = []                # the events on now (Life.events_now), looked up once a minute
var _events_t := 0.0
var event := ""                        # the name of the one that fills the streets here most, or ""
var skaters: Skaters                   # the walkers skating on Public Square's rink, or null (--dt-skaters=off)


func setup_dt(m: Node, c: Node3D, is_phone: bool, nav: Dictionary, life_data: Dictionary, traffic_node: Node) -> void:
	main = m
	crowd = c
	phone = is_phone
	life = life_data
	traffic = traffic_node
	_rng.seed = 4141
	n_walkers = int(main._args.get("dt-walkers", preload("res://scripts/life/mobile_quality.gd").WALKERS if phone else 170)) # downtown-life: background walkers only
	paths = nav.paths
	lens = nav.lens
	links = nav.links
	gates = nav.gates
	for p in paths:
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		cums.append(cum)
	# Where a walker may be put down: a sample every 10 m of path, more of them on the busier streets.
	for pi in paths.size():
		var d := 0.0
		while d < lens[pi]:
			var q := _point(pi, d)
			var k := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
			if not _grid.has(k):
				_grid[k] = PackedVector2Array()
			for n in Life.weight(life, q):
				_grid[k].append(Vector2(pi, d))
			d += 10.0
	# --dt-event=VENUE (rocket_arena, huntington_bank_field, playhouse_square...): a full house there, 20 minutes
	# before the start (screenshots and tests).
	if main._args.has("dt-event") and (life.get("venues", {}) as Dictionary).has(String(main._args["dt-event"])):
		var at: Array = life.venues[String(main._args["dt-event"])]
		var now := Clock.unix()
		life = life.duplicate()
		life["events"] = [{"n": "test", "k": "test", "x": at[0], "z": at[1], "r": 400.0, "start": now + 1200.0,
			"end": now + 9600.0, "lead": 7200.0, "out": 3600.0, "crowd": 1.0, "open": false}]
	_match_traffic()
	for i in n_walkers:
		var w := {"i": i, "rank": float(i) / maxf(1.0, n_walkers), "path": 0, "dir": 1, "at": 0.0,
			"speed": 1.15 + _rng.randf() * 0.45, "side": 0.4 + _rng.randf() * 0.5, "pause": 0.0, "heading": 0.0,
			"x": 1e6, "z": 1e6, "on": false, "waiting": false, "jay": -1, "id": 0, "acc": 0.0, "placed": false, "in_road": false,
			"wf": 0.15 + _rng.randf() * 0.35, "wp": _rng.randf() * TAU, "lead": -1, "gap": 0.0}
		if i > 0 and walkers[i - 1].lead < 0 and _rng.randf() < 0.3:
			w.lead = i - 1
			w.gap = 0.4 + _rng.randf() * 0.9
			w.side = walkers[i - 1].side + (0.55 + _rng.randf() * 0.25) * (1.0 if _rng.randf() < 0.6 else -1.0)
		w.id = crowd.add(CrowdMM.wardrobe_look(61000 + i), _far_xf(), "walk", 0.0)
		walkers.append(w)
	var sk := String(main._args.get("dt-skaters", ""))
	if sk != "off":
		skaters = Skaters.new(self)
		if sk.is_valid_int():
			skaters.forced = clampi(int(sk), 0, Skaters.MAX)
	var stands: PackedVector2Array = nav.stands
	for si in stands.size():
		var size := 2 + _rng.randi() % 3
		var turn := _rng.randf() * TAU
		var mem := []
		for k in size:
			var a := turn + float(k) / size * TAU
			mem.append({"dx": sin(a) * 0.75, "dz": cos(a) * 0.75, "h": a + PI, "anim": "talk" if _rng.randf() > 0.3 else "phone"})
		spots.append({"kind": 0, "x": stands[si].x, "z": stands[si].y, "yaw": 0.0, "rank": 0.1 + _rng.randf() * 0.9,
			"members": mem, "ids": [], "seed": 62000 + si * 8})
	var b: PackedFloat32Array = nav.benches
	for k in b.size() / 3:
		var yaw: float = b[k * 3 + 2]
		var f := Vector2(sin(yaw), cos(yaw))
		var r := Vector2(f.y, -f.x)
		var mem := []
		for s in ([-0.45, 0.45] if _rng.randf() < 0.4 else [(_rng.randf() - 0.5) * 0.8]):
			mem.append({"dx": r.x * s - f.x * 0.05, "dz": r.y * s - f.y * 0.05, "h": yaw, "anim": "sit_phone" if _rng.randf() > 0.5 else "sit_read"})
		spots.append({"kind": 1, "x": b[k * 3], "z": b[k * 3 + 1], "yaw": yaw, "rank": 0.05 + _rng.randf() * 0.95,
			"members": mem, "ids": [], "seed": 63000 + k * 8})
	print("downtown crowd: %d paths, %d gates (%d matched to a crossing), %d walkers, %d door groups, %d benches" % [
		paths.size(), n_gates, _matched(), n_walkers, stands.size(), b.size() / 3])


func _match_traffic() -> void:
	_traffic = traffic
	gate_cross.clear()
	n_gates = 0
	for pi in paths.size():
		var g: PackedFloat32Array = gates[pi]
		var idx := PackedInt32Array()
		for k in g.size() / 4:
			idx.append(traffic.crossing_near(Vector2(g[k * 4 + 2], g[k * 4 + 3]), 2.0) if traffic != null else -1)
			n_gates += 1
		gate_cross.append(idx)
	_matched_once = true


## Is any footway near the camera?
func _near_paths(c: Vector3) -> bool:
	var r := int(ceil(KEEP / CELL))
	var cx := floori(c.x / CELL)
	var cz := floori(c.z / CELL)
	for gx in range(cx - r, cx + r + 1):
		for gz in range(cz - r, cz + r + 1):
			if _grid.has(Vector2i(gx, gz)):
				return true
	return false


func tick_dt(dt: float, outdoors: bool, windowed: bool) -> void:
	var cam := main.get_viewport().get_camera_3d()
	if cam == null or paths.is_empty():
		return
	if phone and StreetTraffic.street_hidden(get_parent(), main, cam):
		if not _indoors:
			_indoors = true
			_put_away()
		return
	if phone and _indoors:
		_zone_t = 0.0
		_clock_t = 0.0
		_still_t = 0.0
		_indoors = false
	_zone_t -= dt
	if _zone_t <= 0.0:
		_zone_t = 1.0
		var sleep := not _near_paths(cam.global_position)
		if sleep and not asleep:
			_put_away()
		asleep = sleep
	if asleep:
		return
	# The frame-rate cap: fewer walkers while the game runs under 58 frames a second (never while hidden).
	if outdoors and dt > 0.0 and dt < 0.5 and not main._args.has("dt-walkers"):
		_fps_t += dt
		_fps_n += 1
		if _fps_t >= 3.0:
			var fps := _fps_n / _fps_t
			_fps_t = 0.0
			_fps_n = 0
			if fps < 58.0:
				cap = maxf(0.15, cap - (0.3 if fps < 45.0 else 0.15))
				_steady = 0
			elif fps >= 59.5:
				_steady += 1
				if _steady >= 4:
					cap = minf(1.0, cap + 0.1)
					_steady = 0
			else:
				_steady = 0
	# Indoors with the outdoor world hidden (a walk-in interior with no view out): this pool's people are put away,
	# and come back near the camera when the outdoors is drawn again. (The shared crowd node stays shown: the
	# campus population, scripts/npc/population.gd, shows and hides its own people one by one.)
	if not outdoors:
		if not _indoors:
			_indoors = true
			_put_away()
		return
	_indoors = false
	_hidden = false
	tick(dt, true, windowed)
	if skaters != null:
		skaters.tick(dt, cam, main.player.global_position, cap)


## Every walker and standing group off the streets (asleep, or the outdoors hidden).
func _put_away() -> void:
	if skaters != null:
		skaters.put_away()
	for w in walkers:
		if w.on:
			w.on = false
			crowd.set_xform(w.id, _far_xf())
			crowd.set_speed(w.id, 0.0)
	for s in spots:
		for id in s.ids:
			crowd.remove(id)
		s.ids.clear()
	_road.clear()
	state.walkers = 0
	state.still = 0


func _clock() -> void:
	var n := Rules.now()
	var h: float = n.h if force_hour < 0.0 else force_hour
	var w: Dictionary = main.sky.weather if main.sky and "weather" in main.sky else {}
	var wet: bool = float(w.get("rain", 0.0)) > 0.2 or float(w.get("snowfall", 0.0)) > 0.2
	var unix := Clock.unix()
	var here := Vector2(_cam_pos.x, _cam_pos.z)
	if unix - _events_t > 60.0 or unix < _events_t:
		_events_t = unix
		_events = Life.events_now(life, unix) if force_hour < 0.0 or main._args.has("dt-event") else []
		event = ""
		var top := 0.05
		for e in _events:
			var lv := Life.event_level(e, here, unix)
			if lv > top:
				top = lv
				event = String(e.n)
	level = Life.people(life, h, n.dow, here, unix, _events)
	if wet:
		level *= 0.7                                   # fewer on foot in rain or snow (a rule)
	state.busy = clampf(level, 0.0, 1.0) * cap
	state.cc = 1.0                                     # no class change here: the whole share walks
	state.gather = clampf(0.35 + 0.5 * Life.meal(h), 0.0, 1.0)
	_cold = 0.25 if wet else 1.0
	_winter_months = n.month >= 11 or n.month <= 3 or float(w.get("snow_cover", 0.0)) > 0.1


## Put a walker on a footway near the camera, out of sight (anywhere near at start). The campus rule picks a grid
## cell and then a spot in it, which bunches people where a cell holds one short path; here every spot near the
## camera is as likely as any other (and a busy street's spots are in the list more than once).
func _relocate(w: Dictionary, anywhere: bool) -> void:
	w.in_road = false
	w.waiting = false
	var c := Vector2(_cam_pos.x, _cam_pos.z)
	var cell := Vector2i(floori(c.x / CELL), floori(c.y / CELL))
	if cell != _pool_cell:
		_pool_cell = cell
		_pool.clear()
		var r := int(ceil(SPAWN / CELL))
		for gx in range(cell.x - r, cell.x + r + 1):
			for gz in range(cell.y - r, cell.y + r + 1):
				var list = _grid.get(Vector2i(gx, gz))
				if list != null:
					_pool.append_array(list)
	var best := Vector2(-1, 0)
	if not _pool.is_empty():
		for tries in 12:
			var s: Vector2 = _pool[_rng.randi() % _pool.size()]
			s.y = clampf(s.y + _rng.randf() * 10.0, 0.0, lens[int(s.x)])
			var q := _point(int(s.x), s.y)
			var d := q.distance_to(c)
			if d > SPAWN:
				continue
			best = s
			if anywhere or d > 60.0 or not _cam.is_position_in_frustum(Vector3(q.x, 1.0, q.y)):
				break
	if best.x < 0.0:
		w.on = false
		crowd.set_xform(w.id, _far_xf())
		return
	w.path = int(best.x)
	w.at = best.y
	w.dir = 1 if _rng.randf() < 0.5 else -1
	w.pause = 0.0
	w.jay = -1
	w.acc = 0.0
	_place(w, 1.0)
	_place(w, 1.0)
