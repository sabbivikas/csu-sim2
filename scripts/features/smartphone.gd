extends Node
const C := preload("res://scripts/ui/common.gd")
const College := preload("res://scripts/world/college.gd")
const Jobs := preload("res://scripts/econ/jobs_rules.gd")
const AppleDownload := preload("res://scripts/photobooth/apple_download.gd")
const Icon := preload("res://scripts/story/app_icon.gd")
const APPS := ["Messages","Contacts","Calendar","Map","School","Jobs","Bank","Housing","Tickets","Camera","Photos","Settings"]
const PAGES := {"Messages":"messages","Contacts":"friends","Bank":"rent","Today":"goal","Rent split":"rent","Roommates":"group"}
var main: Node
var panel: PanelContainer
var home_goal: Button
var heading: Label
var greeting: Label
var balance: Label
var status: Label
var choices: VBoxContainer
var nav: Button
var scroll: ScrollContainer
var screen := ""
var app := ""
var selected := 0
var tiles := []
var badges := {}
var notice: Button
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var touch_start := Vector2.INF
var display_factor := 1.0
var pin := {}
var alerts := {}
var last_mail := ""
var account := ""
var selfie := true
var previous_camera := {}
var hud_hidden := false
var animation: Tween
var detail := ""
var content: Control
var source: Node

func setup(m: Node) -> void:
	main = m
	main.features.economy.changed.connect(_state)
	main.features.economy.event.connect(func(kind,text):
		if kind=="housing" and "rent" in text.to_lower(): notify("Bank",text)
	)
	get_viewport().size_changed.connect(_fit)

func active() -> bool:
	return panel != null and panel.visible

func _state(st: Dictionary) -> void:
	if account!=str(st.get("id","")):
		account = str(st.get("id",""))
		last_mail = ""
		alerts.clear()
		badges.clear()
		pin.clear()
		if notice: notice.queue_free(); notice = null
		if active(): close()
	var mail: Array = st.get("social",{}).get("mail",[])
	if not mail.is_empty():
		var msg: Dictionary = mail.back()
		var key := str([msg.peer,msg.at,msg.text])
		if key!=last_mail and not msg.out:
			notify("Messages",str(st.social.friends.get(msg.peer,"Roommate"))+" · "+str(msg.text))
			if active() and app in ["Messages","Chat","Roommates"]: _render()
		last_mail = key
	if active(): _status()
	if st.get("housing",{}).get("owed",0)>0:
		var due := "rent-"+str(st.housing.get("next_due",0))
		if not alerts.has(due):
			alerts[due] = true
			notify("Bank","Your rent share is due · $%.2f" % (st.housing.owed/100.0))

func notify(target: String, caption: String) -> void:
	if main._playable_ms<0: return
	if C.load_text("csu.phone.quiet")=="yes": return
	badges[target] = int(badges.get(target,0))+1
	if notice: notice.queue_free()
	var b := Button.new()
	notice = b
	b.theme = C.theme(main._hud_scale)
	b.text = target+"   ·   "+caption
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = caption
	main._hud_layer.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	b.anchor_left = 0.2
	b.anchor_right = 0.8
	b.offset_left = 0
	b.offset_right = 0
	b.offset_top = 8
	b.offset_bottom = 52
	b.pressed.connect(func(): open_app(target); _dismiss(b))
	get_tree().create_timer(6).timeout.connect(_dismiss.bind(b),CONNECT_ONE_SHOT)
	if active() and app=="Home": _render()

func _dismiss(b: Variant) -> void:
	if is_instance_valid(b) and notice==b:
		notice = null
		b.queue_free()

func _build() -> void:
	panel = PanelContainer.new()
	panel.hide()
	panel.theme = C.theme(1.0)
	var skin := C.panel_box(1,24)
	skin.bg_color = Color("#0d3f32")
	skin.border_color = Color("#74a796")
	skin.set_border_width_all(3)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: skin.set_content_margin(side,13)
	panel.add_theme_stylebox_override("panel",skin)
	main._hud_layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var status_row := HBoxContainer.new()
	box.add_child(status_row)
	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_color_override("font_color",Color("#afeacb"))
	status_row.add_child(status)
	var battery := Control.new()
	battery.custom_minimum_size.x = 32
	status_row.add_child(battery)
	battery.draw.connect(func():
		var y := roundf((battery.size.y-10)/2)
		var ink := Color("#afeacb")
		battery.draw_rect(Rect2(0,y,24,10),ink,false,1.5)
		battery.draw_rect(Rect2(25,y+3,2,4),ink)
		battery.draw_rect(Rect2(3,y+2,16,6),ink)
	)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size",25)
	box.add_child(heading)
	greeting = Label.new()
	greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(greeting)
	balance = Label.new()
	box.add_child(balance)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(choices)
	var bar := HBoxContainer.new()
	box.add_child(bar)
	nav = Button.new()
	nav.text = "Home"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.custom_minimum_size.y = 44
	bar.add_child(nav)
	nav.pressed.connect(func():
		if app=="Home" and C.is_phone(main) and main.features.polish_mobile.panel:
			close()
			main.features.polish_mobile.open_menu()
		else: open_app("Home"))
	var back := Button.new()
	back.text = "Put away"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(close)
	bar.add_child(back)
	_fit()

func _fit() -> void:
	if not panel: return
	var vp := get_viewport().get_visible_rect().size
	var visible_size := vp
	if OS.has_feature("web") and C.is_phone(main):
		var height = JavaScriptBridge.eval("document.querySelector('canvas')?.getBoundingClientRect().height",true)
		if height is float and height>0: visible_size = vp*(height/vp.y)
	display_factor = vp.y/maxf(visible_size.y,1)
	panel.scale = Vector2.ONE*display_factor
	var bottom := 8.0 if visible_size.aspect()>1 else minf(220,visible_size.y*0.28)
	panel.size = Vector2(minf(355,visible_size.x-16),minf(560,visible_size.y-bottom-10))
	panel.position = vp-(panel.size+Vector2(8,bottom))*display_factor

func toggle() -> void:
	if active(): close()
	else: open_app("Home")

func open_app(page: String) -> void:
	if not main or main.player.frozen and not active(): return
	if not panel: _build()
	var opening := not active()
	if opening:
		main.player.phone_raised = true
		previous_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		panel.show()
		panel.move_to_front()
	_restore_content()
	_end_preview()
	app = page
	if app=="Camera": _preview()
	screen = str(PAGES.get(page,page.to_lower()))
	badges.erase(page)
	_render()
	scroll.scroll_vertical = 0
	_fit()
	if opening:
		var end := panel.position.y
		panel.position.y += panel.size.y
		if animation: animation.kill()
		animation = create_tween()
		animation.tween_property(panel,"position:y",end,0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	main.features.story.sync_web_goal()
	if page!="Home" and not get_viewport().gui_get_focus_owner(): nav.grab_focus()
	if page in ["Contacts","Map","Bank","Rent split","Roommates"] and main.features.economy.online():
		main.features.economy.request("social.refresh")

func close() -> void:
	if not active(): return
	if animation: animation.kill()
	_restore_content()
	_end_preview()
	panel.hide()
	main.player.phone_raised = false
	Input.mouse_mode = previous_mouse if not OS.has_feature("web") else Input.MOUSE_MODE_VISIBLE
	main.features.story.sync_web_goal()

func _status() -> void:
	var c := College.at(Clock.unix())
	var minute := int(c.hour*60)
	status.text = "%s  %02d:%02d      $%.2f" % [c.day,minute/60,minute%60,main.features.economy.money()/100.0]

func _choice(caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 44
	b.pressed.connect(callback)
	choices.add_child(b)
	return b

func _line(caption: String) -> void:
	var l := Label.new()
	l.text = caption
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choices.add_child(l)

func _phone_home() -> void:
	open_app("Tickets")

func _render() -> void:
	if content: return
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	tiles.clear()
	home_goal = null
	greeting.hide()
	balance.hide()
	heading.text = app
	nav.text = "Campus menu" if app=="Home" and C.is_phone(main) else "Home"
	_status()
	var st: Dictionary = main.features.economy.me()
	var story = main.features.story
	match app:
		"Home":
			heading.text = "Campus pocket"
			home_goal = _choice(story.hud.text,story.open.bind("goal"))
			home_goal.autowrap_mode = TextServer.AUTOWRAP_OFF
			home_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var grid := GridContainer.new()
			grid.columns = 3
			choices.add_child(grid)
			for name_ in APPS:
				var b := Button.new()
				b.accessibility_name = name_
				b.tooltip_text = name_
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size = Vector2(0,78)
				b.pressed.connect(open_app.bind(name_))
				grid.add_child(b)
				var icon := Icon.new()
				b.add_child(icon)
				icon.app = name_
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				icon.offset_bottom = -18
				var title := Label.new()
				title.text = name_+(" •" if badges.has(name_) else "")
				title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.add_child(title)
				title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				title.offset_top = -27
				tiles.append(b)
			tiles[selected].grab_focus()
		"Contacts","Messages","Today","Chat","Graduation","Roommates","Rent split":
			story.render(self)
			if app=="Contacts":
				_line("Campus staff")
				_choice("Leasing office",open_app.bind("Housing"))
				_choice("Shift manager",open_app.bind("Jobs"))
				_choice("Professors",open_app.bind("School"))
			if app=="Graduation": _choice("Open photo yearbook",open_app.bind("Photos"))
		"Calendar": _calendar(st)
		"Map": _map(st)
		"Jobs":
			var j = main.features.jobs
			var last: Dictionary = st.get("jobs",{}).get("last",{})
			if not last.is_empty(): _line("Last paycheck · $%.2f" % (last.total/100.0))
			for id in st.get("jobs",{}).get("list",{}):
				var job := Jobs.find_job(j.J,id)
				_line("%s · %s · %s" % [job.role,job.place,j._wage(job)])
			if st.get("jobs",{}).get("list",{}).is_empty(): _line("Choose a campus job and a shift that fits your classes.")
			_choice("Shifts and applications",_detail.bind("jobs"))
			_choice("Shift calendar",open_app.bind("Calendar"))
		"Housing":
			var h = main.features.housing
			_line(h.home().get("name","Find your first home"))
			_choice("Lease, group invites and listings",_detail.bind("housing"))
			_choice("Rent split",story.open.bind("rent"))
			_choice("Roommate chat",story.open.bind("group"))
		"Bank":
			_line("Available balance    $%.2f" % (st.get("money",0)/100.0))
			story._rent(self,st)
			_choice("Budget and ledger",_detail.bind("budget"))
			for row in st.get("ledger",[]).slice(-4):
				_line("%s   %+.2f" % [row[2],float(row[1])/100])
		"School":
			var sch: Dictionary = st.get("school",{})
			var gpa := "%.2f" % (float(sch.get("qp10",0))/maxi(1,sch.get("att_cr",0))/10) if sch.get("att_cr",0)>0 else "pending"
			_line("Semester %d   ·   GPA %s" % [College.at(Clock.unix()).semester,gpa])
			for it in sch.get("items",[]):
				var rec: Dictionary = sch.get("rec",{}).get(it.code,{})
				_line("%s   %s   ·   %d attended" % [it.code,it.get("room",""),int(rec.get("on",0))+int(rec.get("late",0))])
			for exam in main.features.school.exams_due(): _line("Exam due · "+str(exam[0]))
			_choice("Courses, attendance and grades",_detail.bind("school"))
			_choice("Graduation and rankings",story.open.bind("graduation"))
		"Tickets":
			var p = story.phone()
			if p:
				for event in st.get("life_tickets",{}):
					var t: Dictionary = st.life_tickets[event]
					_line("%s · %s" % [t.venue.capitalize(),t.get("label",event)])
				if st.get("life_tickets",{}).is_empty(): _line("Your ticket wallet is empty.")
				for id in ["browns","rocket","guardians"]:
					_choice(p.Shelf.title(id),_detail.bind("tickets",id))
				_choice("Rock Hall · student admission",_detail.bind("tickets","rockhall"))
		"Camera":
			_line("Save a campus photo to your graduation yearbook.")
			_choice("Front camera · selfie" if selfie else "Rear camera · world",func(): _end_preview(); selfie=not selfie; _preview(); _render())
			_choice("Take photo",capture)
			_choice("View photos",open_app.bind("Photos"))
		"Photos": _photos()
		"Settings":
			var settings = main.features.settings
			_choice("Notifications · "+("off" if C.load_text("csu.phone.quiet")=="yes" else "on"),func(): C.save_text("csu.phone.quiet","no" if C.load_text("csu.phone.quiet")=="yes" else "yes"); _render())
			_choice("Volume · %d%%" % int(settings.value("volume")*100),func(): settings.set_value("volume",fmod(float(settings.value("volume"))+0.25,1.25)); _render())
			var levels := ["auto","low","medium","high"]
			_choice("Display quality · "+str(settings.value("quality")),func(): settings.set_value("quality",levels[posmod(levels.find(settings.value("quality"))+1,levels.size())]); _render())
			_choice("Controls · "+str(settings.key_label("forward"))+" to walk",func(): close(); settings.open())
			var social: Dictionary = st.get("social",{})
			_line("Chat is limited to accepted friends.")
			for id in social.get("blocked",[]):
				_choice("Unblock "+str(social.get("block_names",{}).get(id,id)),story._act.bind("social.unblock",{"to":id}))
			if main.features.economy.online(): _choice("Join rankings" if social.get("hidden",false) else "Opt out of rankings",story._act.bind("social.ranking",{"hidden":not social.get("hidden",false)}))

func _pin(place: String) -> void:
	var story = main.features.story
	if story.loop.pins.has(place): pin = {"place":place,"pin":story.loop.pins[place]}
	open_app("Map")

func _calendar(st: Dictionary) -> void:
	var sc = main.features.school
	var today: Dictionary = sc._now()
	_line(College.label(Clock.unix()))
	for it in sc.model.today(today.dow,today.date):
		_choice("%s   %s · %s" % [sc.model.clock(it.start),it.code,it.room],_pin.bind(sc.model.building_of(it.room)))
	for exam in sc.exams_due():
		_choice("Exam · "+str(exam[0]),_pin.bind(sc.model.building_of(exam[2].room)))
	var jobs = main.features.jobs
	for shift in Jobs.upcoming(st,jobs.data,int(Clock.unix())).slice(0,3):
		var job := Jobs.find_job(jobs.J,shift.job)
		_choice("%s · %s" % [job.place,College.label(shift.occ)],_pin.bind(job.place))
	if st.get("housing",{}).get("next_due",0)>0:
		_choice("Rent · "+College.label(st.housing.next_due),_pin.bind("Residence Life"))
	var service = main.features.story.phone()
	if service:
		for id in ["browns","rocket","guardians"]:
			var games: Array = service.life.upcoming(id,int(Clock.unix()))
			if games.size():
				var g: Dictionary = games[0]
				_choice("%s · %s vs %s" % [g.date,g.team,g.opponent],_pin.bind(main.features.story.loop.venues[id].name))
	if choices.get_child_count()==1: _line("Your calendar is clear today.")

func _map(st: Dictionary) -> void:
	var map = main.features.minimap
	var story = main.features.story
	var marks := {}
	if not story.current.is_empty(): marks["Goal · "+str(story.current.place)] = story.current.pin
	var home: Dictionary = main.features.housing.home()
	if not home.is_empty(): marks["Home"] = Vector2(home.door.x,home.door.z)
	for id in st.get("jobs",{}).get("list",{}):
		var j := Jobs.find_job(main.features.jobs.J,id)
		marks[j.place] = Vector2(j.at[0],j.at[2])
	for it in st.get("school",{}).get("items",[]):
		var place: String = main.features.school.model.building_of(it.get("room",""))
		if story.loop.pins.has(place): marks[place] = story.loop.pins[place]
	for id in story.locations:
		var loc: Dictionary = story.locations[id]
		marks[st.get("social",{}).get("friends",{}).get(id,"Friend")] = Vector2(loc.x,loc.z)
	var booths = main.features.get("photobooth")
	if booths:
		for place in booths.markers: marks["Photo booth · "+place] = booths.markers[place]
	if not pin.is_empty(): marks[pin.place] = pin.pin
	var here: Vector3 = main.player.global_position
	marks["You"] = Vector2(here.x,here.z)
	var canvas := Control.new()
	canvas.custom_minimum_size.y = 190
	canvas.clip_contents = true
	choices.add_child(canvas)
	var center: Vector2 = pin.get("pin",marks.You)
	canvas.draw.connect(func():
		var scale_ := minf(canvas.size.x,canvas.size.y)/640.0
		var project := func(v: Vector2): return canvas.size/2+(v-center)*scale_
		canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),Color("#142f2c"))
		if map.texture: canvas.draw_texture_rect(map.texture,Rect2(project.call(Vector2(-map.HALF,-map.HALF)),Vector2.ONE*map.HALF*2*scale_),false)
		if map._downtown_map and center.distance_to(map._downtown_center)<map._downtown_half:
			canvas.draw_texture_rect(map._downtown_map,Rect2(project.call(map._downtown_center-Vector2.ONE*map._downtown_half),Vector2.ONE*map._downtown_half*2*scale_),false)
		for label in marks:
			canvas.draw_circle(project.call(marks[label]),5,Color.GOLD if label=="You" else Color.AQUA)
	)
	_line("Pinned · "+str(pin.place) if not pin.is_empty() else "Choose a destination")
	for label in marks:
		_choice(label,func(): pin={"place":label,"pin":marks[label]}; _render())

func _folder() -> String:
	return "user://yearbook/"+account.sha256_text().left(24)

func _preview() -> void:
	var player = main.player
	previous_camera = {"yaw":player.yaw,"pitch":player.pitch,"first":player.first_person}
	player.first_person = not selfie
	player.selfie_camera = selfie
	if selfie:
		player.yaw = player.heading+PI
		player.pitch = -0.07

func _end_preview() -> void:
	if previous_camera.is_empty(): return
	var player = main.player
	player.yaw = previous_camera.yaw
	player.pitch = previous_camera.pitch
	player.first_person = previous_camera.first
	player.selfie_camera = false
	previous_camera.clear()

func capture() -> void:
	if hud_hidden: return
	hud_hidden = true
	var temporary := previous_camera.is_empty()
	if temporary: _preview()
	var hidden := []
	for layer in main.find_children("*","CanvasLayer",true,false):
		if layer.visible: hidden.append(layer); layer.hide()
	main.features.story.sync_web_goal()
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _folder()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var err := img.save_jpg(path+"/%d.jpg" % int(Time.get_unix_time_from_system()*1000),0.85)
	if temporary: _end_preview()
	for layer in hidden: layer.show()
	if OS.has_feature("web"): JavaScriptBridge.force_fs_sync()
	hud_hidden = false
	notify("Photos","Photo saved to your yearbook." if err==OK else "Could not save this photo.")

func _photos() -> void:
	var files := DirAccess.get_files_at(_folder()) if DirAccess.dir_exists_absolute(_folder()) else PackedStringArray()
	if files.is_empty(): _line("Your first photo goes here.")
	files.reverse()
	for file in files:
		if not (file.ends_with(".jpg") or file.ends_with(".png")): continue
		var img := Image.load_from_file(_folder()+"/"+file)
		if img==null: continue
		img.resize(320,maxi(1,int(320.0*img.get_height()/img.get_width())),Image.INTERPOLATE_BILINEAR)
		var preview := TextureRect.new()
		preview.texture = ImageTexture.create_from_image(img)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.y = 160
		choices.add_child(preview)
		if file.ends_with(".png"):
			var action := _download_print.bind(_folder()+"/"+file)
			var download := _choice("Download PNG",action)
			if AppleDownload.supported():
				var native := AppleDownload.new()
				native.button = download
				native.clip = scroll
				native.path = _folder()+"/"+file
				download.add_child(native)

func save_booth_print(img: Image) -> bool:
	if account.is_empty() or img==null: return false
	var path := _folder()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var name_ := "%d-photo-booth.png" % int(Time.get_unix_time_from_system()*1000)
	var saved := img.save_png(path+"/"+name_)==OK
	if saved and OS.has_feature("web"): JavaScriptBridge.force_fs_sync()
	if saved and active() and app=="Photos": _render()
	return saved

func _download_print(path: String) -> void:
	if path.get_base_dir()!=_folder(): return
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty(): return
	var filename := path.get_file()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes,filename,"image/png")
	else:
		var target := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(filename)
		var f := FileAccess.open(target,FileAccess.WRITE)
		if f:
			f.store_buffer(bytes)
			f.close()
			notify("Photos","Saved to Downloads.")
		else: notify("Photos","Could not save to Downloads.")

func _input(event: InputEvent) -> void:
	if not main or main._playable_ms<0: return
	if event is InputEventScreenTouch and active() and app=="Home":
		if event.pressed: touch_start = event.position if panel.get_global_rect().has_point(event.position) else Vector2.INF
		elif touch_start.is_finite():
			var diff: Vector2 = event.position-touch_start
			touch_start = Vector2.INF
			if diff.length()>40:
				_select(signi(int(diff.x)) if absf(diff.x)>absf(diff.y) else 3*signi(int(diff.y)))
				get_viewport().set_input_as_handled()
		return
	if get_viewport().gui_get_focus_owner() is LineEdit and not event.is_action_pressed("ui_cancel"): return
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	elif event is InputEventJoypadButton and event.pressed:
		key = {JOY_BUTTON_BACK:KEY_P,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_A:KEY_ENTER}.get(event.button_index,0)
	else: return
	if main.player.frozen and not active(): return
	if key==KEY_P: toggle()
	elif active() and key in [KEY_ESCAPE,KEY_BACK]: close()
	elif active() and app=="Home" and key>=KEY_1 and key<=KEY_9: open_app(APPS[key-KEY_1])
	elif active() and app=="Home" and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: _select({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-3,KEY_DOWN:3}[key])
	elif active() and app=="Home" and key==KEY_ENTER: open_app(APPS[selected])
	elif key==KEY_ESCAPE and not active() and main.features.ui.mode=="play": open_app("Settings")
	elif key in [KEY_H,KEY_O,KEY_J] or event.is_action_pressed("csu_budget") or event.is_action_pressed("csu_map"):
		var target := str({KEY_H:"Housing",KEY_O:"Jobs",KEY_J:"School"}.get(key,"Bank" if event.is_action_pressed("csu_budget") else "Map"))
		if active() and app==target: close()
		else: open_app(target)
	else: return
	get_viewport().set_input_as_handled()

func _select(step: int) -> void:
	selected = posmod(selected+step,APPS.size())
	if tiles.size(): tiles[selected].grab_focus()

# Existing feature presenters retain their controls, callbacks and authoritative actions.
# Borrow the content for the handset and return it before the handset view is cleared.
func _detail(kind: String, venue := "") -> void:
	_restore_content()
	detail = kind
	var service = main.features.story.phone() if kind=="tickets" else main.features[kind]
	match kind:
		"tickets":
			service.prepare_controls()
			content = service.column
			service.handheld = true
			service._browse(venue)
		"housing":
			content = service._body
			service.handheld = true
			service._filter = service.at_office()
			service._render()
		"jobs","budget":
			content = service._box
			service.handheld = true
			service._render()
		"school":
			content = service.ui.box
			service.ui.handheld = true
			service._hidden = false
			service.ui._sig = ""
			service._render()
	source = content.get_parent()
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	_choice("Back to "+app,open_app.bind(app))
	content.reparent(choices,false)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_vertical = 0
	if kind=="housing": service.econ.request("housing.listings",{})

func _restore_content() -> void:
	if not content: return
	content.reparent(source,false)
	content = null
	source = null
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if detail=="school":
		var sc = main.features.school
		sc.ui.handheld = false
		sc._hidden = true
		sc.ui._sig = ""
		sc._render()
	elif detail=="tickets":
		var seller = main.features.story.phone()
		seller.handheld = false
		seller.active_order = ""
	else:
		main.features[detail].handheld = false
	detail = ""
