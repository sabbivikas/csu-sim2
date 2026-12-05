extends RefCounted
const Calendar = preload("res://scripts/life/calendar.gd")
const Museum = preload("res://scripts/life/museum/hours.gd")
const Lobby := preload("res://scripts/life/museum/admissions.gd")
const OfficeHours := preload("res://scripts/life/sports/box_office_hours.gd")
static var museum: RefCounted
const CONCESSIONS := {
	"browns": [-2008.3524, 8, -340.0930], "guardians": [-849, 8, 804], "rocket": [-1055.2425, 8, 696.6258],
}
static var catalog := {}
static var fingerprint := ""

static func read_file(name: String) -> Dictionary:
	var path := "res://data/life/%s.json" % name
	if not FileAccess.file_exists(path):
		return {}
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

static func load_catalog() -> void:
	if not catalog.is_empty():
		return
	var venues := read_file("venues")
	for venue in venues.values():
		for office in venue.get("box_offices", {}).values():
			office.shifts = []
	var events := {}
	var presales := {}
	var games: Array = read_file("schedules").get("games", [])
	Calendar.mark_rocket_doubleheaders(games)
	for g in games:
		if Calendar.playable_fixture(g):
			for office in venues[g.venue].get("box_offices", {}).values():
				office.shifts.append_array(OfficeHours.shifts(g))
			events[g.id] = {"team": g.team, "venue": g.venue, "opens": Calendar.opens(g), "ends": Calendar.ends(g), "date":g.date}
		elif Calendar.dated_presale(g):
			presales[g.id] = {"team": g.team, "venue": g.venue, "until": Calendar.presale_until(g)}
	for id in venues:
		var entry: Array = venues[id].entrance
		venues[id].kiosk = [entry[0], 0, entry[1]]
		if id == "rockhall":
			var point := Vector3(entry[0], 0, entry[1]) + Lobby.OFFSET + Lobby.DESK
			venues[id].kiosk = [point.x, point.y, point.z]
		venues[id].concession = CONCESSIONS.get(id, [])
	catalog = {"events": events, "presales": presales, "venues": venues, "teams": read_file("sports_catalog").get("teams", {}),
		"museum": read_file("museum")}
	fingerprint = JSON.stringify(catalog).sha256_text()

static func version() -> String:
	load_catalog()
	return fingerprint

static func title(venue: String) -> String:
	load_catalog()
	return catalog.venues.get(venue, {}).get("name", venue)

static func near(venue: String, ticket: bool, player: Vector3) -> bool:
	load_catalog()
	var a: Array = catalog.venues.get(venue, {}).get("kiosk" if ticket else "concession", [])
	if a.size() != 3 or absf(player.y - a[1]) > 2.0:
		return false
	var reach := 2.2 if venue == "rockhall" else (6.0 if ticket else 3.0)
	return Vector2(player.x-a[0], player.z-a[2]).length() <= reach

static func date_at(now: int) -> String:
	return Time.get_date_string_from_unix_time(now + Clock.utc_offset_h(now) * 3600)

static func rows(venue: String, event_id: String, ticket: bool, now: int) -> Array:
	load_catalog()
	if venue == "rockhall":
		if not ticket or event_id != "rockhall-" + date_at(now):
			return []
		return museum_rows(now)
	var g: Dictionary = catalog.events.get(event_id, {})
	if g.is_empty():
		g = catalog.presales.get(event_id, {})
		if not ticket or g.is_empty() or now >= int(g.until):
			return []
	elif now >= int(g.ends) or (not ticket and now < int(g.opens)):
		return []
	if g.venue != venue:
		return []
	var team: Dictionary = catalog.teams.get(g.team, {})
	if team.get("venue") != venue:
		return []
	var result: Array = team.get("sections" if ticket else "concessions", [])
	return result.filter(func(row): return not row.has("eligible_game_ids") or event_id in row.eligible_game_ids)

static func offer(venue: String, event_id: String, item: String, ticket: bool, now: int) -> Dictionary:
	for row in rows(venue, event_id, ticket, now):
		var cents = row.get("price_cents")
		if row.get("id") == item and (cents is int or cents is float) and cents >= 0 and cents == floor(cents):
			return row
	return {}

static func museum_rows(now: int) -> Array:
	if museum == null:
		museum = Museum.new()
	if not museum.is_open(now):
		return []
	return [{"id": "student", "label": "CSU student admission · Viking Card", "price_cents": museum.student_cents(now), "approximate": false}]

static func near_office(venue_id: String, office_id: String, player: Vector3) -> bool:
	load_catalog()
	var point: Array = catalog.venues.get(venue_id, {}).get("box_offices", {}).get(office_id, {}).get("point", [])
	return point.size() == 3 and absf(player.y-point[1]) <= 2.0 and Vector2(player.x-point[0],player.z-point[2]).length() <= 3.0

static func office_allows(venue_id: String, office_id: String, channel: String, event_id: String, now: int) -> bool:
	load_catalog()
	var office: Dictionary = catalog.venues.get(venue_id, {}).get("box_offices", {}).get(office_id, {})
	var game: Dictionary = catalog.events.get(event_id, catalog.presales.get(event_id, {}))
	return (not office.is_empty() and channel == office.channel and game.get("venue") == venue_id
		and now < int(game.get("ends", game.get("until", 0)))
		and OfficeHours.on_duty(office, now, event_id if venue_id == "rocket" else "", catalog.events))
