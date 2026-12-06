extends Node
## Replay public-facing states captured by the local three-player socket test.
## Set CSU_STORY_STATES to the generated states.json and use an isolated profile.
var main: Node
var which := "story"
var out_dir := "docs/story"
var errors := 0

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)

func shot(label: String) -> void:
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir,label])
	check(get_viewport().get_texture().get_image().save_png(path)==OK,"Save "+label)

func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame

func test_handset(phone: Node) -> void:
	phone.close()
	var spawn: Array = main.streamer.manifest.spawn
	main.player.global_position = Vector3(spawn[0],0.1,spawn[1])
	main.player.yaw=PI
	main.player.velocity=Vector3.ZERO
	await get_tree().create_timer(0.7).timeout
	await key(KEY_P)
	await key(KEY_P,false)
	check(phone.active() and phone.app=="Home" and not main.player.frozen,"P raises the phone while free to move")
	check(phone.tiles.size()==12,"All twelve apps on the home screen")
	check(not main.features.story.hud.visible, "Raised handset owns the goal line")
	await shot("phone/home")
	var player = main.player
	var a: Vector3 = player.global_position
	await key(KEY_W)
	await get_tree().create_timer(0.6).timeout
	await key(KEY_W,false)
	check(player.global_position.distance_to(a)>0.15,"Keyboard walk with phone")
	var touch = main.features.player_extras.touch
	if touch:
		var pos: Vector2 = touch._rest
		a = player.global_position
		var press := InputEventScreenTouch.new()
		press.position=pos
		press.index=3
		press.pressed=true
		get_viewport().push_input(press,true)
		await get_tree().process_frame
		var drag := InputEventScreenDrag.new()
		drag.position=pos+Vector2(40,0)
		drag.relative=Vector2(40,0)
		drag.index=3
		get_viewport().push_input(drag,true)
		await get_tree().create_timer(0.6).timeout
		print("Touch input · visible=",touch.visible," blocked=",touch._blocked(pos)," stick=",player.stick," travel=",player.global_position.distance_to(a)," viewport=",get_viewport().get_visible_rect())
		check(player.stick.length()>0.1 and player.global_position.distance_to(a)>0.15,"Touch walk with phone")
		press.pressed=false
		get_viewport().push_input(press,true)
		await get_tree().process_frame
	var joy := InputEventJoypadButton.new()
	joy.button_index=JOY_BUTTON_DPAD_RIGHT
	joy.pressed=true
	Input.parse_input_event(joy)
	await get_tree().process_frame
	check(phone.selected==1,"Controller chooses next app")
	joy = InputEventJoypadButton.new()
	joy.button_index=JOY_BUTTON_A
	joy.pressed=true
	Input.parse_input_event(joy)
	await get_tree().process_frame
	check(phone.app=="Contacts","Controller opens Contacts")
	phone.open_app("Home")
	await key(KEY_3)
	await key(KEY_3,false)
	check(phone.app=="Calendar","Number shortcut opens Calendar")
	phone.open_app("Home")
	var down := InputEventScreenTouch.new()
	down.index=4
	down.position=phone.panel.position+Vector2(25,20)
	down.pressed=true
	get_viewport().push_input(down,true)
	down.pressed=false
	down.position+=Vector2(100,0)
	get_viewport().push_input(down,true)
	check(phone.selected==2,"Touch swipe moves the app selection")
	for page in phone.APPS:
		phone.open_app(page)
		check(phone.choices.get_child_count()>0,"Empty app "+page)
		if page=="Photos":
			await phone.capture()
			phone._dismiss(phone.notice)
			phone._render()
			check(phone.choices.get_child(0) is TextureRect,"Photo gallery persisted selfie")
		await shot("phone/"+page.to_lower())
		var deep := {"Housing":"housing","School":"school","Jobs":"jobs","Bank":"budget","Tickets":"tickets"}
		if deep.has(page):
			phone._detail(deep[page],"rocket" if page=="Tickets" else "")
			await get_tree().process_frame
			check(phone.content.is_visible_in_tree() and phone.content.get_child_count()>0 and not player.frozen,"Existing presenter active · "+page)
			phone.open_app(page)
			check(phone.content==null,"Existing presenter returned · "+page)
		if page=="Calendar":
			var events: Array = phone.choices.get_children().filter(func(node): return node is Button)
			if events.size():
				events[0].pressed.emit()
				check(phone.app=="Map" and phone.pin.has("pin"),"Calendar item sets a destination")
		if page=="Settings":
			var volume: float = main.features.settings.value("volume")
			for btn in phone.choices.get_children():
				if btn is Button and btn.text.begins_with("Volume"):
					btn.pressed.emit()
					break
			check(not is_equal_approx(volume,main.features.settings.value("volume")),"Volume settings reach the sound system")
			main.features.settings.set_value("volume",volume)
	phone.close()
	phone.notify("Jobs","Shift at the Student Center · clock in at the info desk")
	await shot("phone/notification")
	phone.notice.pressed.emit()
	check(phone.app=="Jobs","Notification opens Jobs")
	phone.open_app("Home")
	phone.selfie=true
	phone._preview()
	await get_tree().create_timer(0.5).timeout
	check(main.features.avatar.person.anim=="phone","Existing hand-held texting pose")
	var person = main.features.avatar.person
	var hand: Vector3 = (person.Rig.skin_matrices(person._out)[person.Rig.R_HAND] as Transform3D) * Vector3(0.209,0.86,-0.01)
	check(hand.y > 1.0 and hand.z < -0.15, "Handset stays raised in front of the torso")
	await shot("phone/holding-phone")
	phone._end_preview()
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE,false)
	check(not phone.active(),"Back puts away phone")
	var launcher = main.features.polish_mobile.button
	if launcher:
		check(launcher.is_visible_in_tree() and launcher.text=="Phone","Touch launcher on the main HUD")
		launcher.pressed.emit()
		check(phone.active() and phone.app=="Home","Touch launcher opens handset")
		phone.close()

func test_appearance(phone: Node) -> void:
	phone.open_app("Home")
	var dock_row: Node = phone.dock.get_child(0)
	check(dock_row.get_child_count()==4,"Four dock shortcuts")
	dock_row.get_child(1).pressed.emit()
	check(phone.app=="Map","Dock opens map")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE,false)
	check(phone.app=="Home","Back returns from app to launcher")
	var st: Dictionary = main.features.economy.me()
	var story = main.features.story
	var peer: String = st.social.friends.keys()[0]
	story.open("group")
	await shot("phone/roommate-chat")
	story._person(peer)
	await shot("phone/friend-chat")
	main.features.net.friend_typing.emit(peer,"")
	check(phone.typing_hint.visible and "typing" in phone.typing_hint.text,"Private typing indicator")
	var press := InputEventScreenTouch.new()
	press.index = 7
	press.position = phone.panel.get_global_rect().end-Vector2(50,15)
	press.pressed = true
	get_viewport().push_input(press,true)
	press.position -= Vector2(0,90)
	press.pressed = false
	get_viewport().push_input(press,true)
	check(phone.app=="Home","Swipe up from the handset bottom goes home")
	for i in [1,2,3,0]:
		phone.open_app("Settings")
		for btn in phone.choices.get_children():
			if btn is Button and btn.text.begins_with("Wallpaper"):
				btn.pressed.emit()
				break
		check(phone.app=="Wallpaper" and phone.choices.get_child_count()==4,"Four wallpapers in Settings")
		phone.choices.get_child(i).pressed.emit()
		check(phone.app=="Home" and phone.paper==i,"Apply wallpaper "+str(i))
		if i!=0: await shot("phone/wallpaper-"+str(i))
	for expected in [true,false]:
		phone.open_app("Settings")
		for btn in phone.choices.get_children():
			if btn is Button and btn.text.begins_with("Appearance"):
				btn.pressed.emit()
				break
		check(phone.dark==expected,"Switch handset appearance")
		phone.open_app("Bank")
		if expected: await shot("phone/bank-dark")
	phone.close()

func run() -> void:
	while main._playable_ms < 0: await get_tree().process_frame
	var story = main.features.story
	var econ = main.features.economy
	var phone = main.features.smartphone
	check(phone.panel==null,"Handset must be built on first use")
	var records = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CSU_STORY_STATES")))
	if not records is Array or records.is_empty():
		push_error("Missing local relay snapshots")
		get_tree().quit(1)
		return
	story.session_id = records[0].st.id
	story.next_text = 9223372036854775807
	for r in records:
		Clock._offset_s = r.clock - Time.get_unix_time_from_system()
		if phone.active(): phone.close()
		# Detail views call the offline listings presenter during snapshot replay.
		econ._pid = r.st.id
		econ._world.players[r.st.id] = r.st.duplicate(true)
		econ._world.units = r.st.get("units",{}).duplicate(true)
		econ._world.groups = r.st.get("groups",{}).duplicate(true)
		econ._set_state(r.st)
		story.presence = r.st.get("presence",{})
		story.locations = r.st.get("locations",{})
		story.board = r.st.get("board",{})
		story.board_sem = 1
		story.refresh()
		check(not story.current.is_empty() and story.current.pin.is_finite() and story.current.place!="","Unmapped goal after "+r.label)
		check(story.loop.pins.has(story.current.place) or story.current.place==main.features.housing.home().get("name",""),"Missing real destination "+str(story.current))
		if r.label=="housing.sign":
			check(story.current.text.contains("shift"),"Lease should unlock the job goal")
			check(story.agenda.size() > 1,"Other goals remain in the agenda")
			story.open("goal")
			await shot("expanded-agenda")
			var secondary: Dictionary = story.agenda[1]
			var action := false
			for button in phone.choices.get_children():
				if button is Button and button.text.begins_with(secondary.text):
					button.pressed.emit()
					action = phone.app == "Map" and phone.pin.pin == secondary.pin
					break
			check(action, "Secondary goal opens its map pin")
			phone.close()
		if r.label=="school.graduate": check(story.current.text.contains("walked"),"Ceremony should unlock the summary")
		match r.label:
			"arrival":
				var pin: Vector2 = story.current.pin
				main.player.global_position = Vector3(pin.x-3,0.2,pin.y+4)
				await shot("goals-hud")
				story.open("messages")
				await shot("roommate-text")
			"friends":
				story.open("messages")
				await shot("messages")
				story.open("friends")
				await shot("friends")
			"rent":
				story.open("rent")
				await shot("rent-split")
				await test_handset(phone)
				await test_appearance(phone)
			"graduation":
				story.open("graduation")
				await shot("graduation")
	# Graduates can give up their lease after walking or after their degree posts.
	for checkpoint in ["school.graduate","graduation"]:
		var r: Dictionary = records.filter(func(row): return row.label==checkpoint)[0]
		var alum: Dictionary = r.st.duplicate(true)
		alum.lease = ""
		phone.close()
		econ._set_state(alum)
		story.refresh()
		check(story.agenda.size()==1 and story.current.place=="Wolstein Center", "Graduate without housing: "+checkpoint)
		check("summary" in story.hud.text and not "housing" in story.hud.text.to_lower(), "Graduate HUD: "+checkpoint)
		main.features.school._render()
		check(not "housing first" in main.features.school.ui.mini.text.to_lower(), "Graduate school shortcut: "+checkpoint)
		if checkpoint=="graduation":
			phone._dismiss(phone.notice)
			await shot("alumni-hud")
	print("STORY TOUR: ",records.size()," local relay checkpoints, ",errors," errors")
	get_tree().quit(1 if errors else 0)
