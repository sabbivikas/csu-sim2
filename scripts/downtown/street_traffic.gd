extends Node
## Downtown traffic (stage 4): cars, vans, trucks, city buses on their mapped routes and the HealthLine round
## Public Square, on the streets west and north of the campus network. The simulation is the game's own
## (scripts/traffic/sim.gd through street_sim.gd); this node draws it and lets the player bump into it, the way
## scripts/features/traffic.gd does for campus: one MultiMesh per vehicle model, a pool of collision boxes moved
## onto the nearest vehicles. It sleeps (no vehicles, no work) while the camera is further than the simulation's
## REACH from every downtown street, which is all the time the player is on campus.
##
## For the walkers (street_crowd.gd) it offers what the campus traffic feature offers its crowd:
##   crossings, crossing_near(p, r), walk_ok(i), blocks(x, z)
## Parked cars: the baked spots (car parks and kerbs, the campus rule) in a grid; only cells near the camera are
## drawn or collided with. How full: the campus rule by hour.
## Command line / URL: --dt-traffic=off, --dt-bus-at=SECONDS (the first HealthLine that soon), --dt-traffic-log.

const SIM_STEP := 0.05         # seconds between steps of the simulation
const Sim := preload("res://scripts/downtown/street_sim.gd")
const Vehicles := preload("res://scripts/traffic/vehicles.gd")
const Signals := preload("res://scripts/traffic/signals.gd")
const Riders := preload("res://scripts/life/streets/event_riders.gd") # downtown-life

const STRIDE := 16
# Mobile presentation distances. The fleet, road reach, signals and route rules stay in Sim.
const MOBILE_MOVING := 195.0
const MOBILE_PARKED := 130.0
const BACKGROUND_STEP := 0.20
const COLLIDERS := 6
const HEIGHT := {"sedan": 1.45, "suv": 1.8, "pickup": 1.8, "van": 1.85, "truck": 3.0, "citybus": 2.7, "healthline": 3.3}
const CELL := 80.0
const PARK_MAX := 420          # parked cars drawn at once (phones 140)

var main: Node
var sim
var crossings: Array = []
var signals: Array = []
var station_spots: Array = []
var riders = null
var phone := false
var draw := 450.0
var park_draw := 260.0
var _mmi: Array = []
var _buf: Array = []
var _batch: Array = []
var _parked: PackedFloat32Array
var _cells := {}               # Vector2i -> PackedInt32Array of spot indices
var _near_spots := PackedInt32Array()
var _park_mmi: Array = []
var _park_buf: Array = []
var _park_at := Vector2(INF, INF)
var _park_t := 0.0
var _park_fill := 1.0
var _bodies: Array = []
var _shapes: Array = []
var _clock_t := 0.0
var _acc := 0.0
var _skip := 0
var _lead := 0.0               # seconds since the simulation's last step: vehicles are drawn that far on
var _vi := {}                  # vehicle -> its index in the two arrays below
var _was := PackedVector2Array()    # where each vehicle was at the last step
var _vel := PackedVector2Array()    # how fast it moved over that step (m/s; zero after a jump to another street)
var _late := PackedFloat32Array()   # seconds a far vehicle has waited for its step (the simulation steps those
                                    # every other time, with the time saved up): it is drawn that much further on
var _fps_t := 0.0
var _fps_n := 0
var _steady := 0
var _people := PackedVector2Array()
var _cross_cells := {}
var _log := false
var _log_t := 0.0
var _street_hidden := false
var _seen_moving := true
var _near_moving := false
var _draw_elapsed := 0.0
var _collision_dirty := true
var _collision_eye := Vector3.INF
var _collision_outside := false
var _last_draw_eye := Vector3.INF
var _last_draw_forward := Vector3.ZERO
var _park_forward := Vector3.ZERO
var _last_fill := -1.0
var _rider_dt := 0.0
var _rider_scan := 0.0
var _platform_visible := true


func setup(m: Node, net: Dictionary, life: Dictionary = {}) -> void:
	main = m
	phone = main._is_phone() or main._args.has("phone")
	draw = MOBILE_MOVING if phone else 450.0
	park_draw = MOBILE_PARKED if phone else 260.0
	sim = Sim.new(net, phone)
	sim.life = life
	crossings = net.crossings
	signals = net.signals
	_parked = net.parked
	station_spots = sim.station_spots()
	_log = main._args.has("dt-traffic-log")
	if main._args.has("dt-bus-at"):
		sim.bus_first = float(main._args["dt-bus-at"])
	for i in crossings.size():
		var k := Vector2i(floori(crossings[i].x / CELL), floori(crossings[i].z / CELL))
		if not _cross_cells.has(k):
			_cross_cells[k] = PackedInt32Array()
		_cross_cells[k].append(i)
	for i in _parked.size() / 4:
		var k := Vector2i(floori(_parked[i * 4] / CELL), floori(_parked[i * 4 + 1] / CELL))
		if not _cells.has(k):
			_cells[k] = PackedInt32Array()
		_cells[k].append(i)
	_update_clock()

	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/traffic/vehicle.gdshader")
	var shadows: bool = not phone and not main._args.has("notraffic-shadows")
	var big := AABB(Vector3(-2700, -5, -1700), Vector3(4000, 30, 3400))
	for kind in Sim.KINDS:
		var batch: Array = sim.fleet.filter(func(v): return v.kind == kind)
		_batch.append(batch)
		var mi := _multimesh(_city_bus(mat) if kind == "citybus" else Vehicles.build(kind, mat), maxi(1, batch.size()), big, shadows)
		mi.name = "dt_traffic_" + kind
		_mmi.append(mi)
		var b := PackedFloat32Array()
		b.resize(maxi(1, batch.size()) * STRIDE)
		_buf.append(b)
	var cap := 140 if phone else PARK_MAX
	for kind in ["sedan", "suv"]:
		var mi := _multimesh(Vehicles.build(kind, mat), cap, big, false)
		mi.name = "dt_parked_" + kind
		_park_mmi.append(mi)
		var b := PackedFloat32Array()
		b.resize(cap * STRIDE)
		_park_buf.append(b)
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
	var cr = main.features.get("crowds")
	if not main._args.has("noriders") and not station_spots.is_empty() and cr != null and "out_crowd" in cr and cr.out_crowd != null:
		riders = Riders.new()
		riders.setup(self, cr.out_crowd, phone)
	print("downtown traffic: %d roads, %d vehicles, %d parked spots, %d signals, %d crossings, %d station platforms, %d bus routes" % [
		sim.roads.size(), sim.fleet.size(), _parked.size() / 4, signals.size(), crossings.size(), station_spots.size(),
		(net.get("bus_routes", []) as Array).size()])


func _multimesh(mesh: Mesh, n: int, aabb: AABB, shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	mm.custom_aabb = aabb
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _update_clock() -> void:
	var d := Clock.local_dict()
	sim.hour = d.hour + d.minute / 60.0 + d.second / 3600.0
	sim.dow = d.weekday
	var h: float = sim.hour
	# how full the car parks and kerbs are (the campus rule, scripts/features/traffic.gd _draw_parked)
	_park_fill = 1.0 if h >= 9 and h < 17 else (0.7 if h >= 7 and h < 9 else (0.62 if h >= 17 and h < 22 else 0.3))
	if d.weekday == 0 or d.weekday == 6:
		_park_fill *= 0.6


func light(sig: int, axis: int) -> int:
	return Signals.phase(sim.clock, signals[sig].offset, axis)


## May people walk across crossing i now? Its street has a red light; where there is no signal they just cross.
func walk_ok(i: int) -> bool:
	var c: Dictionary = crossings[i]
	return c.sig < 0 or light(c.sig, c.axis) == 2


func crossing_near(p: Vector2, r := 6.0) -> int:
	var best := -1
	var bd := r
	var k := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	for gx in [k.x - 1, k.x, k.x + 1]:
		for gz in [k.y - 1, k.y, k.y + 1]:
			var list = _cross_cells.get(Vector2i(gx, gz))
			if list == null:
				continue
			for i in list:
				var d := Vector2(crossings[i].x, crossings[i].z).distance_to(p)
				if d < bd:
					bd = d
					best = i
	return best


func buses_at_stations() -> Array:
	var out := []
	for v in sim.fleet:
		if v.bus and v.active and v.station != null:
			out.append({"name": v.station.name, "x": v.x, "z": v.z, "doors": v.doors})
	return out


func counts() -> Dictionary:
	var o := {}
	for v in sim.fleet:
		if v.active:
			o[v.kind] = o.get(v.kind, 0) + 1
	return o


func blocks(x: float, z: float) -> bool:
	for v in sim.fleet:
		if not v.active:
			continue
		var fx: float = x - v.x
		var fz: float = z - v.z
		if absf(fx) + absf(fz) > v.len:
			continue
		var sh := sin(v.heading)
		var ch := cos(v.heading)
		if absf(fx * sh + fz * ch) < v.len / 2.0 + 0.4 and absf(fx * ch - fz * sh) < v.half + 0.4:
			return true
	return false


## Bowl cameras exclude street layer 1. Rock Hall keeps that layer, but loads a separate
## walkable room above the plaza only during a visit. Windowed ordinary interiors keep their view.
static func street_hidden(district: Node, game: Node, cam: Camera3D) -> bool:
	if not game.interiors.outdoor_on or not cam.get_cull_mask_value(1):
		return true
	if game.player.global_position.y > 3.0:
		var museum := district.get_node_or_null("Life/museum")
		return museum != null and museum.get("_rooms") != null
	return false


## Test the whole vehicle with clearance for motion before the next presentation update.
static func in_view(planes: Array[Plane], center: Vector3, radius: float) -> bool:
	for plane in planes:
		if plane.distance_to(center) > radius:
			return false
	return true


func _mobile_riders(delta: float, cam: Camera3D, hidden: bool) -> void:
	if riders == null:
		return
	_rider_dt += delta
	_rider_scan -= delta
	var was_visible := _platform_visible
	if hidden:
		_platform_visible = false
		_rider_scan = 0.0
	elif _rider_scan <= 0.0:
		_rider_scan = 0.25
		_platform_visible = false
		var planes := cam.get_frustum()
		for platform in riders.platforms:
			var pos: Vector3 = platform.xf.origin
			if pos.distance_squared_to(main.player.global_position) < 35.0 * 35.0 or (
					pos.distance_squared_to(cam.global_position) < 230.0 * 230.0 and in_view(planes, pos, 20.0)):
				_platform_visible = true
				break
	# Hidden platforms still accrue virtual arrivals and service passing buses. Deactivate once
	# immediately (also releases a boarding hold), then advance them twice per second.
	if was_visible != _platform_visible or _rider_dt >= (SIM_STEP if _platform_visible else 0.5):
		riders.tick(_rider_dt, cam, not _platform_visible)
		_rider_dt = 0.0


func _process(delta: float) -> void:
	if sim == null or main.streamer.starting:
		return
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	sim.cam = Vector2(cp.x, cp.z)
	var f := -cam.global_transform.basis.z
	var f2 := Vector2(f.x, f.z)
	sim.cam_fwd = f2.normalized() if f2.length() > 0.3 else Vector2.ZERO
	var outdoors: bool = not main.interiors.inside
	var hidden: bool = street_hidden(get_parent(), main, cam) if phone else not main.interiors.outdoor_on
	var refresh := phone and (_street_hidden != hidden or _last_draw_eye.distance_squared_to(cp) > 36.0
		or _last_draw_forward.dot(f) < 0.98)
	if phone:
		_mobile_riders(minf(delta, 0.25), cam, hidden or sim.asleep)
		_draw_elapsed += delta
		if hidden != _street_hidden:
			_collision_dirty = true
			_street_hidden = hidden
			_park_at = Vector2(INF, INF)
			_clock_t = 0.0
			if hidden:
				for mi in _mmi:
					mi.hide()
				for mi in _park_mmi:
					mi.hide()
				_near_spots.clear()
	_acc += minf(delta, 0.1)
	_skip += 1
	_clock_t -= delta
	if _clock_t <= 0.0:
		_clock_t = 1.0
		_update_clock()
	var interval := SIM_STEP
	if phone and (hidden or (not _near_moving and not refresh)):
		interval = BACKGROUND_STEP if hidden or not _seen_moving else 0.1
	if phone and hidden and _acc < interval:
		return
	if not phone and hidden and _skip % 4 != 0:
		return
	sim.clock = fposmod(Clock.unix(), Signals.CYCLE)
	# The simulation steps 20 times a second (SIM_STEP); between steps the vehicles are drawn carried on at their
	# speed, so they move every frame. In Chrome the step was the dearest part of downtown's street life, and at
	# 60 frames a second this is a third of it (measured 5 Dec 2026, CPU throttled 4x).
	if not hidden and _acc < interval:
		_lead = _acc
		if not phone and riders != null and not sim.asleep:
			riders.tick(minf(delta, 0.1), cam, hidden)
		if outdoors and not sim.asleep and not _vi.is_empty() and (
				not phone or _near_moving or refresh or (_seen_moving and _draw_elapsed >= SIM_STEP)):
			_draw(cam)
		return
	var dt := minf(_acc, 0.25)
	_acc = _acc - dt if phone else 0.0
	_lead = 0.0
	# Fewer cars while the game runs under 58 frames a second (as the people on foot do: street_crowd.gd).
	if not hidden and not sim.asleep and outdoors:
		_fps_t += dt
		_fps_n += _skip
		if _fps_t >= 3.0:
			var fps := _fps_n / _fps_t
			_fps_t = 0.0
			_fps_n = 0
			if fps < 58.0:
				sim.cap = maxf(0.35, sim.cap - (0.3 if fps < 45.0 else 0.15))
				_steady = 0
			elif fps >= 59.5:
				_steady += 1
				if _steady >= 4:
					sim.cap = minf(1.0, sim.cap + 0.1)
					_steady = 0
			else:
				_steady = 0
	_skip = 0
	_people.clear()
	var pp: Vector3 = main.player.global_position
	if outdoors and pp.y < 2.0 and not _street_hidden:
		_people.append(Vector2(pp.x, pp.z))
	var crowd = get_parent().get("street_crowd")
	if crowd != null and not _street_hidden:
		_people.append_array(crowd.road_people())
	# A train on the street is something to wait for too (the tracks cross a few streets at grade in the game's
	# flat ground): three points along each car.
	var rail = get_parent().get("street_rail")
	if rail != null and not _street_hidden:
		for c in rail.cars_now:
			var along := Vector2(sin(c.h), cos(c.h))
			for k in [-8.0, 0.0, 8.0]:
				_people.append(Vector2(c.x, c.z) + along * k)
	sim.people = _people
	var t := Time.get_ticks_usec()
	sim.update(dt)
	if phone and hidden:
		# Advance the normal HealthLine due clock, dwell and fleet on coarse steps. No
		# transform interpolation, instance uploads or rider geometry in isolated rooms.
		Prof.add("dt_traffic_sim", Time.get_ticks_usec() - t)
		return
	_collision_dirty = true
	if _vi.is_empty():
		for i in sim.fleet.size():
			_vi[sim.fleet[i]] = i
		_was.resize(sim.fleet.size())
		_vel.resize(sim.fleet.size())
		_late.resize(sim.fleet.size())
	for i in sim.fleet.size():
		var v = sim.fleet[i]
		if phone and not v.active:
			_late[i] = 0.0
			continue
		if v.active and v.lag > 0.0:
			_late[i] = v.lag                         # not stepped this time: it keeps its speed on the screen
			continue
		var span := dt + _late[i]
		_late[i] = 0.0
		var at := Vector2(v.x, v.z)
		var d: Vector2 = at - _was[i]
		var l := d.length()
		# (never faster than the vehicle's own speed: at a sharp corner of a street's line a lane's position skips on)
		_vel[i] = d / l * minf(l / span, absf(v.speed) * 1.05 + 0.2) if v.active and l > 0.0001 and l < 45.0 * span + 0.05 else Vector2.ZERO
		_was[i] = at
	if not phone and riders != null and not sim.asleep:
		riders.tick(minf(delta, 0.1) if not hidden else dt, cam, hidden)
	Prof.add("dt_traffic_sim", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	var show: bool = not hidden and not sim.asleep
	if not phone or not show:
		for mi in _mmi:
			mi.visible = show
		for mi in _park_mmi:
			mi.visible = show
	if show:
		_draw(cam)
		_park_t -= dt
		var rebuild := _park_t <= 0.0 or Vector2(cp.x, cp.z).distance_to(_park_at) > 25.0
		if phone:
			rebuild = Vector2(cp.x, cp.z).distance_squared_to(_park_at) > 16.0 or _last_fill != _park_fill or _park_forward.dot(f) < 0.996
		if rebuild:
			_park_t = 1.0
			_draw_parked(cam)
	else:
		_near_spots.clear()
		if phone:
			_seen_moving = false
			_near_moving = false
			_last_draw_eye = cp
			_last_draw_forward = f
			_park_at = Vector2(INF, INF)
	Prof.add("dt_traffic_draw", Time.get_ticks_usec() - t)
	if _log:
		_log_t -= dt
		if _log_t <= 0.0:
			_log_t = 5.0
			print("DT_TRAFFIC hour %.2f dow %d volume %.2f asleep %s near %d %s parked %d stats %s" % [sim.hour, sim.dow, sim.volume,
				sim.asleep, sim.near.size(), JSON.stringify(counts()), _near_spots.size(), JSON.stringify(sim.stats)])


func _draw(cam: Camera3D) -> void:
	var cp := cam.global_position
	var planes: Array[Plane] = []
	if phone:
		planes = cam.get_frustum()
	var pp: Vector3 = main.player.global_position
	if phone:
		_draw_elapsed = 0.0
		_last_draw_eye = cp
		_last_draw_forward = -cam.global_basis.z
		_seen_moving = false
		_near_moving = false
	var d2 := draw * draw
	for k in _mmi.size():
		var b: PackedFloat32Array = _buf[k]
		_buf[k] = PackedFloat32Array()
		var n := 0
		for v in _batch[k]:
			if not v.active:
				continue
			var dx: float = v.x - cp.x
			var dz: float = v.z - cp.z
			if phone and Vector2(v.x - pp.x, v.z - pp.z).length_squared() < 40.0 * 40.0:
				_near_moving = true
			if dx * dx + dz * dz > d2:
				continue
			if phone:
				if not in_view(planes, Vector3(v.x, v.deck + 1.5, v.z), v.len * 0.5 + 3.0):
					continue
				_seen_moving = true
			var o := n * STRIDE
			var s := sin(v.heading)
			var c := cos(v.heading)
			var vi: int = _vi[v]
			var on: Vector2 = _vel[vi] * (_lead + _late[vi])      # carried on since its last step
			b[o] = c; b[o + 1] = 0.0; b[o + 2] = s; b[o + 3] = v.x + on.x
			b[o + 4] = 0.0; b[o + 5] = 1.0; b[o + 6] = 0.0; b[o + 7] = 0.02 + v.deck
			b[o + 8] = -s; b[o + 9] = 0.0; b[o + 10] = c; b[o + 11] = v.z + on.y
			b[o + 12] = v.paint.r; b[o + 13] = v.paint.g; b[o + 14] = v.paint.b; b[o + 15] = v.bits / 255.0
			n += 1
		var mm: MultiMesh = _mmi[k].multimesh
		if n > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), b)
		if not phone or mm.visible_instance_count != n:
			mm.visible_instance_count = n
		if phone:
			_mmi[k].visible = n > 0
		_buf[k] = b


## The parked cars in the grid cells round the camera: nearest first, as many as the hour fills (each spot's own
## rank decides whether it has a car), a third of them SUVs.
func _draw_parked(cam: Camera3D) -> void:
	var cp := cam.global_position
	var planes: Array[Plane] = []
	if phone:
		planes = cam.get_frustum()
	_park_forward = -cam.global_basis.z
	_last_fill = _park_fill
	_park_at = Vector2(cp.x, cp.z)
	_near_spots.clear()
	var c := Vector2i(floori(cp.x / CELL), floori(cp.z / CELL))
	var r := ceili(park_draw / CELL)
	var d2 := park_draw * park_draw
	var cap: int = (_park_buf[0] as PackedFloat32Array).size() / STRIDE
	var found := []                    # [d2, spot]
	for gx in range(c.x - r, c.x + r + 1):
		for gz in range(c.y - r, c.y + r + 1):
			var list = _cells.get(Vector2i(gx, gz))
			if list == null:
				continue
			for i in list:
				if _parked[i * 4 + 3] > _park_fill:
					continue
				var dx := _parked[i * 4] - cp.x
				var dz := _parked[i * 4 + 1] - cp.z
				var dd := dx * dx + dz * dz
				if dd < d2:
					found.append(Vector2(dd, i))
	if found.size() > cap:
		found.sort_custom(func(a, b): return a.x < b.x)
		found.resize(cap)
	var n := [0, 0]
	var bufs := [_park_buf[0], _park_buf[1]]
	_park_buf = [PackedFloat32Array(), PackedFloat32Array()]
	for e in found:
		var i := int(e.y)
		_near_spots.append(i) # physics includes occupied spots behind the camera
		if phone and not in_view(planes, Vector3(_parked[i * 4], 1.0, _parked[i * 4 + 1]), 18.0):
			continue
		var k := 1 if i % 3 == 2 else 0
		var b: PackedFloat32Array = bufs[k]
		bufs[k] = PackedFloat32Array() # take ownership before writing (packed arrays copy on write)
		var o: int = n[k] * STRIDE
		var hh := _parked[i * 4 + 2]
		var s := sin(hh)
		var co := cos(hh)
		var p := Vehicles.lin(Sim.CAR_PAINT[(i * 7 + 3) % Sim.CAR_PAINT.size()])
		b[o] = co; b[o + 1] = 0.0; b[o + 2] = s; b[o + 3] = _parked[i * 4]
		b[o + 4] = 0.0; b[o + 5] = 1.0; b[o + 6] = 0.0; b[o + 7] = 0.02
		b[o + 8] = -s; b[o + 9] = 0.0; b[o + 10] = co; b[o + 11] = _parked[i * 4 + 1]
		b[o + 12] = p.r; b[o + 13] = p.g; b[o + 14] = p.b; b[o + 15] = 0.0
		bufs[k] = b
		n[k] += 1
	for k in 2:
		var mm: MultiMesh = _park_mmi[k].multimesh
		if n[k] > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), bufs[k])
		mm.visible_instance_count = n[k]
		if phone:
			_park_mmi[k].visible = n[k] > 0
	_park_buf = bufs


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var pp: Vector3 = main.player.global_position
	var enabled: bool = not _street_hidden and not sim.asleep and not main.interiors.inside and pp.y < 6.0
	if phone:
		if enabled == _collision_outside and (not enabled or (not _collision_dirty and pp == _collision_eye)):
			return
		_collision_outside = enabled
		_collision_eye = pp
		_collision_dirty = false
	var near := []
	if enabled:
		for v in sim.fleet:
			if not v.active:
				continue
			var d: float = Vector2(v.x - pp.x, v.z - pp.z).length() - v.len / 2.0
			if d < 20.0:
				near.append([d, v.x, v.z, v.heading, v.len, v.half, HEIGHT[v.kind], v.deck])
		for i in _near_spots:
			var x := _parked[i * 4]
			var z := _parked[i * 4 + 1]
			if absf(x - pp.x) + absf(z - pp.z) < 24.0:
				var kind := "suv" if i % 3 == 2 else "sedan"
				near.append([Vector2(x - pp.x, z - pp.z).length() - 2.4, x, z, _parked[i * 4 + 2], Vehicles.SPEC[kind][0], Vehicles.SPEC[kind][1], HEIGHT[kind], 0.0])
		if near.size() > COLLIDERS:
			near.sort_custom(func(a, b): return a[0] < b[0])
	for i in COLLIDERS:
		var body: AnimatableBody3D = _bodies[i]
		if i < near.size():
			var e: Array = near[i]
			var size := Vector3(e[5] * 2.0, e[6], e[4])
			if _shapes[i].size != size:
				_shapes[i].size = size
			body.global_transform = Transform3D(Basis(Vector3.UP, e[3]), Vector3(e[1], e[6] / 2.0 + 0.02 + e[7], e[2]))
		elif body.position.y > -50.0:
			body.position = Vector3(0, -100, 0)


## Downtown's city bus: the standard 12.2 m RTA bus as in a photo of 2022 (research/downtown-2026-12-05-streetlife.md,
## vehicles rta_bus_40): white lower body, light blue front and roof, a navy band with a red line along the rear
## half, dark windows, a roof unit, a bike rack on the nose. Plain shapes, no lettering. Approximate (one photo; the
## fleet's present mix of paint schemes was not confirmed). The campus streets keep their simpler bus.
func _city_bus(mat: Material) -> ArrayMesh:
	var k = Vehicles.new()
	const WHITE := 0xf2f3f5
	const BLUE := 0x7f9be8
	const WIN := 0x1b222b
	k.part(2.55, 1.45, 12.2, 0, 1.12, 0, WHITE)                 # lower body
	k.part(2.55, 1.35, 12.2, 0, 2.5, 0, BLUE)                   # upper body and roof
	k.part(2.56, 1.45, 1.5, 0, 1.12, 5.36, BLUE)                # the blue front
	k.part(2.58, 0.95, 10.2, 0, 2.15, -0.5, WIN)                # window band
	k.part(2.4, 1.3, 0.1, 0, 2.05, 6.06, WIN)                   # windscreen
	k.part(1.9, 0.28, 0.1, 0, 2.95, 6.07, 0x16181b)             # destination strip (no text)
	k.part(2.57, 0.3, 6.4, 0, 0.98, -2.6, 0x1c2b6b)             # navy band, rear half
	k.part(2.57, 0.09, 6.4, 0, 1.2, -2.6, 0xd4262c)             # red line above it
	for z in [4.6, -0.9]:                                       # doors, kerb side
		k.part(0.05, 2.0, 1.2, -1.28, 1.45, z, 0x2a3038)
	k.part(1.9, 0.28, 3.2, 0, 3.3, -1.6, 0xdfe2e6)              # roof unit
	k.part(1.9, 0.45, 0.3, 0, 0.85, 6.28, 0x2a2b2e)             # bike rack
	k.part(2.57, 0.3, 12.0, 0, 0.5, 0, 0x26282b)                # skirt
	k.lamps(2.55, 6.11, 6.11, 0.75)
	k.wheels(1.15, [3.9, -3.4], 0.95)
	return k.mesh(mat)
