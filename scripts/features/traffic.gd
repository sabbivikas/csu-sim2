extends Node
## Traffic (parity rows: cars, buses, HealthLine, traffic by hour and weekday; garage traffic and parking fullness;
## the signal cycle with traffic). Ported from the three.js game's src/traffic.js and src/garageTraffic.js; see
## scripts/traffic/sim.gd for the rules and docs/parts/traffic.md for labels and sources.
##
## Cost: one MultiMesh per vehicle model (7) plus two for parked cars, filled from one buffer each frame with only
## the vehicles within DRAW metres; one merged mesh for the garage mouths; movement is kinematic (no physics
## bodies). The player collides with vehicles through a pool of COLLIDERS boxes moved onto the nearest ones.
##
## For other features (main.features["traffic"]):
##   crossings: Array of {x, z, a: Vector2, b: Vector2 (kerb to kerb), sig, axis, road}: the zebra crossings at
##              traffic signals (161). walk_ok(i) -> bool: may people walk across crossing i now (its street has red).
##   crossing_near(p: Vector2, r := 6.0) -> int: the crossing within r metres of p, or -1.
##   light(sig, axis) -> 0 green / 1 yellow / 2 red;  signals: Array of {x, z, offset, rad}.
##   blocks(x, z) -> bool: is this point inside a vehicle (moving or parked)?
##   garage_fullness(code) -> 0..1 (a rule, see sim.gd fullness());  volume: how busy the streets are, 0..1.
##   station_spots: the HealthLine platforms;  buses_at_stations() -> [{name, x, z, doors}].
##   riders: scripts/traffic/riders.gd (people waiting, boarding, alighting at the platforms); riders.stats.
##   Walkers to brake for: if main.features["crowds"] has traffic_people() -> PackedVector2Array (x, z of walkers
##   near the street), traffic reads it every frame. The player is always included while outdoors.
##
## Command line / URL: --bus-at=SECONDS (first HealthLine each way that soon: screenshots), --traffic-log (prints a
## TRAFFIC line every 5 s), --notraffic-shadows, --noriders (no HealthLine riders).

const Sim := preload("res://scripts/traffic/sim.gd")
const Vehicles := preload("res://scripts/traffic/vehicles.gd")
const Signals := preload("res://scripts/traffic/signals.gd")
const Riders := preload("res://scripts/traffic/riders.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")

const STRIDE := 16             # Transform3D (12 floats) + custom data (4)
const COLLIDERS := 6
const HEIGHT := {"sedan": 1.45, "suv": 1.8, "pickup": 1.8, "van": 1.85, "truck": 3.0, "citybus": 2.7, "healthline": 3.3}
const GARAGE_NAMES := {"CG": "Central Garage", "EG": "East Garage", "WG": "West Garage", "SG": "South Garage",
	"PG": "Prospect Garage", "22": "Student Center Garage", "MG": "Main Classroom Garage", "RG": "Rec Center Garage",
	"13": "Middough Garage", "UG": "Underground Garage"}

var main: Node
var sim
var crossings: Array = []
var signals: Array = []
var station_spots: Array = []
var phone := false
var draw := 450.0
var park_draw := 320.0
var _mmi: Array = []           # per kind: MultiMeshInstance3D
var _buf: Array = []           # per kind: PackedFloat32Array
var _kind_count: Array = []
var _fleet_by_kind: Array = [] # codex/food: each vehicle belongs to one permanent render batch.
var _parked: PackedFloat32Array        # x, z, h, rank per spot (sorted by rank)
var _parked_n := 0
var _parked_shown := 0          # how many of the rank-sorted spots have a car now (fullness of lots and kerbs)
var _park_mmi: Array = []       # sedan, suv
var _park_buf: Array = []
var _park_paint: PackedColorArray
var _park_at := Vector2(INF, INF)
var _park_t := 0.0
var _bodies: Array = []
var _shapes: Array = []
var _clock_t := 0.0
var _log := false
var _log_t := 0.0
var _hud: Label
var _skip := 0
var _acc := 0.0
var _people := PackedVector2Array()
var riders = null
var _mobile_bounds := Rect2()
var _mobile_remote := false


func setup(m: Node) -> void:
	main = m
	var t0 := Time.get_ticks_usec()
	phone = main._is_phone() or main._args.has("phone")
	draw = 280.0 if phone else 450.0
	park_draw = 200.0 if phone else 320.0
	var res: Resource = load("res://scripts/traffic/network.res")
	var net: Dictionary = res.get_meta("net")
	sim = Sim.new(net, phone)
	crossings = net.crossings
	signals = net.signals
	_parked = net.parked
	_parked_n = mini(_parked.size() / 4, 140 if phone else 460)
	if main._args.has("bus-at"):
		sim.bus_first = float(main._args["bus-at"])
	_log = main._args.has("traffic-log")
	station_spots = sim.station_spots()
	if phone:
		# Include lane offsets, garage manoeuvres and full bus bodies beyond road centrelines.
		var bounds := Rect2(net.roads[0].p[0], Vector2.ZERO)
		for road in net.roads:
			for point in road.p:
				bounds = bounds.expand(point)
		for i in _parked_n:
			bounds = bounds.expand(Vector2(_parked[i*4],_parked[i*4+1]))
		for g in sim.garages:
			bounds = bounds.expand(Vector2(g.mx,g.mz))
		for stop in station_spots:
			bounds = bounds.expand(Vector2(stop.px,stop.pz))
		_mobile_bounds = bounds.grow(maxf(draw, park_draw) + 24.0)
	_update_clock()

	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/traffic/vehicle.gdshader")
	var shadows: bool = not phone and not main._args.has("notraffic-shadows")
	var big := AABB(Vector3(-1300, -5, -1300), Vector3(2600, 30, 2600))
	for kind in Sim.KINDS:
		var batch: Array = sim.fleet.filter(func(v): return v.kind == kind)
		_fleet_by_kind.append(batch)
		var n := batch.size()
		_kind_count.append(n)
		var mi := _multimesh(Vehicles.build(kind, mat), maxi(1, n), big, shadows)
		mi.name = "traffic_" + kind
		_mmi.append(mi)
		var b := PackedFloat32Array()
		b.resize(maxi(1, n) * STRIDE)
		_buf.append(b)
	# Parked cars: a third are SUVs (old rule: i % 3 == 2), painted from the same palette.
	var prng := RandomNumberGenerator.new()
	prng.seed = 1900
	for i in _parked_n:
		_park_paint.append(Vehicles.lin(Sim.CAR_PAINT[prng.randi() % Sim.CAR_PAINT.size()]))
	for kind in ["sedan", "suv"]:
		var n := 0
		for i in _parked_n:
			if (i % 3 == 2) == (kind == "suv"):
				n += 1
		var mi := _multimesh(Vehicles.build(kind, mat), maxi(1, n), big, false)   # parked: no shadows (cost)
		mi.name = "traffic_parked_" + kind
		_park_mmi.append(mi)
		var b := PackedFloat32Array()
		b.resize(maxi(1, n) * STRIDE)
		_park_buf.append(b)
	_build_garage_mouths(mat)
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
	if not main._args.has("noriders"):
		_setup_riders()
	_hud = Label.new()
	_hud.add_theme_font_size_override("font_size", int(14 * main._hud_scale))
	_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_hud.add_theme_constant_override("outline_size", 4)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hud.position = Vector2(12, main.get_viewport().get_visible_rect().size.y - 64 * main._hud_scale)
	main._hud_layer.add_child(_hud)
	print("traffic: %d vehicles (%s), %d parked spots, %d signals, %d crossings, %d stations, %d garage mouths, setup %.1f ms" % [
		sim.fleet.size(), str(_kind_count), _parked_n, signals.size(), crossings.size(), station_spots.size(), sim.garages.size(),
		(Time.get_ticks_usec() - t0) / 1000.0])


## HealthLine riders use the crowds part's outdoor crowd (shared shapes: no new draw calls), or a crowd of their
## own when the crowds module is off.
func _setup_riders() -> void:
	var cr = main.features.get("crowds")
	var c: Node3D = null
	if cr != null and "out_crowd" in cr and cr.out_crowd != null:
		c = cr.out_crowd
	else:
		c = CrowdMM.new()
		c.name = "riders_crowd"
		if phone:
			c.view_distance = 120.0
			c.shadow_distance = 0.0
		add_child(c)
	riders = Riders.new()
	riders.setup(self, c, phone)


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


## The garage street entrances the old game drew (src/traffic.js): a dark recess, a concrete lintel and two jambs,
## at the old rule's spot (the middle of the garage side nearest the street CSU names). Approximate.
func _build_garage_mouths(mat: Material) -> void:
	var k = Vehicles.new()
	for g in sim.garages:
		if String(g.get("code", "")) in ["WG", "EG"]:     # their real vehicle entrances are baked (in_G_WG, in_G_EG)
			continue
		var yaw := atan2(-g.ux, -g.uz)
		k.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(g.mx - g.ux * 0.5, 0, g.mz - g.uz * 0.5))
		k.part(4.8, 2.05, 0.09, 0, 1.04, 0, 0x30363b)
		k.part(5.2, 0.23, 0.48, 0, 2.23, 0.08, 0xaaa79e)
		for side in [-1.0, 1.0]:
			k.part(0.26, 2.15, 0.42, side * 2.48, 1.075, 0.06, 0xa7a499)
			k.part(0.28, 0.28, 0.44, side * 2.48, 0.65, 0.08, 0xc8a862)
	var mi := MeshInstance3D.new()
	mi.name = "traffic_garage_mouths"
	mi.mesh = k.mesh(mat)
	add_child(mi)


func _update_clock() -> void:
	var d := Clock.local_dict()
	sim.hour = d.hour + d.minute / 60.0 + d.second / 3600.0
	sim.dow = d.weekday


const SIGNAL_LAMPS := preload("res://world/materials/streets_signal.tres") # npc shared clock for the baked lamp meshes

func light(sig: int, axis: int) -> int:
	return Signals.phase(sim.clock, signals[sig].offset, axis)


## May people walk across crossing i now? Its street has a red light.
func walk_ok(i: int) -> bool:
	var c: Dictionary = crossings[i]
	return light(c.sig, c.axis) == 2


func crossing_near(p: Vector2, r := 6.0) -> int:
	var best := -1
	var bd := r
	for i in crossings.size():
		var d := Vector2(crossings[i].x, crossings[i].z).distance_to(p)
		if d < bd:
			bd = d
			best = i
	return best


func garage_fullness(code: String) -> float:
	return Sim.fullness(code, sim.hour, sim.dow)


var volume: float:
	get:
		return sim.volume


func counts() -> Dictionary:
	var o := {}
	for v in sim.fleet:
		if v.active:
			o[v.kind] = o.get(v.kind, 0) + 1
	return o


func buses_at_stations() -> Array:
	var out := []
	for v in sim.fleet:
		if v.bus and v.active and v.station != null:
			out.append({"name": v.station.name, "x": v.x, "z": v.z, "doors": v.doors})
	return out


## Is this point inside a vehicle (with a walker's width to spare)?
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
	for i in _parked_shown:
		var fx := x - _parked[i * 4]
		var fz := z - _parked[i * 4 + 1]
		if absf(fx) + absf(fz) > 4.0:
			continue
		var h := _parked[i * 4 + 2]
		if absf(fx * sin(h) + fz * cos(h)) < 2.7 and absf(fx * cos(h) - fz * sin(h)) < 1.35:
			return true
	return false


func _process(delta: float) -> void:
	if sim == null or main.streamer.starting:
		return
	_clock_t -= delta
	if _clock_t <= 0.0:
		_clock_t = 1.0
		_update_clock()
	sim.clock = fposmod(Clock.unix(), Signals.CYCLE) # npc same walk phase for late joiners
	SIGNAL_LAMPS.set_shader_parameter("npc_signal_time", sim.clock)
	var cam := main.get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	sim.cam = Vector2(cp.x, cp.z)
	var outdoors: bool = not main.interiors.inside
	# Inside a building with no view out the streets still run, at a quarter of the rate.
	var hidden: bool = not main.interiors.outdoor_on
	var pp: Vector3 = main.player.global_position
	if phone:
		var remote := not cam.get_cull_mask_value(1) or (
				not _mobile_bounds.has_point(sim.cam) and not _mobile_bounds.has_point(Vector2(pp.x, pp.z)))
		if remote != _mobile_remote:
			_mobile_remote = remote
			_park_t = 0.0
			set_physics_process(not remote)
			if remote:
				for mi in _mmi + _park_mmi:
					mi.hide()
				for body in _bodies:
					body.position = Vector3(0,-100,0)
				if riders != null:
					riders.tick(0.0, cam, true)
				_hud.text = ""
		hidden = hidden or remote
	_acc += minf(delta, 0.1)
	_skip += 1
	# codex/food: streets viewed through dining-room windows advance at up to 20 Hz.
	# Accumulate the actual time between updates so bus schedules and vehicle speeds stay in sync.
	if not outdoors and not hidden and _acc < 0.05:
		return
	if _mobile_remote and _acc < 0.20:
		return
	if hidden and not _mobile_remote and _skip % 4 != 0:
		return
	var dt := minf(_acc, 0.25)
	_acc = _acc - dt if _mobile_remote else 0.0
	_people.clear()
	if outdoors and not _mobile_remote and pp.y < 2.0:
		_people.append(Vector2(pp.x, pp.z))
	var crowds = main.features.get("crowds")
	if not _mobile_remote and crowds != null and crowds.has_method("traffic_people"):
		_people.append_array(crowds.traffic_people())
	sim.people = _people
	var t := Time.get_ticks_usec()
	sim.update(dt)
	if riders != null:
		riders.tick(dt, cam, hidden)
	Prof.add("traffic_sim", Time.get_ticks_usec() - t)
	if _mobile_remote:
		return # bus clock and virtual platforms advanced; no campus batches, HUD or bodies in reach
	t = Time.get_ticks_usec()
	for mi in _mmi:
		mi.visible = not hidden
	for mi in _park_mmi:
		mi.visible = not hidden
	if not hidden:
		_draw(cp)
		_park_t -= dt
		if _park_t <= 0.0 or Vector2(cp.x, cp.z).distance_to(_park_at) > 25.0:
			_park_t = 0.5
			_draw_parked(cp)
	_garage_hud(pp, outdoors)
	Prof.add("traffic_draw", Time.get_ticks_usec() - t)
	if _log:
		_log_t -= dt
		if _log_t <= 0.0:
			_log_t = 5.0
			print("TRAFFIC hour %.2f dow %d volume %.2f %s parked %d/%d stats %s riders %s" % [sim.hour, sim.dow, sim.volume,
				JSON.stringify(counts()), _parked_shown, _parked_n, JSON.stringify(sim.stats), JSON.stringify(riders.stats if riders != null else {})])


# polish: through a window only nearby vehicles need a detailed 3D model.
func _view_radius_squared(radius: float) -> float:
	if main.streamer.phone and main.interiors.inside:
		radius = minf(radius, 42.0)
	return radius * radius


func _draw(cp: Vector3) -> void:
	var d2 := _view_radius_squared(draw)
	for k in _mmi.size():
		if _kind_count[k] == 0:
			continue
		var b: PackedFloat32Array = _buf[k]
		_buf[k] = PackedFloat32Array()          # so b is the only reference: writes do not copy it
		var n := 0
		for v in _fleet_by_kind[k]:
			if not v.active:
				continue
			var dx: float = v.x - cp.x
			var dz: float = v.z - cp.z
			if dx * dx + dz * dz > d2:
				continue
			var o := n * STRIDE
			var s := sin(v.heading)
			var c := cos(v.heading)
			b[o] = c; b[o + 1] = 0.0; b[o + 2] = s; b[o + 3] = v.x
			b[o + 4] = 0.0; b[o + 5] = 1.0; b[o + 6] = 0.0; b[o + 7] = 0.02 + v.deck
			b[o + 8] = -s; b[o + 9] = 0.0; b[o + 10] = c; b[o + 11] = v.z
			b[o + 12] = v.paint.r; b[o + 13] = v.paint.g; b[o + 14] = v.paint.b; b[o + 15] = v.bits / 255.0
			n += 1
		var mm: MultiMesh = _mmi[k].multimesh
		if n > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), b)
		mm.visible_instance_count = n
		_buf[k] = b


## Parked cars near the camera, as many of the rank-sorted spots as the hour fills (old setParked rule).
func _draw_parked(cp: Vector3) -> void:
	_park_at = Vector2(cp.x, cp.z)
	var h: float = sim.hour
	var f: float = 1.0 if h >= 9 and h < 17 else (0.7 if h >= 7 and h < 9 else (0.62 + 0.25 * sim.show if h >= 17 and h < 22 else 0.3))
	_parked_shown = ceili(_parked_n * f)
	var d2 := _view_radius_squared(park_draw)
	for k in 2:
		var b: PackedFloat32Array = _park_buf[k]
		_park_buf[k] = PackedFloat32Array()
		var n := 0
		for i in _parked_shown:
			if (i % 3 == 2) != (k == 1):
				continue
			var x := _parked[i * 4]
			var z := _parked[i * 4 + 1]
			if (x - cp.x) * (x - cp.x) + (z - cp.z) * (z - cp.z) > d2:
				continue
			var o: int = n * STRIDE
			var hh := _parked[i * 4 + 2]
			var s := sin(hh)
			var c := cos(hh)
			var p := _park_paint[i]
			b[o] = c; b[o + 1] = 0.0; b[o + 2] = s; b[o + 3] = x
			b[o + 4] = 0.0; b[o + 5] = 1.0; b[o + 6] = 0.0; b[o + 7] = 0.02
			b[o + 8] = -s; b[o + 9] = 0.0; b[o + 10] = c; b[o + 11] = z
			b[o + 12] = p.r; b[o + 13] = p.g; b[o + 14] = p.b; b[o + 15] = 0.0
			n += 1
		var mm: MultiMesh = _park_mmi[k].multimesh
		if n > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), b)
		mm.visible_instance_count = n
		_park_buf[k] = b


## Near a garage mouth: its name and the fullness rule's estimate (labelled as a rule, never as live data).
func _garage_hud(pp: Vector3, outdoors: bool) -> void:
	var text := ""
	if outdoors:
		for g in sim.garages:
			if Vector2(g.mx - pp.x, g.mz - pp.z).length() < 30.0:
				var open := Sim.garage_open(g.code, sim.hour)
				text = "%s (%s): %s" % [GARAGE_NAMES.get(g.code, g.code), g.code,
					("about %d%% full (estimate by rule, not live data)" % roundi(garage_fullness(g.code) * 100.0)) if open else "closed now (opens 5 am)"]
				break
	if _hud.text != text:
		_hud.text = text


## The player collides with the vehicles nearest to them through a few boxes moved onto those vehicles.
func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var pp: Vector3 = main.player.global_position
	var near := []                       # [distance, x, z, heading, length, half, height, deck]
	if not main.interiors.inside and pp.y < 6.0:
		for v in sim.fleet:
			if not v.active:
				continue
			var d: float = Vector2(v.x - pp.x, v.z - pp.z).length() - v.len / 2.0
			if d < 20.0:
				near.append([d, v.x, v.z, v.heading, v.len, v.half, HEIGHT[v.kind], v.deck])
		for i in _parked_shown:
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
