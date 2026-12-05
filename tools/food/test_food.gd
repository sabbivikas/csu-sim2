extends SceneTree

const Econ = preload("res://scripts/econ/econ.gd")
const Catalog = preload("res://scripts/food/catalog.gd")
const Props = preload("res://scripts/food/props.gd")
var failures := 0
var checks := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func _init() -> void:
	var data := Econ.load_data()
	var seed_player := Econ.new_player("p","Ada",1,data)
	var start := {"players":{"p":seed_player},"units":{},"groups":{}}
	var original := start.duplicate(true)
	var historical_orders := {}
	for venue in Catalog.Locations.ALL:
		var items := Catalog.items(venue)
		check(not items.is_empty(), "counter has a menu: " + venue)
		for row in items:
			var shape = Props.mesh(row[2])
			check(shape != null and shape.get_surface_count() > 0, "visible prop for " + str(row[0]))
			check(row[1] > 0, "positive catalog price")
			var order := {"venue":venue,"item":row[0],"price":1}
			if venue == "Barrio":
				var lunch := Time.get_unix_time_from_datetime_string("2026-12-04T17:15:00")
				var rejected := Econ.apply(start,"p","food.buy",order,lunch,data)
				check(not rejected.ok and rejected.error == "Barrio has no current service.", "closed Barrio: " + str(row[0]))
				check(rejected.world == original and start == original and rejected.events.is_empty(), "closed order has no effect: " + str(row[0]))
				historical_orders[row[0]] = true
				continue
			var bought := Econ.apply(start,"p","food.buy",order,10,data)
			check(bought.ok,"buy " + str(row[0]))
			if not bought.ok: continue
			var customer: Dictionary = bought.world.players.p
			check(customer.money == seed_player.money - row[1], "ignore client price")
			check(customer.ledger.size() == 1 and customer.ledger[0][1] == -row[1], "one receipt")
			check(customer.meal.name == row[0] and customer.meal.shape == row[2],"right meal")
			check(not Econ.apply(bought.world,"p","food.buy",order,11,data).ok,"full hands")
			var saved: Dictionary = JSON.parse_string(JSON.stringify(bought.world))
			var eaten := Econ.apply(saved,"p","food.eat",{},12,data)
			check(eaten.ok and not eaten.world.players.p.has("meal"),"consume saved meal")
			check(eaten.world.players.p.money == customer.money,"eat without another charge")
			check(not Econ.apply(eaten.world,"p","food.eat",{},13,data).ok,"no double consumption")
	check(historical_orders.size() == 6, "six distinct historical Barrio orders exercised")
	check(seed_player.ledger.is_empty() and not seed_player.has("meal"),"original world unchanged")
	check(not Econ.apply(start,"p","food.buy",{"venue":"bad","item":"unknown"},10,data).ok,"unknown menu")
	seed_player.money = 0
	var rows := Catalog.items("Subway")
	if not rows.is_empty():
		var fail := Econ.apply(start,"p","food.buy",{"venue":"Subway","item":rows[0][0]},10,data)
		check(not fail.ok and fail.world == start, "insufficient funds, no side effects")
	print("FOOD TEST %d checks, %d failed" % [checks,failures])
	quit(int(failures > 0))
