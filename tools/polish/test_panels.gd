extends Node
## polish: run the actual UI in an offline game. Use --touch --tour=panels
## --tour-script=res://tools/polish/test_panels.gd with a portrait phone resolution.
var main: Node
var which: String
var out_dir: String
var errors := 0
var rows := []

func _ready() -> void:
	run.call_deferred()

func inspect(label: String, panel: Control) -> void:
	for i in 4: await get_tree().process_frame
	var screen := get_viewport().get_visible_rect().grow(1)
	var rect := panel.get_global_rect()
	var issues := []
	if not panel.is_visible_in_tree(): issues.append("hidden")
	if not screen.encloses(rect): issues.append("panel bounds")
	for button in panel.find_children("*","BaseButton",true,false):
		if not button.is_visible_in_tree(): continue
		var bounds: Rect2 = button.get_global_rect()
		var parent: Node = button.get_parent()
		var scroll: ScrollContainer
		while parent and parent != panel:
			if parent is ScrollContainer: scroll = parent
			parent = parent.get_parent()
		if not scroll and not screen.encloses(bounds):
			issues.append("button bounds: " + button.text.left(38))
		elif scroll and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and bounds.size.x > scroll.size.x + 1:
			issues.append("button width: " + button.text.left(38))
	rows.append([label,str(rect),issues])
	print("PANEL ",JSON.stringify(rows.back()))
	errors += issues.size()

func run() -> void:
	if OS.has_feature("web") and not JavaScriptBridge.eval("location.hostname === '127.0.0.1'", true): return
	while main._playable_ms < 0: await get_tree().process_frame
	if main._args.get("server") != "off":
		get_tree().quit(1)
		return
	var f: Dictionary = main.features
	var school = f.school
	var ui = school.ui
	school.set_process(false)
	# The housing gate and long timetable use the same show_view as live school.
	var view := {"mode":"main","hidden":false,"head":"Classes · find housing first","body":"Housing instructions","buttons":[],"room":"","foot":"","mini":"Classes","housing_locked":true}
	ui.show_view(view)
	await inspect("Classes housing hint",ui.mini)
	if ui.panel.visible or ui.mini.text.count("\n") != 1 or ui.mini.size.y > 58: errors += 1
	view.hidden = true
	ui.show_view(view)
	await inspect("Classes tab",ui.mini)
	# A separate instance shows enrolled states while the real offline account keeps its lease status.
	ui = preload("res://scripts/school/ui.gd").new()
	ui.build(main._hud_layer,school,main._hud_scale)
	view.erase("housing_locked")
	view.hidden = false
	view.body = "A course description\n".repeat(45)
	ui.show_view(view)
	await inspect("Classes week and grades",ui.panel)
	await inspect("Classes close tab",ui.mini)
	view.mode = "type"
	view.body = ""
	view.levels = [["undergrad","Undergraduate","Choose your degree level."]]
	ui.show_view(view)
	await inspect("Degree selection",ui.panel)
	view.mode = "subject"
	view.subjects = [["BIO","Biology"]]
	view.buttons = [["Back","back"]]
	ui.show_view(view)
	await inspect("Subject selection",ui.panel)
	view.hidden = true
	ui.show_view(view)
	ui.queue_free()
	f.polish_mobile.button.pressed.emit()
	await inspect("Campus menu and Viking Run",f.polish_mobile.panel)
	f.polish_mobile._close()
	for tab in ["Controls","Display","Sound","Online","Extras"]:
		f.settings.open()
		f.settings._show_tab(tab)
		await inspect("Settings " + tab,f.settings._panel)
		f.settings.close()
	f.housing.open_listings()
	await inspect("Housing listings",f.housing._panel)
	f.housing.close()
	f.jobs.open_panel()
	await inspect("Job listings",f.jobs._panel)
	f.jobs.close_panel()
	f.budget.toggle()
	await inspect("Budget",f.budget._panel)
	f.budget.toggle()
	f.onboarding._show_find()
	await inspect("Housing introduction",f.onboarding._panel)
	f.onboarding._panel.hide()
	f.account.open_recover()
	await inspect("Account recovery",f.account._rec_panel)
	f.account._close_recover()
	# A display-only test value. Never copy, save or submit a credential.
	var previous: Dictionary = f.account._acct
	f.account._acct = {"code":"DEMODEMODEMODEMO"}
	main._args["acct-show"] = true
	f.account._show_code()
	await inspect("New account code",f.account._code_panel)
	f.account._code_panel.queue_free()
	f.account._code_panel = null
	f.account._acct = previous
	f.account._hold(false)
	f.minimap.open_full(true)
	await inspect("Full map",f.minimap._full)
	f.minimap.open_full(false)
	f.avatar.open_editor()
	await inspect("Character",f.avatar.editor)
	f.avatar.editor.hide()
	main.player.frozen = false
	f.school.exam_ui.open("Practice", [{"s":"Choose the correct answer.","c":["One","Two","Three","Four"]}], 60.0, func(_a): pass)
	await inspect("Exam",f.school.exam_ui.box)
	f.school.exam_ui.close()
	f.food.set_process(false) # Keep the offline menu open while checking its layout.
	f.food.nearby = "gochu"
	f.food._interact()
	for i in 3: await get_tree().process_frame
	var popup: Window = f.food.panel
	var origin := Vector2i.ZERO if popup.is_embedded() else get_window().position
	var fits := Rect2i(origin,get_window().size).encloses(Rect2i(popup.position,popup.size))
	rows.append(["Food menu",str(popup.size),[] if fits and popup.visible else ["popup bounds or visibility"]])
	print("PANEL ", JSON.stringify(rows.back()))
	if not fits or not popup.visible: errors += 1
	popup.hide()
	# Build the chat control locally without connecting to a relay or sending a message.
	var chat := preload("res://scripts/net/chat_ui.gd").new()
	main._hud_layer.add_child(chat)
	chat.open_input()
	await inspect("Campus chat",chat)
	chat.close_input()
	chat.queue_free()
	f.graduation.set_process(false)
	f.graduation.info.text = "Commencement"
	f.graduation.info.show()
	f.graduation.bar.show()
	f.graduation.caption.text = "Welcome to commencement."
	f.graduation.caption.show()
	await inspect("Graduation",f.graduation.bar)
	await inspect("Ceremony captions",f.graduation.caption)
	f.graduation.bar.hide()
	f.graduation.caption.hide()
	f.ui.show_title()
	await inspect("Title",f.ui._title)
	print("PANEL TOTAL errors=",errors)
	if OS.has_feature("web"):
		var result := {"type":"panels","run":str(main._args.get("audit","panel-review")),"size":str(get_viewport().get_visible_rect().size),"errors":errors,"rows":rows}
		JavaScriptBridge.eval("fetch('/observations',{method:'POST', body:JSON.stringify(%s)})" % JSON.stringify(result),true)
	else:
		get_tree().quit(1 if errors else 0)
