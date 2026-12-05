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
	var opener := {"id": "opener", "home": true, "on_site": true, "start": null, "date": "2027-04-01",
		"team": "guardians", "venue": "guardians", "season_type": "regular", "status": "scheduled"}
	calendar.load_schedule([opener])
	var midnight := Time.get_unix_time_from_datetime_string("2027-04-01T04:00:00")
	check(Calendar.presale_until(opener) == midnight, "Cleveland midnight in daylight time")
	check(calendar.upcoming("guardians", start) == [opener], "advance ticket before first pitch is announced")
	check(calendar.upcoming("guardians", midnight-1) == [opener], "last presale minute")
	check(calendar.upcoming("guardians", midnight).is_empty(), "unknown start stops sales on event date")
	check(calendar.current("guardians", midnight+12*3600).is_empty(), "unannounced start never opens gate")
	var neutral_opener := opener.duplicate()
	neutral_opener.on_site = false
	check(not Calendar.dated_presale(neutral_opener), "date-only neutral game excluded")
	print("Life calendar: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
