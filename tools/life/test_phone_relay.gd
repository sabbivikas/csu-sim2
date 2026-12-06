extends SceneTree
## Invoked by test_economy_server.mjs --phone. Both launches use the same isolated account.
const EVENT := "cavaliers-0022601207"
const SECTION := "loudville"
const COST := 2600
var main: Node
var shop: Node
var wallet: Node
var arenas: Node

func _init() -> void:
	run.call_deferred()

func check(condition: bool, what: String) -> bool:
	if not condition:
		printerr("Phone integration failed: ", what)
		quit(1)
	return condition

func until(predicate: Callable, what: String) -> bool:
	var deadline := Time.get_ticks_msec() + 45000
	while not predicate.call():
		if Time.get_ticks_msec() >= deadline:
			return check(false, what)
		await process_frame
	return true

func control(text: String) -> Button:
	for b in shop.choices.get_children():
		if b is Button and not b.disabled and b.text.begins_with(text):
			return b
	return null

func picture(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.45).timeout
	RenderingServer.force_draw(false)
	var dir := ProjectSettings.globalize_path("res://shots/life/phone-relay/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_jpg(dir + name_ + ".jpg", 0.90) == OK, "save screenshot")

func move_to_gate(id: String) -> void:
	var office: Node3D = arenas.offices[id]
	main.player.global_position = office.to_global(arenas.Office.SCAN) + Vector3.UP * 0.1
	main.player.velocity = Vector3.ZERO
	arenas._update_prompt()

func refused(action: String, fields: Dictionary, expected: String) -> bool:
	var p := {"catalog":shop.Shelf.version(),"venue":"rocket","event_id":EVENT,"item":SECTION,"channel":"phone","order_id":"declined"}
	p.merge(fields, true)
	var money: int = wallet.money()
	var ledger: Array = wallet.me().ledger.duplicate(true)
	var tickets: Dictionary = wallet.me().get("life_tickets", {}).duplicate(true)
	await create_timer(0.35).timeout
	wallet.request(action, p)
	var result: Array = await wallet.result
	var ok := check(result[0] == action and result[1] == false and result[2] == expected
		and wallet.money() == money and wallet.me().ledger == ledger and wallet.me().get("life_tickets", {}) == tickets, "reject " + str(fields) + " (" + str(result[2]) + ")")
	if ok:
		print("PASS native relay refused ", fields, " · ", expected, " · account unchanged")
	return ok

func buy() -> bool:
	var origin: Vector3 = main.player.global_position
	var office: Node3D = arenas.offices.rocket
	var distance := origin.distance_to(office.global_position)
	if not check(distance > 100 and arenas._nearest_gate() == "", "offsite starting point"): return false
	if not await refused("life.ticket", {"venue":"guardians"}, "Unavailable for this event."): return false
	if not await refused("life.ticket", {"cents":1}, "Unsupported order field."): return false
	if not await refused("life.ticket", {"channel":"counter"}, "Unavailable through this channel."): return false
	shop.phone.pressed.emit()
	var phone = main.features.smartphone
	phone.tiles[phone.APPS.find("Tickets")].pressed.emit()
	var venue: Button
	for b in phone.choices.get_children():
		if b is Button and b.text.begins_with("Rocket Arena"): venue=b
	if not check(venue != null, "phone venue list"): return false
	venue.pressed.emit()
	if not check(shop.selected_event == EVENT and shop.channel == "phone", "published presale"): return false
	var row := control("Loudville")
	if not check(row != null, "priced section"): return false
	await picture("01-advance")
	var money: int = wallet.money()
	var entries: int = wallet.me().ledger.size()
	row.pressed.emit()
	if not await until(func(): return shop.receipt_shown and shop.has_ticket("rocket", EVENT), "server receipt"): return false
	if not check(wallet.money() == money - COST and wallet.me().ledger.size() == entries + 1 and wallet.me().ledger.back()[1] == -COST, "single catalog debit"): return false
	if not check(shop.ticket_section("rocket", EVENT) == SECTION and "$26.00" in shop.notice.text, "issued section and receipt"): return false
	await picture("02-receipt")
	print("PASS native offsite purchase ", roundi(distance), " m from Rocket ticket office · ", EVENT, " · ", money, " -> ", wallet.money(), " cents · one ledger debit")
	phone.close()
	move_to_gate("rocket")
	await create_timer(0.4).timeout
	arenas.use.pressed.emit()
	if not check(not shop.panel.visible and arenas.admitted == "" and "no home event" in arenas.message, "early gate closed"): return false
	print("PASS native early gate refused the ticket")
	return true

func scan() -> bool:
	if not check(shop.ticket_section("rocket", EVENT) == SECTION, "server ticket survived app restart"): return false
	shop.phone.pressed.emit()
	var phone = main.features.smartphone
	phone.tiles[phone.APPS.find("Tickets")].pressed.emit()
	var labels: Array[Node] = phone.choices.find_children("*", "Label", true, false)
	if not check(labels.any(func(l): return "Loudville" in l.text), "wallet shows purchased section"): return false
	await picture("03-wallet")
	phone.close()
	var snacks: Array = shop.Shelf.rows("rocket", EVENT, false, int(Clock.unix()))
	var snack: String = snacks.filter(func(row): return row.get("price_cents") != null)[0].id
	if not await refused("life.concession", {"item":snack}, "Unavailable through this channel."): return false
	if not await refused("life.concession", {"item":snack,"channel":"counter"}, "Walk to the service point."): return false
	move_to_gate("rocket")
	await create_timer(0.4).timeout
	arenas.use.pressed.emit()
	if not check(shop.screen == "gate" and shop.panel.visible and shop.screening.is_visible_in_tree(), "mobile pass and screening at scanner"): return false
	if not check(shop.greeting.text == shop.screening.GREETING and arenas.admitted == "", "attendant greets before entry"): return false
	await picture("04-bag-check")
	shop.gate_presented.emit("rocket", EVENT)
	if not check(arenas.admitted == "", "a matching ticket alone cannot skip screening"): return false
	shop.close.pressed.emit()
	shop.gate_presented.emit("rocket", EVENT)
	if not check(arenas.admitted == "" and not shop.screening.confirm("rocket", EVENT), "stepping away cancels screening"): return false
	arenas.use.pressed.emit()
	# Simulate leaving the scanner while the wallet is open. Presentation rechecks the actual gate.
	move_to_gate("guardians")
	var show := control("Show ticket")
	if not check(show != null, "wallet presentation button"): return false
	show.pressed.emit()
	if not check(arenas.admitted == "", "wrong venue refuses the valid pass"): return false
	move_to_gate("rocket")
	await create_timer(0.4).timeout
	arenas.use.pressed.emit()
	if not check(shop.panel.visible and shop.selected_event == EVENT, "correct event at correct gate"): return false
	if not await until(func(): return shop.greeting.text == shop.screening.READY, "attendant confirms the bag check"): return false
	shop.gate_presented.emit("rocket", EVENT)
	if not check(arenas.admitted == "" and shop.panel.visible, "screening alone cannot admit"): return false
	await picture("04-scanner")
	if not check(shop.panel.visible and control("Show ticket").is_visible_in_tree(), "visible mobile pass"): return false
	control("Show ticket").pressed.emit()
	if not check(arenas.admitted == "rocket" and arenas.event_id == EVENT and arenas.section == SECTION, "exact gate and section"): return false
	print("PASS native account restored · wallet showed Loudville · wrong scanner refused · Rocket gate admitted ", EVENT, " in ", SECTION)
	return true

func run() -> void:
	var url := OS.get_environment("CSU_LIFE_TEST_URL")
	var profile := OS.get_environment("CSU_LIFE_TEST_PROFILE")
	if not check(profile != "" and OS.get_user_data_dir().begins_with(profile + "/") and url.begins_with("ws://127.0.0.1:") and "--server=" + url in OS.get_cmdline_user_args(), "isolated loopback profile"): return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	main = current_scene
	wallet = main.features.economy
	if not await until(func(): return wallet.online() and main._playable_ms >= 0 and not main.player.frozen, "online account and playable scene"): return
	var life = main.features.downtown.part.get_node("Life")
	shop = life.purchases
	arenas = life.get_node("arenas")
	if not check(wallet.me().get("life_catalog") == shop.Shelf.version(), "matching server catalog"): return
	var ok := await buy() if OS.get_environment("CSU_PHONE_PHASE") == "buy" else await scan()
	main.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)
