extends Node3D
## The plaza kiosk and paid door share the venue catalog's real downtown anchor.
## Inside, the walkable room is stacked above that tile to leave the baked landmark intact.
const Hours := preload("res://scripts/life/museum/hours.gd")
const Rooms := preload("res://scripts/life/museum/rooms.gd")
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
const Visitors := preload("res://scripts/life/museum/visitors.gd")
const ID := "rockhall"
const INTERIOR_OFFSET := Vector3(-1,120,-24)
const REACH := 5.0

var hours := Hours.new()
var main: Node
var life: Node
var entrance: Vector3
var _return: Vector3
var _rooms: Rooms
var _visitors: Visitors
var _button: Button
var _kiosk: Node3D
var _elapsed := 0.0
var _level := -1
var _open := false
var _ticket := false
var _event := ""
var _action := ""
var _last := ""

func setup(game: Node, service: Node) -> void:
	main = game
	life = service
	var venue: Dictionary = life.venue(ID)
	var anchor: Array = venue.entrance
	entrance = Vector3(anchor[0],0,anchor[1])
	_return = entrance
	_kiosk = Node3D.new()
	add_child(_kiosk)
	_kiosk.position = entrance + Vector3(-1.55,0,1.1)
	_kiosk.rotation.y = PI/2
	var g := Geometry.new(_kiosk)
	g.block(Vector3(0,.13,0),Vector3(1.06,.26,.74),Rooms.SLATE,true)
	g.block(Vector3(0,.95,0),Vector3(.78,1.65,.49),Rooms.SLATE,true)
	g.block(Vector3(0,1.38,.26),Vector3(.65,.57,.06),Color("#41808a"))
	g.label("Museum\nTickets",Vector3(0,1.40,.30),.112,Rooms.LINEN)
	g.block(Vector3(0,1.84,-.04),Vector3(1.05,.10,.71),Rooms.STEEL)
	g.finish()
	_button = Button.new()
	main._hud_layer.add_child(_button)
	_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_button.offset_left = -122
	_button.offset_right = 122
	_button.offset_top = -145
	_button.offset_bottom = -93
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_activate)
	_button.hide()
	_tick()

func _process(dt: float) -> void:
	_elapsed += dt
	if _elapsed >= .18:
		_elapsed = 0
		_tick()

func _near_entry(p: Vector3) -> bool:
	return absf(p.y-entrance.y) < 2 and Vector2(p.x-entrance.x,p.z-entrance.z).length() <= REACH

func _tick() -> void:
	var p: Vector3 = main.player.global_position
	var local := p - (entrance + INTERIOR_OFFSET)
	var near := _near_entry(p)
	var in_shell := absf(local.x) < 18 and local.z > -14 and local.z < 31 and local.y > -4 and local.y < 37
	_kiosk.visible = p.distance_squared_to(entrance) < 10000
	_action = ""
	_button.hide()
	if not _rooms and not near and not in_shell:
		return
	var now := int(Clock.unix())
	_event = hours.event_id(now)
	_open = hours.is_open(now)
	_ticket = life.has_ticket(ID,_event)
	if _rooms:
		if not in_shell:
			_unload()
			return
		if not _open or not _ticket:
			_leave("closed" if not _open else "ticket expired")
			return
		_level = clampi(floori((local.y+0.35)/Rooms.STEP),0,6)
		for i in _rooms.get_child_count():
			_rooms.get_child(i).visible = absi(i-_level)<=1
		if local.distance_to(Rooms.ENTRY+Vector3(0,0,2.7)) < 2.6:
			_action = "exit"
	elif in_shell:
		# Saved interior positions must pass today's gate too. A player without
		# an admission returns to the plaza, including on a new Cleveland day.
		if _open and _ticket:
			_load()
		else:
			_leave("gate refused")
		return
	elif near:
		_action = ("enter" if _ticket else "tickets") if _open else "closed"
	if main.player.frozen or _action.is_empty():
		return
	_button.text = {"tickets":"Museum tickets","enter":"Enter Rock Hall","exit":"Exit to plaza","closed":"Museum closed"}[_action]
	_button.disabled = _action=="closed"
	_button.show()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F and _button.visible and not _button.disabled:
		get_viewport().set_input_as_handled()
		_activate()

func _activate() -> void:
	# Re-read clock, distance and wallet at activation, even between two UI ticks.
	_tick()
	if not _button.visible or _button.disabled:
		return
	match _action:
		"tickets":
			_last = "ticket window"
			life.open_kiosk(ID)
			_button.hide()
		"enter":
			_return = main.player.global_position
			if main.player.riding:
				main.player.use_bike()
			_load()
			_place(entrance+INTERIOR_OFFSET+Rooms.ENTRY,-.34)
			main.player.pitch = .21
			_last = "admitted"
		"exit":
			_leave("exited")
	_tick()

func _load() -> void:
	_rooms = Rooms.new()
	add_child(_rooms)
	_rooms.position = entrance + INTERIOR_OFFSET
	_rooms.build(hours.catalog.levels)
	_visitors = Visitors.new()
	add_child(_visitors)
	_visitors.setup(_rooms.global_position)

func _unload() -> void:
	if _rooms:
		remove_child(_rooms)
		_rooms.queue_free()
		remove_child(_visitors)
		_visitors.queue_free()
		_rooms = null
		_visitors = null
	_level = -1

func _place(p: Vector3, yaw: float) -> void:
	main.player.global_position = p + Vector3.UP*.07
	main.player.velocity = Vector3.ZERO
	main.player.yaw = yaw
	main.player.heading = yaw

func _leave(reason: String) -> void:
	_unload()
	_place(_return,PI/2)
	_last = reason

func stats() -> Dictionary:
	var p: Vector3 = main.player.global_position
	var now := int(Clock.unix())
	var event := hours.event_id(now)
	var room := "plaza" if _near_entry(p) else ""
	if _rooms and _level >= 0:
		room = hours.catalog.levels[_level].name
		if _level==1 and p.z < entrance.z + INTERIOR_OFFSET.z + 10.5:
			room = "Lobby gallery"
	var checkout: Dictionary = life.purchases.stats() if life.purchases else {}
	return {"venue":ID if not room.is_empty() else "", "room":room,"level":_level,"inside":_rooms!=null,
		"open":hours.is_open(now),"event_id":event,"has_ticket":life.has_ticket(ID,event),
		"prompt":_button.text if _button.visible else "", "last_action":_last,
		"ticket_window":checkout.get("venue","")==ID and checkout.get("open",false),
		"cases":_rooms.display_count if _rooms else 0,"listening_stations":7 if _rooms else 0,
		"visitors":_visitors.visitors.size() if _visitors else 0,"reading":_visitors.reading if _visitors else 0,
		"walking":_visitors.moving if _visitors else 0}

func _exit_tree() -> void:
	if is_instance_valid(_button):
		_button.queue_free()
