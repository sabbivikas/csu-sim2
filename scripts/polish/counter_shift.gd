extends Node3D
## polish: a fictional shift attached to a streamed food display. All positions are
## local to the guest-facing counter. Checkout and payment remain owned by Food.
const Guest := preload("res://scripts/food/diners.gd").Guest
const Look := preload("res://scripts/people/look.gd")
const Props := preload("res://scripts/food/props.gd")
const Availability := preload("res://scripts/food/availability.gd")

var cashier: Worker
var prep: Worker
var serving := true
var order_time := -1.0
var tray: MeshInstance3D
const Rig := preload("res://scripts/people/rig.gd")
var clean_anchor := Vector3.ZERO
var drink_anchor := Vector3.ZERO
var has_room_stations := false
var departure := 0.0
var cup: MeshInstance3D

static func nearby(counter: Node3D, venue: String, distance: float, floor_offset: float, room: Node3D = null) -> void:
	var shift = counter.get_node_or_null("Shift")
	if distance > 14 or not counter.is_visible_in_tree():
		if shift:
			shift.hide()
		return
	var open: bool = counter.get_meta("serving_period") != "closed"
	var now := int(Clock.unix())
	if not open and not Availability.open_at(venue, now - 180):
		if shift:
			shift.queue_free()
		return
	if not shift:
		shift = new()
		shift.name = "Shift"
		counter.add_child(shift)
		shift.position.y = floor_offset
		shift.cashier = shift.worker(venue, false)
		shift.prep = shift.worker(venue, true)
		shift.clean_anchor = shift.cashier.position + Vector3.LEFT * 0.55
		shift.drink_anchor = shift.prep.position + Vector3.RIGHT * 0.45
		shift.tray = MeshInstance3D.new()
		shift.tray.position = Vector3(0.52, -floor_offset + 0.035, 0.0)
		shift.add_child(shift.tray)
		shift.cup = MeshInstance3D.new()
		shift.cup.mesh = Props.mesh("cup")
		shift.add_child(shift.cup)
		shift.cup.position = shift.drink_anchor + Vector3(0,0.92,0.31)
	if not shift.has_room_stations and room and room.has_meta("polish_staff"):
		shift.bind_stations(room)
		shift.cup.position = shift.drink_anchor + Vector3(0,0.92,0.31)
	shift.serving = open
	shift.departure = 0.0 if open or Availability.open_at(venue, now - 150) else 1.0
	shift.show()

func bind_stations(room: Node3D) -> void:
	var frame: Node3D = room.get_node("Frame")
	var stations: Dictionary = room.get_meta("polish_staff")
	for key in ["cashier","prep"]:
		var worker_node := cashier if key == "cashier" else prep
		var pair: Array = stations[key]
		worker_node.position = to_local(frame.to_global(pair[0]))
		var face: Vector3 = global_basis.inverse() * frame.global_basis * pair[1]
		worker_node.rotation.y = atan2(-face.x, -face.z)
		worker_node.home = worker_node.position
	drink_anchor = to_local(frame.to_global(stations.drinks[0]))
	clean_anchor = to_local(frame.to_global(stations.clean[0]))
	has_room_stations = true

func worker(venue: String, kitchen: bool) -> Worker:
	var w := Worker.new()
	w.name = "Kitchen" if kitchen else "Register"
	w.kitchen = kitchen
	w.person.look = Look.random_look(hash(venue + w.name))
	w.person.look.merge({"bag":"none","lanyard":"no","scarf":"no","neckwear":"none",
		"top":"polo","topColor":0xddd3c2 if kitchen else 0x425854,"pants":0x292b2c,
		"hat":"cap","hatColor":0x383c3c,"pattern":0,"textile":"plain","indoorCoat":false},true)
	w.person.indoor = true
	var game := get_tree().current_scene
	if game and game.has_method("_is_phone") and game._is_phone():
		w.person.lod_distance = 4.5
	w.position = Vector3(-0.9 if kitchen else 0.52, 0, -0.65)
	w.rotation.y = PI
	w.home = w.position
	add_child(w)
	return w

func prepare(dish: String) -> void:
	if not serving: return
	order_time = 0.0
	tray.mesh = Props.mesh(dish)
	tray.hide()

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if order_time >= 0:
		order_time += dt
		tray.visible = order_time >= 1.2 and order_time < 3.3
		var start := prep.home + prep.basis * Vector3(0,0.94,-0.43)
		var finish := cashier.home + cashier.basis * Vector3(0,0.99,-0.48)
		tray.position = start.lerp(finish, smoothstep(1.55,2.75,order_time))
		if order_time >= 3.6:
			order_time = -1.0

class Worker extends Guest:
	var kitchen := false
	var elapsed := 0.0
	var apron: MeshInstance3D
	var home := Vector3.ZERO
	var task := "register"
	var work_tool: MeshInstance3D
	var wipe_mesh := BoxMesh.new()
	var turner := BoxMesh.new()

	func _ready() -> void:
		super()
		# A plain fabric bib and skirt in the person's local frame.
		apron = MeshInstance3D.new()
		var cloth := BoxMesh.new()
		cloth.size = Vector3(0.37,0.69,0.035)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#334745")
		material.roughness = 1.0
		cloth.material = material
		apron.mesh = cloth
		apron.position = Vector3(0,1.07,-0.161)
		apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		person.add_child(apron)
		var grip := BoneAttachment3D.new()
		person.skeleton.add_child(grip)
		grip.bone_name = "mixamorig_RightHand"
		work_tool = MeshInstance3D.new()
		grip.add_child(work_tool)
		wipe_mesh.size = Vector3(0.15,0.014,0.13)
		turner.size = Vector3(0.07,0.012,0.22)
		work_tool.position.z = -0.08
		work_tool.hide()

	func _advance(dt: float) -> void:
		elapsed += dt
		var shift = get_parent()
		var phase := fmod(elapsed, 16.0)
		var target := home
		if not shift.serving:
			task = "wipe"
			if shift.departure > 0:
				target += basis * Vector3(0,0,1.3)
		elif kitchen:
			task = "plate" if shift.order_time >= 1.2 or phase >= 11 else "cook"
		else:
			task = "register"
			if shift.order_time >= 2.1:
				task = "handover"
			elif shift.order_time < 0 and phase > 8:
				task = "pour" if phase < 12 else "wipe"
				target = shift.drink_anchor if task == "pour" else shift.clean_anchor
		var local_direction := basis.inverse() * (target - position)
		var moving := local_direction.length_squared() > 0.0016
		position = position.move_toward(target, dt * 0.85)
		person.set_speed(0.85 if moving else 0.0)
		if moving:
			person.rotation.y = lerp_angle(person.rotation.y, atan2(-local_direction.x, -local_direction.z), minf(dt * 8,1))
			person.play("walk")
		else:
			person.rotation.y = lerp_angle(person.rotation.y, 0, minf(dt * 6,1))
			person.play("talk" if task == "register" else "carry_tray")
		work_tool.visible = not moving and task in ["cook","wipe"] and person._far_id == 0
		work_tool.mesh = wipe_mesh if task == "wipe" else turner

	func _process(dt: float) -> void:
		super(dt)
		if _pending_time > 0: return # polish: apply hand poses only when the base pose advances.
		if not is_visible_in_tree() or person._far_id != 0 or person.speed > 0 or task == "register": return
		# Layer short work gestures on the shared Mixamo standing/holding pose.
		var angle := sin(elapsed * 4)
		var arm := Vector3(0.76,0.0,0.05)
		var elbow := 0.4
		match task:
			"cook": arm.x += 0.17 * angle; arm.z += 0.15 * cos(elapsed * 4)
			"wipe": arm.z += 0.33 * angle
			"pour": arm.z = 0.36; elbow = 0.7 + 0.22 * angle
			"handover": arm.x = 1.1; elbow = 0.13
			"plate": elbow += 0.29 * angle
		var rig: Skeleton3D = person.skeleton
		rig.set_bone_pose_rotation(Rig.R_ARM, Quaternion.from_euler(arm))
		rig.set_bone_pose_rotation(Rig.R_FOREARM, Quaternion(Vector3.RIGHT, elbow))
