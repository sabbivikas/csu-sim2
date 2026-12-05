extends Node3D
## Dining props share one MultiMesh per kind. Only the existing indoor crowd owns people and seats.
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
var _until_sync := 0.0
var _grips := {}                 # baked walk frame -> pair of hand positions


func sync(crowd: Crowd, sites: Dictionary, walkers: Array, dt: float) -> void:
	# The crowd shader samples discrete baked poses; refresh held props at most 30 Hz.
	# Calls with zero dt place props immediately after a teleport or in a static test.
	_until_sync -= dt
	if dt > 0.0 and _until_sync > 0.0: return
	_until_sync = maxf(0.0, _until_sync + 1.0 / 30.0) if dt > 0.0 else 0.0
	if _atlas and not _with_clips and Clips.ready():
		_prepare(crowd)
	for b in _batches.values():
		b.copies.clear()
	for site in sites.values():
		for room in site.rooms:
			if room.kind != "dining":
				continue
			for i in room.eat:
				var id: int = room.ids[i]
				var p: Dictionary = crowd._people[id]
				var remaining: float = room.eat[i]
				var table := PLATE
				if room.num == "SC Retail Dining":
					table.y += 0.01
				if remaining < 8.0:
					crowd.set_anim(id, "sit_talk")
					_put("empty_plate", p.xf.translated_local(table))
					continue
				if not p.has("food_dish"):
					# The initial room fill has no pickup event. Use a serving counter in this room.
					var places: Array = room.get("places", [])
					var serving := places.filter(func(place): return place.open)
					if serving.is_empty():
						serving = places
					var venue := "" if serving.is_empty() else str(serving[posmod(hash(id), serving.size())].key)
					p.food_dish = dish_for_counter(venue, id)
				var dish: String = p.food_dish
				if p.get("drink_for_dish", "") != dish:
					p.food_drink = Props.drink_for(dish)
					p.drink_for_dish = dish
				var drink: String = p.food_drink
				_put("meal_" + dish, p.xf.translated_local(table))
				var cup := DRINK + Vector3.UP * (table.y - PLATE.y)
				if p.anim != "sit_eat":
					_put(drink, p.xf.translated_local(cup))
					continue
				_prepare(crowd)
				# Remaining meal time counts down as the body's loop clock counts up. The sum changes
				# cycle only when the hand is resting, so a diner can switch utensils between gestures.
				var sip := floori((remaining + p.t) / Anim.LOOP) % 3 == 0
				var height := 1 if is_equal_approx(p.scale.y, 1.0) else (0 if p.scale.y < 1.0 else 2)
				p.row = Anim.BAKED.size() + height * 2 + int(sip)
				p.prop = 0
				var f := int((p.t + dt) * Crowd.FRAMES / Anim.LOOP) % Crowd.FRAMES
				var xf: Transform3D = _poses[p.row * Crowd.FRAMES + f]
				var body: Transform3D = p.xf
				xf.origin *= Vector3(p.scale.x, p.scale.y, p.scale.z)
				if sip:
					_put(drink, body * xf)
				else:
					_put(drink, body.translated_local(cup))
					_put("bite" if f >= 5 and f < 13 else "fork", body * xf)
	for w in walkers:
		if not w.has("food_tray") or not w.carry:
			continue
		var p: Dictionary = crowd._people[w.id]
		_prepare(crowd)
		p.prop = 0
		var phase: float = (p.phase + p.speed * dt * Anim.stride_rate(p.speed)) / TAU if p.stride else (p.t + dt) / Anim.LOOP
		var key := int(p.row) * Crowd.FRAMES + int(phase * Crowd.FRAMES) % Crowd.FRAMES
		if not _grips.has(key):
			var pose := Clips.new_pose()
			Clips.baked_pose(p.row, key % Crowd.FRAMES, Crowd.FRAMES, pose)
			var bones := Clips.skin_matrices(pose)
			_grips[key] = [bones[Anim.ELBOW_R] * HAND, bones[Anim.ELBOW_L] * Vector3(-HAND.x, HAND.y, HAND.z)]
		var hands: Array = _grips[key]
		var center: Vector3 = (hands[0] + hands[1]) * 0.5 if w.food_tray else hands[0] - Vector3.RIGHT * 0.095
		center = center * p.scale + Vector3(0, 0.018, -0.012)
		var prefix := "tray_" if w.food_tray else "meal_"
		_put(prefix + p.food_dish, p.xf.translated_local(center))
	for b in _batches.values():
		var mm: MultiMesh = b.mm
		var count: int = b.copies.size()
		if mm.instance_count < count:
			mm.instance_count = maxi(count, mm.instance_count * 2)
		mm.visible_instance_count = count
		for i in count:
			mm.set_instance_transform(i, b.copies[i])


static func dish_for_counter(venue: String, id: int) -> String:
	var counter := "market_%d" % posmod(id,4) if venue == "viking_marketplace" else venue
	var menu := Props.Signatures.items(counter)
	if not menu.is_empty():
		var foods := menu.filter(func(row): return row[4] not in ["drink","cup","coffee"])
		if not foods.is_empty(): return foods[posmod(id, foods.size())][2]
	match venue:
		"chick_fil_a": return ["chicken_sandwich", "nuggets"][id % 2]
		"starbucks": return ["croissant", "breakfast_sandwich"][id % 2]
		_: return Props.DISHES[id % Props.DISHES.size()]


func _put(kind: String, xf: Transform3D) -> void:
	if not _batches.has(kind):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Props.mesh(kind)
		if mm.mesh == null: return # Nearby counter pack is still loading.
		var node := MultiMeshInstance3D.new()
		node.name = kind
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_batches[kind] = {"mm": mm, "copies": []}
	_batches[kind].copies.append(xf)


## Append six dining loops to the indoor crowd's private material. Keep the original baked rows for
## all other animations. Rebuild once if the background motion-capture load replaces the base poses.
func _prepare(crowd: Crowd) -> void:
	var loaded := Clips.ready()
	if _atlas and loaded == _with_clips:
		return
	_with_clips = loaded
	_grips.clear()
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
