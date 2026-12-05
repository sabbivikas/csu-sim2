extends RefCounted
## Only timed home fixtures open a venue. End times are approximate simulation durations.
const LENGTH_MIN := {"browns": 190, "guardians": 165, "monsters": 150, "cavaliers": 140}
const LONGEST_GAME_SECONDS := 190 * 60
const EARLIEST_GATE_SECONDS := 150 * 60
var by_venue := {}
var ticket_windows := {}
var games: Array = []

func load_schedule(rows: Array) -> void:
	mark_rocket_doubleheaders(rows)
	games = rows
	by_venue.clear()
	ticket_windows.clear()
	for g: Dictionary in rows:
		var timed := playable_fixture(g)
		if not timed and not dated_presale(g):
			continue
		if not ticket_windows.has(g.venue):
			ticket_windows[g.venue] = []
		var until := ends(g) if timed else presale_until(g)
		ticket_windows[g.venue].append({"sort": int(g.start) if timed else until, "until": until, "game": g})
		if not timed:
			continue
		if not by_venue.has(g.venue):
			by_venue[g.venue] = []
		by_venue[g.venue].append(g)
	for list: Array in ticket_windows.values():
		list.sort_custom(func(a, b): return a.sort < b.sort)
	for list: Array in by_venue.values():
		list.sort_custom(func(a, b): return a.start < b.start)

## The arena shortens the basketball door lead when hockey plays there first.
static func mark_rocket_doubleheaders(rows: Array) -> void:
	var matinees := {}
	for game in rows:
		if game.get("team") == "monsters" and playable_fixture(game):
			matinees[str(game.get("date",""))] = int(game.start)
	for game in rows:
		if game.get("team") == "cavaliers" and playable_fixture(game):
			var earlier = matinees.get(str(game.get("date","")))
			game["after_hockey"] = earlier != null and int(earlier) < int(game.start)

## League-designated home sides sometimes play at neutral sites or another home arena.
static func playable_fixture(game: Dictionary) -> bool:
	return (game.get("home", false) and game.get("on_site", false) and game.get("start") != null
		and LENGTH_MIN.has(game.get("team"))
		and str(game.get("status", "")).to_lower() not in ["postponed", "cancelled", "canceled", "suspended"])

## MLB publishes firm home dates before first-pitch times. These can be sold in-game
## until the date begins in Cleveland. They never activate a gate or a street event.
static func dated_presale(game: Dictionary) -> bool:
	return (game.get("team") == "guardians" and game.get("venue") == "guardians"
		and game.get("home", false) and game.get("on_site", false) and game.get("start") == null
		and game.get("season_type") == "regular" and game.get("status") == "scheduled"
		and str(game.get("date", "")).length() == 10)

static func presale_until(game: Dictionary) -> int:
	var civil := Time.get_unix_time_from_datetime_string(str(game.date) + "T00:00:00")
	var guess := civil - Clock.utc_offset_h(civil) * 3600
	return civil - Clock.utc_offset_h(guess) * 3600

static func ends(game: Dictionary) -> int:
	return int(game.start) + int(LENGTH_MIN[game.team]) * 60

static func opens(game: Dictionary) -> int:
	var start := int(game.start)
	var date := Time.get_datetime_dict_from_unix_time(start + Clock.utc_offset_h(start) * 3600)
	var minutes := 60
	match str(game.team):
		"browns": minutes = 120
		"cavaliers":
			minutes = 90 if date.weekday in [0, 5, 6] else 75
			if game.get("after_hockey",false): minutes = 60
		"guardians":
			if game.get("season_type", "") == "postseason":
				minutes = 150
			elif date.weekday in [5, 6]:
				var md := int(date.month) * 100 + int(date.day)
				minutes = 120 if md >= 529 and md <= 829 else 90
	return start - minutes * 60

func current(venue: String, now: int) -> Dictionary:
	var list: Array = by_venue.get(venue, [])
	for i in range(_first_candidate(list, now), list.size()):
		var game: Dictionary = list[i]
		if int(game.start) > now + EARLIEST_GATE_SECONDS:
			break
		if opens(game) <= now and now < ends(game):
			return game
	return {}

func upcoming(venue: String, now: int) -> Array:
	var result := []
	for sale: Dictionary in ticket_windows.get(venue, []):
		if now < sale.until:
			result.append(sale.game)
	return result

## Skip completed seasons when polling a gate or opening the ticket window.
static func _first_candidate(list: Array, now: int) -> int:
	return list.bsearch_custom(now - LONGEST_GAME_SECONDS, func(g, time): return int(g.start) < time)
