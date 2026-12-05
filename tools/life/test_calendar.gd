extends SceneTree
const Calendar := preload("res://scripts/life/calendar.gd")
var failures := 0
var checks := 0

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr(label)

func _init() -> void:
	var calendar := Calendar.new()
	var start := Time.get_unix_time_from_datetime_string("2026-12-06T18:00:00")
	var home := {"id": "fixture", "team": "browns", "venue": "browns", "home": true, "on_site": true, "start": start}
	var away := home.duplicate()
	away.merge({"id": "away", "home": false, "start": start + 7 * 86400}, true)
	var tbd := home.duplicate()
	tbd.merge({"id": "unscheduled", "start": null}, true)
	var neutral := home.duplicate()
	neutral.on_site = false
	var cancelled := home.duplicate()
	cancelled.status = "Postponed"
	calendar.load_schedule([away, tbd, home, neutral, cancelled])
	check(calendar.games.size() == 5, "away and TBD retained in source calendar")
	check(calendar.upcoming("browns", start - 86400) == [home], "only timed home fixtures for sale")
	check(calendar.current("browns", start - 7201).is_empty(), "before gates")
	check(calendar.current("browns", start - 7200) == home, "at gate opening")
	check(calendar.current("browns", start) == home, "at kickoff")
	check(calendar.current("browns", Calendar.ends(home)).is_empty(), "after game")
	check(calendar.upcoming("browns", Calendar.ends(home)).is_empty(), "expired ticket removed")
	check(calendar.current("browns", start + 7 * 86400).is_empty(), "away day")
	check(calendar.current("rocket", start).is_empty(), "other venue")
	check(Calendar.opens({"team": "monsters", "start": start}) == start - 3600, "Monsters doors")
	check(Calendar.opens({"team": "cavaliers", "start": start}) == start - 5400, "weekend Cavaliers doors")
	check(Calendar.opens({"team": "cavaliers", "start": start+86400}) == start+86400-4500, "weekday Cavaliers doors")
	var summer := Time.get_unix_time_from_datetime_string("2026-06-06T00:15:00")
	check(Calendar.opens({"team": "guardians", "start": summer}) == summer-7200, "Friday night Ohio time in summer")
	check(Calendar.opens({"team": "guardians", "start": summer+2*86400}) == summer+2*86400-3600, "Sunday in summer")
	print("Life calendar: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
