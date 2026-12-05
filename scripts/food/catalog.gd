extends RefCounted

const Locations = preload("res://data/food/locations.gd")
const Retail = preload("res://data/food/retail.gd")
const Campus = preload("res://data/food/campus.gd")

static func items(venue: String) -> Array:
	if not Locations.ALL.has(venue):
		return []
	return Campus.ITEMS.get(venue, Retail.ITEMS.get(venue, []))

static func title(venue: String) -> String:
	if venue.begins_with("market_"):
		return "Viking Marketplace · Station %d" % (venue.right(1).to_int()+1)
	return {"starbucks":"Starbucks", "chick_fil_a":"Chick-fil-A", "viking_express":"Viking Express"}.get(venue,venue)

static func lookup(venue: String, item_name: String) -> Array:
	for item in items(venue):
		if item[0] == item_name:
			return item
	return []

static func dollars(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]
