extends Node3D
## A guest at an existing restaurant table. Seat positions come from the baked room's local frame.
const Person = preload("res://scripts/people/person.gd")
const Look = preload("res://scripts/people/look.gd")
const Props = preload("res://scripts/food/props.gd")
var diner := Person.new()
var serving := MeshInstance3D.new()
var plate := MeshInstance3D.new()
var cup := MeshInstance3D.new()
var held := MeshInstance3D.new()
var serving_kind: String
var drink_kind := "cup"
var elapsed := 0.0
var last_phase := -1
var item: String

static func at_counter(parent: Node3D, venue: String, rows: Array) -> Node3D:
	if rows.is_empty() or not parent.has_node("Frame"): return null
	var frame: Node3D = parent.get_node("Frame")
	var zones: Array = parent.get_meta("zones",[])
	if zones.is_empty(): return null
	var left := INF
	var right := -INF
	for p in zones[0].poly:
		var local := frame.to_local(Vector3(p.x,0,p.y))
		left = minf(left,local.x)
		right = maxf(right,local.x)
	# Each coordinate is a chair or booth from the restaurant baker. +Z is inward.
	var seat: Vector3
	var facing: Vector3
	match venue:
		"Subway":
			seat = Vector3(left+0.75,0,4.25)
			facing = Vector3.FORWARD
		"Bombay Chaat":
			seat = Vector3(right-0.75,0,2.85)
			facing = Vector3.FORWARD
		"YumVillage":
			seat = Vector3(1.3,0,4.47)
			facing = Vector3.FORWARD
		"Sittoo's Lebanese Grill":
			seat = Vector3(1.15,0,1.75)
			facing = Vector3.LEFT
		"Café Ah-Roma", "Dunkin'", "Rascal House Pizza":
			# The last round table in the generic seating layout is clear of the door.
			var table_count := maxi(1, int((right - left - 1.6) / 2.4))
			var table_x := right - 1.4 if table_count > 1 else 0.0
			if absf(table_x - (left + 1.4)) < 0.9: table_x += 1.0
			seat = Vector3(table_x + 0.75, 0, 3.15 if venue == "Café Ah-Roma" else 1.75)
			facing = Vector3.LEFT
		"Yours Truly":
			seat = Vector3(right-0.8,0,1.4)
			facing = Vector3.BACK
		_:
			return null
	var guest := new()
	frame.add_child(guest)
	guest.position = seat
	guest.basis = Basis.looking_at(facing)
	guest.diner.look = Look.random_look(venue.hash())
	guest.diner.indoor = true
	for row in rows:
		if Props.Signatures.category(row[2]) in ["drink", "cup", "coffee"]: continue
		guest.item = row[2]
		break
	if venue == "Rascal House Pizza":
		for row in rows:
			if str(row[0]).to_lower().contains("pizza slice"):
				guest.item = row[2]
				break
	if guest.item.is_empty(): guest.item = rows[0][2]
	guest.elapsed = posmod(venue.hash(),12)
	guest.serving_kind = Props.Signatures.category(guest.item)
	guest.diner.set_meta("food_in_hand", true)
	guest.add_child(guest.diner)
	guest.add_child(guest.held)
	guest.add_child(guest.plate)
	guest.add_child(guest.serving)
	guest.add_child(guest.cup)
	guest.cup.mesh = Props.mesh("cup")
	for row in rows:
		if Props.Signatures.category(row[2]) in ["drink", "cup", "coffee"]:
			guest.drink_kind = Props.Signatures.category(row[2])
			guest.cup.mesh = Props.mesh(row[2])
			break
	guest.cup.position = Vector3(0.18, 0.76, -0.52)
	guest.plate.mesh = Props.mesh("empty_plate")
	guest.plate.position = Vector3(0,0.76,-0.56)
	guest.serving.position = guest.plate.position + Vector3.UP*0.012
	guest.serving.mesh = Props.mesh(guest.item)
	return guest

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed = fmod(elapsed+delta,75.0)
	var phase := 0 if elapsed < 52 else (1 if elapsed < 58 else (2 if elapsed < 66 else 3))
	if phase != last_phase:
		last_phase = phase
		diner.visible = phase < 2
		serving.visible = phase == 0
		plate.visible = phase < 3 and (phase > 0 or not Props.Signatures.signature(item))
	if phase == 0:
		var gesture := fmod(elapsed, 5.0)
		var sipping := floori(elapsed / 5.0) % 3 == 0
		var lifting := gesture < 1.75
		var handheld := serving_kind in ["burger", "sandwich", "pastry"] or item == "a_pepperoni_slice"
		cup.visible = not (sipping and lifting)
		serving.visible = not (lifting and handheld and not sipping)
		held.visible = lifting
		diner.play("sit_drink" if sipping else "sit_eat")
		if lifting:
			var kind := drink_kind if sipping else (serving_kind if handheld else "bite")
			held.mesh = cup.mesh if sipping else (serving.mesh if handheld else Props.mesh("bite"))
			diner.follow_food(held, kind, 1.75 - gesture)
	else:
		held.hide()
		cup.visible = phase < 3
		if phase == 1: diner.play("sit_talk")
