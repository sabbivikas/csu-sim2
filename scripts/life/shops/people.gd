extends RefCounted
## Each slot is a fictional person. Position comes from the shared civil clock, including on a late join.
const Lobby := preload("res://scripts/life/shops/lobby.gd")
const Props := preload("res://scripts/food/props.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
var batch: Node3D
var ids := {}
var place_settings := {}

func sync(parent: Node3D, key: String, frame: Transform3D, row: Dictionary, guests: int, now: float) -> void:
	if batch == null and guests > 0:
		batch = Crowd.new()
		batch.view_distance = 54
		batch.shadow_distance = 12
		parent.add_child(batch)
	var staff := 0
	if guests > 0 and row.kind in ["bank","office","dining","shop"]:
		staff = 2 if row.kind in ["bank","dining"] else 1
	var members: Array = ids.get(key, [])
	while members.size() > guests + staff:
		batch.remove(members.pop_back())
	for i in guests + staff:
		var pose := _pose(key, row.kind, i, staff, now)
		var xf := frame * Transform3D(Basis(Vector3.UP, pose.yaw),pose.p)
		if i >= members.size():
			var seed_value := int(key.hash()) % 100000 + 610000 + i
			members.append(batch.add(Crowd.wardrobe_look(seed_value),xf,pose.anim,pose.speed))
		elif pose.speed != 0.0 or not pose.get("fixed",false):
			batch.set_xform(members[i],xf)
			batch.set_anim(members[i],pose.anim)
			batch.set_speed(members[i],pose.speed)
	if members.is_empty():
		ids.erase(key)
	else:
		ids[key] = members
	if row.kind == "dining":
		_tables(parent,key,frame,mini(6,guests))
	if batch:
		batch.visible = not ids.is_empty()
		batch.set_process(batch.visible)

## Two mesh uploads per room. Each occupied seat gets the same simple ceramic plate and water cup as campus diners.
func _tables(parent: Node3D, key: String, frame: Transform3D, count: int) -> void:
	if count == 0 and not place_settings.has(key): return
	if not place_settings.has(key):
		var setting := []
		for item in ["plate","cup"]:
			var node := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Props.mesh(item)
			mm.instance_count = 6
			mm.visible_instance_count = 0
			node.multimesh = mm
			node.transform = frame
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)
			setting.append(node)
			for seat in 6:
				var p := Vector3(2.82,1.105,4.5+seat*1.3334) if key == "butcher" else Vector3(0.99 if seat%2==0 else 1.62,0.775,6.5+floori(seat/2.0)*1.6)
				if item == "cup": p.z += 0.23
				mm.set_instance_transform(seat,Transform3D(Basis.IDENTITY,p))
		place_settings[key] = setting
	for node in place_settings[key]:
		if node.multimesh.visible_instance_count != count:
			node.multimesh.visible_instance_count = count

static func still(p: Vector3, yaw: float, anim := "talk") -> Dictionary:
	return {"p":p,"yaw":yaw,"anim":anim,"speed":0.0,"fixed":true}

## Walk a lane, pause at the destination, return and wait before the next visit.
static func visit(a: Vector3, b: Vector3, t: float) -> Dictionary:
	var duration := a.distance_to(b) / 1.05
	var phase := fposmod(t,2*duration+12)
	var back := phase >= duration+8
	var seconds := phase-duration-8 if back else phase
	var direction := a.direction_to(b) * (-1.0 if back else 1.0)
	var walking := seconds < duration
	return {"p":(b if back else a) + direction*minf(seconds,duration)*1.05,
		"yaw":atan2(-direction.x,-direction.z),"anim":"walk" if walking else "queue_idle","speed":1.05 if walking else 0.0}

static func _pose(key: String, kind: String, i: int, staff: int, now: float) -> Dictionary:
	var slot := i-staff
	var t := now + (key.hash()%97) + i*7.3
	if kind == "dining":
		if i < staff:
			if key == "butcher":
				return visit(Vector3(4.1,0,4.8+i*5),Vector3(4.1,0,8.5+i*5),t)
			return still(Vector3(1.22,0,2.95),0) if i == 0 else visit(Vector3(5.4,0,4),Vector3(5.4,0,9),t)
		if slot < 6:
			if key == "butcher":
				return still(Vector3(2.15,0.31,4.5+slot*1.3334),-PI/2,"sit_eat")
			return still(Vector3(0.42 if slot%2==0 else 2.18,0,6.5+floori(slot/2.0)*1.6),-PI/2 if slot%2==0 else PI/2,"sit_eat")
		return visit(Vector3(-0.55+(slot-6)*1.05,0,1),Vector3(-0.55+(slot-6)*1.05,0,5.4),t)
	if kind in ["bank","office","shop"]:
		if i < staff:
			return still(Vector3(-1.55+i*3.1,0.09,11.0),0)
		# Keep the center aisle clear from the street door to the counter.
		if kind == "shop" and slot >= 4:
			return still(Vector3(-2.75,0.09,6.6),PI/2,"phone")
		var x: float = [-1.4,1.4,-2.65,2.65][slot%4]
		var phase := fposmod(t,32.0)
		if phase < 7.0:
			# The baked facade is solid. Enter and leave through the same cell transition as the player.
			var start := Vector3(x-3.0,-Lobby.FLOOR,-1.65)
			var end := Vector3(x,-Lobby.FLOOR,-1.65)
			var inward := phase >= 3.5
			var p := start.lerp(end,(phase-3.5)/3.5) if inward else end.lerp(start,phase/3.5)
			return {"p":p,"yaw":-PI/2 if inward else PI/2,"anim":"walk","speed":0.86}
		return visit(Vector3(x,0.09,4.25),Vector3(x,0.09,9.0),phase-7.0)
	if kind == "square":
		# Five pairs along the baked west promenade, clear of the rental hut and tent.
		var side := -0.55 if i % 2 == 0 else 0.55
		var along := 0.45 + floori(i / 2.0) * 2.5
		return visit(Vector3(side,0,along),Vector3(side,0,along+1.65),t)
	# The restaurant's own food counter, staff and dine-in seats stay under food/crowds.
	var lane := (i%3-1)*0.95
	var start := floori(i/3.0)*3.6
	return visit(Vector3(lane,0,start),Vector3(lane,0,start+3.2),t)
