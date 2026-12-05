extends RefCounted
## polish: the new dining-room doors, lighting and hours labels read the same public service calendars as checkout.
const Campus := preload("res://data/food/status_campus.gd")
const Street := preload("res://data/food/status_storefronts.gd")

static func register(places: Dictionary) -> void:
	for venue in Street.VENUES:
		var store: Dictionary = Street.VENUES[venue]
		var campus: Dictionary = Campus.VENUES.get(venue, {})
		var hours: Dictionary = places.get(campus.get("key", venue), {}).duplicate(true)
		hours.name = venue
		hours.week = store.week
		hours.exists = store.state == "active"
		places["food:" + venue] = hours
