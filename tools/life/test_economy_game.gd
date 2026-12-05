extends SceneTree
## The caller starts a disposable loopback D1 relay and an isolated native game at a street gate.
var errors := []
var deadline := 0
func _init() -> void:
	run.call_deferred()

func until(predicate: Callable, label: String) -> bool:
	deadline = Time.get_ticks_msec() + 45000
	while not predicate.call():
		if Time.get_ticks_msec() >= deadline:
			printerr("Game checkout failed at ", label, " ", errors)
			quit(1)
			return false
		await process_frame
	return true

func enabled_offer(shop: Node) -> Button:
	for button in shop.choices.get_children():
		if button is Button and not button.disabled: return button
	return null

func walk_to(player: CharacterBody3D, target: Vector3, reach := .35) -> bool:
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end:
		var delta := target - player.global_position
		delta.y = 0
		if delta.length() < reach:
			player.drive = Vector3.ZERO
			return true
		player.drive = delta.normalized()*3
		await physics_frame
	printerr("Failed to reach service point ", target, " from ", player.global_position, " frozen=",player.frozen)
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		printerr("Contact ",hit.get_collider().get_path()," normal ",hit.get_normal())
	quit(1)
	return false

func run() -> void:
	var profile := OS.get_environment("CSU_LIFE_TEST_PROFILE")
	var addr := OS.get_environment("CSU_LIFE_TEST_URL")
	if profile == "" or not OS.get_user_data_dir().begins_with(profile+"/") or not addr.begins_with("ws://127.0.0.1:") or not ("--server=" + addr) in OS.get_cmdline_user_args():
		quit(2)
		return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var main = current_scene
	var wallet = main.features.economy
	main.features.net.econ_msg.connect(func(m):
		if m.get("ok") == false: errors.append(m.get("err")))
	if not await until(func(): return wallet.online(), "account"): return
	var life = main.features.downtown.part.get_node("Life")
	var shop = life.purchases
	var id := OS.get_environment("CSU_LIFE_TEST_VENUE")
	var event := OS.get_environment("CSU_LIFE_TEST_EVENT")
	var museum = life.get_node("museum")
	var arenas = life.get_node("arenas")
	var kiosk: Button = museum._button if id == "rockhall" else arenas.use
	if not await until(func(): return kiosk.visible and not kiosk.disabled and not main.player.frozen and (id == "rockhall" or arenas.action=="queue"), "street ticket control"): return
	if life.has_ticket(id,event):
		quit(1)
		return
	kiosk.pressed.emit()
	if id == "rockhall":
		if not await until(func(): return museum.stats().inside, "public lobby"): return
		if not await walk_to(main.player, museum._rooms.global_position + museum.Lobby.DESK, 1.3): return
		if not await until(func(): return "Talk to Mara" in museum.stats().prompt, "inside seller"): return
		kiosk.pressed.emit()
	else:
		var office = arenas.offices[id]
		if not await until(func(): return office.lined_up and office.ahead == 0, "seller calls next"): return
		if not await walk_to(main.player, office.to_global(arenas.Office.WINDOW)): return
		if not await until(func(): return arenas.action=="seller", "reach speaking window"): return
		kiosk.pressed.emit()
	if not await until(func(): return shop.panel.visible, "menu"): return
	if id != "rockhall":
		for i in shop.games.item_count:
			if shop.games.get_item_metadata(i) == event:
				shop.games.select(i)
				shop.games.item_selected.emit(i)
				break
	# Wait through any initial shard handoff and complete an idle menu browse.
	await create_timer(11).timeout
	if not await until(func(): return enabled_offer(shop) != null and wallet.online(), "enabled price"):
		printerr("Seller state: ", shop.stats(), " relay catalog ",wallet.me().get("life_catalog")," game catalog ",shop.Shelf.version())
		for choice in shop.choices.get_children():
			if choice is Label or choice is Button:
				printerr(choice.text)
		return
	var buy: Button = enabled_offer(shop)
	if not buy or shop.selected_event != event:
		printerr("No purchasable section for ", event, " ", shop.stats(), " server ", wallet.me().get("life_catalog"), " client ", shop.Shelf.version(), " rows ", shop.Shelf.rows(id,shop.selected_event,true,int(Clock.unix())))
		quit(1)
		return
	var money: int = wallet.money()
	var ledger_size: int = wallet.me().ledger.size()
	buy.pressed.emit()
	if not await until(func(): return shop.has_ticket(id,event), "D1 ticket"): return
	var debit: int = -int(wallet.me().ledger.back()[1])
	if debit != int(OS.get_environment("CSU_LIFE_SECTION_CENTS")) or wallet.me().ledger.size() != ledger_size+1 or wallet.money() != money-debit:
		printerr("Wallet did not match receipt")
		quit(1)
		return
	shop.close.pressed.emit()
	var enter: Button = museum._button if id == "rockhall" else arenas.use
	if id == "rockhall":
		var origin: Vector3 = museum._rooms.global_position
		if not await walk_to(main.player, origin+Vector3(0,4.8,20.4)): return
		if not await walk_to(main.player, origin+museum.Lobby.SCANNER): return
		if not await until(func(): return enter.visible and enter.text=="Scan gallery ticket", "museum scanner"): return
	else:
		var office = arenas.offices[id]
		if not await until(func(): return arenas.handoff.get("event_id")==event and not main.player.frozen, "leave staffed window"): return
		for waypoint in [arenas.Office.STEP_BACK, arenas.Office.WINDOW_EXIT, arenas.Office.SCAN]:
			if not await walk_to(main.player, office.to_global(waypoint)): return
		if not await until(func(): return arenas.action=="gate", "paid gate"): return
	enter.pressed.emit()
	if id != "rockhall":
		if not await until(func(): return shop.panel.visible and shop.screen=="gate","show ticket"): return
		shop.choices.get_child(-1).pressed.emit()
	if not await until(func(): return museum.stats().scanned if id == "rockhall" else arenas.admitted == id, "walk-in"): return
	print("PASS Godot street kiosk → D1 → paid gate ", id, " ", event, " section ", shop.ticket_section(id,event), " cents ",debit)
	if id != "rockhall":
		var target: Vector3 = arenas.arena.to_global(arenas.arena.anchors.concessions)
		var sample: Array = shop.Shelf.CONCESSIONS[id]
		if target.distance_to(Vector3(sample[0],sample[1],sample[2])) > 0.05:
			printerr("Service point differs from built counter: ", target, " vs ", sample)
			quit(1)
			return
		var end := Time.get_ticks_msec() + 30000
		while Time.get_ticks_msec() < end:
			var delta: Vector3 = target - main.player.global_position
			delta.y = 0
			if delta.length()<1.8: break
			main.player.drive = delta.normalized()*2.4
			await physics_frame
		main.player.drive = Vector3.ZERO
		if not await until(func(): return arenas.use.visible and arenas.use.text=="Concessions", "walk to counter"): return
		arenas.use.pressed.emit()
		if not await until(func(): return shop.panel.visible and not shop.ticket and wallet.online() and enabled_offer(shop)!=null, "open concession price"): return
		enabled_offer(shop).pressed.emit()
		if not await until(func(): return wallet.me().get("meal",{}).get("venue")==id,"receive paid food"): return
		var snack_cents := int(OS.get_environment("CSU_LIFE_SNACK_CENTS"))
		if wallet.money() != money-debit-snack_cents or wallet.me().ledger.size()!=ledger_size+2:
			printerr("Incorrect ticket and concession total at ", id)
			quit(1)
			return
		print("PASS Godot concourse ", id, " ", wallet.me().meal.name, " ", snack_cents, " cents; balance ",money," → ",wallet.money())
		shop.panel.hide()
	main.queue_free()
	await process_frame
	await process_frame
	quit()
