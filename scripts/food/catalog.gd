extends RefCounted

const Signatures = preload("res://scripts/food/signatures.gd")
const Locations = preload("res://data/food/locations.gd")
const Retail = preload("res://data/food/retail.gd")
const Campus = preload("res://data/food/campus.gd")

static func items(venue: String) -> Array:
	if not Locations.ALL.has(venue):
		return []
	var servings := Signatures.items(venue)
	return Campus.ITEMS.get(venue, Retail.ITEMS.get(venue, [])) if servings.is_empty() else servings

static func title(venue: String) -> String:
	if venue.begins_with("market_"):
		var concepts := ["Home & Grill", "Pizza & Pasta", "Choolaah, Vegan & Soup", "Deli, Salad, Fruit & Dessert"]
		return "Viking Marketplace · " + concepts[venue.right(1).to_int()]
	return {"starbucks":"Starbucks", "chick_fil_a":"Chick-fil-A", "viking_express":"Viking Express"}.get(venue,venue)

static func lookup(venue: String, item_name: String) -> Array:
	for item in items(venue):
		if item[0] == item_name:
			return item
	return []

static func dollars(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]
