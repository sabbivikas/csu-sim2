extends Node3D
## Outdoor game-day activity belongs to the shared street simulation. This
## node supplies its calendar and local demand; it has no gate or wallet.
const Events := preload("res://scripts/life/streets/events.gd")
const StreetLife := preload("res://scripts/downtown/street_life.gd")
const Tailgate := preload("res://scripts/life/streets/tailgate.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const SPORT_COLORS := {"browns":0xbc582c, "guardians":0x263752, "cavaliers":0x762e40, "monsters":0x52585b}
# Short walks sampled from downtown's baked footways, oriented toward the entrance.
const GATE_WALK := {
	"browns":[Vector2(-1910,-309.5),Vector2(-1927.6,-314.4)],
	"guardians":[Vector2(-874.09,840.27),Vector2(-848,854.7)],
	"rocket":[Vector2(-1225.4,644.8),Vector2(-1181,614)],
	"playhouse_square":[Vector2(-470,151.4),Vector2(-510,157.9)],
}
var main: Node
var life: Node
var _downtown: Node
var _crowd: Node
var _calendar: Array = []
var _active: Array = []
var _walks := {}
var _walk_elapsed := 0.0
var _prior_rules: Dictionary
var _rail_rule: Dictionary
var _rail_day := ""
var _minute := -1
var _attached := false
var _next := 0.0
var _kit: MeshInstance3D
var _fans := {}
var _stats := {"venue":"", "room":"outdoors", "phase":"quiet", "display":"", "transaction":"none",
	"simulated_attendance":0, "attendance_inside":0, "activity_counts":{}}

func setup(game: Node, parent_life: Node) -> void:
	main = game
	life = parent_life
	var feature = main.features.get("downtown")
	_downtown = feature.part if feature else null

func stats() -> Dictionary:
	return _stats.duplicate(true)

func _attach() -> void:
	if not _downtown or main._args.get("dt-street","") == "off":
		set_process(false)
		return
	var street = _downtown.street_crowd
	var traffic = _downtown.street_traffic
	if not street and not traffic and not _downtown.street_rail:
		return # Downtown builds its street modules in a deferred call.
	var original: Dictionary = street.life if street else (traffic.sim.life if traffic else {})
	var venues := {}
	for id in ["browns","rocket","guardians"]:
		venues[id] = life.venue(id)
	_calendar = Events.calendar(original.get("events", []), life.games(), venues)
	if street:
		_crowd = street.crowd
		if not main._args.has("dt-event"): # preserve downtown's explicit test fixture
			_prior_rules = street.life
			street.life = street.life.duplicate()
			street.life.events = _calendar
			street._events_t = -INF
	if _downtown.street_rail:
		_rail_rule = _downtown.street_rail.rules.get("Waterfront", {})
	_attached = true

func _process(dt: float) -> void:
	_walk_elapsed += dt
	if not _walks.is_empty() and _walk_elapsed >= 0.083:
		_advance_walks()
		_walk_elapsed = 0.0
	_next -= dt
	if _next > 0.0:
		return
	_next = 0.5
	if not _attached:
		_attach()
	if not _attached:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var now := int(Clock.unix())
	var minute := floori(now / 60.0)
	if minute != _minute:
		_minute = minute
		_update_waterfront(Clock.local_dict())
		# Refresh at exact boundaries within this minute as well.
		_active = _calendar.filter(func(e): return e.start - e.lead < (minute+1)*60 and e.end + e.out >= minute*60)
	var active := StreetLife.events_now({"events":_active}, now)
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	var outdoors: bool = main.interiors.outdoor_on and camera.get_cull_mask_value(1)
	var event := Events.strongest(active, eye, now) if outdoors else {}
	var pressure := StreetLife.event_level(event,eye,now) if not event.is_empty() else 0.0
	var traffic = _downtown.street_traffic
	var riders = traffic.riders if traffic else null
	if traffic:
		traffic.sim.event_pressure = pressure
	if riders:
		riders.event_demand = pressure
	var wanted := {}
	var venue := str(event.get("venue","playhouse_square" if event.get("k") == "theatre" else ""))
	_walks.clear()
	if venue in GATE_WALK and Events.phase(event, now) != "in_progress":
		_gate_walkers(wanted, event, venue, eye, pressure)
	var pitch_count := 0
	var station_count := 0
	for e: Dictionary in active:
		if not outdoors or not e.has("team"):
			continue
		var lead := float(e.lead)
		var progress := clampf((now - e.start + lead) / (lead - 600), 0, 1)
		if e.team == "browns" and now < int(e.start) and progress > 0 and eye.distance_to(Events.TAILGATE) < 185:
			pitch_count = 3
			for i in ceili(12 * progress):
				var offset: Vector2 = Tailgate.PITCHES[i % 3]
				var angle := floori(i / 3.0) * PI / 2.0
				var pos := Events.TAILGATE + offset + Vector2(sin(angle),cos(angle)) * 2.05
				_guest(wanted, e, i, pos, angle)
		station_count += _rail_waiters(wanted, e, eye, now)
	if pitch_count and not _kit:
		_kit = Tailgate.new()
		_kit.position = Vector3(Events.TAILGATE.x,0,Events.TAILGATE.y)
		add_child(_kit)
	if _kit:
		_kit.visible = pitch_count > 0
	_sync(wanted)
	var street = _downtown.street_crowd
	var rail = _downtown.street_rail
	var cars := 0
	var buses := 0
	if traffic and not traffic.sim.asleep and outdoors:
		for vehicle in traffic.sim.fleet:
			if vehicle.active:
				if vehicle.bus or vehicle.city:
					buses += 1
				else:
					cars += 1
	var counts := {"tailgate_canopies":pitch_count, "featured_fans":_fans.size(), "rail_waiters":station_count if _crowd else 0,
		"gate_walkers":_walks.size() if _crowd else 0, "walking":int(street.state.walkers) if street else 0, "standing":int(street.state.still) if street else 0,
		"cars":cars, "buses":buses, "rail_cars":rail.cars_now.size() if rail else 0,
		"bus_waiters":int(riders.stats.waiting) if riders else 0}
	if venue.is_empty() and outdoors:
		for id in GATE_WALK:
			if eye.distance_to(GATE_WALK[id][1]) < 60:
				venue = id
				break
	_stats = {"venue":venue, "room":"interior" if main.interiors.inside or not outdoors else "outdoors", "phase":Events.phase(event,now) if event else "quiet",
		"display":str(event.get("n","")), "transaction":"none", "event_id":str(event.get("id","")),
		"simulated_attendance":int(event.get("attendance",0)), "attendance_inside":Events.inside_count(event,now) if event else 0,
		"activity_counts":counts, "local_pressure":pressure}

func _update_waterfront(date: Dictionary) -> void:
	if _rail_rule.is_empty():
		return
	var day := "%04d-%02d-%02d" % [date.year,date.month,date.day]
	if day == _rail_day:
		return
	_rail_day = day
	var hours: Array = Events.WATERFRONT_HOURS.get(day, [])
	var rail = _downtown.street_rail
	if hours.is_empty():
		rail.rules.Waterfront = _rail_rule
	else:
		var special := _rail_rule.duplicate()
		special.merge({"dates":[day], "first":hours[0], "last":hours[1]},true)
		rail.rules.Waterfront = special

func _rail_waiters(wanted: Dictionary, event: Dictionary, eye: Vector2, now: int) -> int:
	var rail = _downtown.street_rail
	if not rail:
		return 0
	for station: Vector2 in [Events.TOWER_CITY, Events.WEST_THIRD]:
		if eye.distance_to(station) > 135.0 or (station == Events.WEST_THIRD and event.team != "browns"):
			continue
		var line := "Waterfront" if station == Events.WEST_THIRD else "Red"
		var date := Clock.local_dict()
		var headway: float = rail._headway({"line":line}, date.hour + date.minute / 60.0)
		if headway <= 0:
			continue
		var level := StreetLife.event_level(event,station,now)
		var n := ceili(8 * level)
		# At the visible stadium station the platform group thins as a train arrives.
		for car in rail.cars_now:
			if car.line == line and car.stand and station.distance_to(Vector2(car.x,car.z)) < 50.0:
				n = ceili(n * 0.25)
				break
		for i in n:
			var spot := station + Vector2((i % 2) * 0.95 + 3.2, floori(i / 2.0) * 1.05 + 3.0)
			_guest(wanted,event,20+i,spot,0.4 + i % 2)
		return n
	return 0

func _guest(wanted: Dictionary, e: Dictionary, i: int, pos: Vector2, heading: float) -> void:
	var key := "%s/%d" % [e.id,i]
	wanted[key] = {"team":e.team, "xf":Transform3D(Basis(Vector3.UP,heading), Vector3(pos.x,0,pos.y))}

func _gate_walkers(wanted: Dictionary, e: Dictionary, venue: String, eye: Vector2, pressure: float) -> void:
	var path: Array = GATE_WALK[venue]
	if eye.distance_to(path[1]) > 100.0:
		return
	var arrival: bool = Clock.unix() < e.start
	for i in ceili(8 * pressure):
		var key := "%s/%s/walk/%d" % [venue, e.start, i]
		_walks[key] = {"from":path[0] if arrival else path[1], "to":path[1] if arrival else path[0],
			"offset":i * 4.37 + (int(e.start) % 7), "side":(i % 3 - 1) * 0.55}
		wanted[key] = {"team":e.get("team",""), "xf":_walk_xf(_walks[key], Clock.unix())}

func _walk_xf(walk: Dictionary, now: float) -> Transform3D:
	var delta: Vector2 = walk.to - walk.from
	var dir := delta.normalized()
	var pos: Vector2 = walk.from + dir * fposmod(now * 1.25 + walk.offset, delta.length()) + dir.orthogonal() * float(walk.side)
	return Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(pos.x,0,pos.y))

func _advance_walks() -> void:
	if not is_instance_valid(_crowd):
		return
	var now := Clock.unix()
	for key in _walks:
		if _fans.has(key):
			_crowd.set_xform(_fans[key], _walk_xf(_walks[key], now))

func _sync(wanted: Dictionary) -> void:
	if not is_instance_valid(_crowd):
		return
	for key in _fans.keys():
		if not wanted.has(key):
			_crowd.remove(_fans[key])
			_fans.erase(key)
	for key: String in wanted:
		var fan: Dictionary = wanted[key]
		if _fans.has(key):
			_crowd.set_xform(_fans[key], fan.xf)
		else:
			var look := Crowd.wardrobe_look(key.hash())
			var colors: Array = Crowd.Look.OPTIONS.topColor
			# Keep the game's palette and the existing wardrobe shape batches.
			var swatch := Color.hex((int(SPORT_COLORS.get(fan.team,0x5b5853)) << 8) | 255)
			var closest := INF
			for color in colors:
				var c := Crowd.Look.rgb(color)
				var distance := Vector3(c.r-swatch.r,c.g-swatch.g,c.b-swatch.b).length_squared()
				if distance < closest:
					closest = distance
					look.topColor = color
			var moving := _walks.has(key)
			var anim := "walk" if moving else ("talk" if key.hash() % 3 else "phone")
			_fans[key] = _crowd.add(look, fan.xf, anim, 1.25 if moving else 0.0)

func _exit_tree() -> void:
	_sync({})
	if is_instance_valid(_downtown) and is_instance_valid(_downtown.street_crowd) and not _prior_rules.is_empty():
		_downtown.street_crowd.life = _prior_rules
		_downtown.street_crowd._events_t = -INF
	if is_instance_valid(_downtown) and is_instance_valid(_downtown.street_rail) and not _rail_rule.is_empty():
		_downtown.street_rail.rules.Waterfront = _rail_rule
	if is_instance_valid(_downtown) and is_instance_valid(_downtown.street_traffic):
		_downtown.street_traffic.sim.event_pressure = 0.0
		if _downtown.street_traffic.riders:
			_downtown.street_traffic.riders.event_demand = 0.0
