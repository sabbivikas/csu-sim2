extends Node3D
## Positions are relative to the museum shell. The catalog exports the customer side of the desk.
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const OFFSET := Vector3(-1,120,-24)
const DESK := Vector3(-3.5,4.8,20.4)
const SCANNER := Vector3(0,4.8,12.2)
const SELLER := "Mara Ellis"
const BLUE := Color("#27465b")
const PAPER := Color("#fff4d7")
const AMBER := Color("#efae56")
var staff: Person
var pass_card: Node3D
var barrier: Node3D

func build(window: Array) -> void:
	var g := Geometry.new(self)
	var desk := DESK - Vector3(0,0,1.4)
	g.block(desk + Vector3(0,.48,0),Vector3(3.5,.96,.85),BLUE,true)
	g.block(desk + Vector3(0,1,0),Vector3(3.65,.09,1.02),PAPER,true)
	g.label("ADMISSIONS",desk + Vector3(0,.59,.433),.29,PAPER)
	g.label("TICKETS   /   VISITOR SERVICES",desk + Vector3(0,.28,.434),.10,AMBER)
	g.block(desk + Vector3(.97,1.16,.08),Vector3(.42,.23,.15),BLUE)
	g.block(desk + Vector3(-1.3,1.44,0),Vector3(.77,.8,.09),BLUE)
	g.label("TODAY\n%s–%s" % [_hour(window[0]),_hour(window[1])],desk+Vector3(-1.3,1.52,.05),.11,PAPER)
	g.label("CSU ID welcome",desk+Vector3(-1.3,1.22,.05),.076,AMBER)
	var gate := Vector3(0,SCANNER.y,10.65)
	for ends in [[-13,-1.2],[1.2,15]]:
		var span: float = ends[1]-ends[0]
		var mid := gate+Vector3((ends[0]+ends[1])*.5,0,0)
		g.collider(mid+Vector3.UP*2,Vector3(span,4,.18))
		g.block(mid+Vector3.UP*.56,Vector3(span,1.12,.13),BLUE)
		g.block(mid+Vector3.UP*1.15,Vector3(span,.06,.17),AMBER)
	g.block(gate+Vector3(1.33,.74,.39),Vector3(.32,1.48,.46),BLUE,true)
	g.block(gate+Vector3(1.33,1.50,.39),Vector3(.25,.04,.31),AMBER)
	g.label("SCAN",gate+Vector3(1.33,1.26,.63),.09,PAPER)
	g.finish()
	barrier = Node3D.new()
	add_child(barrier)
	barrier.position = gate
	var rail := Geometry.new(barrier)
	rail.block(Vector3(0,.93,0),Vector3(2.4,.14,.12),AMBER)
	rail.collider(Vector3(0,2,0),Vector3(2.4,4,.18))
	rail.finish()
	staff = Person.new()
	staff.indoor = true
	staff.look = Look.clean({"body":"f","hair":"bun","skin":0xa9764f,"top":"shirt","topColor":0x27406b,
		"bottom":"trousers","pants":0x1c1d21,"lanyard":"yes","bag":"none"})
	staff.position = desk + Vector3(0,0,-.70)
	staff.rotation.y = PI
	add_child(staff)
	pass_card = Node3D.new()
	add_child(pass_card)
	var card := Geometry.new(pass_card)
	card.block(Vector3.ZERO,Vector3(.24,.014,.14),PAPER)
	card.block(Vector3(-.075,.009,0),Vector3(.045,.007,.14),AMBER)
	card.finish()
	pass_card.hide()

func _hour(minute: int) -> String:
	return "%d %s" % [((minute / 60 + 11) % 12) + 1,"AM" if minute < 720 else "PM"]

func greet() -> void:
	staff.play_emote("wave")

func converse() -> void:
	staff.stop_emote()
	staff.play("talk")

func hand_over() -> void:
	staff.stop_emote()
	staff.play("point")
	pass_card.position = staff.position + Vector3(-.24,1.22,.29)
	pass_card.show()
	# Hold the ticket in view until the player has finished reading the receipt.

func release_ticket() -> void:
	if not pass_card.visible:
		return
	var handoff := create_tween()
	handoff.tween_property(pass_card,"position",DESK+Vector3(-.21,1.07,-.99),.6)
	handoff.tween_interval(3)
	handoff.tween_callback(pass_card.hide)
	handoff.tween_callback(staff.play.bind("idle"))

func open_gate() -> void:
	if is_instance_valid(barrier):
		barrier.queue_free()
