extends SceneTree
## Launch through test_economy.sh to use a disposable user directory.
const Wallet = preload("res://scripts/features/economy.gd")
const Purchases = preload("res://scripts/life/purchases.gd")
const Shelf = preload("res://scripts/life/commerce/catalog.gd")
const UI = preload("res://scripts/ui/common.gd")
const Calendar = preload("res://scripts/life/calendar.gd")
class Player extends CharacterBody3D:
	var frozen := false
class Game extends Node:
	var features := {}
	var player := Player.new()
	var _hud_layer := CanvasLayer.new()
	var _hud_scale := 1.0
	func _is_phone() -> bool: return false # main's polish: ui/common.gd asks every dialog's game
	var _args := {}
	var _playable_ms := 0
class Service extends Node:
	var calendar := Calendar.new()
	func upcoming(id: String, now: int) -> Array: return calendar.upcoming(id, now)
	func game_at(id: String, now: int) -> Dictionary: return calendar.current(id, now)
class TestNet extends Node:
	var acct_id := "one"
	var acct_ok := true
	var url := "test://downtown"
	var position_ready := true
	var wire := []
	func connected() -> bool: return true
	func refresh_position() -> bool: return position_ready
	func send_text(msg: String) -> bool:
		wire.append(JSON.parse_string(msg))
		return true

var main := Game.new()
var life := Service.new()
var net := TestNet.new()
var wallet: Wallet
var shop: Purchases
var checks := 0
var failures := 0

func _init() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", label)

func attach(offline: bool) -> void:
	if shop:
		shop.panel.free()
		shop.free()
		wallet.free()
	wallet = Wallet.new()
	main.add_child(wallet)
	wallet.main = main
	main.features.economy = wallet
	if offline:
		wallet._go_offline("isolated test")
	else:
		wallet.net = net
		wallet._on_session({"st":{"money": 5000}})
	shop = Purchases.new()
	main.add_child(shop)
	shop.setup(main, life)

func buy_first() -> void:
	for button in shop.choices.get_children():
		if button is Button and not button.disabled:
			button.pressed.emit()
			await process_frame
			return
	check(false, "expected an enabled price")

func run() -> void:
	var profile := OS.get_environment("CSU_LIFE_TEST_PROFILE")
	if profile == "" or not OS.get_user_data_dir().begins_with(profile + "/"):
		printerr("Use tools/life/test_economy.sh with its disposable profile.")
		quit(2)
		return
	root.add_child(main)
	main.add_child(life)
	main.add_child(net)
	main.add_child(main.player)
	main.add_child(main._hud_layer)
	main.player.global_position = Vector3(-1664.5,124.8,-659.6)
	Clock.set_local("2026-12-05T12:00")
	var event := "rockhall-2026-12-05"
	attach(true)
	var initial := wallet.money()
	check(not Shelf.near("rockhall",true,Vector3(-1660,0,-656)), "plaza cannot sell a museum ticket")
	check(not shop.has_ticket("rockhall", event), "new account at gate")
	shop.open_kiosk("rockhall")
	check(shop.stats().open, "walk-up kiosk opened")
	check(shop.choices.get_children().any(func(c): return c is Label and "CLE VIP" in c.text and "college students" in c.text), "museum eligibility shown as information")
	check(shop.choices.get_children().filter(func(c): return c is Button).size()==1, "only CSU student admission is a purchase control")
	await buy_first()
	check(shop.ticket_section("rockhall", event) == "student", "paid admission unlock")
	check(wallet.money() == initial-4000, "real savings debited")
	check(wallet.me().ledger.back()[1] == -4000, "real ledger")
	var order_id: String = wallet.me().life_orders.keys()[0]
	var p := {"catalog": Shelf.version(), "order_id":order_id,"venue":"rockhall","event_id":event,"item":"student"}
	wallet.request("life.ticket", p)
	check(wallet.money() == initial-4000 and wallet.me().ledger.size() == 1, "offline replay")
	shop.panel.hide()
	attach(true)
	check(shop.has_ticket("rockhall", event) and wallet.money()==initial-4000, "restart from csu.econ.v1")
	check(not shop.has_ticket("rocket", event), "other gate refused")
	Clock.set_local("2026-12-25T12:00")
	shop.open_kiosk("rockhall")
	check(Shelf.rows("rockhall","rockhall-2026-12-25",true,int(Clock.unix())).is_empty(), "Christmas closed")
	shop.panel.hide()
	Clock.set_local("2027-01-18T09:30")
	shop.open_kiosk("rockhall")
	await buy_first()
	check(shop.has_ticket("rockhall","rockhall-2027-01-18") and wallet.money()==initial-4000, "free date issues actual admission")
	shop.panel.hide()
	await sports()
	await dated_presale()
	Clock.set_local("2026-12-05T12:00")
	main.player.global_position = Vector3(-1664.5,124.8,-659.6)
	var saved: Dictionary = UI.load_json(Wallet.STORE)
	attach(false)
	shop.open_kiosk("rockhall")
	check(not shop._compatible() and net.wire.is_empty(), "older relay cannot sell")
	wallet._on_session({"st":{"life_catalog": Shelf.version(), "money":5000}})
	net.position_ready = false
	await buy_first()
	check(net.wire.is_empty() and not shop.journal.entry.is_empty(), "journal before ordered position")
	net.position_ready = true
	shop._process(1.0)
	check(net.wire.size() == 1 and wallet.money()==5000 and not shop.has_ticket("rockhall",event), "online sends intent only")
	var first: Dictionary = net.wire[0]
	shop.panel.hide()
	attach(false)
	wallet._on_session({"st":{"life_catalog": Shelf.version(), "money":5000}})
	shop._process(1.0)
	check(net.wire.size() == 2 and net.wire[1].p == first.p, "restart replays same durable ID")
	var st := {"id":"one","life_catalog":Shelf.version(),"money":1000,"life_tickets":{event:{"venue":"rockhall","section":"student","label":"CSU student admission · Viking Card"}}}
	wallet._on_msg({"t":"res","rid":net.wire.back().rid,"ok":true,"st":st})
	await process_frame
	check(shop.journal.entry.is_empty() and wallet.money()==1000 and shop.has_ticket("rockhall",event), "only server state opens gate")
	shop.panel.hide()
	wallet._on_msg({"t":"st","st":st.merged({"money":5000}, true)})
	net.position_ready = false
	shop.open_phone()
	shop._browse("guardians")
	await buy_first()
	check(net.wire.size() == 3 and net.wire.back().p.channel == "phone", "remote phone sends without an ordered position")
	check(not shop.has_ticket("guardians", shop.selected_event), "phone waits for authoritative ticket")
	check(UI.load_json(Wallet.STORE) == saved, "online never writes offline account")
	shop.panel.hide()
	shop.Rules.position = Callable()
	main.queue_free()
	await process_frame
	await process_frame
	print("LIFE ECONOMY: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func sports() -> void:
	var rows: Array = Shelf.read_file("schedules").get("games", [])
	life.calendar.load_schedule(rows)
	var verified := {}
	for g in rows:
		if verified.has(g.team) or g.season_type != "regular" or not Calendar.playable_fixture(g): continue
		var opens := Calendar.opens(g)
		var sections := Shelf.rows(g.venue,g.id,true,opens)
		var snacks := Shelf.rows(g.venue,g.id,false,opens)
		if not sections.any(func(s): return s.get("price_cents") != null and s.price_cents < wallet.money()): continue
		if snacks.any(func(s): return s.has("eligible_game_ids")): continue
		var priced := snacks.filter(func(s): return s.get("price_cents") != null)
		if priced.is_empty(): continue
		var before := wallet.money()
		var section_price := int(sections.filter(func(s): return s.price_cents != null)[0].price_cents)
		Clock._offset_s = opens + 1 - Time.get_unix_time_from_system()
		var offices: Dictionary = Shelf.catalog.venues[g.venue].box_offices
		var office: Dictionary = offices.values()[0].duplicate()
		office.office_id = offices.keys()[0]
		var a: Array = office.point
		main.player.global_position = Vector3(a[0],a[1],a[2])
		shop.open_seller(g.venue, office)
		for i in shop.games.item_count:
			if shop.games.get_item_metadata(i) == g.id:
				shop.games.select(i)
				shop.games.item_selected.emit(i)
				break
		await buy_first()
		check(shop.has_ticket(g.venue,g.id), "event ticket via kiosk")
		shop.panel.hide()
		a = Shelf.catalog.venues[g.venue].concession
		main.player.global_position = Vector3(a[0],a[1],a[2])
		shop.open_concessions(g.venue)
		await buy_first()
		check(wallet.me().get("meal",{}).get("venue") == g.venue, "concession enters regular food inventory")
		check(wallet.money() == before-section_price-int(priced[0].price_cents), "ordinary ticket and food debits")
		for promo in Shelf.catalog.teams[g.team].concessions:
			if promo.has("eligible_game_ids"):
				check(Shelf.offer(g.venue,g.id,promo.id,false,opens).is_empty(), "promotion excluded on ordinary date")
		wallet.request("food.eat", {})
		check(wallet.me().get("meal",{}).is_empty(), "eat regular stadium meal")
		shop.panel.hide()
		verified[g.team] = true
		print("Tested ",g.team," ",g.id," ",section_price," + ",priced[0].price_cents," cents")
	check(verified.size()==4, "all four teams have an ordinary priced concession and ticket")
	for team in Shelf.catalog.teams:
		for row in Shelf.catalog.teams[team].concessions:
			for id in row.get("eligible_game_ids", []):
				var g: Dictionary = Shelf.catalog.events[id]
				check(not Shelf.offer(g.venue,id,row.id,false,int(g.opens)).is_empty(), "eligible promotion fixture")
				check(Shelf.offer(g.venue,id,row.id,false,int(g.ends)).is_empty(), "promotion closes at event end")

func dated_presale() -> void:
	Clock.set_local("2026-12-05T12:00")
	const ID := "guardians-853879"
	main.player.global_position = Vector3.ZERO
	shop.open_phone()
	check(shop.screen == "wallet" and shop.panel.visible, "phone opens away from venues")
	shop._browse("guardians")
	check(shop.selected_event == ID, "first published Cleveland home date selected in December")
	check(shop.games.get_item_text(0).begins_with("2027-04-01 · Time TBD"), "untimed game displays published date")
	check("Simulated advance ticket" in shop.balance.text, "advance ticket explicitly labeled")
	var published := life.calendar.games.filter(Calendar.dated_presale)
	check(shop.games.item_count == published.size() and published.size() == 81, "81 announced dates in December kiosk")
	var before := wallet.money()
	var probe := {"catalog":Shelf.version(),"venue":"guardians","event_id":ID,"item":"lower_bleachers","order_id":"invalid"}
	for invalid in [{"channel":"counter"},{"channel":"assisted_mobile"},{"channel":"phone","office_id":"left_field"},{"channel":"elsewhere"},{"channel":"phone","cents":1},{"channel":"phone","venue":"browns"}]:
		var attempt := probe.merged(invalid, true)
		wallet.request("life.ticket", attempt)
	check(wallet.money() == before and not shop.has_ticket("guardians", ID), "invalid origins refused offline")
	await process_frame
	await buy_first()
	check(shop.ticket_section("guardians", ID)=="lower_bleachers" and wallet.money()==before-2202, "advance sale and debit")
	var p := {"catalog":Shelf.version(),"venue":"guardians","event_id":ID,"item":"lower_bleachers","order_id":"another"}
	wallet.request("life.ticket",p)
	check(wallet.money()==before-2202, "second intent cannot debit again")
	shop.panel.hide()
	attach(true)
	check(shop.has_ticket("guardians",ID), "saved advance ticket restored")
	shop.open_phone()
	check(shop.choices.find_children("*","Label",true,false).any(func(c): return "bleachers" in c.text.to_lower()), "phone shows restored ticket section")
	shop.panel.hide()

	var cutoff := int(Shelf.catalog.presales[ID].until)
	check(cutoff == Time.get_unix_time_from_datetime_string("2027-04-01T04:00:00"), "midnight Cleveland in daylight time")
	check(not Shelf.offer("guardians",ID,p.item,true,cutoff-1).is_empty(), "last presale second")
	check(Shelf.offer("guardians",ID,p.item,true,cutoff).is_empty(), "midnight stops sales")
	check(not life.upcoming("guardians",cutoff).any(func(g): return g.id==ID), "expired date removed from kiosk")
	check(life.game_at("guardians",cutoff+13*3600).is_empty(), "holding a ticket cannot open the gate on the untimed day")
	var counter: Array = Shelf.catalog.venues.guardians.concession
	main.player.global_position = Vector3(counter[0], counter[1], counter[2])
	Clock.set_local("2027-04-01T13:00")
	var held := wallet.me().duplicate(true)
	wallet.request("life.concession", {"catalog":Shelf.version(),"venue":"guardians","event_id":ID,"item":"hot_dog","order_id":"food"})
	check(wallet.me()==held, "no food or debit at genuine counter while start unknown")

	# Exercise the gate after a later schedule import using the same official fixture ID.
	var game: Dictionary = published.filter(func(g): return g.id==ID)[0].duplicate(true)
	game.start = cutoff + 13 * 3600
	life.calendar.load_schedule([game])
	var active: Dictionary = life.game_at("guardians", game.start)
	check(active.get("id")==ID and shop.ticket_section("guardians",active.id)=="lower_bleachers", "published start honors original section")
