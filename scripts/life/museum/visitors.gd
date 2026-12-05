extends Node3D
## Paths are evaluated from Cleveland game time. At the case, the visitor turns
## toward the exhibit and lingers before crossing to the next display.
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Rooms := preload("res://scripts/life/museum/rooms.gd")
var batch: Crowd
var visitors: Array[Dictionary] = []
var reading := 0
var moving := 0
var elapsed := 0.0
var origin: Vector3

func setup(room_origin: Vector3) -> void:
	origin = room_origin
	batch = Crowd.new()
	batch.indoor = true
	batch.pose_interval = 1.0/30.0
	add_child(batch)
	var weekend: bool = Clock.local_dict().weekday in [0,6]
	for floor_id in 7:
		var count := 3 if weekend else 2
		for lane in count:
			var seed_id := 7400 + floor_id*17+lane
			var id := batch.add(Crowd.wardrobe_look(seed_id),Transform3D(Basis.IDENTITY,origin),"idle",0)
			visitors.append({"id":id,"floor":floor_id,"lane":lane,"phase":seed_id*2.61})
	_update()

func _process(dt: float) -> void:
	elapsed += dt
	if elapsed >= 0.10:
		elapsed = 0
		_update()

func _update() -> void:
	reading = 0
	moving = 0
	var now := Clock.unix()
	for visitor in visitors:
		var t := fposmod(now+float(visitor.phase),40.0)
		var walking := (t>=10 and t<20) or t>=30
		var x := clampf((t-10)/10,0,1) if t<30 else (40-t)/10
		var yaw := (-PI/2 if t<20 else PI/2) if walking else 0.0
		var lane: int = visitor.lane
		var z := -4.2+lane*1.1
		var start_x := -6.4+lane*.7
		if visitor.floor==1 and lane==0:
			z = 17
			start_x = -6.0
		var p := Vector3(start_x+7.3*x,Rooms.STEP*int(visitor.floor),z)
		batch.set_xform(visitor.id,Transform3D(Basis(Vector3.UP,yaw),origin+p))
		batch.set_anim(visitor.id,"walk" if walking else "idle")
		batch.set_speed(visitor.id,.73 if walking else 0.0)
		if walking:
			moving+=1
		else:
			reading+=1
