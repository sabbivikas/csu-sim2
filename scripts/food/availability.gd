extends RefCounted
## Checkout, stock and diners share one Cleveland schedule. Source records live in data/food/status_*.
const Hours := preload("res://scripts/features/hours.gd")
const Campus := preload("res://data/food/status_campus.gd")
const Interiors := preload("res://data/food/status_interiors.gd")
const Storefronts := preload("res://data/food/status_storefronts.gd")
const Locations := preload("res://data/food/locations.gd")

static var _loaded := false
static var _schedules := {}
static var _meal_days := {}
static var _minute := -1
static var _open := {}
static var _period := ""

static func _load_schedules() -> void:
	if _loaded: return
	_loaded = true
	var hours := Hours.new()
	hours.load_data()
	for venue in Locations.ALL:
		var record: Dictionary = Campus.VENUES.get(venue, {}).duplicate()
		# The Public House is both a campus venue and a streetfront. Keep campus exceptions
		# and prefer the merchant's narrower walk-in schedule over its pickup hours.
		record.merge(Interiors.VENUES.get(venue, {}), true)
		record.merge(Storefronts.VENUES.get(venue, {}), true)
		if record.get("state", "") != "active": continue
		var campus_key := str(record.get("key", venue))
		var schedule: Dictionary = hours._parsed.get(campus_key, {}).duplicate()
		if record.has("week"):
			schedule["week"] = hours._parse_week(record.week)
			schedule.get_or_add("exists", true)
			schedule.get_or_add("days", {})
			schedule.get_or_add("periods", [])
			schedule.get_or_add("outside", "closed")
		if not schedule.is_empty() and schedule.exists:
			_schedules[venue] = schedule
	var meals: Dictionary = hours.place("viking_marketplace").get("meals", {})
	for days in meals:
		var periods := {}
		for period in meals[days]:
			periods[period] = hours._parse_spec(meals[days][period]).r
		for day in hours._day_range(days):
			_meal_days[day] = periods
	hours.free()

static func operating(venue: String) -> bool:
	_load_schedules()
	return _schedules.has(venue)

static func _refresh(at_unix: int) -> void:
	_load_schedules()
	var minute := floori(at_unix / 60.0)
	if minute == _minute: return
	_minute = minute
	_open.clear()
	_period = ""
	var local := Hours._local(at_unix)
	var minutes: int = local.hour * 60 + local.minute
	var meals: Dictionary = _meal_days.get(local.weekday, {})
	for period in meals:
		for span in meals[period]:
			if minutes >= span.x and minutes < span.y:
				_period = period
				return

static func open_at(venue: String, at_unix: int = -1) -> bool:
	if not operating(venue): return false
	var now := int(Clock.unix()) if at_unix < 0 else at_unix
	_refresh(now)
	if not _open.has(venue):
		_open[venue] = Hours.state_at(_schedules[venue], now) == "open" and (not venue.begins_with("market_") or _period != "")
	return _open[venue]

static func period_at(at_unix: int = -1) -> String:
	_refresh(int(Clock.unix()) if at_unix < 0 else at_unix)
	return _period

static func serves(venue: String, item_name: String, at_unix: int = -1) -> bool:
	if not open_at(venue, at_unix): return false
	return not venue.begins_with("market_") or not item_name.ends_with("entry") or item_name.to_lower().contains(_period)
