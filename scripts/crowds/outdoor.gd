extends Node
## The outdoor crowd (parity row "Outdoor crowd by the clock"), ported from the three.js game's src/crowd.js:
## students walk the campus footpaths (scripts/crowds/nav.res, baked by tools/crowds/build_nav.gd), carry on along a
## connecting path at a path's end (85 %) or turn back, now and then stop for a moment (20 %, 1 to 5 s); some stand
## talking in small groups at building entrances and shop doors, some sit on benches and lawns. How many are out
## follows the clock (rules.gd busy_at); entrances fill at class change. Walkers whose path crosses a street at a
## signal wait at the kerb until that street has a red (traffic's walk_ok, else a fixed rule); about 1 in 30 do not.
##
## Changes from the old game (recorded in docs/parts/crowds.md):
##   - only the people near the player are simulated: a pool of walkers is kept within KEEP metres of the camera
##     (relocated out of sight when they fall behind), instead of 70 people spread over the whole campus;
##   - class change comes from the real timetable (rules.gd class_change); it also adds a quarter more walkers;
##   - sitting out is halved from November to March and nobody sits on the lawns then (the old rule only stopped
##     it in rain or snow): placed by rule.
## Drawn by one shared crowd (scripts/people/crowd_mm.gd): MultiMeshes, pooled collision bodies, staggered distant walkers.

const Rules := preload("res://scripts/crowds/rules.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const NAV := "res://scripts/crowds/nav.res"

const SHOW := 150.0          # metres: drawn within (crowd_mm view_distance)
const KEEP := 175.0          # a walker further than this from the camera is moved near it, out of sight
const SPAWN := 140.0
const CELL := 40.0
const FAR_STEP := 70.0       # metres; stagger distant walkers across four steps
const MID_STEP := 35.0       # outside the 16 m avoidance pool, even on its diagonals
const WINDOW_INTERVAL := 0.10 # codex/food: a visible street across a window runs at 10 Hz

var main: Node
var crowd: Node3D
var phone := false
var n_walkers := 200
var paths: Array = []        # PackedVector2Array
var cums: Array = []         # PackedFloat32Array: distance at each point
var lens := PackedFloat32Array()
var links: Array = []
var gates: Array = []        # per path: PackedFloat32Array [from, to, cx, cz] * n
var gate_cross: Array = []   # per path: PackedInt32Array: traffic crossing index per gate (-1: none)
var n_gates := 0
var walkers: Array = []
var spots: Array = []        # still people: {kind 0 stand / 1 bench / 2 lawn, x, z, yaw, rank, members, ids}
var state := {"busy": 0.0, "gather": 0.0, "cc": 0.0, "out": 0, "waiting": 0, "walkers": 0, "still": 0}
var force_hour := -1.0       # tests: --crowds-hour

var _grid := {}              # Vector2i -> PackedVector2Array of (path, at) samples every 10 m
var _rng := RandomNumberGenerator.new()
var _frame := 0
var _still_t := 0.0
var _clock_t := 0.0
var _t := 0.0
var _road := PackedVector2Array()
var _cam_pos := Vector3.ZERO
var _player_pos := Vector3.ZERO
var _cam: Camera3D
var _cold := 1.0
var _winter_months := false
var _traffic: Node
var _hidden := false
var _window_elapsed := 0.0
var _windowed := false
const DODGE_MAX := 1.2       # how far a walker steps off its line to get round someone (avoidance), metres


func setup(m: Node, c: Node3D, is_phone: bool) -> void:
	main = m
	crowd = c
	phone = is_phone
	_rng.seed = 2121
	n_walkers = int(main._args.get("crowds-walkers", 110 if phone else 200))
	var res: Resource = load(NAV)
	if res == null:
		push_warning("crowds: %s missing (run tools/crowds/build_nav.gd)" % NAV)
		return
	var nav: Dictionary = res.get_meta("nav")
	paths = nav.paths
	lens = nav.lens
	links = nav.links
	gates = nav.gates
	for p in paths:
		var cum := PackedFloat32Array([0.0])
		for i in p.size() - 1:
			cum.append(cum[i] + p[i].distance_to(p[i + 1]))
		cums.append(cum)
	for pi in paths.size():
		var d := 0.0
		while d < lens[pi]:
			var q := _point(pi, d)
			var k := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
			if not _grid.has(k):
				_grid[k] = PackedVector2Array()
			_grid[k].append(Vector2(pi, d))
			d += 10.0
	_match_traffic()
	if paths.is_empty():
		return
	# Walkers: rank i / n decides who is out at an hour (old rule).
	for i in n_walkers:
		var w := {"i": i, "rank": float(i) / maxf(1.0, n_walkers), "path": 0, "dir": 1, "at": 0.0,
			"speed": 1.1 + _rng.randf() * 0.5, "side": 0.5 + _rng.randf() * 0.5, "pause": 0.0, "heading": 0.0,
			"x": 1e6, "z": 1e6, "on": false, "waiting": false, "jay": -1, "id": 0, "acc": 0.0, "placed": false, "in_road": false,
			"wf": 0.15 + _rng.randf() * 0.35, "wp": _rng.randf() * TAU, "lead": -1, "gap": 0.0}
		# Groups (placed by rule): about 1 in 4 walk with the one before them, a step behind or beside.
		if i > 0 and walkers[i - 1].lead < 0 and _rng.randf() < 0.25:
			w.lead = i - 1
			w.gap = 0.4 + _rng.randf() * 0.9
			w.side = walkers[i - 1].side + (0.55 + _rng.randf() * 0.25) * (1.0 if _rng.randf() < 0.6 else -1.0)
		w.id = crowd.add(CrowdMM.wardrobe_look(9000 + i), _far_xf(), "walk", 0.0)
		walkers.append(w)
	# Still people: groups at entrances and shop doors, sitters on benches and lawns.
	var stands: PackedVector2Array = nav.stands
	for si in stands.size():
		var size := 2 + _rng.randi() % 3
		var turn := _rng.randf() * TAU
		var mem := []
		for k in size:
			var a := turn + float(k) / size * TAU
			mem.append({"dx": sin(a) * 0.75, "dz": cos(a) * 0.75, "h": a + PI, "anim": "talk" if _rng.randf() > 0.3 else "phone"})
		spots.append({"kind": 0, "x": stands[si].x, "z": stands[si].y, "yaw": 0.0, "rank": 0.1 + _rng.randf() * 0.9,
			"members": mem, "ids": [], "seed": 20000 + si * 8})
	var b: PackedFloat32Array = nav.benches
	for k in b.size() / 3:
		var yaw: float = b[k * 3 + 2]
		var f := Vector2(sin(yaw), cos(yaw))
		var r := Vector2(f.y, -f.x)
		var mem := []
		var two := _rng.randf() < 0.4
		for s in ([-0.45, 0.45] if two else [(_rng.randf() - 0.5) * 0.8]):
			mem.append({"dx": r.x * s - f.x * 0.05, "dz": r.y * s - f.y * 0.05, "h": yaw, "anim": "sit_phone" if _rng.randf() > 0.5 else "sit_read"})
		spots.append({"kind": 1, "x": b[k * 3], "z": b[k * 3 + 1], "yaw": yaw, "rank": 0.05 + _rng.randf() * 0.95,
			"members": mem, "ids": [], "seed": 30000 + k * 8})
	var l: PackedFloat32Array = nav.lawns
	for k in l.size() / 3:
		spots.append({"kind": 2, "x": l[k * 3], "z": l[k * 3 + 1], "yaw": l[k * 3 + 2], "rank": 0.05 + _rng.randf() * 0.95,
			"members": [{"dx": 0.0, "dz": 0.0, "h": l[k * 3 + 2], "anim": "sit_floor"}], "ids": [], "seed": 40000 + k * 8})
	print("crowds outdoor: %d paths, %d gates on signal crossings (%d matched to traffic), %d walkers, %d entrances/doors, %d benches, %d lawn spots" % [
		paths.size(), n_gates, _matched(), n_walkers, stands.size(), b.size() / 3, l.size() / 3])


## Which of traffic's crossings each gate is (by position; traffic may be set up after this module).
func _match_traffic() -> void:
	_traffic = main.features.get("traffic")
	gate_cross.clear()
	n_gates = 0
	for pi in paths.size():
		var g: PackedFloat32Array = gates[pi]
		var idx := PackedInt32Array()
		for k in g.size() / 4:
			var ci := -1
			if _traffic and _traffic.has_method("crossing_near") and not _traffic.crossings.is_empty():
				ci = _traffic.crossing_near(Vector2(g[k * 4 + 2], g[k * 4 + 3]), 2.0)
			idx.append(ci)
			n_gates += 1
		gate_cross.append(idx)
	_matched_once = _traffic == null or not _traffic.crossings.is_empty()


var _matched_once := false


func _matched() -> int:
	var n := 0
	for g in gate_cross:
		for ci in g:
			if ci >= 0:
				n += 1
	return n


func _far_xf() -> Transform3D:
	return Transform3D(Basis(), Vector3(1e6, -100.0, 1e6))


## Walkers in the street at a crossing (for traffic to brake for): x, z.
func road_people() -> PackedVector2Array:
	return _road


func tick(dt: float, outdoors: bool, windowed := false) -> void:
	# codex/food: preserve the pool while the exterior is hidden. On exit, refresh
	# clock and street positions immediately without integrating the time spent inside.
	if not outdoors:
		if not _hidden:
			_hidden = true
			crowd.hide()
			_road.clear()
		_window_elapsed = 0.0
		return
	var refresh := _hidden or windowed != _windowed
	if _hidden:
		_hidden = false
		crowd.show()
		_clock_t = 0.0
	_windowed = windowed
	_window_elapsed += dt
	if windowed and not refresh and _window_elapsed < WINDOW_INTERVAL:
		return
	dt = _window_elapsed
	_window_elapsed = 0.0
	if paths.is_empty():
		return
	_cam = main.get_viewport().get_camera_3d()
	if _cam == null:
		return
	_cam_pos = _cam.global_position
	_player_pos = main.player.global_position
	if not _matched_once:
		_match_traffic()
		if _matched_once:
			print("crowds outdoor: %d of %d gates matched to traffic's crossings" % [_matched(), n_gates])
	_t += dt
	_frame += 1
	_clock_t -= dt
	if _clock_t <= 0.0:
		_clock_t = 1.0
		_clock()
	_walk(dt)
	_still_t -= dt
	if _still_t <= 0.0:
		_still_t = 0.5
		_still()
	_fidget()


func _clock() -> void:
	var n := Rules.now()
	var h: float = n.h if force_hour < 0.0 else force_hour
	var model = null
	var school = main.features.get("school")
	if school and "model" in school and school.ready_:
		model = school.model
	state.busy = Rules.day_scale(h, n.dow)        # fewer at night and at weekends
	state.cc = Rules.class_change(h, n.dow, model)
	state.gather = 0.5 + 0.5 * state.cc
	var w: Dictionary = main.sky.weather if main.sky and "weather" in main.sky else {}
	_cold = 0.25 if float(w.get("rain", 0.0)) > 0.2 or float(w.get("snowfall", 0.0)) > 0.2 else 1.0
	_winter_months = n.month >= 11 or n.month <= 3 or float(w.get("snow_cover", 0.0)) > 0.1


func _walk(dt: float) -> void:
	var frac: float = state.busy * (0.75 + 0.25 * state.cc)
	state.waiting = 0
	state.walkers = 0
	_road.clear()
	for w in walkers:
		if w.rank > frac:
			if w.on:
				w.on = false
				crowd.set_xform(w.id, _far_xf())
				crowd.set_speed(w.id, 0.0)
			continue
		if not w.on:
			w.on = true
			_relocate(w, not w.placed)
			w.placed = true
		state.walkers += 1
		var dx: float = w.x - _cam_pos.x
		var dz: float = w.z - _cam_pos.z
		var d2 := dx * dx + dz * dz
		if d2 > KEEP * KEEP:
			_relocate(w, false)
			continue
		# Window views already run at a lower rate. Near the player, always step.
		var period := 1
		if not _windowed and d2 > MID_STEP * MID_STEP and not _near_player(w):
			period = 4 if d2 > FAR_STEP * FAR_STEP else 2
		w.acc += dt
		if (_frame + int(w.i)) % period != 0:
			if w.waiting:
				state.waiting += 1
			if w.in_road:
				_road.append(Vector2(w.x, w.z))
			continue
		var step_dt: float = w.acc
		w.acc = 0.0
		w.in_road = false
		var step := 0.0
		w.waiting = false
		var L: Dictionary = walkers[w.lead] if w.lead >= 0 else {}
		if not L.is_empty() and L.on and L.placed:
			# In a group: same path and direction as the leader, a little behind, at the leader's pace.
			if w.path != L.path or w.dir != L.dir:
				w.path = L.path
				w.dir = L.dir
			var want: float = clampf(L.at - L.dir * w.gap, 0.0, lens[w.path])
			step = absf(want - w.at)
			w.at = want
			w.pause = L.pause
			w.waiting = L.waiting
			if w.waiting:
				state.waiting += 1
		elif w.pause > 0.0:
			w.pause -= step_dt
		else:
			step = w.speed * step_dt
			var nxt: float = w.at + step * w.dir
			var g: PackedFloat32Array = gates[w.path]
			for k in g.size() / 4:
				var f: float = g[k * 4]
				var t: float = g[k * 4 + 1]
				var was: bool = w.at >= f and w.at <= t
				var will: bool = nxt >= f and nxt <= t
				if not was and will and not _walk_ok(w.path, k):
					if w.jay < 0:
						w.jay = 1 if _rng.randf() < 0.033 else 0      # about 1 in 30 will not wait (old rule)
					if w.jay == 0:
						w.waiting = true
						break
				if was and not will:
					w.jay = -1
				if was or will:
					w.in_road = true
			if w.waiting:
				step = 0.0
				state.waiting += 1
			step *= _steer(w, step / maxf(step_dt, 1e-4), step_dt)       # slows or waits for whoever is in the way
			w.at += step * w.dir
			if w.at > lens[w.path] or w.at < 0.0:
				_arrive(w)
		if not L.is_empty():
			_steer(w, step / maxf(step_dt, 1e-4), step_dt)                 # followers sidestep too
		_place(w, step_dt)
		var dg: Vector2 = w.get("dodge", Vector2.ZERO)
		w.x += dg.x
		w.z += dg.y
		var b := Basis(Vector3.UP, w.heading + PI)
		crowd.set_xform(w.id, Transform3D(b, Vector3(w.x, 0.0, w.z)))
		if w.in_road:
			_road.append(Vector2(w.x, w.z))
		crowd.set_speed(w.id, step / maxf(step_dt, 1e-4))


func _near_player(w: Dictionary) -> bool:
	return absf(w.x - _player_pos.x) <= 24.0 and absf(w.z - _player_pos.z) <= 24.0


## Avoidance (scripts/crowds/bodies.gd steer: the navigation server's RVO agents): the share of this frame's step
## the walker may take along its path, and a sideways dodge (meta "dodge", added to its place on the path) that
## eases back to the line once the way is clear.
func _steer(w: Dictionary, speed: float, dt: float) -> float:
	var dg: Vector2 = w.get("dodge", Vector2.ZERO)
	if not _near_player(w):
		if dg != Vector2.ZERO:
			w.dodge = dg.move_toward(Vector2.ZERO, 0.4 * dt)
		return 1.0
	var cr = main.features.get("crowds")
	var bo = cr.bodies if cr and "bodies" in cr else null
	if bo == null or dt <= 0.0:
		return 1.0
	var u := Vector2(sin(w.heading), cos(w.heading))
	# Never into the player (owner, 3 Dec 2026: nobody overlaps): no step that ends within 0.65 m of the player and
	# closer than before; the walker waits (and the avoidance below sidesteps).
	var pp := _player_pos
	if pp.y < 2.5:
		var here := Vector2(w.x, w.z) + dg
		var dn := (here + u * speed * dt).distance_to(Vector2(pp.x, pp.z))
		if dn < 0.65 and dn < here.distance_to(Vector2(pp.x, pp.z)):
			bo.steer(Vector2i(crowd.get_instance_id(), w.id), Vector3(w.x, 0.0, w.z), Vector3(u.x, 0.0, u.y) * speed)
			w["dodge"] = dg + Vector2(-u.y, u.x) * 0.5 * dt
			return 0.0
	var want := Vector3(u.x, 0.0, u.y) * speed
	var safe: Vector3 = bo.steer(Vector2i(crowd.get_instance_id(), w.id), Vector3(w.x, 0.0, w.z), want)
	var along := 1.0
	if safe.is_equal_approx(want):
		dg = dg.move_toward(Vector2.ZERO, 0.4 * dt)
	else:
		var s2 := Vector2(safe.x, safe.z)
		along = clampf(s2.dot(u) / speed, 0.0, 1.0) if speed > 0.05 else 1.0
		dg += (s2 - u * s2.dot(u)) * dt
		if dg.length() > DODGE_MAX:
			dg = dg.normalized() * DODGE_MAX
	w["dodge"] = dg
	return along


func _walk_ok(pi: int, k: int) -> bool:
	var ci: int = gate_cross[pi][k]
	if ci >= 0 and is_instance_valid(_traffic):
		return _traffic.walk_ok(ci)
	# No traffic module: a fixed signal rule, a 70 s cycle with 22 s to walk, offset per crossing (placed by rule).
	var g: PackedFloat32Array = gates[pi]
	var off := float(absi(hash(Vector2i(int(g[k * 4 + 2]), int(g[k * 4 + 3])))) % 70)
	return fposmod(_t + off, 70.0) < 22.0


## A point and heading along the walker's path, `side` metres to its right; eases round corners.
func _place(w: Dictionary, dt: float) -> void:
	var p: PackedVector2Array = paths[w.path]
	var cum: PackedFloat32Array = cums[w.path]
	var d := clampf(w.at, 0.0, lens[w.path])
	var i := 0
	while i < p.size() - 2 and d > cum[i + 1]:
		i += 1
	var a := p[i]
	var b := p[i + 1]
	var l := cum[i + 1] - cum[i]
	var t := clampf((d - cum[i]) / l, 0.0, 1.0) if l > 0.0 else 0.0
	var u := (b - a) / l if l > 0.0 else Vector2(0, 1)
	if w.dir < 0:
		u = -u
	var q := a.lerp(b, t)
	# Not in lines: each keeps their own distance from the path's centre and drifts across it slowly.
	var side: float = w.side + 0.35 * sin(_t * w.get("wf", 0.0) + w.get("wp", 0.0))
	w.x = q.x - u.y * side
	w.z = q.y + u.x * side
	var want := atan2(u.x, u.y)
	var turn := wrapf(want - w.heading, -PI, PI)
	w.heading += turn * minf(1.0, dt * 6.0)


func _arrive(w: Dictionary) -> void:
	var end := 1 if w.dir > 0 else 0
	var nxt: PackedInt32Array = links[w.path][end]
	if nxt.size() > 0 and _rng.randf() < 0.85:
		var c := nxt[_rng.randi() % nxt.size()]
		var b := c >> 1
		var bend := c & 1
		w.path = b
		w.dir = 1 if bend == 0 else -1
		w.at = 0.0 if bend == 0 else lens[b]
	else:
		w.dir = -w.dir
		w.at = clampf(w.at, 0.0, lens[w.path])
	w.jay = -1
	if _rng.randf() < 0.2:
		w.pause = 1.0 + _rng.randf() * 4.0


## Put a walker on a path near the camera, out of sight (anywhere near at start).
func _relocate(w: Dictionary, anywhere: bool) -> void:
	w.in_road = false
	w.waiting = false
	var c := Vector2(_cam_pos.x, _cam_pos.z)
	var r := int(ceil(SPAWN / CELL))
	var cx := floori(c.x / CELL)
	var cz := floori(c.y / CELL)
	var best := Vector2(-1, 0)
	for tries in 12:
		var k := Vector2i(cx + _rng.randi_range(-r, r), cz + _rng.randi_range(-r, r))
		var list = _grid.get(k)
		if list == null:
			continue
		var s: Vector2 = list[_rng.randi() % list.size()]
		s.y = clampf(s.y + _rng.randf() * 10.0, 0.0, lens[int(s.x)])
		var q := _point(int(s.x), s.y)
		var d := q.distance_to(c)
		if d > SPAWN:
			continue
		best = s
		if anywhere or d > 60.0 or not _cam.is_position_in_frustum(Vector3(q.x, 1.0, q.y)):
			break
	if best.x < 0.0:
		w.on = false            # nowhere to walk near here (far off campus): wait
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


func _point(pi: int, d: float) -> Vector2:
	var p: PackedVector2Array = paths[pi]
	var cum: PackedFloat32Array = cums[pi]
	var i := 0
	while i < p.size() - 2 and d > cum[i + 1]:
		i += 1
	var l := cum[i + 1] - cum[i]
	return p[i].lerp(p[i + 1], clampf((d - cum[i]) / l, 0.0, 1.0) if l > 0.0 else 0.0)


func _still() -> void:
	var sit: float = state.busy * _cold * (0.5 if _winter_months else 1.0)
	var c := Vector2(_cam_pos.x, _cam_pos.z)
	var n := 0
	for s in spots:
		var on: bool
		match s.kind:
			0: on = s.rank <= state.busy * state.gather
			1: on = s.rank <= sit
			_: on = not _winter_months and s.rank <= sit * 0.6
		var want: bool = on and Vector2(s.x, s.z).distance_to(c) < SHOW + 10.0
		if want and s.ids.is_empty():
			var k := 0
			for m in s.members:
				var xf := Transform3D(Basis(Vector3.UP, m.h + PI), Vector3(s.x + m.dx, 0.0, s.z + m.dz))
				s.ids.append(crowd.add(CrowdMM.wardrobe_look(s.seed + k), xf, m.anim, 0.0))
				k += 1
		elif not want and not s.ids.is_empty():
			for id in s.ids:
				crowd.remove(id)
			s.ids.clear()
		n += s.ids.size()
	state.still = n
	state.out = n + state.walkers


## People standing shift about (old: heading + sin(t * 0.35) * 0.25), only those close enough to notice.
func _fidget() -> void:
	if (_frame % 3) != 0:
		return
	var c := Vector2(_cam_pos.x, _cam_pos.z)
	for s in spots:
		if s.kind != 0 or s.ids.is_empty() or Vector2(s.x, s.z).distance_to(c) > 40.0:
			continue
		for k in s.ids.size():
			var m: Dictionary = s.members[k]
			var h: float = m.h + sin(_t * 0.35 + s.seed + k * 1.7) * 0.25
			crowd.set_xform(s.ids[k], Transform3D(Basis(Vector3.UP, h + PI), Vector3(s.x + m.dx, 0.0, s.z + m.dz)))
