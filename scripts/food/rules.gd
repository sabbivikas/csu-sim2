extends RefCounted
## Offline economy domain. Prices always come from the catalog.
const Availability = preload("res://scripts/food/availability.gd")
const Catalog = preload("res://scripts/food/catalog.gd")

static func apply(world: Dictionary, pid: String, action: String, params: Dictionary, now: int, _data: Dictionary) -> Dictionary:
	var error := ""
	var player = world.players.get(pid)
	if player == null:
		error = "no such player"
	elif action == "food.buy":
		var venue := str(params.get("venue", ""))
		var item := Catalog.lookup(venue,str(params.get("item", "")))
		if not player.get("meal", {}).is_empty():
			error = "Finish your meal first."
		elif not Availability.operating(venue):
			error = "%s has no current service." % venue
		elif not Availability.serves(venue, str(params.get("item", "")), now):
			error = "The counter is closed or this meal is outside its serving period."
		elif item.is_empty():
			error = "Item unavailable."
		elif player.money < item[1]:
			error = "Not enough money."
		else:
			player.money -= int(item[1])
			player.ledger.append([now,-int(item[1]),"%s · %s" % [Catalog.title(venue),item[0]]])
			while player.ledger.size() > 50:
				player.ledger.pop_front()
			player.meal = {"venue":venue,"name":item[0],"shape":item[2]}
	elif action == "food.eat":
		if player.get("meal", {}).is_empty():
			error = "No meal to eat."
		else:
			player.erase("meal")
			player.last_meal_at = now
	else:
		error = "unknown action"
	return {"ok":error.is_empty(), "error":error, "world":world, "events":[]}
