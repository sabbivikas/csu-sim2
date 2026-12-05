extends Node3D
## The service point is the clear floor in front of the counter. The queue and
## scanner share its orientation, so each world target stays on the plaza.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Hours := preload("res://scripts/life/sports/box_office_hours.gd")
const SCAN := Vector3(5.2,0,0.4)
const WINDOW := Vector3(-1.2,0,0.65)
const STEP_BACK := Vector3(-1.4,0,1.6)
const WINDOW_EXIT := Vector3(3.1,0,1.35)
const LINE := Vector3(0,0,3.9)
const NAVY := Color("#233141")
const ALUMINUM := Color("#adb7bb")
const INK := Color("#15202b")
const FAN_COUNT := 2
var data: Dictionary
var office_id: String
var venue: String
var crowd: Crowd
var actors := {}
var fan_positions := [Vector3(0,0,0.35), Vector3(0,0,1.75)]
var status: Label3D
var shutter: MeshInstance3D
var hand: MeshInstance3D
var lined_up := false
var customer_leaving := false
var ahead := 0
var elapsed := 0.0
var hand_time := 0.0
var staffed := false

# crowd_mm consumes world transforms. Give it identity even though its
# lifetime and visibility follow the ticket office.
func _actor(role: int, present: bool, at: Vector3, yaw: float, anim: String, speed := 0.0) -> void:
	if not present:
		if actors.has(role):
			crowd.remove(actors[role])
			actors.erase(role)
		return
	if not crowd:
		crowd = Crowd.new()
		crowd.top_level = true
		crowd.view_distance = 65.0
		add_child(crowd)
		crowd.global_transform = Transform3D.IDENTITY
	var pose := global_transform * Transform3D(Basis(Vector3.UP,yaw),at)
	if not actors.has(role):
		var look := Crowd.wardrobe_look(int(venue.hash()%100000)+role*53)
		if role < 2:
			look.top = "shirt"
			look.topColor = 0x27406b if role == 0 else 0x006747
			look.lanyard = "yes"
			look.bag = "none"
			look.wcoat = "none"
		actors[role] = crowd.add(look,pose,anim,speed)
	else:
		crowd.set_xform(actors[role],pose)
		crowd.set_anim(actors[role],anim)
		crowd.set_speed(actors[role],speed)

func build(id: String, key: String, office: Dictionary, trim: Color) -> void:
	venue = id
	office_id = key
	data = office
	var p: Array = data.point
	position = Vector3(p[0],p[1],p[2])
	rotation.y = data.yaw
	var k := Kit.new()
	# Back wall, two distinct panes, open speaking aperture and transaction shelf.
	k.box(Vector3(0,1.22,-2.3),Vector3(4.9,2.44,0.16),NAVY)
	for x in [-2.4,0.86,2.4]:
		k.box(Vector3(x,1.35,-1.40),Vector3(0.12,2.7,1.85),ALUMINUM)
	k.box(Vector3(0,0.47,-0.70),Vector3(4.9,0.94,0.25),trim)
	k.box(Vector3(0,1.00,-0.77),Vector3(5.0,0.12,1.0),ALUMINUM)
	k.box(Vector3(1.64,1.77,-0.70),Vector3(1.39,1.29,0.08),Color("#394c5a"))
	k.box(Vector3(0,2.66,-1.38),Vector3(5.35,0.55,2.45),trim)
	k.box(Vector3(0,2.34,-1.28),Vector3(4.68,0.07,1.80),Color("#ffe9bd"))
	# Terminal faces the customer at an angle. Two rails leave a clear route
	# across the front to the scanner.
	k.box(Vector3(0.55,1.16,-0.54),Vector3(0.38,0.12,0.32),INK,Basis(Vector3.RIGHT,-0.25))
	for x in [-0.92,0.92]:
		var posts := [2.55,4.45]
		for z in posts:
			k.box(Vector3(x,0.05,z),Vector3(0.36,0.1,0.36),NAVY)
			k.box(Vector3(x,0.49,z),Vector3(0.065,0.95,0.065),ALUMINUM)
		k.beam(Vector3(x,0.87,posts[0]),Vector3(x,0.87,4.45),0.045,0.08,trim)
	k.box(WINDOW_EXIT+Vector3(0,0.025,0),Vector3(1.15,0.03,0.12),ALUMINUM)
	for x in [SCAN.x-1.0,SCAN.x+1.0]:
		k.box(Vector3(x,0.54,-0.6),Vector3(0.43,1.08,1.1),NAVY)
		k.box(Vector3(x,1.14,-0.46),Vector3(0.32,0.08,0.45),Color("#70ceae"))
		k.box(Vector3(x,1.53,-1.25),Vector3(0.13,3.06,0.14),ALUMINUM)
	k.box(Vector3(SCAN.x,2.92,-1.22),Vector3(2.85,0.50,0.3),trim)
	Kit.finish(self,k.mesh(),1)
	var body := StaticBody3D.new()
	add_child(body)
	for fixture in [[Vector3(0,1.2,-1.5),Vector3(4.9,2.4,1.6)],
			[SCAN+Vector3(-1,0.55,-1),Vector3(0.43,1.1,1.1)],
			[SCAN+Vector3(1,0.55,-1),Vector3(0.43,1.1,1.1)]]:
		var shape := BoxShape3D.new()
		shape.size = fixture[1]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = fixture[0]
		body.add_child(collider)
	Kit.sign_at(self,Vector3(0,2.67,-0.12),office.label,0.26,1)
	Kit.sign_at(self,Vector3(1.62,1.83,-0.64),"HOURS\n"+str(office.hours),0.09,1)
	Kit.sign_at(self,Vector3(1.62,1.18,-0.64),"Ticket scan →",0.14,1)
	Kit.sign_at(self,Vector3(SCAN.x,2.92,-1.05),"Ticket scan",0.25,1)
	status = Kit.sign_at(self,Vector3(-0.64,0.61,-0.55),"",0.19,1)
	var blind := Kit.new()
	blind.box(Vector3(-0.74,1.73,-0.70),Vector3(3.14,1.33,0.08),ALUMINUM)
	shutter = Kit.finish(self,blind.mesh(),1)
	var device := Kit.new()
	device.box(Vector3.ZERO,Vector3(0.18,0.26,0.04),INK)
	device.box(Vector3(0,0,0.023),Vector3(0.14,0.2,0.008),Color("#9ae0ce"))
	hand = Kit.finish(self,device.mesh(),1)
	hand.hide()
	for part in get_children():
		if part is GeometryInstance3D: part.visibility_range_end = 75.0
	update_service(0,false,0.0)

func join() -> void:
	lined_up = true
	ahead = FAN_COUNT
	elapsed = 0.0

func reset_line() -> void:
	customer_leaving = false
	lined_up = false
	ahead = 0
	elapsed = 0.0

func update_service(now: int, gate_open: bool, dt: float) -> void:
	staffed = Hours.on_duty(data,now)
	if not staffed:
		reset_line()
	if lined_up and ahead > 0:
		elapsed += dt
		if elapsed >= 1.25:
			elapsed = 0
			ahead -= 1
	_actor(0,staffed,Vector3(-0.35,0,-1.28),PI,"phone" if hand_time>0 else "talk")
	_actor(1,gate_open,SCAN+Vector3(1.40,0,-0.2),PI*0.57,"phone")
	for i in FAN_COUNT:
		var old: Vector3 = fan_positions[i]
		var served := lined_up and i < FAN_COUNT-ahead
		var slot := i-(FAN_COUNT-ahead if lined_up else 0)
		var target := Vector3(2.9,0,0.12) if served else Vector3(0,0,0.35+1.4*slot)
		var pos := old.move_toward(target,dt*1.75)
		fan_positions[i] = pos
		var moving := old.distance_squared_to(pos)>0.001
		var yaw := atan2(old.x-pos.x,old.z-pos.z) if moving else 0.0
		_actor(2+i,staffed and (not served or moving),pos,yaw,"walk" if moving else "queue_idle",1.75 if moving else 0.0)
	shutter.visible = not staffed
	status.text = "WINDOW 1  •  OPEN" if staffed else "WINDOW CLOSED"
	if lined_up and ahead == 0: status.text = "NEXT GUEST"
	hand_time = maxf(0.0,hand_time-dt)
	hand.visible = hand_time > 0 and staffed
	if hand.visible:
		hand.position = Vector3(-0.22,1.32,-0.64+sin((1.0-hand_time/2.4)*PI)*0.4)
