extends Node3D
## Dining props share one MultiMesh per kind. Only the existing indoor crowd owns people and seats.
const Availability := preload("res://scripts/food/availability.gd")
const Props := preload("res://scripts/food/props.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Anim := preload("res://scripts/people/anim.gd")
const Clips := preload("res://scripts/people/clips.gd")
const HEIGHTS := [0.92, 1.0, 1.075]
const HAND := Vector3(0.209, 0.86, -0.01)
const PLATE := Vector3(0.018, 0.742, -0.55)
const DRINK := Vector3(0.17, 0.742, -0.505)
var _batches := {}
var _poses := {}                 # atlas frame -> local prop transform
var _atlas: ImageTexture
var _with_clips := false
# Static table settings occupy the prefix of each shared mesh. Only nearby moving props
# occupy the suffix. A batch keeps its last transforms across both kinds of update.
const HAND_RANGE_SQ := 12.0 * 12.0
const TABLE_RANGE_SQ := 36.0 * 36.0
const TABLE_INTERVAL := 0.4
const HAND_INTERVAL := 1.0 / 20.0
var _table_time := 0.0
var _hand_time := 0.0
var _last_eye := Vector3.INF
var _site_count := 0
var _hands := []
var _grips := {}
var _grips_with_clips := false
static var _food_by_period := {}


func sync(crowd: Crowd, sites: Dictionary, walkers: Array, dt: float, eye := Vector3.ZERO) -> void:
	_table_time -= dt
	_hand_time -= dt
	var rebuild := dt == 0.0 or _table_time <= 0.0 or sites.size() != _site_count or eye.distance_squared_to(_last_eye) > 6.0 * 6.0
	if not rebuild and _hand_time > 0.0: return
	_hand_time = HAND_INTERVAL
	if rebuild:
		_last_eye = eye
		_site_count = sites.size()
		_table_time = TABLE_INTERVAL
		_hands.clear()
		for batch in _batches.values():
			batch.used = 0
		for site in sites.values():
			for room in site.rooms:
				if room.kind == "dining" and not room.eat.is_empty():
					_tables(crowd, room, eye)
		for batch in _batches.values():
			batch.fixed = batch.used
	else:
		for batch in _batches.values():
			batch.used = batch.fixed

	if not _hands.is_empty():
		_prepare(crowd)
	for hand in _hands:
		# A diner can leave or stand up between table scans.
		if hand.room.ids.get(hand.seat) == hand.id and hand.person.anim == "sit_eat":
			_held(hand, dt)
	for w in walkers:
		if w.has("food_tray") and w.carry:
			var person: Dictionary = crowd._people[w.id]
			if person.xf.origin.distance_squared_to(eye) <= TABLE_RANGE_SQ:
				_carried(person, w.food_tray, dt)
	for batch in _batches.values():
		if batch.mm.visible_instance_count != batch.used:
			batch.mm.visible_instance_count = batch.used


func _tables(crowd: Crowd, room: Dictionary, eye: Vector3) -> void:
	var open := []
	for place in room.get("places", []):
		if place.open and counter_open(place.key): open.append(place.key)
	var rise := Vector3.UP * 0.01 if room.num == "SC Cafe Atrium" else Vector3.ZERO
	for seat in room.eat:
		var id: int = room.ids[seat]
		var p: Dictionary = crowd._people[id]
		var body: Transform3D = p.xf
		var distance := body.origin.distance_squared_to(eye)
		if distance > TABLE_RANGE_SQ: continue
		if not p.has("food_dish"):
			if open.is_empty(): continue
			var dish := dish_for_counter(open[posmod(hash(id), open.size())], id)
			if dish.is_empty(): continue
			p.food_dish = dish
		if p.get("food_seat") != body or p.get("food_rise") != rise:
			p.food_seat = body
			p.food_rise = rise
			p.food_plate_xf = body.translated_local(PLATE + rise)
			p.food_cup_xf = body.translated_local(DRINK + rise)
		if room.eat[seat] < 8.0:
			crowd.set_anim(id, "sit_talk")
			_put("empty_plate", p.food_plate_xf)
			continue
		if p.get("drink_for_dish") != p.food_dish:
			p.food_drink = Props.drink_for(p.food_dish)
			p.drink_for_dish = p.food_dish
		_put("meal_" + str(p.food_dish), p.food_plate_xf)
		if p.anim == "sit_eat" and distance <= HAND_RANGE_SQ:
			var height := 1 if is_equal_approx(p.scale.y, 1.0) else (0 if p.scale.y < 1.0 else 2)
			_hands.append({"person": p, "room": room, "seat": seat, "id": id,
				"row": Anim.BAKED.size() + height * 2})
		else:
			if p.anim == "sit_eat":
				p.row = Anim.BAKED.find("sit_eat")
				p.prop = 0
			_put(p.food_drink, p.food_cup_xf)


func _held(hand: Dictionary, dt: float) -> void:
	var p: Dictionary = hand.person
	# Meal time counts down as the loop clock advances, switching utensils between gestures.
	var sip := floori((hand.room.eat[hand.seat] + p.t) / Anim.LOOP) % 3 == 0
	p.row = hand.row + int(sip)
	p.prop = 0
	var f := int((p.t + dt) * Crowd.FRAMES / Anim.LOOP) % Crowd.FRAMES
	var key := int(p.row) * Crowd.FRAMES + f
	if p.get("grip_pose") != key or p.get("grip_body") != p.xf or p.get("grip_scale") != p.scale or p.get("grip_clips") != _with_clips:
		var xf: Transform3D = _poses[key]
		xf.origin *= p.scale
		p.grip_xf = p.xf * xf
		p.grip_pose = key
		p.grip_body = p.xf
		p.grip_scale = p.scale
		p.grip_clips = _with_clips
	if sip:
		_put(p.food_drink, p.grip_xf)
	else:
		_put(p.food_drink, p.food_cup_xf)
		_put("bite" if f >= 5 and f < 13 else "fork", p.grip_xf)


func _carried(p: Dictionary, tray: bool, dt: float) -> void:
	p.prop = 0
	var loaded := Clips.ready()
	if loaded != _grips_with_clips:
		_grips.clear()
		_grips_with_clips = loaded
	var phase: float = (p.phase + p.speed * dt * Anim.stride_rate(p.speed)) / TAU if p.stride else (p.t + dt) / Anim.LOOP
	var key := int(p.row) * Crowd.FRAMES + int(phase * Crowd.FRAMES) % Crowd.FRAMES
	if not _grips.has(key):
		var pose := Clips.new_pose()
		Clips.baked_pose(p.row, key % Crowd.FRAMES, Crowd.FRAMES, pose)
		var bones := Clips.skin_matrices(pose)
		var right: Vector3 = bones[Anim.ELBOW_R] * HAND
		var left: Vector3 = bones[Anim.ELBOW_L] * Vector3(-HAND.x, HAND.y, HAND.z)
		_grips[key] = [(right + left) * 0.5, right - Vector3.RIGHT * 0.095]
	var center: Vector3 = _grips[key][0 if tray else 1] * p.scale + Vector3(0, 0.018, -0.012)
	_put(("tray_" if tray else "meal_") + str(p.food_dish), p.xf.translated_local(center))


static func counter_open(key: String) -> bool:
	var now := int(Clock.unix())
	if key == "viking_marketplace":
		for station in 4:
			if Availability.open_at("market_%d" % station, now): return true
		return false
	return Availability.open_at(key, now)


static func dish_for_counter(venue: String, id: int) -> String:
	var now := int(Clock.unix())
	var marketplace := venue == "viking_marketplace"
	for i in (4 if marketplace else 1):
		var counter := "market_%d" % posmod(id + i, 4) if marketplace else venue
		if not Availability.open_at(counter, now): continue
		var period := Availability.period_at(now) if counter.begins_with("market_") else ""
		var key := counter + "/" + period
		if not _food_by_period.has(key):
			var dishes := []
			for row in Props.Signatures.items(counter):
				if row[4] not in ["drink", "cup", "coffee"] and Availability.serves(counter, row[0], now):
					dishes.append(row[2])
			_food_by_period[key] = dishes
		var foods: Array = _food_by_period[key]
		if not foods.is_empty(): return foods[posmod(id, foods.size())]
	return ""


func _put(kind: String, xf: Transform3D) -> void:
	var batch: Dictionary = _batches.get(kind, {})
	if batch.is_empty():
		var mesh := Props.mesh(kind)
		if not mesh: return # Retry on a later update if the venue pack is still loading.
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var node := MultiMeshInstance3D.new()
		node.name = kind
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		batch = {"mm": mm, "copies": [], "used": 0, "fixed": 0}
		_batches[kind] = batch
	var index: int = batch.used
	batch.used = index + 1
	if index < batch.copies.size() and batch.copies[index] == xf: return
	var mm: MultiMesh = batch.mm
	if index == mm.instance_count:
		mm.instance_count = maxi(4, index * 2)
		# Resizing a MultiMesh discards its buffer, including the static prefix.
		for i in index:
			mm.set_instance_transform(i, batch.copies[i])
	if index == batch.copies.size():
		batch.copies.append(xf)
	else:
		batch.copies[index] = xf
	mm.set_instance_transform(index, xf)


## The single guest at a restaurant or takeaway uses the regular Person rig. Sample it
## and its hand together, carrying elapsed time across skipped frames. Hidden guests
## do no skeleton work. A hidden guest must also release Person's shared far-crowd copy.
class Guest extends Node3D:
	var person := preload("res://scripts/people/person.gd").new()
	var _pending_time := 0.0
	var _interval := 0.0

	func _ready() -> void:
		add_child(person)
		person.set_process(false)
		visibility_changed.connect(_on_visibility_changed)

	func _on_visibility_changed() -> void:
		_pending_time = 0.0
		_interval = 0.0
		if not is_visible_in_tree() and person._far_id != 0:
			person._set_far(false)

	func _process(dt: float) -> void:
		if not is_visible_in_tree(): return
		_pending_time += dt
		if _pending_time + 0.000001 < _interval: return
		var step := _pending_time
		_pending_time = 0.0
		_advance(step)
		if person.visible:
			var cam := get_viewport().get_camera_3d()
			var near := cam == null or cam.global_position.distance_squared_to(person.global_position) <= 8.0 * 8.0
			_interval = 1.0 / 30.0 if near else 1.0 / 8.0
			person._process(step)
		else:
			_interval = 0.25
			if person._far_id != 0:
				person._set_far(false)

	func _advance(_dt: float) -> void:
		pass


## Append six dining loops to the indoor crowd's private material. Keep the original baked rows for
## all other animations. Rebuild once if the background motion-capture load replaces the base poses.
func _prepare(crowd: Crowd) -> void:
	var loaded := Clips.ready()
	if _atlas and loaded == _with_clips:
		return
	_with_clips = loaded
	var base: Image = null
	if DisplayServer.get_name() != "headless":
		base = Crowd.bone_texture().get_image()
	if base == null:
		base = Crowd._bake()
	var atlas := Image.create_empty(base.get_width(), (Anim.BAKED.size() + 6) * Crowd.FRAMES, false, Image.FORMAT_RGBAF)
	atlas.blit_rect(base, Rect2i(Vector2i.ZERO, base.get_size()), Vector2i.ZERO)
	for h in HEIGHTS.size():
		for gesture in 2:
			for f in Crowd.FRAMES:
				var row := (Anim.BAKED.size() + h * 2 + gesture) * Crowd.FRAMES + f
				_bake_frame(atlas, row, f, HEIGHTS[h], gesture == 1)
	_atlas = ImageTexture.create_from_image(atlas)
	crowd._mat.set_shader_parameter("bones", _atlas)


func _bake_frame(atlas: Image, row: int, f: int, height: float, sip: bool) -> void:
	var pose := Clips.new_pose()
	Clips.baked_pose(Anim.BAKED.find("sit_eat"), f, Crowd.FRAMES, pose)
	var bones := Clips.skin_matrices(pose)
	var mouth: Vector3 = bones[Anim.HEAD] * Vector3(0, 1.58, -0.104)
	var up := smoothstep(5, 11, f) * (1.0 - smoothstep(14 if sip else 12, 21, f))
	# The right hand curls around the cup. The rim meets the lips as the wrist tips it back.
	var rest := DRINK if sip else PLATE + Vector3(0.075, 0.042, 0.080)
	rest.y /= height
	var base := Basis(Vector3.RIGHT, 0.60 * up) if sip else Basis(Vector3.UP, 0.64)
	var hold := Vector3(0.027, 0.052, 0.008) if sip else Vector3.ZERO
	if not sip:
		var direction := Vector3(-0.60, 0.72, 0.35).normalized()
		base = base.slerp(Basis.looking_at(direction, Vector3.UP), up)
	var tip := Vector3(-0.02, 0.125, 0.026) if sip else Vector3(0, 0.008, -0.102)
	var at := rest.lerp(mouth - base * tip, up)
	var hand := _reach(pose, at + base * hold)
	# Keep the cup on the table through the pause. During the lift it follows the actual wrist.
	_poses[row] = Transform3D(base, at.lerp(hand - base * hold, up) if sip else hand)
	bones = Clips.skin_matrices(pose)
	for b in Anim.N:
		var tr: Transform3D = bones[b]
		for axis in 3:
			atlas.set_pixel(b * 3 + axis, row, Color(tr.basis.x[axis], tr.basis.y[axis], tr.basis.z[axis], tr.origin[axis]))


## Two-link reach in body space, with the elbow bent out from the ribs. Only the right arm changes.
func _reach(pose: PackedFloat32Array, target: Vector3) -> Vector3:
	var g := Clips.globals(pose)
	var shoulder: Vector3 = g[Anim.ARM_R].origin
	var forearm: Vector3 = HAND - Anim.REST[Anim.ELBOW_R]
	var upper: Vector3 = Anim.REST[Anim.ELBOW_R] - Anim.REST[Anim.ARM_R]
	var line := (target - shoulder).normalized()
	var d := clampf(shoulder.distance_to(target), 0.04, upper.length() + forearm.length() - 0.001)
	var along := (upper.length_squared() - forearm.length_squared() + d * d) / (2.0 * d)
	var bend := Vector3(0.55, -1, 0.3).slide(line).normalized()
	var elbow := shoulder + line * along + bend * sqrt(maxf(0.0, upper.length_squared() - along * along))
	var hand := shoulder + line * d
	var arm_q := Quaternion(upper.normalized(), (elbow - shoulder).normalized())
	var fore_q := Quaternion(forearm.normalized(), (hand - elbow).normalized())
	Clips.set_q(pose, Anim.ARM_R, g[Anim.TORSO].basis.get_rotation_quaternion().inverse() * arm_q)
	Clips.set_q(pose, Anim.ELBOW_R, arm_q.inverse() * fore_q)
	return hand
