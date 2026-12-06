extends Node
## The story uses a six-second timer and economy results. No scene traversal or per-frame HUD rebuild.
const C := preload("res://scripts/ui/common.gd")
const Loop := preload("res://scripts/story/loop.gd")
const Housing := preload("res://scripts/econ/housing_rules.gd")
var main: Node
var econ: Node
var loop := Loop.new()
var hud := Button.new()
var current := {}
var agenda: Array[Dictionary] = []
var mobile := false
var web_goal: RefCounted
var selected := ""
var presence := {}
var locations := {}
var board := {}
var drafts := {}
var feedback := ""
var next_text := 0
var woke := false
var pending_graduation := false
var board_sem := 0
var session_id := ""

func setup(m: Node) -> void:
	main = m
	econ = main.features.economy
	mobile = C.is_phone(main)
	loop.setup(main)
	hud.text = "Today’s goals"
	hud.hide()
	hud.tooltip_text = "Open today's goal"
	hud.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud.theme = C.theme(main._hud_scale)
	hud.custom_minimum_size = Vector2(0,36) * float(main._hud_scale)
	hud.pressed.connect(open.bind("goal"))
	main._hud_layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.anchor_left = 0.25
	hud.anchor_right = 0.75
	hud.offset_left = 0
	hud.offset_right = 0
	hud.offset_top = 8
	hud.offset_bottom = 46
	if mobile:
		if OS.has_feature("web"):
			web_goal = preload("res://scripts/story/web_goal.gd").new()
			if web_goal.mount(open.bind("goal")):
				hud.hide()
				web_goal.element.textContent = hud.text
				main._hud_layer.visibility_changed.connect(sync_web_goal)
				sync_web_goal.call_deferred()
			else: web_goal = null
		var capsule := C.panel_box(1,14)
		capsule.bg_color = Color("#10232de8")
		capsule.set_border_width_all(1)
		hud.add_theme_stylebox_override("normal",capsule)
		hud.add_theme_color_override("font_color",Color.WHITE)
		hud.add_theme_color_override("font_outline_color",Color.BLACK)
		hud.add_theme_constant_override("outline_size",2)
		get_viewport().size_changed.connect(_fit_goal)
		_fit_goal.call_deferred()
	econ.result.connect(_result)
	econ.changed.connect(func(_st): refresh(), CONNECT_DEFERRED)
	econ.event.connect(func(kind,text):
		if kind=="school" and text.begins_with("Degree conferred"):
			pending_graduation = true
	)
	var timer := Timer.new()
	timer.wait_time = 6
	timer.timeout.connect(refresh)
	add_child(timer)
	timer.start()
	refresh.call_deferred()

func _fit_goal() -> void:
	var portrait := get_viewport().get_visible_rect().size.aspect()<1
	hud.anchor_left = 0.02 if portrait else 0.22
	hud.anchor_right = 0.98 if portrait else 0.78
	hud.anchor_top = 0.27 if portrait else 0.06
	hud.anchor_bottom = hud.anchor_top
	hud.offset_top = 0
	hud.offset_bottom = 44 * main._hud_scale
	if web_goal: web_goal.fit(portrait)
	var ui = main.features.get("ui")
	if ui and ui._banner:
		ui._banner.anchor_top = hud.anchor_top
		ui._banner.anchor_bottom = hud.anchor_top
		ui._banner.offset_top = hud.offset_bottom + 10
		ui._banner.offset_bottom = ui._banner.offset_top + 36

func sync_web_goal() -> void:
	var smart = main.features.get("smartphone")
	var show_goal: bool = not current.is_empty() and main._hud_layer.visible and not C.held(main) and main._playable_ms >= 0
	if smart and (smart.active() or is_instance_valid(smart.notice)): show_goal = false
	hud.visible = show_goal and web_goal == null
	if web_goal: web_goal.element.hidden = not show_goal

func _exit_tree() -> void:
	if web_goal: web_goal.remove()

func check_in(event: String) -> void:
	if econ.online():
		econ.net.refresh_position()
		econ.request("social.visit",{"event":event})

func phone() -> Node:
	return main.features.downtown.get_node_or_null("Downtown/Life/purchases")

func open(page: String) -> void:
	var smart = main.features.get("smartphone")
	if smart:
		feedback = ""
		smart.open_app({"goal":"Today","messages":"Messages","friends":"Contacts","rent":"Rent split","chat":"Chat","graduation":"Graduation","group":"Roommates"}.get(page,"Home"))
		if page=="graduation" and econ.online():
			if board_sem<=0: board_sem=maxi(1,int(econ.me().get("school",{}).get("last",{}).get("sem",Loop.College.now().semester)))
			econ.request("social.board",{"sem":board_sem})
		return
	var p := phone()
	if not p: return
	feedback = ""
	if not p.panel.visible: p.open_phone()
	if not p.panel.visible: return
	if page=="messages": p.phone.text = "Phone"
	p.screen = page
	p._render()
	p.scroll.scroll_vertical = 0
	if page in ["friends","rent"] and econ.online(): econ.request("social.refresh")
	if page == "graduation" and econ.online():
		if board_sem <= 0: board_sem = maxi(1,int(econ.me().get("school",{}).get("last",{}).get("sem",Loop.College.now().semester)))
		econ.request("social.board",{"sem":board_sem})

func refresh() -> void:
	var st: Dictionary = econ.me()
	if session_id != str(st.get("id","")):
		session_id = str(st.get("id",""))
		presence.clear()
		locations.clear()
		woke = false
		board.clear()
		drafts.clear()
		selected = ""
		board_sem = 0
		next_text = 0
	if st.is_empty() or main._playable_ms < 0:
		current.clear()
		agenda.clear()
		sync_web_goal()
		return
	if pending_graduation and not main.player.frozen and phone():
		pending_graduation = false
		open("graduation")
	var now := Clock.unix()
	var pos: Vector3 = main.player.global_position
	var f := loop.facts(st,now,Vector2(pos.x,pos.z))
	var smart = main.features.get("smartphone")
	if smart and smart.active(): smart._status()
	if smart and f.enrolled and not f.walked and not f.degree and not main.features.school.exams_due().is_empty():
		var k := "exam-%d-%d" % [f.term,f.week]
		if not smart.alerts.has(k):
			smart.alerts[k] = true
			smart.notify("School","Exam available this week · check your courses")
	agenda = loop.goals(main,st,f,now)
	var g := agenda[0]
	if g != current:
		current = g
		hud.text = "%s · %s" % [g.text,g.place]
		if web_goal: web_goal.element.textContent = hud.text
		if smart and smart.active() and smart.home_goal: smart.home_goal.text = hud.text
		var map = main.features.minimap
		map._overlay.queue_redraw()
		map._full.queue_redraw()
	sync_web_goal()
	if not woke and not C.test_run(main):
		woke = true
		var home: Dictionary = main.features.housing.home()
		var dest := Vector3(loop.pins["1900 Euclid Lofts"].x,0,loop.pins["1900 Euclid Lofts"].y)
		if not home.is_empty():
			dest = home.at
			var rooms: Dictionary = main.features.housing.homes.get("%s:%s" % [home.building,home.type],{})
			var unit: String = str(home.unit).get_slice(":",2)
			if rooms.get("per_floor",{}).has(unit):
				var xyz: Array = rooms.per_floor[unit]
				dest = Vector3(xyz[0],xyz[1],xyz[2])
		if not home.is_empty():
			_wake_at_home(home,dest,session_id)
		else:
			main.player.global_position = dest + Vector3.UP * 0.2
		main.player.velocity = Vector3.ZERO
	if Time.get_ticks_msec() >= next_text:
		if main.features.ui.mode != "play": return
		var beat := loop.next_beat(f,st.get("story",[]))
		if not beat.is_empty():
			next_text = Time.get_ticks_msec()+45000
			econ.request("social.seen",{"id":beat.id})
			if smart:
				smart.notify("Messages","%s · %s" % [beat.sender,beat.text])
			elif mobile and phone():
				phone().phone.text = "Phone •"
			elif main.features.ui.has_method("show_banner"):
				main.features.ui.show_banner("%s · %s" % [beat.sender,beat.text],6.0)

func _result(action: String, ok: bool, error: String, st: Dictionary) -> void:
	if st.has("presence"): presence = st.presence
	if st.has("locations"): locations = st.locations
	if st.has("board"): board = st.board
	if action == "social.seen": return
	if ok and action in ["housing.sign","school.enroll","jobs.apply","school.attend","jobs.shift_end","food.eat"]: refresh.call_deferred()
	if action.begins_with("social.") or action.begins_with("housing.group"):
		feedback = ("Saved" if ok else error) if not action in ["social.board","social.refresh"] else ("" if ok else error)
		if action == "social.message" and ok: drafts.erase(selected)
		if action=="social.group_message" and ok: drafts.erase("group")
		if action == "social.report" and ok: feedback = "Message reported for review"
		if action == "social.block" and ok:
			open("friends")
			return
		if action == "social.ranking" and ok: econ.request("social.board",{"sem":board_sem})
		var smart = main.features.get("smartphone")
		if smart and smart.active() and smart.app!="Home" and (action!="social.refresh" or smart.app in ["Contacts","Rent split","Bank","Map","Roommates"]): smart._render()
		var p := phone()
		if p and p.panel.visible and p.screen in ["messages","friends","chat","rent","graduation"]: p._render()
	if ok and action == "school.graduate":
		pending_graduation = true
		refresh.call_deferred()

func _act(action: String, params := {}) -> void:
	econ.request(action,params)

func _choice(action: String, p: Node) -> void:
	if main.features.has("smartphone") and action in ["jobs","housing","school","tickets"]:
		main.features.smartphone.open_app(action.capitalize())
		return
	match action:
		"friends","rent","graduation": open(action)
		"housing":
			p.panel.hide()
			main.features.housing.open_listings(main.features.housing.at_office())
		"jobs":
			p.panel.hide()
			main.features.jobs.open_panel()
		"school":
			p.panel.hide()
			if main.features.school._hidden: main.features.school.act("toggle")
		"tickets": p._phone_home()

func _person(id: String) -> void:
	selected = id
	open("chat")

func _message(p: Node, sender: String, body: String, when: int, outgoing := false) -> void:
	if p.has_method("bubble"):
		p.bubble(sender,body,when,outgoing)
	else:
		p._line("%s · %s" % [sender,body])

func _entry(p: Node, hint: String, key: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.max_length = 140
	edit.text = drafts.get(key,"")
	edit.text_changed.connect(func(value):
		drafts[key] = value
		if value!="" and p.has_method("send_typing") and p.screen in ["chat","group"]: p.send_typing())
	p.choices.add_child(edit)
	return edit

func render(p: Node) -> void:
	var st: Dictionary = econ.me()
	var s: Dictionary = st.get("social",{})
	var friends: Dictionary = s.get("friends",{})
	p.balance.hide()
	p.nav.show()
	p.heading.text = {"group":"Roommate chat","goal":"Today","friends":"Contacts","messages":"Messages","rent":"Your rent split","chat":friends.get(selected,"Conversation"),"graduation":"Graduation"}[p.screen]
	p.greeting.text = feedback
	p.greeting.visible = feedback != ""
	match p.screen:
		"goal":
			p._line(hud.text)
			var seen: Array = st.get("story",[])
			if not seen.is_empty():
				for b in loop.beats:
					if b.id==seen.back():
						p._line("%s · %s" % [b.sender,b.text])
						break
			if current.get("place","")=="1900 Euclid Lofts" and st.get("lease","")=="":
				p._choice("Browse leases",_choice.bind("housing",p))
			elif str(current.get("text","")).contains("Choose a program"):
				p._choice("Open Classes",_choice.bind("school",p))
			elif str(current.get("text","")).contains("shift"):
				p._choice("See Jobs",_choice.bind("jobs",p))
			elif str(current.get("text","")).contains("summary"):
				p._choice("See graduation",open.bind("graduation"))
			if not current.is_empty():
				p._choice("Show on map",_pin_goal.bind(current,p))
			if agenda.size() > 1:
				p._line("Also on your agenda")
				for item in agenda.slice(1):
					p._choice("%s · %s" % [item.text,item.place],_pin_goal.bind(item,p))
			p._choice("Messages from campus",open.bind("messages"))
			p._choice("Check rent",open.bind("rent"))
		"messages":
			p._choice("Player conversations · %d friends" % friends.size(),open.bind("friends"))
			p._choice("Roommate chat",open.bind("group"))
			var mail: Array = s.get("mail",[])
			if not mail.is_empty():
				var msg: Dictionary = mail.back()
				p._choice("%s · %s" % ["Roommates" if msg.has("group") else friends.get(msg.peer,"Player"),msg.text],open.bind("group") if msg.has("group") else _person.bind(msg.peer))
			var seen: Array = st.get("story",[]).duplicate()
			seen.reverse()
			if seen.is_empty(): p._line("Apartment 301 will text you when your campus day starts.")
			for id in seen:
				for b in loop.beats:
					if b.id == id:
						_message(p,b.sender,b.text,int(s.get("story_dates",{}).get(id,0)))
						if id == seen.front():
							for choice in b.get("choices",[]):
								p._choice(choice.label,_choice.bind(choice.action,p))
						break
		"friends":
			if not econ.online():
				if friends.is_empty(): p._line("Join the multiplayer relay to find other students.")
			else:
				var name_field := _entry(p,"Player name","request")
				p._choice("Send friend request",func(): _act("social.request",{"name":name_field.text.strip_edges()}))
				for peer in main.features.net.peers.values():
					if peer.get("aid","") != "" and not friends.has(peer.aid):
						p._choice("Add nearby · "+str(peer.name),_act.bind("social.request",{"to":peer.aid}))
			for id in s.get("requests",{}):
				p._line("Request from "+str(s.requests[id]))
				p._choice("Accept",_act.bind("social.accept",{"to":id}))
				p._choice("Decline",_act.bind("social.decline",{"to":id}))
			for id in friends:
				p._choice("%s · %s" % [friends[id],("Online · "+str(presence[id])) if presence.has(id) else "Offline"],_person.bind(id))
			if friends.is_empty(): p._line("Your friends list is empty.")
		"chat":
			for msg in s.get("mail",[]):
				if msg.peer == selected and not msg.has("group"): _message(p,"You" if msg.out else friends.get(selected,"Player"),msg.text,int(msg.at),msg.out)
			var edit := _entry(p,"Write a message",selected)
			p._choice("Send",func(): _act("social.message",{"to":selected,"text":edit.text}))
			for reply in ["Omw","Library?","Rent paid ✅","Want to hang out?"]:
				p._choice(reply,_act.bind("social.message",{"to":selected,"text":reply}))
			for it in st.get("school",{}).get("items",[]):
				if str(it.get("kind",""))=="": p._choice("Study together · "+str(it.code),_act.bind("social.study",{"to":selected,"code":it.code}))
			var pos: Vector3 = main.player.global_position
			for id in loop.venues:
				if Vector2(pos.x,pos.z).distance_to(loop.pins[loop.venues[id].name])<200:
					p._choice("Check in together · "+str(loop.venues[id].name),_act.bind("social.outing",{"to":selected,"venue":id}))
			if st.get("lease","")=="":
				if st.get("housing",{}).get("group","")=="":
					p._choice("Start a housing group",_act.bind("housing.group_create"))
				else: p._choice("Invite to housing group",_act.bind("housing.group_invite",{"who":selected}))
			p._choice("Report last received message",_act.bind("social.report",{"to":selected}))
			p._choice("Block player",_act.bind("social.block",{"to":selected}))
		"group":
			p._line("Only friends on your shared lease receive these messages.")
			for msg in s.get("mail",[]):
				if msg.has("group") and msg.group==st.get("lease",""): _message(p,"You" if msg.out else friends.get(msg.peer,"Roommate"),msg.text,int(msg.at),msg.out)
			if st.get("lease","")!="":
				var edit := _entry(p,"Message your roommates","group")
				p._choice("Send to roommates",func(): _act("social.group_message",{"text":edit.text}))
				for reply in ["Omw","Library?","Rent paid ✅"]: p._choice(reply,_act.bind("social.group_message",{"text":reply}))
		"rent": _rent(p,st)
		"graduation": _graduation(p,st)

func _pin_goal(item: Dictionary, p: Node) -> void:
	if main.features.has("smartphone"):
		var smart = main.features.smartphone
		smart.pin = {"place":item.place,"pin":item.pin}
		smart.open_app("Map")
	else:
		p.panel.hide()
		main.features.minimap.open_full(true)

func _rent(p: Node, st: Dictionary) -> void:
	var h: Dictionary = st.get("housing",{})
	for invite in h.get("invites",[]):
		p._choice("Join housing group "+str(invite.code),_act.bind("housing.group_join",{"group":invite.group}))
	if st.get("lease","")=="":
		p._line("Sign together after everyone joins the group. The leader signs at the leasing desk.")
		p._choice("Find roommates",open.bind("friends"))
		return
	var unit: Dictionary = st.units[st.lease]
	var t = Housing.type_of_unit(main.features.housing.rd,st.lease)
	p._line(main.features.housing.home().get("name",st.lease))
	for id in unit.occupants:
		var status: Dictionary = st.get("rent",{}).get(id,{})
		if id==st.id: status = {"name":st.name,"owed":h.owed,"next_due":h.next_due}
		var label := "Awaiting update"
		if status.has("owed"):
			label = ("$%.2f due" % (status.owed/100.0)) if status.owed>0 else ("Payment pending" if status.next_due <= Clock.unix() else "Paid")
		p._line("%s   ·   $%.2f per bed   ·   %s" % [status.get("name","Roommate"),Housing.share_of(t,unit.occupants,id)/100.0,label])
	p._line("Next rent date · "+Loop.College.label(h.next_due))
	if h.get("prepaid",0)>0: p._line("Move-in credit on your next bill · $%.2f" % (h.prepaid/100.0))
	if h.owed>0: p._choice("Pay rent",_act.bind("housing.pay"))

func _graduation(p: Node, st: Dictionary) -> void:
	var sch: Dictionary = st.get("school",{})
	var s: Dictionary = st.get("social",{})
	var degrees: Array = sch.get("degrees",[])
	var gpa := float(sch.get("qp10",0))/maxi(1,int(sch.get("att_cr",0)))/10
	if not degrees.is_empty(): gpa = float(degrees.back().gpa100)/100
	p._line("Degree conferred" if not degrees.is_empty() else ("You walked the stage!" if sch.get("walked",0)>0 else "Your journey so far"))
	p._line("GPA   %.2f\nLifetime wages   $%.2f\nWallet   $%.2f\nFriends made   %d" % [gpa,st.get("jobs",{}).get("earned",0)/100.0,st.money/100.0,s.get("made",0)])
	if not s.get("outings",[]).is_empty(): p._line("Outings together   %d" % s.outings.size())
	if s.has("ceremony"): p._line("Walked with friends · Semester %d" % s.ceremony)
	if econ.online() or not board.is_empty():
		if econ.online(): p._choice("Join rankings" if s.get("hidden",false) else "Opt out of rankings",_act.bind("social.ranking",{"hidden":not s.get("hidden",false)}))
		p._line("Top earners")
		for row in board.get("earned",[]): p._line("%s   $%.2f" % [row.name,row.score/100.0])
		p._line("Top GPA · Semester %d" % board_sem)
		for row in board.get("grades",[]): p._line("%s   %.2f" % [row.name,row.score])
		if board_sem>1: p._choice("Previous semester",func(): board_sem-=1; open("graduation"))
		if board_sem<Loop.College.now().semester: p._choice("Next semester",func(): board_sem+=1; open("graduation"))
	else: p._line("Semester rankings are available online.")

func _wake_at_home(home: Dictionary, dest: Vector3, owner: String) -> void:
	var chunk := "in_LOFTS_1900" if home.building=="lofts" else "in_HOUSING_"+str(home.building).to_upper()
	var street: Vector3 = home.door
	for building in main.features.housing.data.buildings:
		if building.id==home.building:
			street=Vector3(building.at[0],0,building.at[1])
			break
	var hold_key := "waking_"+owner
	C.hold(main,hold_key,true)
	main.player.global_position=street+Vector3.UP*0.2
	var deadline := Time.get_ticks_msec()+12000
	while session_id==owner and not main.streamer.is_ready([chunk]) and Time.get_ticks_msec()<deadline:
		await get_tree().create_timer(0.2).timeout
	if session_id==owner and main.streamer.is_ready([chunk]):
		main.player.global_position=dest+Vector3.UP*0.2
		main.player.velocity=Vector3.ZERO
	C.hold(main,hold_key,false)
