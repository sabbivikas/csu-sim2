extends Node
## Replaces the camera-centred outdoor wander pool. Named residents and generated visitors share one clock.
const DetailPerson := preload("res://scripts/people/person.gd") # wardrobe2
const BodyLanguage := preload("res://scripts/wardrobe2_heads/body_language.gd") # wardrobe2
const Routes := preload("res://scripts/npc/routes.gd")
const Day := preload("res://scripts/npc/day.gd")
const Space := preload("res://scripts/npc/space.gd")
const Neighbor := preload("res://scripts/npc/neighbor.gd")
const College := preload("res://scripts/world/college.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const Saves := preload("res://scripts/ui/common.gd")

var main: Node
var crowd: Node3D
var indoor: Node3D
var routes: Routes
var day: Day
var records := {}
var _looks := {} # wardrobe2: identity and activity, independent of the viewer
var memory := {}
var state := {"busy": 0.0, "cc": 0.0, "walkers": 0, "still": 0, "waiting": 0}
var force_hour := -1.0
var _preview_offset := INF
var _name_tag := Label3D.new()
var _label_tick := -1
var walkers := []  # existing crossing tour reads straight from the outdoor simulation
var gates := []
var _bucket := -1
var _day_key := -1
var _visible_cast_size := 0
const Density := preload("res://scripts/npc/density.gd")
var density: Density
var _density_stats := false
var _active := []
var _close_actors := {} # wardrobe2
var _snapshot := []
var _next := []
var _social: Dictionary = {}       # shared-clock presentation only; never feeds routes or schedules
var _road := PackedVector2Array()
var _neighbors := {}
var _hours: Node
var _band := ""
var _last_encounter := {}
var _in_reach := {}
var _encounter_key := "csu.npc.encounters.v1"


func setup(m: Node, c: Node3D, phone: bool) -> void:
	main = m
	crowd = c
	_name_tag.visible = false
	_name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_tag.font_size = 22
	_name_tag.pixel_size = .0018
	_name_tag.outline_size = 5
	add_child(_name_tag)
	indoor = main.features.crowds.in_crowd
	routes = Routes.new()
	for row in routes.signals.values():
		var spans := PackedFloat32Array()
		for gate in row:
			spans.append_array(PackedFloat32Array([gate[0], gate[1], gate[4], gate[5]]))
		gates.append(spans)
	_hours = main.features.get("hours")
	if not _hours:
		# Feature setup order is alphabetical. The planner also works in a nofeature=hours tour.
		_hours = preload("res://scripts/features/hours.gd").new()
		add_child(_hours)
		_hours.set_process(false)
	if _hours.places.is_empty():
		_hours.load_data()
	var cores := OS.get_processor_count()
	var memory_gb := 0
	if OS.has_feature("web"):
		cores = int(JavaScriptBridge.eval("navigator.hardwareConcurrency || 0", true))
		memory_gb = int(JavaScriptBridge.eval("navigator.deviceMemory || 0", true))
	_density_stats = OS.has_feature("web") and main._args.has("npc-density-stats")
	density = Density.new(phone, cores, memory_gb, main._args.get("crowds-walkers"))
	day = Day.new(routes, _hours)
	_visible_cast_size = day.identities.size() + density.visitors
	var saved = Saves.load_json(_encounter_key)
	if saved is Dictionary:
		memory = saved


## Read-only integration point for a future interaction. Empty for an unnamed visitor.
func person_context(id: String) -> Dictionary:
	for p in day.cast:
		if p.id == id and not p.name.is_empty():
			return {"person": p.duplicate(true), "encounters": int(memory.get(id, 0))}
	return {}


func _look(i: int, place: String) -> Dictionary:
	var key := "%d/%s" % [i, place]
	if not _looks.has(key):
		var seed_value: int = day.cast[i].look_seed
		_looks[key] = CrowdMM.resident_look(day.cast[i], place) if i < day.identities.size() else CrowdMM.wardrobe_look(seed_value, place)
	return _looks[key]


func _setting(sample: Dictionary) -> String:
	if sample.activity == "exercise":
		return "rec"
	if sample.activity == "work":
		return "shift"
	return ""


func road_people() -> PackedVector2Array:
	return _road


func _weather_band() -> String:
	var w: Dictionary = preload("res://scripts/features/weather.gd").npc_weather(main)
	if float(w.get("rain", 0)) + float(w.get("snowfall", 0)) > .06:
		return "wet"
	var temp = w.get("temp_f")
	return "warm" if temp != null and float(temp) >= 62 else "cool"


func _states(t: float) -> Array:
	var samples := []
	for i in day.built:
		samples.append(day.sample(i, t))
	Space.resolve(samples)
	return samples


func tick(dt: float, outside: bool) -> void:
	var now := Clock.unix()
	if force_hour >= 0:
		if is_inf(_preview_offset):
			var local_s := fposmod(now + Clock.utc_offset_h(now) * 3600.0, 86400.0)
			_preview_offset = fposmod(force_hour, 24.0) * 3600.0 - local_s
		now += _preview_offset
	var key := floori((now - float(College.cfg().epoch_utc)) / College.day_s())
	if now < float(College.cfg().epoch_utc):
		key = floori((now + Clock.utc_offset_h(now) * 3600.0) / 86400.0)
	var band := _weather_band()
	if key != _day_key or band != _band:
		day.begin(now, band)
		_day_key = key
		_band = band
		_bucket = -1
	var building := day.built < day.cast.size()
	if building:
		day.advance(3)
		if day.built < day.cast.size():
			return  # publish a complete calendar with its service reservations
	density.observe(dt)
	var count: int = day.identities.size() + density.visitors
	if count != _visible_cast_size:
		_visible_cast_size = count
		_view_tick = -1
	var bucket := floori(now * 5)
	if bucket != _bucket or building:
		_snapshot = _next if bucket == _bucket + 1 and not building else _states(bucket / 5.0)
		_next = _states((bucket + 1) / 5.0)
		Space.prepare_motion(_snapshot, _next)
		_social = BodyLanguage.interactions(_snapshot, day.cast, bucket / 5.0)
		_bucket = bucket
		_counts()
		if OS.has_feature("web") and main._args.has("npc-debug") and day.built == day.cast.size():
			var trace := []
			for i in 64:
				var s: Dictionary = _snapshot[i]
				trace.append([day.cast[i].id, s.p.x, s.p.y, s.p.z, s.activity, s.target])
			JavaScriptBridge.eval(
				"window.csuNpc=" + JSON.stringify({"tick": bucket, "named": trace, "counts": state}), true
			)
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var blend := clampf(now * 5 - bucket, 0, 1)
	var pp: Vector3 = main.player.global_position
	var cp := cam.global_position
	if _view_changed(cam, outside, bucket) or building:
		var planes := cam.get_frustum()
		for i in _active:
			if i >= _visible_cast_size:
				_remove(i)
		_active.clear()
		for i in _visible_cast_size:
			var s: Dictionary = _snapshot[i]
			var visible_out: bool = s.zone == "outside" and outside
			var visible_in: bool = (
				s.zone != "outside" and s.zone != "private" and (main.interiors.inside or main.interiors.show_all)
			)
			var range_squared := 145.0 * 145.0 if visible_out else 52.0 * 52.0
			if (
				(visible_out or visible_in)
				and cp.distance_squared_to(s.p) <= range_squared
				and (visible_out or absf(cp.y - s.p.y) < 5.0)
				and (pp.distance_squared_to(s.p) < 400.0 or _in_view(s.p, planes))
			):
				_active.append(i)
			elif records.has(i):
				_remove(i)
		if _density_stats:
			var visible_named := 0
			for index in _active:
				visible_named += int(index < day.identities.size())
			var counts := {"budget": density.visitors, "ceiling": density.ceiling, "named": day.identities.size(),
				"drawn_named": visible_named, "drawn_visitors": _active.size() - visible_named}
			JavaScriptBridge.eval("window.csuNpcDensity=" + JSON.stringify(counts), true)
		var close := []
		for i in _active:
			if i >= day.identities.size():
				continue
			var d: float = cp.distance_squared_to(_snapshot[i].p)
			if d < 49.0:
				close.append([d, i])
		close.sort_custom(func(a, b): return a[0] < b[0])
		var keep := {}
		for pair in close.slice(0, 4):
			keep[pair[1]] = true
		for i in _close_actors.keys():
			if not keep.has(i):
				_restore_instancing(i)
		for i in keep:
			if not _close_actors.has(i):
				var actor := DetailPerson.new()
				actor.always_near = true
				actor.foot_lock = true
				actor.indoor = _snapshot[i].zone != "outside"
				actor.winter = crowd.winter
				add_child(actor)
				actor.set_look(_look(i, _setting(_snapshot[i])))
				_close_actors[i] = actor
	for i in _active:
		var s: Dictionary = _snapshot[i]
		var z: String = s.zone
		var pos: Vector3 = s.p + s.motion * blend
		var c := crowd if z == "outside" else indoor
		if records.has(i) and records[i].crowd != c:
			var detail = _close_actors.get(i)
			_close_actors.erase(i)
			_remove(i)
			if detail:
				detail.indoor = z != "outside"
				_close_actors[i] = detail
		if not records.has(i):
			var id: int = c.add(
				_look(i, _setting(s)), Transform3D(Basis.IDENTITY, pos), s.anim, s.pace
			)
			records[i] = {"crowd": c, "id": id, "wardrobe_place": _setting(s)}
		var rec: Dictionary = records[i]
		if rec.wardrobe_place != _setting(s):
			rec.wardrobe_place = _setting(s)
			var dressed := _look(i, rec.wardrobe_place)
			c.set_look(rec.id, dressed)
			if _close_actors.has(i):
				_close_actors[i].set_look(dressed)
		var d2 := pp.distance_squared_to(pos)
		if d2 > 25 and rec.get("settled_bucket") == bucket:
			continue
		rec.settled_bucket = bucket if d2 > 25 and s.pace == 0.0 and s.motion == Vector3.ZERO else -1
		var yaw: float = s.yaw
		if s.activity in ["meet friends", "walk to class together"] and String(s.target).begins_with("lawn"):
			var center: Vector3 = routes.places[s.target].slots[0].leg[0]
			yaw = atan2(center.x - pos.x, center.z - pos.z) # wardrobe2: face the group
		var anim := BodyLanguage.pose(day.cast[i], s, now) # wardrobe2
		if d2 < 12 * 12 and s.pace > 0:
			var n = _neighbors.get(i)
			if not n:
				n = Neighbor.new()
				add_child(n)
				_neighbors[i] = n
			n.global_position = pos
			var want := Vector3(sin(yaw), 0, cos(yaw)) * float(s.pace)
			n.agent.velocity = want
			# The clock determines the route. RVO sets the visible stride and heading under
			# pressure; the existing player collision bodies keep authoritative paths consistent.
			if (s.get("yielding", false) or d2 < 4.0) and n.safe.length() > .05:
				var steering := atan2(n.safe.x, n.safe.z)
				yaw += clampf(wrapf(steering - yaw, -PI, PI), -.4, .4)
		else:
			_drop_neighbor(i)
		var pitch := BodyLanguage.head_turn(day.cast[i], now) * .12 # wardrobe2
		var social: Dictionary = _social.get(i, {})
		if social.has("yaw"):
			yaw = social.yaw
		yaw += float(social.get("turn", 0.0))
		if social.has("anim"):
			anim = social.anim
		pitch += float(social.get("pitch", 0.0))
		var id: String = day.cast[i].id
		if d2 > 25:
			_in_reach.erase(id)
		elif d2 < 9 and not day.cast[i].name.is_empty():
			if not _in_reach.has(id):
				_in_reach[id] = true
				if now - float(_last_encounter.get(id, -1e12)) > 45:
					_last_encounter[id] = now
					memory[id] = mini(99, int(memory.get(id, 0)) + 1)
					Saves.save_json(_encounter_key, memory)
			var age := now - float(_last_encounter.get(id, -1e12))
			if age >= 0 and age < 1.6:
				var glance := atan2(pp.x - pos.x, pp.z - pos.z)
				yaw += clampf(wrapf(glance - yaw, -PI, PI), -.48, .48)
				if memory[id] > 1:
					pitch = .10 * sin(PI * clampf(age / .7, 0, 1))
				if memory[id] > 2 and s.pace > 0:
					anim = "wave"
		var facing := Basis(Vector3.UP, yaw + PI).rotated(Vector3(cos(yaw), 0, -sin(yaw)), pitch)
		# wardrobe2: the shared clock can advance a walker between physics
		# frames. Resolve that contact on the local player without moving the
		# resident off the shared route. Swept player motion respects walls.
		if s.pace > 0.0 and d2 < .60 * .60 and main.player.sit_anim == "" and not main.player.riding:
			var away: Vector3 = main.player.global_position - pos
			away.y = 0.0
			var normal := away.normalized() if away.length_squared() > .000001 else Vector3(sin(yaw), 0, cos(yaw))
			var correction := normal * maxf(0.0, .60 - away.length())
			main.player.move_and_collide(correction)
			pp = main.player.global_position
		c.set_xform(rec.id, Transform3D(facing, pos))
		var stride: float = s.pace
		if _neighbors.has(i) and s.get("yielding", false):
			stride = clampf(_neighbors[i].safe.length(), .35, s.pace)
		c.set_speed(rec.id, stride)
		c.set_anim(rec.id, anim)
		var detail = _close_actors.get(i)
		c.set_drawn(rec.id, detail == null)
		if detail:
			detail.global_transform = Transform3D(facing, pos)
			detail.set_speed(stride)
			if detail.anim != anim:
				detail.play(anim, .24)
	for i in records.keys():
		if i >= day.built:
			_remove(i)


func _physics_process(_dt: float) -> void:
	if not main or not main._hud_layer:
		return
	if not main._hud_layer.visible:
		_name_tag.visible = false
		return
	if _label_tick == _bucket:
		return
	_label_tick = _bucket
	_name_tag.visible = false
	var settings = main.features.get("settings")
	if settings and not settings.values.get("tags", true):
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var person := nearby_person(camera.global_position, -camera.global_basis.z)
	if person.is_empty():
		return
	var i: int = day.identities[person.person.id]
	var record: Dictionary = records[i]
	_name_tag.text = person.person.name
	_name_tag.global_position = record.crowd._people[record.id].xf.origin + Vector3.UP * 2.0
	_name_tag.visible = true


var _view_key := Vector4i()
var _view_forward := Vector3.ZERO
var _view_tick := -1


func _view_changed(camera: Camera3D, outside: bool, bucket: int) -> bool:
	var p := camera.global_position
	var forward := -camera.global_basis.z
	var key := Vector4i(floori(p.x / 4), floori(p.y), floori(p.z / 4), int(outside) + 2 * int(main.interiors.inside))
	if key == _view_key and _view_tick == bucket and forward.dot(_view_forward) > 0.999:
		return false
	_view_key = key
	_view_forward = forward
	_view_tick = bucket
	return true


## Keep a margin for bodies and their shadows when a walker approaches the screen edge.
func _in_view(feet: Vector3, planes: Array[Plane]) -> bool:
	for plane in planes:
		if plane.distance_to(feet + Vector3.UP) > 8.0:
			return false
	return true


func _drop_neighbor(i: int) -> void:
	if _neighbors.has(i):
		_neighbors[i].queue_free()
		_neighbors.erase(i)


func _restore_instancing(i: int) -> void:
	if _close_actors.has(i):
		_close_actors[i].queue_free()
		_close_actors.erase(i)
	if records.has(i):
		records[i].crowd.set_drawn(records[i].id, true)


func _remove(i: int) -> void:
	_restore_instancing(i)
	_in_reach.erase(day.cast[i].id)
	if records.has(i):
		records[i].crowd.remove(records[i].id)
		records.erase(i)
	_drop_neighbor(i)


func _counts() -> void:
	_road.clear()
	walkers.clear()
	state.walkers = 0
	state.still = 0
	state.waiting = 0
	for s in _snapshot:
		if s.zone == "outside":
			var waiting: bool = s.activity == "crossing"
			walkers.append({"on": true, "waiting": waiting, "x": s.p.x, "z": s.p.z})
			state.waiting += int(waiting)
			if s.get("road", false):
				_road.append(Vector2(s.p.x, s.p.z))
			if s.pace > 0:
				state.walkers += 1
			else:
				state.still += 1
	state.busy = float(state.walkers + state.still) / maxi(1, day.built)
	state.cc = float(state.walkers) / maxi(1, day.built)


## Future interaction hit-test. It uses the visible rendered person and refuses targets behind walls.
func nearby_person(eye: Vector3, forward: Vector3, radius := 3.2) -> Dictionary:
	var closest := radius
	var picked := ""
	for i in records:
		if day.cast[i].name.is_empty():
			continue
		var r: Dictionary = records[i]
		var target: Vector3 = r.crowd._people[r.id].xf.origin + Vector3.UP
		var delta := target - eye
		if delta.length() >= closest or forward.normalized().dot(delta.normalized()) < .6:
			continue
		var ray := PhysicsRayQueryParameters3D.create(eye, target, 1 | 4)
		if not main.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		closest = delta.length()
		picked = day.cast[i].id
	return person_context(picked) if picked != "" else {}
