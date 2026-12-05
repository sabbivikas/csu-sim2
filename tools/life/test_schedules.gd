extends SceneTree

const Calendar := preload("res://scripts/life/calendar.gd")
const TEAMS := {"browns": "browns", "guardians": "guardians", "cavaliers": "rocket", "monsters": "rocket"}
var failed := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		printerr(message)

func _init() -> void:
	var schedule: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/schedules.json"))
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/sports_catalog.json"))
	check(schedule.source_ledger == "research/life-2026-12-05-sports.md", "Repository schedule ledger path")
	for team: String in TEAMS:
		check(schedule.sources.has(team) and schedule.sources[team][0].begins_with("https://"), "Schedule provenance " + team)
	var calendar := Calendar.new()
	calendar.load_schedule(schedule.games)
	var by_id := {}
	var counts := {}
	var tbd_home_2027 := 0
	for game: Dictionary in schedule.games:
		check(not by_id.has(game.id), "Duplicate fixture " + game.id)
		by_id[game.id] = game
		check(TEAMS.get(game.team) == game.venue, "Invalid team/venue " + game.id)
		check(typeof(game.on_site) == TYPE_BOOL and typeof(game.home) == TYPE_BOOL, "Missing home/site " + game.id)
		check(not game.on_site or game.home, "Visiting Cleveland side at local gate " + game.id)
		check(not game.has("score") and not game.opponent.is_empty(), "Fixture content " + game.id)
		var group := "%s/%s/%s" % [game.team, game.season, game.season_type]
		counts[group] = counts.get(group, 0) + 1
		if game.team == "guardians" and game.season == "2027" and game.on_site:
			check(game.start == null and not Calendar.playable_fixture(game), "Unpublished 2027 home start")
			tbd_home_2027 += 1
	check(counts == {
		"browns/2026/preseason": 3, "browns/2026/regular": 17,
		"cavaliers/2026-27/preseason": 3, "cavaliers/2026-27/regular": 82,
		"monsters/2026-27/preseason": 2, "monsters/2026-27/regular": 72,
		"guardians/2026/preseason": 31, "guardians/2026/regular": 166, "guardians/2026/postseason": 12,
		"guardians/2027/preseason": 31, "guardians/2027/regular": 162
	}, "Source season totals include original postponements")
	check(tbd_home_2027 == 81, "Published 2027 Guardians home dates")
	var starts := {"guardians-849829": 1791046800, "cavaliers-0022601207": 1796598000,
		"monsters-76453": 1797033600, "browns-bengals-at-browns-2026-reg-13": 1796580000}
	for id: String in starts:
		var g: Dictionary = by_id.get(id, {})
		check(not g.is_empty(), "Missing fixture " + id)
		if g.is_empty():
			continue
		check(g.start == starts[id] and Calendar.playable_fixture(g), "Published home start " + id)
		check(calendar.current(g.venue, starts[id]).get("id") == id, "Calendar selects " + id)
	check(by_id["guardians-849829"].season_type == "postseason", "October division series")
	check(not Calendar.playable_fixture(by_id["monsters-pre-27"]), "Neutral Toledo exhibition")
	var old_date: Dictionary = by_id["guardians-824460-postponed-2026-04-04"]
	check(old_date.status == "postponed" and not Calendar.playable_fixture(old_date), "Original rainout")
	check(by_id["guardians-824460"].start == Time.get_unix_time_from_datetime_string("2026-04-05T20:35:00"),
		"MLB's recorded first pitch for the second game of the doubleheader")
	var week18: Dictionary = by_id["browns-browns-at-bengals-2026-reg-18"]
	check(week18.start == null and week18.date_tbd and week18.date_end == "2027-01-10", "Unscheduled NFL finale")
	check(by_id["browns-raiders-at-browns-2026-reg-12"].start == Time.get_unix_time_from_datetime_string("2026-11-30T01:20:00"), "Flexed Sunday-night kickoff")

	for team: String in TEAMS:
		var entry: Dictionary = catalog.teams[team]
		check(entry.venue == TEAMS[team], "Catalog venue " + team)
		for section: Dictionary in entry.sections:
			check(section.approximate and section.price_cents > 0 and section.price_cents >= section.min_cents
				and section.price_cents <= section.max_cents and section.source.begins_with("https://"), "Section evidence " + section.id)
		var regular_food := false
		for food: Dictionary in entry.concessions:
			if food.has("eligible_game_ids"):
				for id: String in food.eligible_game_ids:
					check(by_id.has(id) and by_id[id].team == team and Calendar.playable_fixture(by_id[id]), "Promotion fixture " + id)
			elif food.price_cents != null:
				check(food.price_cents > 0 and food.approximate and not food.basis.is_empty() and food.price_source.begins_with("https://"), "Regular food estimate " + food.id)
				regular_food = true
		check(regular_food, "Buyable regular food for " + team)
	print("Sports schedule and catalog: %d checks, %d failures" % [checks, failed])
	quit(1 if failed else 0)
