extends Node
## Downtown's rapid transit trains (stage 4): the Red Line and the Blue and Green lines, on their mapped tracks
## (scripts/downtown/street.res meta "rail": one line per mapped route and direction, with its tunnelled stretches
## and stations). The Red Line passes under Tower City; the Blue and Green lines end there. The track on through the
## Flats and along the lakefront to South Harbor is the Waterfront Line: since 16 Aug 2026 it runs on event days
## only (Browns home games: rules.Waterfront.dates), 9:30 am to 6:15 pm, about every 15 minutes.
##
## A train's place is worked out from the clock alone (Unix time), so every player sees the same train at the same
## moment and nothing is simulated while nobody is near: a train leaves the start of its line every `headway`
## seconds, runs at CRUISE, and stands at each station (and at Tower City, out of sight) for DWELL seconds.
## Headways and service hours: street.res meta "life" rail (data/downtown/streetlife.json, from RTA's timetables;
## research/downtown-*-streetlife.md); the defaults below are used where that has none.
## A car is not drawn while it is in a tunnel (the mouths are baked: tools/downtown/outdoor/dt_rail.gd).
## The cars are plain shapes made from photos viewed 5 Dec 2026 (the research file lists them), no lettering:
##   red   the Red Line's stainless steel car: 23 m, flat front with a centre door, a dark window band, a red
##         band along the floor line at each end, pantograph. Two-car trains.
##   lrv   the Blue and Green lines' articulated light rail car: 24 m in two halves, silver-grey, a red and a
##         blue stripe under the windows, a wide dark windscreen, pantograph. One car.
## Labels: tracks, stations verified as mapped; car shapes approximate; speeds and dwell times a rule.
## Command line / URL: --dt-rail=off, --dt-train-at=SECONDS (shift the timetable so a train starts each line
## that many seconds from now: screenshots and tests), --dt-rail-log.

const Vehicles := preload("res://scripts/traffic/vehicles.gd")

const StreetTraffic := preload("res://scripts/downtown/street_traffic.gd")
const MOBILE_RANGE := 260.0

const CRUISE := 12.5           # m/s
const DWELL := 22.0
const INSIDE := 13.0           # metres past a tunnel mouth's edge at which a car is taken away
const SPEC := {"red": {"len": 23.0, "half": 1.58, "cars": 2, "h": 3.9}, "lrv": {"len": 24.0, "half": 1.4, "cars": 1, "h": 3.7}}
const DEFAULT := {"Red": {"headway": 900.0, "first": 4.0, "last": 25.0}, "Blue": {"headway": 1800.0, "first": 4.0, "last": 25.0},
	"Green": {"headway": 1800.0, "first": 4.5, "last": 24.5},
	"Waterfront": {"headway": 900.0, "first": 9.5, "last": 18.25, "dates": []}}
const COLLIDERS := 4

var phone := false
var _hidden_street := false
var _next_sample := 0.0
var _eye := Vector3.INF
var _forward := Vector3.ZERO
var _had_bodies := false
var main: Node
var lines: Array = []          # {line, name, p, cum, len, hidden, legs, dur, base, model}
var rules := {}
var cars_now: Array = []       # [{x, z, h, model, line}] drawn this frame (tests, colliders)
var asleep := true
var shift := 0.0               # seconds added to the clock (--dt-train-at)
var _mmi := {}
var _buf := {}
var _watch := PackedVector2Array()
var _wake_t := 0.0
var _bodies: Array = []
var _shapes: Array = []
var _log := false
var _today := ""               # the local date, "2026-12-06"
var _all_days := false         # --dt-waterfront=on: run the event-day line today (screenshots, tests)
var _log_t := 0.0


func setup(m: Node, rail: Array, life: Dictionary) -> void:
	main = m
	phone = main._is_phone() or main._args.has("phone")
	rules = DEFAULT.duplicate(true)
	var lr: Dictionary = life.get("rail", {})
	for k in lr:
		if rules.has(k) and lr[k] is Dictionary:
			for f in lr[k]:
				rules[k][f] = lr[k][f]
	_log = main._args.has("dt-rail-log")
	_all_days = String(main._args.get("dt-waterfront", "")) == "on"
	var slots := {}
	var slot_of := {}
	var after := {}                # name -> seconds the pieces before this one take (a line leaves the map and returns)
	for r in rail:
		if not rules.has(r.line) or not bool(rules[r.line].get("runs", true)):
			continue
		var L := {"line": r.line, "name": r.name, "p": r.p, "cum": r.cum, "len": float(r.len), "hidden": r.hidden,
			"model": "red" if r.line == "Red" else "lrv"}
		# where it stops: its stations, and its ends when a station is there (South Harbor)
		var nodes := [{"d": 0.0, "stop": false}]
		for st in r.stations:
			var d := float(st.d)
			if d < 25.0:
				nodes[0].stop = true
			elif d > L.len - 25.0:
				continue
			else:
				nodes.append({"d": d, "stop": true})
		var last_stop := false
		for st in r.stations:
			if float(st.d) > L.len - 25.0:
				last_stop = true
		nodes.append({"d": L.len, "stop": last_stop})
		var legs := []             # {t0 (leave), t1 (arrive), d0, d1, a (stop at start), b (stop at end)}
		var t := 0.0
		for i in nodes.size() - 1:
			var d0: float = nodes[i].d
			var d1: float = nodes[i + 1].d
			var a: bool = nodes[i].stop
			var b: bool = nodes[i + 1].stop
			var T := (d1 - d0) / CRUISE * (1.0 + (0.25 if a else 0.0) + (0.25 if b else 0.0))
			legs.append({"t0": t, "t1": t + T, "d0": d0, "d1": d1, "a": a, "b": b})
			t += T + (DWELL if b and i + 1 < nodes.size() - 1 else 0.0)
		L["legs"] = legs
		L["dur"] = t
		# Lines that share a track leave five minutes apart (Red, then Blue, then Green), so no two trains meet on it.
		var first_piece: bool = not after.has(r.name)
		if first_piece:
			var key := Vector2i(roundi(r.p[0].x / 40.0), roundi(r.p[0].y / 40.0))
			L["slot"] = float(slots.get(key, 0)) * 300.0 + float(absi(hash(key)) % 240)
			slots[key] = int(slots.get(key, 0)) + 1
			slot_of[r.name] = L.slot
		else:
			L["slot"] = float(slot_of[r.name]) + float(after[r.name])
		L["base"] = L.slot
		after[r.name] = float(after.get(r.name, 0.0)) + t + 14.0
		lines.append(L)
		var d := 0.0
		while d < L.len:
			if not _hidden(L, d, 0.0):
				_watch.append(_at(L, d))
			d += 120.0
	if main._args.has("dt-train-at"):
		# a train at the start of every line that many seconds from now
		shift = INF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/traffic/vehicle.gdshader")
	var big := AABB(Vector3(-2700, -5, -1700), Vector3(4000, 30, 3400))
	for model in SPEC:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _car(model, mat)
		mm.instance_count = 16
		mm.visible_instance_count = 0
		mm.custom_aabb = big
		var mi := MultiMeshInstance3D.new()
		mi.name = "dt_train_" + model
		mi.multimesh = mm
		add_child(mi)
		_mmi[model] = mi
		var b := PackedFloat32Array()
		b.resize(16 * 16)
		_buf[model] = b
	for i in COLLIDERS:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		cs.shape = box
		body.add_child(cs)
		body.position = Vector3(0, -100, 0)
		add_child(body)
		_bodies.append(body)
		_shapes.append(box)
	print("downtown rail: %d lines (%s), %d watch points" % [lines.size(), ", ".join(lines.map(func(l): return "%s %.0f m %.0f s" % [l.line, l.len, l.dur])), _watch.size()])


## The Red Line's car and the light rail car, nose toward +z, from the photos (no lettering, no marks).
static func _car(model: String, mat: Material) -> ArrayMesh:
	var k = Vehicles.new()
	if model == "red":
		const STEEL := 0xb9bcbd
		const LOW := 0xa3a6a8
		const WIN := 0x1b2028
		k.part(3.15, 2.75, 23.0, 0, 2.45, 0, STEEL)                    # body, floor about 1.1 m up
		k.part(3.17, 0.75, 22.6, 0, 1.5, 0, LOW)                       # the ribbed lower side, a shade darker
		k.part(3.18, 0.85, 19.6, 0, 2.75, 0, WIN)                      # window band
		k.part(2.5, 0.3, 21.0, 0, 3.95, 0, 0x8d9092)                   # roof equipment
		for z in [-7.4, 0.0, 7.4]:                                    # three pairs of doors a side
			k.part(3.2, 1.95, 1.3, 0, 2.15, z, 0x9a9da0)
			k.part(3.21, 0.8, 1.0, 0, 2.75, z, WIN)
		for e in [-1.0, 1.0]:
			k.part(1.0, 1.0, 0.06, -0.95, 2.75, 11.5 * e, WIN)           # the two end windows
			k.part(1.0, 1.0, 0.06, 0.95, 2.75, 11.5 * e, WIN)
			k.part(0.7, 0.95, 0.07, 0, 2.75, 11.51 * e, 0x2a2f36)        # the end door's window
			k.part(1.3, 0.2, 0.07, 0, 3.55, 11.51 * e, 0x16181b)         # destination strip (no text)
			k.part(3.16, 0.16, 0.5, 0, 1.12, 11.28 * e, 0xb3262b)        # the red band at the floor line
			k.part(1.2, 0.5, 0.5, 0, 0.75, 11.3 * e, 0x2a2b2e)           # coupler
		k.part(2.6, 0.75, 21.5, 0, 0.72, 0, 0x2b2c2f)                  # underframe
		for z in [-8.0, 8.0]:
			k.part(2.3, 0.55, 3.0, 0, 0.45, z, 0x1b1c1e)                 # bogies
		k.part(0.08, 1.2, 1.6, 0, 4.55, 6.0, 0x2a2b2e)                 # pantograph (a plain frame)
		k.part(1.7, 0.06, 0.25, 0, 5.15, 6.0, 0x2a2b2e)
		k.lamps(3.15, 11.52, 11.52, 1.65)
	else:
		const BODY := 0xb7babd
		const WIN := 0x1a1f27
		for s in [[-6.2, 11.4], [6.2, 11.4]]:                         # the two halves
			var z: float = s[0]
			var l: float = s[1]
			k.part(2.8, 2.55, l, 0, 2.25, z, BODY)
			k.part(2.82, 0.95, l - 1.6, 0, 2.6, z, WIN)                # windows
			k.part(2.83, 0.16, l - 0.2, 0, 1.92, z, 0x2c56a6)          # blue stripe under the windows
			k.part(2.83, 0.2, l - 0.2, 0, 1.72, z, 0xc2312e)           # red stripe below it
			k.part(2.4, 0.25, l - 1.5, 0, 3.62, z, 0x85888b)           # roof equipment
			k.part(2.5, 0.7, l - 0.6, 0, 0.72, z, 0x2b2c2f)            # underframe
			k.part(2.2, 0.5, 2.6, 0, 0.42, z, 0x1b1c1e)                # bogie
			for dz in [-2.6, 2.6]:                                     # doors
				k.part(2.84, 2.0, 1.25, 0, 2.05, z + dz, 0x9da0a3)
				k.part(2.85, 0.9, 0.95, 0, 2.6, z + dz, WIN)
		k.part(2.5, 2.3, 1.0, 0, 2.2, 0, 0x55585c)                     # the joint
		k.part(2.2, 0.5, 2.6, 0, 0.42, 0, 0x1b1c1e)                    # the middle bogie
		for e in [-1.0, 1.0]:
			k.part(2.5, 1.15, 0.07, 0, 2.65, 11.9 * e, WIN)              # the wide windscreen
			k.part(1.5, 0.22, 0.07, 0, 3.4, 11.91 * e, 0x16181b)         # destination strip (no text)
			k.part(2.82, 0.24, 0.3, 0, 1.0, 11.8 * e, 0xb3262b)          # bumper
			k.part(0.9, 0.4, 0.5, 0, 0.7, 12.0 * e, 0x2a2b2e)            # coupler
		k.part(0.08, 1.1, 1.5, 0, 4.25, -5.0, 0x2a2b2e)                # pantograph
		k.part(1.6, 0.06, 0.25, 0, 4.82, -5.0, 0x2a2b2e)
		k.lamps(2.8, 11.92, 11.92, 1.45)
	return k.mesh(mat)


func _at(L: Dictionary, d: float) -> Vector2:
	var cum: PackedFloat32Array = L.cum
	var p: PackedVector2Array = L.p
	d = clampf(d, 0.0, L.len)
	var i := 0
	while i < cum.size() - 2 and d > cum[i + 1]:
		i += 1
	var l := cum[i + 1] - cum[i]
	return p[i].lerp(p[i + 1], (d - cum[i]) / l if l > 0.0 else 0.0)


func _hidden(L: Dictionary, d: float, margin: float) -> bool:
	var h: PackedFloat32Array = L.hidden
	for i in range(0, h.size(), 2):
		if d >= h[i] + margin and d <= h[i + 1] - margin:
			return true
	return false


## How far along its line a train is, `t` seconds after it left the start (-1: not on the line), and whether it
## is standing at a station.
func where(L: Dictionary, t: float) -> Vector2:
	if t < 0.0 or t > L.dur:
		return Vector2(-1, 0)
	var legs: Array = L.legs
	for i in legs.size():
		var g: Dictionary = legs[i]
		if t < g.t0:
			return Vector2(g.d0, 1)                    # standing at the station before this leg
		if t <= g.t1:
			var u: float = (t - g.t0) / maxf(0.001, g.t1 - g.t0)
			var s := u
			if g.a and g.b:
				s = u * u * (3.0 - 2.0 * u)
			elif g.a:
				s = u * u * (3.0 - u) * 0.5
			elif g.b:
				s = 1.0 - (1.0 - u) * (1.0 - u) * (2.0 + u) * 0.5
			return Vector2(lerpf(g.d0, g.d1, s), 0)
	return Vector2(L.len, 1)


func _headway(L: Dictionary, hour: float) -> float:
	var r: Dictionary = rules[L.line]
	if r.has("dates") and not _all_days and not (r.dates as Array).has(_today):
		return 0.0                                 # the Waterfront Line: event days only
	var h := hour if hour >= float(r.first) else hour + 24.0
	if h < float(r.first) or h > float(r.last):
		return 0.0
	return float(r.headway)


func _process(delta: float) -> void:
	if lines.is_empty() or main.streamer.starting:
		return
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	_wake_t -= delta
	if phone:
		if StreetTraffic.street_hidden(get_parent(), main, cam):
			if not _hidden_street:
				_hidden_street = true
				asleep = true
				cars_now.clear()
				for mi in _mmi.values():
					mi.hide()
			return
		var forward := -cam.global_basis.z
		if _hidden_street or cp.distance_squared_to(_eye) > 36.0 or forward.dot(_forward) < 0.98:
			_hidden_street = false
			_wake_t = 0.0
			_next_sample = 0.0
		_next_sample -= delta
		if _next_sample > 0.0:
			return
		_eye = cp
		_forward = forward
		_next_sample = 0.25 # no nearby visible train; its next pose is still read from the clock
	if _wake_t <= 0.0:
		_wake_t = 1.0
		var near := false
		var reach := (MOBILE_RANGE + 120.0) if phone else 700.0
		for q in _watch:
			if absf(q.x - cp.x) < reach and absf(q.y - cp.z) < reach:
				near = true
				break
		asleep = not near
	var show: bool = not asleep and main.interiors.outdoor_on
	if not phone or not show:
		for model in _mmi:
			_mmi[model].visible = show
	cars_now.clear()
	if not show:
		return
	var planes: Array[Plane] = []
	if phone:
		planes = cam.get_frustum()
	var now := Clock.unix()
	var d := Clock.local_dict()
	var hour: float = d.hour + d.minute / 60.0
	_today = "%04d-%02d-%02d" % [d.year, d.month, d.day]
	if shift == INF:
		# --dt-train-at: every line's next train starts that many seconds from now
		shift = 0.0
		var want := float(main._args["dt-train-at"])
		for L in lines:
			var hw := maxf(1.0, _headway(L, 12.0))
			L.base = fposmod(now + want + float(L.slot) - float(lines[0].slot), hw)
	var n := {}
	for model in _mmi:
		n[model] = 0
	for L in lines:
		var hw := _headway(L, hour)
		if hw <= 0.0:
			continue
		var spec: Dictionary = SPEC[L.model]
		var k0 := floori((now - L.base - L.dur) / hw)
		var k1 := floori((now - L.base) / hw)
		for kk in range(k0, k1 + 1):
			var t: float = now - L.base - kk * hw
			var w := where(L, t)
			if w.x < 0.0:
				continue
			for j in int(spec.cars):
				var dc: float = w.x - (j * (float(spec.len) + 0.9) + float(spec.len) * 0.5)
				if dc < 0.0 or dc > L.len or _hidden(L, dc, INSIDE):
					continue
				var a := _at(L, dc - 7.5)
				var b := _at(L, dc + 7.5)
				var c := (a + b) * 0.5
				var radius := MOBILE_RANGE if phone else 900.0
				if c.distance_squared_to(Vector2(cp.x, cp.z)) > radius * radius:
					continue
				var hd := atan2(b.x - a.x, b.y - a.y)
				var idx: int = n[L.model]
				if idx >= 16:
					continue
				# At-grade road traffic and player collision include cars behind the camera.
				cars_now.append({"x": c.x, "z": c.y, "h": hd, "model": L.model, "line": L.line, "d": dc, "stand": w.y > 0.5})
				if phone:
					if c.distance_squared_to(Vector2(main.player.global_position.x, main.player.global_position.z)) < 55.0 * 55.0:
						_next_sample = 0.0
					if not StreetTraffic.in_view(planes, Vector3(c.x, 2.0, c.y), 15.0):
						continue
					_next_sample = minf(_next_sample, 0.075)
				var buf: PackedFloat32Array = _buf[L.model]
				var o := idx * 16
				var s := sin(hd)
				var co := cos(hd)
				buf[o] = co; buf[o + 1] = 0.0; buf[o + 2] = s; buf[o + 3] = c.x
				buf[o + 4] = 0.0; buf[o + 5] = 1.0; buf[o + 6] = 0.0; buf[o + 7] = 0.18
				buf[o + 8] = -s; buf[o + 9] = 0.0; buf[o + 10] = co; buf[o + 11] = c.y
				buf[o + 12] = 1.0; buf[o + 13] = 1.0; buf[o + 14] = 1.0; buf[o + 15] = (8.0 if w.y > 0.5 else 0.0) / 255.0
				_buf[L.model] = buf
				n[L.model] = idx + 1
	for model in _mmi:
		var mm: MultiMesh = _mmi[model].multimesh
		if n[model] > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), _buf[model])
		mm.visible_instance_count = n[model]
		if phone:
			_mmi[model].visible = n[model] > 0
	if _log:
		_log_t -= delta
		if _log_t <= 0.0:
			_log_t = 5.0
			print("DT_RAIL hour %.2f cars %s" % [hour, JSON.stringify(cars_now.map(func(c): return "%s %.0f,%.0f%s" % [c.line, c.x, c.z, " standing" if c.stand else ""]))])


## The player bumps into the cars nearest to them.
func _physics_process(_delta: float) -> void:
	if _bodies.is_empty() or (phone and cars_now.is_empty() and not _had_bodies):
		return
	var pp: Vector3 = main.player.global_position
	var near := []
	for c in cars_now:
		var dd := Vector2(c.x - pp.x, c.z - pp.z).length()
		if dd < 40.0:
			near.append([dd, c])
	if near.size() > COLLIDERS:
		near.sort_custom(func(a, b): return a[0] < b[0])
	_had_bodies = not near.is_empty()
	for i in COLLIDERS:
		var body: AnimatableBody3D = _bodies[i]
		if i < near.size():
			var c: Dictionary = near[i][1]
			var spec: Dictionary = SPEC[c.model]
			var size := Vector3(float(spec.half) * 2.0, float(spec.h), float(spec.len))
			if _shapes[i].size != size:
				_shapes[i].size = size
			body.global_transform = Transform3D(Basis(Vector3.UP, c.h), Vector3(c.x, float(spec.h) / 2.0 + 0.2, c.z))
		elif body.position.y > -50.0:
			body.position = Vector3(0, -100, 0)
