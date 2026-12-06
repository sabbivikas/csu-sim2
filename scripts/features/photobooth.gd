extends Node
const C := preload("res://scripts/ui/common.gd")
const Cabinet := preload("res://scripts/photobooth/cabinet.gd")
const Console := preload("res://scripts/photobooth/console.gd")
const Print := preload("res://scripts/photobooth/print.gd")
const SITES := preload("res://data/photobooths.json")
var main: Node
var net: Node
var phone: Node
var cabinets := {}
var markers := {}
var prompt := Button.new()
var layer := CanvasLayer.new()
var console: Console
var site := ""
var nearest := ""
var session := ""
var phase := ""
var people := []
var exposures := []
var options := {}
var online := false
var account_id := ""
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var world_3d_was_disabled := false
var hud_was_visible := false
var return_camera: Camera3D
var print_camera: Camera3D
var next_shot := 0
var poll := 0.0
var pending := []
var capturing := false

func setup(m: Node) -> void:
	main = m
	net = m.features.get("net")
	phone = m.features.get("smartphone")
	if net: net.booth_msg.connect(_message)
	for id in SITES.data:
		var spot: Dictionary = SITES.data[id]
		var at: Array = spot.at
		var cabinet := Cabinet.new()
		cabinet.position = Vector3(at[0],at[1],at[2])
		cabinet.rotation.y = spot.yaw
		add_child(cabinet)
		cabinets[id] = cabinet
		markers[spot.name] = Vector2(at[0],at[2])
	layer.layer = 27
	add_child(layer)
	prompt.text = "E   ✦   Photo booth"
	prompt.custom_minimum_size = Vector2(162,46)
	m._hud_layer.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -85
	prompt.offset_right = 85
	prompt.offset_top = -210
	prompt.offset_bottom = -164
	prompt.hide()
	prompt.pressed.connect(enter)

func _process(dt: float) -> void:
	if main==null: return
	if phase!="":
		if (online and not net.online()) or phone.account!=account_id:
			_finish()
			return
		if phase=="shooting" and console:
			var left := (next_shot-Time.get_ticks_msec())/1000.0
			console.timer_text.text = str(clampi(ceili(left),1,3)) if left>.1 else ""
			if not online and left<=0:
				_shot(people,exposures.size())
		return
	poll -= dt
	if poll>0: return
	poll = .16
	nearest = ""
	if main._playable_ms>=0 and not C.held(main) and not main.player.frozen:
		for id in cabinets:
			var pos: Vector3 = cabinets[id].to_local(main.player.global_position)
			if absf(pos.x)<1.65 and absf(pos.y)<1.4 and pos.z>-.85 and pos.z<2.35:
				nearest = id
				break
	prompt.visible = nearest!=""

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if phase!="" and event.keycode==KEY_ESCAPE:
			_leave()
		elif prompt.visible and event.physical_keycode==KEY_E:
			enter()
		else: return
		get_viewport().set_input_as_handled()

func enter() -> void:
	if nearest=="" or phase!="" or phone==null or C.held(main): return
	site = nearest
	prompt.hide()
	online = net!=null and net.online()
	account_id = phone.account
	if account_id=="":
		notice("Your Photos app is loading. Try again in a moment.")
		return
	previous_mouse = Input.mouse_mode
	C.hold(main,"photobooth",true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	phase = "joining"
	if online:
		if not net.refresh_position():
			await get_tree().create_timer(.23).timeout
			if phase!="joining": return
			net.refresh_position()
		_send("join",{"site":site})
		var attempt := Time.get_ticks_msec()
		set_meta("join_time",attempt)
		await get_tree().create_timer(5).timeout
		if phase=="joining" and get_meta("join_time")==attempt:
			_leave()
			notice("The relay did not answer the booth.")
	else:
		session = str(Time.get_ticks_usec())
		_lobby([{"id":0,"look":main.features.avatar.look,"pose":"still"}])

func _send(op: String, fields := {}) -> void:
	fields.merge({"t":"booth","op":op,"session":session})
	net.send_text(JSON.stringify(fields))

func _message(m: Dictionary) -> void:
	if m.event=="invite":
		notice("You're invited to the photo booth at "+str(SITES.data.get(m.site,{}).get("name","campus"))+". Step inside and press E or tap.")
		return
	if phase=="" or not online: return
	if m.event=="error":
		if phase=="joining": _finish()
		notice(str(m.message))
		return
	if m.event=="lobby" and m.site==site and (phase=="joining" or session==m.session):
		session = m.session
		_lobby(m.people)
		return
	if m.get("session","")!=session: return
	match m.event:
		"start": _countdown(m)
		"pose": _apply_pose(int(m.id),m.pose)
		"shot": _shot(m.people,int(m.index))
		"closed": _finish()

func _lobby(group: Array) -> void:
	phase = "lobby"
	people = group.duplicate(true)
	if not console:
		world_3d_was_disabled = get_viewport().disable_3d
		get_viewport().disable_3d = true
		console = Console.new()
		layer.add_child(console)
		console.exit_requested.connect(_leave)
		console.start_requested.connect(start)
		console.pose_chosen.connect(choose_pose)
		console.invite_requested.connect(func(): _send("invite"))
	console.configure(not online or int(people[0].id)==net.me_id,online,SITES.data[site].name,people.size())
	console.lens.arrange(people)

func choose_pose(pose: String) -> void:
	if phase not in ["shooting","lobby"]: return
	if online: _send("pose",{"pose":pose})
	else: _apply_pose(0,pose)

func _apply_pose(id: int, pose: String) -> void:
	for member in people:
		if int(member.id)==id: member.pose = pose
	if console and not capturing: console.lens.arrange(people,exposures.size())

func start() -> void:
	if phase!="lobby": return
	var settings := console.settings()
	if online:
		_send("start",settings)
	else:
		var day := Clock.local_dict()
		settings.date = "%04d-%02d-%02d" % [day.year,day.month,day.day]
		_countdown(settings)

func _countdown(settings: Dictionary) -> void:
	options = settings.duplicate()
	phase = "shooting"
	console.form.hide()
	console.invite.hide()
	console.meter.text = "Pose"
	console.status.text = "%s   /   Shot 1 of 4" % SITES.data[site].name
	next_shot = Time.get_ticks_msec()+3200

func _shot(group: Array, index: int) -> void:
	if phase!="shooting": return
	next_shot = Time.get_ticks_msec()+3200
	pending.append([group.duplicate(true),index])
	if capturing: return
	capturing = true
	var active := session
	while not pending.is_empty():
		var item: Array = pending.pop_front()
		if item[1]!=exposures.size(): continue
		people = item[0]
		console.lens.arrange(people,item[1])
		console.expose()
		await RenderingServer.frame_post_draw
		if active!=session: return
		exposures.append(console.lens.get_texture().get_image())
		if exposures.size()==4:
			phase = "printing"
			var strip := await Print.compose(self,exposures,options,SITES.data[site].name)
			if active!=session or account_id!=phone.account: return
			_print(strip)
			break
		console.status.text = "%s   /   Shot %d of 4" % [SITES.data[site].name,exposures.size()+1]
	capturing = false

func _print(strip: Image) -> void:
	var ok: bool = phone.save_booth_print(strip)
	get_viewport().disable_3d = world_3d_was_disabled
	console.queue_free()
	console = null
	var cabinet: Node3D = cabinets[site]
	return_camera = get_viewport().get_camera_3d()
	print_camera = Camera3D.new()
	cabinet.add_child(print_camera)
	hud_was_visible = main._hud_layer.visible
	main._hud_layer.hide()
	print_camera.position = Vector3(1.17,1.18,2.02)
	print_camera.look_at(cabinet.to_global(Vector3(.88,.86,.92)))
	print_camera.current = true
	cabinet.print_strip(ImageTexture.create_from_image(strip))
	var active := session
	await get_tree().create_timer(3.3).timeout
	if active==session:
		_finish()
		if ok: phone.notify("Photos","Your photo booth strip is ready.")
		else: notice("Could not save the strip on this device.")

func _leave() -> void:
	if online and net.online(): _send("leave")
	_finish()

func _finish() -> void:
	if console:
		get_viewport().disable_3d = world_3d_was_disabled
		console.queue_free()
	console = null
	if print_camera:
		main._hud_layer.visible = hud_was_visible
		print_camera.queue_free()
	print_camera = null
	if is_instance_valid(return_camera): return_camera.current = true
	return_camera = null
	C.hold(main,"photobooth",false)
	Input.mouse_mode = previous_mouse
	phase = ""
	session = ""
	pending.clear()
	exposures.clear()
	capturing = false

func notice(message: String) -> void:
	if main.features.has("ui"): main.features.ui.show_banner(message,4)
