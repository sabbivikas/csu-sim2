extends Node3D
## A street gate leads to a separately culled, walkable venue at the landmark's
## actual x/z. The normal player, input, camera, economy and clock stay active.
const Bowl := preload("res://scripts/life/sports/bowl.gd")
const Office := preload("res://scripts/life/sports/box_office.gd")
const Kit := preload("res://scripts/life/sports/mesh.gd")
const Shelf := preload("res://scripts/life/commerce/catalog.gd")
const UI := preload("res://scripts/ui/common.gd")
var main: Node
var life: Node
var arena: Bowl
var nearby := ""
var admitted := ""
var event_id := ""
var section := ""
var in_section := false
var action := ""
var portal := ""
var message := ""
var message_until := 0
var _buttons := HBoxContainer.new()
var use := Button.new()
var notice := Label.new()
var score := Label.new()
var offices := {}
var office_near := ""
var handoff := {}
var scans := 0
var entry_attendants := {}
var _street := Node3D.new()
var _timer := 0.0
var _motion := 0.0
var _saved := {}
var _avatar_meshes := []
var _seated_peers := {}

func setup(m: Node, service: Node) -> void:
	main = m
	life = service
	add_child(_street)
	Shelf.load_catalog()
	for id: String in Bowl.CENTERS:
		_street_gate(id)
		var definitions: Dictionary = Shelf.catalog.venues[id].box_offices
		for key in definitions:
			var office := Office.new()
			_street.add_child(office)
			office.build(id,key,definitions[key],Color({"browns":"#a8492c","guardians":"#2b554c","rocket":"#722942"}[id]))
			offices[id] = office
	life.purchases.connect("seller_handoff",_seller_handoff)
	life.purchases.connect("gate_presented",_scan)
	UI.add_to_column(main,_buttons,5)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.add_child(use)
	use.tooltip_text = "Use venue interaction (U)"
	use.pressed.connect(_activate)
	use.custom_minimum_size.y = maxf(44,32*main._hud_scale)
	use.focus_mode = Control.FOCUS_NONE
	main._hud_layer.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.position.y += 98*main._hud_scale
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_theme_constant_override("outline_size",4)
	notice.hide()
	main._hud_layer.add_child(score)
	score.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score.add_theme_font_size_override("font_size",roundi(17*main._hud_scale))
	score.add_theme_constant_override("outline_size",5)
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score.hide()
	_buttons.hide()

func _door(id: String) -> Vector3:
	var p: Array = life.venue(id).entrance
	return Vector3(p[0],0,p[1])

func _street_gate(id: String) -> void:
	var n := Node3D.new()
	n.name = id
	_street.add_child(n)
	var gate := _door(id)
	var away: Vector3 = Bowl.CENTERS[id].direction_to(gate)
	n.position = gate
	n.rotation.y = atan2(away.x,away.z)
	var k := Kit.new()
	var trim := Color({"browns":"#b95430","guardians":"#345848","rocket":"#742f47"}[id])
	for x in [0.15,2.25]:
		k.box(Vector3(x,0.58,-1.2),Vector3(0.48,1.16,1.0),Bowl.STEEL)
		k.box(Vector3(x,1.19,-1.0),Vector3(0.31,0.08,0.40),trim)
		k.box(Vector3(x,2.0,-1.6),Vector3(0.16,4,0.16),Bowl.STEEL)
	k.box(Vector3(1.2,3.55,-1.58),Vector3(3.25,0.78,0.35),trim)
	Kit.finish(n,k.mesh(),1)
	Kit.sign_at(n,Vector3(1.2,3.05,-1.39),"Ticket help · "+str(Shelf.catalog.venues[id].box_offices.values()[0].location),0.14,1)
	Kit.sign_at(n,Vector3(1.2,3.55,-1.39),"Ticket gate",0.30,1)
	var attendant := Kit.finish(n,Bowl.Match.figure(Color("#487663"),"staff"),1)
	attendant.position = Vector3(-0.65,0,-0.60)
	attendant.rotation.y = PI
	attendant.hide()
	entry_attendants[id] = attendant
	for part: GeometryInstance3D in n.get_children():
		part.visibility_range_end = 65.0

func _process(dt: float) -> void:
	if not main: return
	_timer -= dt
	_motion += dt
	if arena and _motion >= 0.065:
		_motion = 0
		var ambient = main.features.get("ambient")
		arena.contest.sound_gain = ambient.volume if ambient else 0.0
		arena.update(Clock.unix())
	if _timer > 0: return
	var now := int(Clock.unix())
	for id: String in offices:
		var office: Office = offices[id]
		var gate_live: bool = not life.game_at(id,now).is_empty()
		entry_attendants[id].visible = not arena and gate_live
		var close_by := office.global_position.distance_squared_to(main.player.global_position) < 75*75 and not arena
		office.visible = close_by
		if office.crowd: office.crowd.set_process(close_by)
		if close_by:
			var customer := office.to_local(main.player.global_position)
			if office.lined_up and (customer.length() > 6.5 or (office.customer_leaving and (customer.x > 3.8 or customer.z >= Office.LINE.z-0.4))):
				office.reset_line()
			office.update_service(now,gate_live,maxf(0.15,dt))
		else:
			office.reset_line()
	_timer = 0.15
	if not admitted.is_empty():
		var offset := arena.to_local(main.player.global_position)
		# Travel, respawn and a fall past a rail must release the isolated camera
		# and collision world. Preserve a deliberate relocation across town.
		if Vector2(offset.x,offset.z).length() > 160:
			_leave(false)
			_update_prompt()
			return
		if offset.y < 1.8:
			_leave()
			_update_prompt()
			return
		_sync_seats()
		var g: Dictionary = life.game_at(admitted,int(Clock.unix()))
		if g.get("id","") != event_id or not life.has_ticket(admitted,event_id):
			_leave()
			_feedback("Gate closed • returned to the plaza")
	_update_prompt()

# Network avatars already use the campus layer. Add the existing bowl layer
# only for peers at our section's seats. Restore it when either player leaves.
func _seat_frame() -> Transform3D:
	var bay: Dictionary = arena.sections[section]
	return Transform3D(arena.global_basis * bay.facing, arena.to_global(bay.seat))

func _free_seat() -> Transform3D:
	var base := _seat_frame()
	var net = main.features.get("net")
	if net:
		for offset in [0,1,-1,2,-2,3,-3,4,-4]:
			var trial := base.translated_local(Vector3.RIGHT * float(offset) * Bowl.Seating.PITCH)
			if not net.peers.values().any(func(p): return p.seen and p.pos.distance_to(trial.origin)<0.44):
				return trial
	return base

func _sync_seats() -> void:
	var net = main.features.get("net")
	if not net: return
	var current := {}
	if arena and in_section:
		var base := _seat_frame().affine_inverse()
		for id in net.peers:
			var p: Dictionary = net.peers[id]
			var local: Vector3 = base * p.pos
			if p.node and absf(local.x)<2.6 and absf(local.y)<0.45 and absf(local.z)<0.45:
				current[id] = true
				if not _seated_peers.has(id):
					p.venue_seated = not arena.sections[section].standing
					for mesh: VisualInstance3D in p.node.find_children("*","VisualInstance3D",true,false):
						if mesh.layers & 1: mesh.layers |= Bowl.LAYER
	for id in _seated_peers:
		if current.has(id) or not net.peers.has(id): continue
		var p: Dictionary = net.peers[id]
		p.venue_seated = false
		if p.node:
			for mesh: VisualInstance3D in p.node.find_children("*","VisualInstance3D",true,false):
				mesh.layers &= ~Bowl.LAYER
	_seated_peers = current

func _nearest_gate() -> String:
	var at: Vector3 = main.player.global_position
	if absf(at.y)>2.0: return ""
	for id: String in Bowl.CENTERS:
		var office: Office = offices[id]
		if at.distance_to(office.to_global(Office.SCAN)) <= 2.5 or at.distance_to(_door(id)) <= 3.5: return id
	return ""

func _update_prompt() -> void:
	action = ""
	portal = ""
	nearby = _nearest_gate() if not arena else ""
	office_near = ""
	if not arena:
		for id: String in offices:
			var office: Office = offices[id]
			var at := office.to_local(main.player.global_position)
			if absf(at.y)<2.0 and absf(at.x)<2.0 and at.z>=-0.7 and at.z<=5.6:
				office_near = id
				break
	if arena:
		var local := arena.to_local(main.player.global_position)
		if in_section:
			action = "return" if main.player.sit_anim!="" or local.distance_to(arena.sections[section].seat+arena.sections[section].facing.z*2)>1.9 else "sit"
			use.text = "Back to concourse" if action=="return" else ("Watch here" if arena.sections[section].standing else "Take your seat")
			if main.player.sit_anim!="": use.text = "Back to concourse"
		else:
			for id: String in arena.sections:
				if local.distance_to(arena.sections[id].gate)<2.7:
					action = "section"
					portal = id
					use.text = "Show usher · "+arena.sections[id].label
					break
			if local.distance_to(arena.anchors.concessions)<=3:
				action = "food"
				use.text = "Concessions"
			elif local.distance_to(arena.anchors.exit)<2.6:
				action = "exit"
				use.text = "Street exit"
	elif nearby!="":
		action = "gate"
		use.text = "Scan ticket"
	elif office_near!="":
		var office: Office = offices[office_near]
		if not office.staffed:
			action = "hours"
			use.text = "Window hours"
		elif office.customer_leaving:
			use.text = ""
		elif not office.lined_up:
			action = "queue"
			use.text = "Join ticket line"
		elif office.ahead > 0:
			action = "wait"
			use.text = "In line · %d ahead" % office.ahead
		elif Shelf.near_office(office_near,office.office_id,main.player.global_position):
			action = "seller"
			use.text = "Talk to "+str(office.data.seller)
		else:
			action = "approach"
			use.text = "Step up to window 1"
	use.visible = action!=""
	_buttons.visible = use.visible
	score.visible = in_section and arena!=null
	if score.visible:
		score.text = arena.board.text
		score.reset_size()
		score.position = Vector2((get_viewport().get_visible_rect().size.x-score.size.x)/2,6*main._hud_scale)
	notice.visible = Time.get_ticks_msec()<message_until
	if notice.visible:
		notice.text = message
		notice.reset_size()
		notice.position.x = (get_viewport().get_visible_rect().size.x-notice.size.x)/2

func _open_seller() -> void:
	var office: Office = offices[office_near]
	var now := int(Clock.unix())
	var ids := []
	for game in life.calendar.upcoming(office_near,now):
		if Shelf.office_allows(office_near,office.office_id,office.data.channel,game.id,now):
			ids.append(game.id)
	if ids.is_empty():
		_feedback("No tickets available at this window")
		return
	var context := {"office_id":office.office_id, "event_ids":ids}
	for key in ["location","greeting","channel","seller"]:
		context[key] = office.data[key]
	life.purchases.open_seller(office_near,context)

func _seller_handoff(id: String, eid: String, item: String, order_id: String) -> void:
	if not offices.has(id) or not life.has_ticket(id,eid): return
	var office: Office = offices[id]
	if not Shelf.near_office(id,office.office_id,main.player.global_position): return
	office.hand_time = 2.4
	# Keep the returning queue out of the buyer’s path until they clear the window.
	office.customer_leaving = true
	handoff = {"venue":id, "event_id":eid, "section":item, "order":order_id}
	_feedback("Ticket delivered to your wallet · present it at the scanner")

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_U and not main.player.frozen:
		_update_prompt()
		if action!="":
			get_viewport().set_input_as_handled()
			_activate()

func _activate() -> void:
	if main.player.frozen: return
	_update_prompt()
	match action:
		"gate": _enter_gate()
		"queue":
			offices[office_near].join()
			_feedback("The agent will call the next guest")
		"wait", "approach": _feedback(use.text)
		"hours": _feedback(offices[office_near].data.hours)
		"seller": _open_seller()
		"food": life.open_concessions(admitted)
		"exit": _leave()
		"section":
			if portal!=section or not life.has_ticket(admitted,event_id):
				_feedback("Your ticket is for "+arena.sections[section].label)
				return
			in_section = true
			var bay: Dictionary = arena.sections[section]
			_place(arena.to_global(bay.seat+bay.facing.z*1.6),arena.rotation.y+bay.facing.get_euler().y)
			main.player.pitch = -atan2(bay.seat.y,Vector2(bay.seat.x,bay.seat.z).length())
			_feedback("Your section • "+arena.sections[section].label)
		"sit":
			if arena.sections[section].standing:
				_feedback("Standing-room view")
			else:
				var chair := _free_seat()
				main.player.seat(chair)
			if main.features.has("story"): main.features.story.check_in(event_id)
		"return":
			in_section = false
			_place(arena.to_global(arena.sections[section].gate+Vector3.BACK),arena.rotation.y)
	_update_prompt()

func _enter_gate() -> void:
	var id := _nearest_gate()
	if id=="" or arena: return
	var now := int(Clock.unix())
	var g: Dictionary = life.game_at(id,now)
	if g.is_empty():
		_feedback("Gates closed • no home event admitting now")
		return
	if not life.has_ticket(id,g.id):
		var office: Office = offices[id]
		var meters := roundi(office.global_position.distance_to(main.player.global_position))
		_feedback("Welcome! A ticket for this game is required · %s (%d m) or Phone" % [office.data.label,meters])
		return
	life.purchases.open_gate_wallet(id,g.id,"Gate attendant")

func _scan(id: String, eid: String) -> void:
	if not life.purchases.screening or not life.purchases.screening.consume(id, eid): return
	if arena or _nearest_gate() != id:
		_feedback("Please show this pass at the matching stadium gate.")
		return
	var now := int(Clock.unix())
	var g: Dictionary = life.game_at(id,now)
	if g.get("id","") != eid or not life.has_ticket(id,eid):
		_feedback("Please bring a ticket for the home game admitting now.")
		return
	section = life.purchases.ticket_section(id,g.id)
	var rows := Shelf.rows(id,g.id,true,now)
	if section=="": return
	admitted = id
	event_id = g.id
	_saved = {"mask":main.player.collision_mask,"arm":main.player.arm.collision_mask,
		"cam":main.player.cam.cull_mask,"indoor":main.player.indoor,"street":main.player.global_position,"yaw":main.player.yaw,"pitch":main.player.pitch}
	arena = Bowl.new()
	add_child(arena)
	var phone: bool = main.has_method("_is_phone") and (main._is_phone() or main._args.has("phone"))
	arena.build(id,g,life.venue(id).name,rows,section,phone)
	var usher_poses := []
	for bay: Dictionary in arena.sections.values():
		usher_poses.append(Transform3D(Basis(Vector3.UP,PI),bay.gate+Vector3(0.82,0,0.36)))
	Kit.instances(arena,"SectionUshers",Bowl.Match.figure(Color("#487663"),"staff"),usher_poses,Bowl.LAYER)
	scans += 1
	if not arena.sections.has(section):
		_leave()
		_feedback("Section unavailable for this event")
		return
	var ambient = main.features.get("ambient")
	arena.contest.sound_gain = ambient.volume if ambient else 0.0
	arena.update(Clock.unix())
	main.player.indoor = true
	main.player.collision_mask = Bowl.LAYER
	main.player.arm.collision_mask = Bowl.LAYER
	main.player.cam.cull_mask = Bowl.LAYER
	for mesh: VisualInstance3D in main.player.find_children("*","VisualInstance3D",true,false):
		if mesh.layers & 1:
			mesh.layers |= Bowl.LAYER
			_avatar_meshes.append(mesh)
	_place(arena.to_global(arena.anchors.concourse),arena.rotation.y+1.97)
	_feedback("Scan accepted · bag check complete · show the usher your "+arena.sections[section].label+" ticket")

func _place(pos: Vector3, yaw: float) -> void:
	main.player.stand()
	main.player.global_position = pos+Vector3.UP*0.06
	main.player.velocity = Vector3.ZERO
	main.player.speed = 0
	main.player.heading = yaw
	main.player.yaw = yaw
	main.player.reset_physics_interpolation()

func _leave(restore_position := true) -> void:
	if not arena: return
	in_section = false
	_sync_seats()
	main.player.collision_mask = _saved.mask
	main.player.arm.collision_mask = _saved.arm
	main.player.cam.cull_mask = _saved.cam
	main.player.indoor = _saved.indoor
	for mesh in _avatar_meshes:
		if is_instance_valid(mesh): mesh.layers &= ~Bowl.LAYER
	_avatar_meshes.clear()
	if restore_position:
		_place(_saved.street,_saved.yaw)
		main.player.pitch = _saved.pitch
	arena.hide()
	arena.queue_free()
	arena = null
	admitted = ""
	event_id = ""
	section = ""

func _feedback(value: String) -> void:
	message = value
	message_until = Time.get_ticks_msec()+3400

static func _xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func stats() -> Dictionary:
	var room := "street"
	var targets := {}
	if arena:
		var local := arena.to_local(main.player.global_position)
		room = "section" if in_section else "concourse"
		if in_section and main.player.sit_anim!="": room="seat"
		if not in_section and local.x>12.9 and local.z>arena.front+21.8: room="restroom"
		for key in arena.anchors:
			targets[key] = _xyz(arena.to_global(arena.anchors[key]))
		for key in ["seat","gate"]:
			targets[key] = _xyz(arena.to_global(arena.sections[section][key]))
	var id := admitted if arena else (office_near if office_near != "" else nearby)
	if not arena and id == "":
		# Keep targets across the short walk between the two service points.
		for venue_id: String in offices:
			if offices[venue_id].global_position.distance_to(main.player.global_position) < 90:
				id = venue_id
				break
	if not arena and id != "":
		var office: Office = offices[id]
		targets.merge({"window":_xyz(office.to_global(Office.WINDOW)),"step_back":_xyz(office.to_global(Office.STEP_BACK)),"window_exit":_xyz(office.to_global(Office.WINDOW_EXIT)),"queue":_xyz(office.to_global(Office.LINE)),
			"scanner":_xyz(office.to_global(Office.SCAN))})

	var current_game: Dictionary = life.game_at(id,int(Clock.unix())) if id!="" else {}
	var current_event := str(current_game.get("id",""))
	var checkout: Dictionary = life.purchases.stats() if life.purchases and life.purchases.has_method("stats") else {}
	return {"venue":id,"room":room,"admitted":arena!=null,"team":current_game.get("team",""),
		"has_ticket":current_event!="" and life.has_ticket(id,current_event),
		"checkout":checkout.get("room",""),"pending_purchase":checkout.get("pending",false),
		"event_id":current_event,"section":section,"action":action,"message":message,
		"scoreboard":arena.board.text if arena else "","phase":arena.contest.period if arena else "",
		"players":arena.contest.athlete_count() if arena else 0,"fans":arena.crowd_count if arena else 0,
		"cheering":arena.contest.reacting if arena else false,"play":arena.contest.activity if arena else "",
		"positions":targets,"ticket_window":office_near!="","office":office_near,"handoff":handoff,"scans":scans,"queue_ahead":offices[office_near].ahead if office_near!="" else 0,"service_available":action=="food"}
