extends RefCounted
## Only timed home fixtures open a venue. End times are approximate simulation durations.
const LENGTH_MIN := {"browns": 190, "guardians": 165, "monsters": 150, "cavaliers": 140}
const LONGEST_GAME_SECONDS := 190 * 60
const EARLIEST_GATE_SECONDS := 150 * 60
var by_venue := {}
var games: Array = []

func load_schedule(rows: Array) -> void:
	games = rows
	by_venue.clear()
	for g: Dictionary in rows:
		if not playable_fixture(g):
			continue
		if not by_venue.has(g.venue):
			by_venue[g.venue] = []
		by_venue[g.venue].append(g)
	for list: Array in by_venue.values():
		list.sort_custom(func(a, b): return a.start < b.start)

## League-designated home sides sometimes play at neutral sites or another home arena.
static func playable_fixture(game: Dictionary) -> bool:
	return (game.get("home", false) and game.get("on_site", false) and game.get("start") != null
		and LENGTH_MIN.has(game.get("team"))
		and str(game.get("status", "")).to_lower() not in ["postponed", "cancelled", "canceled", "suspended"])

static func ends(game: Dictionary) -> int:
	return int(game.start) + int(LENGTH_MIN[game.team]) * 60

static func opens(game: Dictionary) -> int:
	var start := int(game.start)
	var date := Time.get_datetime_dict_from_unix_time(start + Clock.utc_offset_h(start) * 3600)
	var minutes := 60
	match str(game.team):
		"browns": minutes = 120
		"cavaliers": minutes = 90 if date.weekday in [0, 5, 6] else 75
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
	var list: Array = by_venue.get(venue, [])
	for i in range(_first_candidate(list, now), list.size()):
		var game: Dictionary = list[i]
		if now < ends(game):
			result.append(game)
	return result

## Skip completed seasons when polling a gate or opening the ticket window.
static func _first_candidate(list: Array, now: int) -> int:
	return list.bsearch_custom(now - LONGEST_GAME_SECONDS, func(g, time): return int(g.start) < time)
