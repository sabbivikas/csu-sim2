extends RefCounted
## Compute the dated roster once. The relay exports exactly the same intervals.
const Calendar := preload("res://scripts/life/calendar.gd")

static func shifts(game: Dictionary) -> Array:
	var start := int(game.start)
	var local := start + Clock.utc_offset_h(start) * 3600
	var civil := Time.get_datetime_dict_from_unix_time(local)
	var intervals := []
	var opens := Calendar.opens(game)
	var closes := Calendar.ends(game)
	match str(game.team):
		"cavaliers", "monsters":
			var weekend: bool = civil.weekday in [0, 6]
			# Game intermissions are not individually scheduled. Use the simulated
			# half-time / second-intermission boundary for the end of service.
			closes = start + (85 if game.team == "cavaliers" else 110) * 60
			var early := 120 if game.team == "cavaliers" and civil.weekday in [0,5,6] and not game.get("after_hockey",false) else 90
			opens = start - early * 60
			if not weekend:
				var eleven := Time.get_unix_time_from_datetime_string(Time.get_date_string_from_unix_time(local)+"T11:00:00")
				eleven -= Clock.utc_offset_h(start) * 3600
				if eleven < closes:
					intervals.append([eleven, mini(eleven + 6 * 3600, closes), game.id])
	intervals.append([opens, closes, game.id])
	return intervals

static func on_duty(office: Dictionary, now: int, event_id := "", games := {}) -> bool:
	for shift: Array in office.get("shifts", []):
		if now < int(shift[0]) or now >= int(shift[1]): continue
		if event_id == "" or shift[2] == event_id: return true
		# Both Rocket teams can play on the same date.
		var date: String = games.get(event_id, {}).get("date","")
		if date != "" and games.get(shift[2], {}).get("date") == date: return true
	return false
