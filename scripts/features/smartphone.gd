extends Node
const C := preload("res://scripts/ui/common.gd")
const College := preload("res://scripts/world/college.gd")
const Jobs := preload("res://scripts/econ/jobs_rules.gd")
const Icon := preload("res://scripts/story/app_icon.gd")
const Pocket := preload("res://scripts/story/phone_skin.gd")
const Launcher := preload("res://scripts/story/phone_launcher.gd")
const APPS := ["Messages","Contacts","Calendar","Map","School","Jobs","Bank","Housing","Tickets","Camera","Photos","Settings"]
const PAGES := {"Messages":"messages","Contacts":"friends","Bank":"rent","Today":"goal","Rent split":"rent","Roommates":"group"}
var main: Node
var dark := false
var paper := 0
var themes := {}
var surface: ShaderMaterial
var dock: PanelContainer
var widget_clock: Label
var wallet: Button
var widget_date: Label
var page_layer: MarginContainer
var signals: Control
var handle: Control
var app_animation: Tween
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
var typing_hint: Label
var typing_animation: Tween
var next_typing := 0
var detail := ""
var content: Control
var source: Node

func setup(m: Node) -> void:
	main = m
	main.features.economy.changed.connect(_state)
	main.features.economy.event.connect(func(kind,text):
		if kind=="housing" and "rent" in text.to_lower(): notify("Bank",text)
	)
	if main.features.has("net"): main.features.net.friend_typing.connect(_typing)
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
		if key!=last_mail and typing_hint: typing_hint.hide()
		if key!=last_mail and not msg.out:
			notify("Messages",str(st.social.friends.get(msg.peer,"Roommate"))+" · "+str(msg.text))
			if active() and app in ["Messages","Chat","Roommates"]:
				var edit := get_viewport().gui_get_focus_owner() as LineEdit
				var caret := edit.caret_column if edit else -1
				_render()
				if caret>=0:
					var replacement := choices.find_children("*","LineEdit",true,false)
					if not replacement.is_empty():
						replacement[0].grab_focus()
						replacement[0].caret_column = caret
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
	if notice: notice.hide(); notice.queue_free()
	var b := Button.new()
	notice = b
	main.features.story.sync_web_goal()
	var night := C.load_text("csu.phone.dark")=="yes"
	var skin := Pocket.card(night)
	skin.set_corner_radius_all(19)
	skin.set_content_margin(SIDE_LEFT,49)
	b.add_theme_stylebox_override("normal",skin)
	b.add_theme_color_override("font_color",Pocket.ink(night))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = target + "  ·  " + caption
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = caption
	main._hud_layer.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var width := minf(490,get_viewport().get_visible_rect().size.x-28)
	b.offset_left = -width/2
	b.offset_right = width/2
	b.offset_top = 10
	b.offset_bottom = 58
	var mark := Icon.new()
	mark.app = target
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(8,6)
	mark.size = Vector2(34,36)
	b.add_child(mark)
	var rest := b.position.y
	b.position.y = rest-65
	var slide := b.create_tween()
	slide.tween_property(b,"position:y",rest,0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	b.pressed.connect(func(): open_app(target); _dismiss(b))
	get_tree().create_timer(6).timeout.connect(_dismiss.bind(b),CONNECT_ONE_SHOT)
	if active() and app=="Home": _render()

func _dismiss(b: Variant) -> void:
	if is_instance_valid(b) and notice==b:
		notice = null
		b.hide()
		b.queue_free()
		main.features.story.sync_web_goal()

func _build() -> void:
	panel = PanelContainer.new()
	panel.hide()
	dark = C.load_text("csu.phone.dark")=="yes"
	paper = maxi(0,Pocket.PAPERS.find(C.load_text("csu.phone.paper")))
	themes = {false:Pocket.theme(false), true:Pocket.theme(true)}
	panel.theme = themes[dark]
	var chassis := StyleBoxFlat.new()
	chassis.bg_color = Color("#101618")
	chassis.border_color = Color("#8d9a98")
	chassis.set_corner_radius_all(37)
	chassis.set_border_width_all(3)
	chassis.shadow_color = Color(0,0,0,0.48)
	chassis.shadow_size = 9
	chassis.shadow_offset = Vector2(-2,4)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: chassis.set_content_margin(side,7)
	panel.add_theme_stylebox_override("panel",chassis)
	main._hud_layer.add_child(panel)
	panel.draw.connect(func():
		for y in [0.20,0.29,0.48]:
			var x := panel.size.x-1 if y>0.4 else 1.0
			panel.draw_line(Vector2(x,panel.size.y*y),Vector2(x,panel.size.y*y+22),Color("#7c8690"),4,true)
	)
	var display := Control.new()
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(display)
	var background := ColorRect.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface = ShaderMaterial.new()
	surface.shader = load("res://scripts/story/pocket_screen.gdshader")
	background.material = surface
	background.resized.connect(func(): surface.set_shader_parameter("extent",background.size))
	page_layer = MarginContainer.new()
	display.add_child(page_layer)
	page_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: page_layer.add_theme_constant_override("margin_"+side,13)
	page_layer.add_theme_constant_override("margin_top",7)
	page_layer.add_theme_constant_override("margin_bottom",5)
	var box := VBoxContainer.new()
	page_layer.add_child(box)
	var status_row := HBoxContainer.new()
	box.add_child(status_row)
	status_row.custom_minimum_size.y = 28
	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_font_size_override("font_size",13)
	status_row.add_child(status)
	signals = Control.new()
	signals.custom_minimum_size.x = 64
	status_row.add_child(signals)
	signals.draw.connect(func():
		var y := signals.size.y/2
		var ink := Color.WHITE if app=="Home" else Pocket.ink(dark)
		for i in 4: signals.draw_rect(Rect2(i*4,y+4-i*2,3,2+i*2),ink)
		for radius in [5,9]: signals.draw_arc(Vector2(29,y+4),radius,PI*1.18,PI*1.82,12,ink,1.7,true)
		signals.draw_circle(Vector2(29,y+4),1.5,ink)
		signals.draw_rect(Rect2(44,y-4,16,8),ink,false,1.4)
		signals.draw_rect(Rect2(46,y-2,10,4),ink)
		signals.draw_rect(Rect2(61,y-1,2,3),ink)
	)
	var island := Panel.new()
	island.mouse_filter = Control.MOUSE_FILTER_IGNORE
	island.add_theme_stylebox_override("panel",Pocket.box(Color("#080a0e"),9))
	display.add_child(island)
	island.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	island.offset_left = -32
	island.offset_right = 32
	island.offset_top = 10
	island.offset_bottom = 25
	heading = Pocket.label("",29,Pocket.ink(dark),true)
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
	typing_hint = Pocket.label("",13,Color("#7587a1"))
	typing_hint.hide()
	box.add_child(typing_hint)
	dock = PanelContainer.new()
	box.add_child(dock)
	var bar := HBoxContainer.new()
	box.add_child(bar)
	nav = Button.new()
	nav.text = "Home"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.flat = true
	nav.custom_minimum_size.y = 44
	bar.add_child(nav)
	nav.pressed.connect(func():
		if app=="Home" and C.is_phone(main) and main.features.polish_mobile.panel:
			close()
			main.features.polish_mobile.open_menu()
		else: open_app("Home"))
	var back := Button.new()
	back.text = "Put away"
	back.flat = true
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(close)
	bar.add_child(back)
	handle = Control.new()
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.custom_minimum_size.y = 7
	box.add_child(handle)
	handle.draw.connect(func():
		var mid := handle.size / 2
		handle.draw_line(mid-Vector2(32,0),mid+Vector2(32,0),Color.WHITE if app=="Home" else Pocket.ink(dark),3,true)
	)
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
	var bottom := 15.0 if visible_size.aspect()>1 else minf(144,visible_size.y*0.20)
	var height := minf(625,visible_size.y-bottom-15)
	var width := minf(345,maxf(238,height*0.62))
	panel.size = Vector2(minf(width,visible_size.x-24),height)
	panel.position = vp-(panel.size+Vector2(14,bottom))*display_factor
	if app=="Home" and is_instance_valid(widget_clock):
		widget_clock.add_theme_font_size_override("font_size",31 if height<470 else 48)

func launch(page: String, tile: Control) -> void:
	var origin := page_layer.get_global_transform().affine_inverse() * tile.get_global_rect().get_center()
	open_app(page)
	page_layer.pivot_offset = origin
	page_layer.scale = Vector2.ONE*0.64
	page_layer.modulate.a = 0.4
	app_animation = create_tween().set_parallel()
	app_animation.tween_property(page_layer,"scale",Vector2.ONE,0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	app_animation.tween_property(page_layer,"modulate:a",1.0,0.14)

func toggle() -> void:
	if active(): close()
	else: open_app("Home")

func open_app(page: String) -> void:
	if not main or main.player.frozen and not active(): return
	if not panel: _build()
	if app_animation:
		app_animation.kill()
		page_layer.scale = Vector2.ONE
		page_layer.modulate.a = 1
	var opening := not active()
	if opening:
		main.player.phone_raised = true
		previous_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		panel.show()
		panel.move_to_front()
		if is_instance_valid(notice): notice.move_to_front()
	_restore_content()
	_end_preview()
	app = page
	typing_hint.hide()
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
	status.text = "%02d:%02d" % [minute/60,minute%60]
	if app=="Home" and is_instance_valid(widget_clock):
		widget_clock.text = status.text
		wallet.text = "$%.2f" % (main.features.economy.money()/100.0)
		widget_date.text = "%s  ·  Week %d  ·  Semester %d" % [c.day,c.week,c.semester]

func _choice(caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 44
	b.pressed.connect(callback)
	choices.add_child(b)
	return b

func _line(caption: String) -> void:
	var l := Label.new()
	l.text = caption
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_stylebox_override("normal",Pocket.card(dark))
	choices.add_child(l)

func bubble(sender: String, body: String, when: int, outgoing: bool) -> void:
	var row := MarginContainer.new()
	row.add_theme_constant_override("margin_left" if outgoing else "margin_right",28)
	choices.add_child(row)
	var stack := VBoxContainer.new()
	row.add_child(stack)
	var hint := sender
	if when>0:
		var clock := College.at(when)
		var minutes := int(clock.hour*60)
		hint += "  ·  %s %02d:%02d" % [clock.day,minutes/60,minutes%60]
	var byline := Pocket.label(hint,12,Color("#c3ccdf") if dark else Color("#55647b"))
	if outgoing: byline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stack.add_child(byline)
	var message := Pocket.label(body,15,Color.WHITE if outgoing else Pocket.ink(dark))
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var fill := Color("#305db8") if outgoing else (Color("#2d3442") if dark else Color("#e2e7f0"))
	var skin := Pocket.box(fill,15,11)
	if outgoing: skin.corner_radius_bottom_right = 3
	else: skin.corner_radius_bottom_left = 3
	message.add_theme_stylebox_override("normal",skin)
	stack.add_child(message)

func send_typing() -> void:
	if not main.features.economy.online() or Time.get_ticks_msec()<next_typing: return
	next_typing = Time.get_ticks_msec()+2200
	main.features.net.send_text(JSON.stringify({"t":"typing","to":main.features.story.selected,"group":app=="Roommates"}))

func _typing(peer: String, group: String) -> void:
	if not active() or not app in ["Chat","Roommates"]: return
	var st: Dictionary = main.features.economy.me()
	var friends: Dictionary = st.get("social",{}).get("friends",{})
	if not friends.has(peer): return
	if app=="Chat" and (group!="" or peer!=main.features.story.selected): return
	if app=="Roommates" and (group=="" or group!=st.get("lease","")): return
	typing_hint.text = "%s is typing   • • •" % friends[peer]
	typing_hint.show()
	if typing_animation: typing_animation.kill()
	typing_hint.modulate.a = 1
	typing_animation = typing_hint.create_tween()
	for i in 3:
		typing_animation.tween_property(typing_hint,"modulate:a",0.48,0.55)
		typing_animation.tween_property(typing_hint,"modulate:a",1.0,0.55)
	typing_animation.tween_callback(typing_hint.hide)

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
	var home := app=="Home"
	panel.theme = themes[dark]
	surface.set_shader_parameter("launcher",home)
	surface.set_shader_parameter("night",dark)
	surface.set_shader_parameter("wallpaper",paper)
	if home and paper==1: surface.set_shader_parameter("campus",load("res://assets/ui/campus-view.jpg"))
	heading.visible = not home
	heading.add_theme_color_override("font_color",Pocket.ink(dark))
	status.add_theme_color_override("font_color",Color.WHITE if home else Pocket.ink(dark))
	for btn in nav.get_parent().get_children():
		for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
			btn.add_theme_color_override(state,Color.WHITE if home else Pocket.ink(dark))
	dock.visible = home
	for child in dock.get_children():
		dock.remove_child(child)
		child.queue_free()
	signals.queue_redraw()
	handle.queue_redraw()
	heading.text = app
	nav.text = "Campus menu" if app=="Home" and C.is_phone(main) else "Home"
	_status()
	var st: Dictionary = main.features.economy.me()
	var story = main.features.story
	match app:
		"Home": Launcher.build(self,story)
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
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel",Pocket.box(Color("#274e89"),17,15))
			choices.add_child(card)
			var totals := VBoxContainer.new()
			card.add_child(totals)
			totals.add_child(Pocket.label("Available balance",14,Color("#d6e9ff")))
			totals.add_child(Pocket.label("$%.2f" % (st.get("money",0)/100.0),32,Color.WHITE,true))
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
		"Wallpaper":
			for i in Pocket.PAPERS.size():
				_choice(str(Pocket.PAPERS[i])+("   ✓" if paper==i else ""),func():
					paper = i
					C.save_text("csu.phone.paper",Pocket.PAPERS[i])
					open_app("Home"))
		"Settings":
			_choice("Wallpaper · "+Pocket.PAPERS[paper],open_app.bind("Wallpaper"))
			_choice("Appearance · "+("Dark" if dark else "Light"),func():
				dark = not dark
				C.save_text("csu.phone.dark","yes" if dark else "no")
				_render())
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
		if not file.ends_with(".jpg"): continue
		var img := Image.load_from_file(_folder()+"/"+file)
		if img==null: continue
		img.resize(320,maxi(1,int(320.0*img.get_height()/img.get_width())),Image.INTERPOLATE_BILINEAR)
		var preview := TextureRect.new()
		preview.texture = ImageTexture.create_from_image(img)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.y = 160
		choices.add_child(preview)

func _input(event: InputEvent) -> void:
	if not main or main._playable_ms<0: return
	if event is InputEventScreenTouch and active():
		if event.pressed: touch_start = event.position if panel.get_global_rect().has_point(event.position) else Vector2.INF
		elif touch_start.is_finite():
			var diff: Vector2 = event.position-touch_start
			touch_start = Vector2.INF
			var local_start: Vector2 = panel.get_global_transform().affine_inverse() * (event.position-diff)
			if app!="Home" and diff.y < -35 and local_start.y > panel.size.y-60:
				open_app("Home")
				get_viewport().set_input_as_handled()
			elif app=="Home" and diff.length()>40:
				_select(signi(int(diff.x)) if absf(diff.x)>absf(diff.y) else 4*signi(int(diff.y)))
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
	elif active() and key in [KEY_ESCAPE,KEY_BACK]:
		if app=="Home": close()
		else: open_app("Home")
	elif active() and app=="Home" and key>=KEY_1 and key<=KEY_9: launch(APPS[key-KEY_1],tiles[key-KEY_1])
	elif active() and app=="Home" and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: _select({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4}[key])
	elif active() and app=="Home" and key==KEY_ENTER: launch(APPS[selected],tiles[selected])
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
	_style_detail(content)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.scroll_vertical = 0
	if kind=="housing": service.econ.request("housing.listings",{})

# The legacy presenters create new rows when account data changes. Adapt their
# hard-coded light text while mounted here, then return their original overrides.
func _style_detail(node: Node) -> void:
	if not dark and node is Label and node.has_theme_color_override("font_color"):
		var color: Color = node.get_theme_color("font_color")
		if color.get_luminance()>0.45:
			node.set_meta("pocket_original_ink",color)
			node.add_theme_color_override("font_color",Pocket.ink(false))
	if not node.child_entered_tree.is_connected(_style_detail):
		node.child_entered_tree.connect(_style_detail)
	for child in node.get_children(): _style_detail(child)

func _restore_style(node: Node) -> void:
	if node.child_entered_tree.is_connected(_style_detail): node.child_entered_tree.disconnect(_style_detail)
	if node.has_meta("pocket_original_ink"):
		node.add_theme_color_override("font_color",node.get_meta("pocket_original_ink"))
		node.remove_meta("pocket_original_ink")
	for child in node.get_children(): _restore_style(child)

func _restore_content() -> void:
	if not content: return
	_restore_style(content)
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
