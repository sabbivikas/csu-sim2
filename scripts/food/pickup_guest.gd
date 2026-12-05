extends "res://scripts/food/diners.gd".Guest
## A customer beside a takeaway counter. Walk the short clear frontage with the chosen order.
const Look = preload("res://scripts/people/look.gd")
const Props = preload("res://scripts/food/props.gd")
var held := MeshInstance3D.new()
var menu: Array
var order := 0
var held_order := -1
var last_tasting := false
var elapsed := 0.0
var start: Vector3

static func make(counter: Node3D, venue: String, rows: Array) -> Node3D:
	if rows.is_empty(): return null
	var guest := new()
	guest.menu = rows
	guest.order = posmod(venue.hash(), rows.size())
	guest.elapsed = float(posmod(venue.hash(), 14))
	guest.start = Vector3(-0.92, 0.1 - counter.global_position.y, 0.72)
	guest.person.look = Look.random_look(venue.hash())
	guest.person.indoor = venue == "Pizza Hut"
	guest.person.set_meta("food_in_hand", true)
	counter.add_child(guest)
	guest.add_child(guest.held)
	guest._advance(0)
	return guest

func _advance(dt: float) -> void:
	elapsed += dt
	if elapsed >= 40.0:
		elapsed = fmod(elapsed, 40.0)
		order = (order + 1) % menu.size()
	var collecting := elapsed < 3.0
	var leaving := elapsed > 12.0
	person.visible = elapsed < 14.0
	held.visible = person.visible and not collecting
	if not person.visible: return
	var category: String = menu[order][4] if menu[order].size() > 4 else menu[order][2]
	var drink := category in ["drink", "cup", "coffee"]
	var tasting := not collecting and elapsed > 7.0 and elapsed < 8.75 and (drink or category in ["sandwich","pastry","burger"])
	person.position = start + Vector3.LEFT * clampf(elapsed - 12.0, 0.0, 2.0) * 0.8
	person.rotation.y = lerp_angle(0.0, PI * 0.5, smoothstep(11.5,12.3,elapsed))
	person.set_speed(0.8 if leaving else 0.0)
	if collecting: person.play("idle")
	elif leaving: person.play("carry_tray_walk")
	elif tasting: person.play("drink" if drink else "eat")
	else: person.play("carry_tray")
	if held.visible:
		var new_order := order != held_order
		if new_order:
			held.mesh = Props.mesh(menu[order][2])
			held_order = order
		# Once bound, the hand attachment follows the skeleton_updated signal.
		if new_order or tasting or last_tasting:
			person.follow_food(held, category, 8.75 - elapsed if tasting else 0.0)
	last_tasting = tasting
