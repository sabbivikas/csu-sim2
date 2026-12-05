extends RefCounted
## Downtown's seasonal things (stage 5): which of them are out at a given moment. Read by downtown.gd (which shows
## or hides a seasonal chunk "dt_lm_se_<key>" or a node "Season_<key>"), street_crowd.gd and the tests.
## Sources and labels: research/downtown-2026-12-05-holiday.md and research/downtown-2026-12-05-seasons.md.
##
## Each key has
##   dated   [[from, to], ...] local Cleveland times ("YYYY-MM-DDTHH:MM"): the real dates of the seasons that have
##           been looked up (verified or approximate as the research file says)
##   known   [from, to]: the stretch of time the dated list speaks for. Inside it only the dated list counts.
##   yearly  [month, day, month, day]: the usual dates, for every other year (always APPROXIMATE). May run over
##           the new year.
## A key that is not listed is always on.

const PREFIX := "dt_lm_se_"

const WINDOWS := {
	# Public Square's 50 ft tree, lit. First lighting Sat 28 Nov 2026, 5:30 pm (verified); down "early January" (the
	# day is approximate: last season's removal closure was the first Monday and Tuesday of January).
	"square_tree": {"dated": [["2026-11-28T17:30", "2027-01-05T09:00"]], "known": ["2026-07-01", "2027-07-01"], "yearly": [11, 28, 1, 5]},
	# The lights in the Square's trees and the two light tunnels: on with the tree, "into February" (approximate).
	"square_lights": {"dated": [["2026-11-28T17:30", "2027-02-16T00:00"]], "known": ["2026-07-01", "2027-07-01"], "yearly": [11, 28, 2, 16]},
	# The skating rink on the fountain plaza: Fri 27 Nov 2026 to Mon 15 Feb 2027 (verified).
	"square_rink": {"dated": [["2026-11-27T00:00", "2027-02-16T00:00"]], "known": ["2026-07-01", "2027-07-01"], "yearly": [11, 27, 2, 16]},
	# The fountain's jets: "daily May to September" in 2026 (the first and last day are approximate).
	"square_fountain": {"dated": [["2026-05-01", "2026-10-01"]], "known": ["2026-01-01", "2027-01-01"], "yearly": [5, 1, 10, 1]},
	# Tower City's 35 ft tree in the Skylight Concourse: 28 Nov to 31 Dec 2026 (verified).
	"tower_city_tree": {"dated": [["2026-11-28", "2027-01-01"]], "known": ["2026-07-01", "2027-07-01"], "yearly": [11, 28, 1, 1]},
	# The Arcade's tree, garlands and bows: no 2026 source; the usual weeks, from articles of 2021 and 2023 (approximate).
	"arcade_holiday": {"yearly": [11, 27, 1, 3]},
	# The Terminal Tower's crown in red and green: the usual December scheme in photos of 2023 to 2025; the real
	# colours change night by night and December 2026's list was not found (approximate).
	"terminal_crown": {"yearly": [11, 28, 12, 27]},
	# Voinovich Park's 20 ft tree and the lights along the pier: from 28 Nov 2026 (verified) to early January (approximate).
	"voinovich_tree": {"dated": [["2026-11-28", "2027-01-05"]], "known": ["2026-07-01", "2027-07-01"], "yearly": [11, 28, 1, 5]},
	# The Goodtime III at its summer berth on the East 9th Street pier: first sailing 23 May 2026, last dated sailing
	# 10 Oct 2026; 2027 from 29 May (verified), its end approximate.
	"harbor_goodtime": {"dated": [["2026-05-23", "2026-10-11"], ["2027-05-29", "2027-10-11"]], "known": ["2026-01-01", "2028-01-01"], "yearly": [5, 23, 10, 11]},
	# ... and the rest of the year at its off-season berth, the inner basin's north wall (the harbor district's page
	# and photos of March 2016 and April 2021; no photo of this winter: approximate).
	"harbor_goodtime_winter": {"dated": [["2026-01-01", "2026-05-23"], ["2026-10-11", "2027-05-29"], ["2027-10-11", "2028-01-01"]], "known": ["2026-01-01", "2028-01-01"], "yearly": [10, 11, 5, 23]},
	# Boats in the marina's slips and the pedal boats: 1 May to 31 October (listings; approximate).
	"harbor_boats": {"dated": [["2026-05-01", "2026-11-01"]], "known": ["2026-01-01", "2027-01-01"], "yearly": [5, 1, 11, 1]},
}

static var _unix := {}


## A local Cleveland time as Unix seconds.
static func local_unix(s: String) -> float:
	if _unix.has(s):
		return _unix[s]
	var u := float(Time.get_unix_time_from_datetime_string(s + ":00" if s.length() > 10 else s + "T00:00:00"))
	u -= Clock.utc_offset_h(u) * 3600.0
	_unix[s] = u
	return u


## Is the thing `key` out at Unix time `unix`?
static func on(key: String, unix: float) -> bool:
	if not WINDOWS.has(key):
		return true
	var W: Dictionary = WINDOWS[key]
	var known: Array = W.get("known", [])
	if known.size() == 2 and unix >= local_unix(known[0]) and unix < local_unix(known[1]):
		for d in W.get("dated", []):
			if unix >= local_unix(d[0]) and unix < local_unix(d[1]):
				return true
		return false
	var y: Array = W.get("yearly", [])
	if y.size() != 4:
		return false
	var local := unix + Clock.utc_offset_h(unix) * 3600.0
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(local))
	var day: int = d.month * 100 + d.day
	var a: int = int(y[0]) * 100 + int(y[1])
	var b: int = int(y[2]) * 100 + int(y[3])
	return (day >= a and day < b) if a <= b else (day >= a or day < b)


## The Public Square rink's opening hours on a local day: Vector2(open, close) in hours, or Vector2.ZERO when shut.
## 2026-27 season: verified (winterlandcle.com/skating, read 5 Dec 2026), except 27 Nov, whose hours were not
## listed (taken as a Saturday's). Any other season: the same weekly pattern (approximate).
static func rink_hours(year: int, month: int, day: int, weekday: int) -> Vector2:
	var md := month * 100 + day
	if month == 11:
		if day == 27 or day == 28:
			return Vector2(12, 22)
		if day == 29:
			return Vector2(12, 20)
		return Vector2.ZERO
	if month == 12:
		if md == 1224 or md == 1231:
			return Vector2(12, 16)
		if md == 1225:
			return Vector2(15, 21)
		if day >= 21:
			return Vector2(12, 22)
		if md == 1210 and year == 2026:
			return Vector2(17, 21)                     # the Holiday Market evening
		match weekday:
			0: return Vector2(12, 20)
			1: return Vector2.ZERO
			6: return Vector2(12, 22)
		return Vector2(17, 22)
	if month == 1 or month == 2:
		if md == 101:
			return Vector2(15, 21)
		if year == 2027 and (md == 118 or md == 215):
			return Vector2(12, 18)                     # Martin Luther King Day, Presidents' Day
		match weekday:
			0: return Vector2(12, 20)
			1, 2: return Vector2.ZERO
			6: return Vector2(12, 22)
		return Vector2(17, 22)
	return Vector2.ZERO


## Is the rink there and open for skating at Unix time `unix`?
static func rink_open(unix: float) -> bool:
	if not on("square_rink", unix):
		return false
	var local := unix + Clock.utc_offset_h(unix) * 3600.0
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(local))
	var h := rink_hours(d.year, d.month, d.day, d.weekday)
	var now: float = d.hour + d.minute / 60.0
	return now >= h.x and now < h.y
