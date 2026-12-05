extends RefCounted
## College time (overnight build, 4 Dec 2026). The world clock (sun, hours, weather) stays real Cleveland time;
## the college calendar runs faster: data/college.json `real_days_per_college_week` (1.0: one real day is one
## college week, a 15-week semester takes 15 real days, a 4-week college month 4 real days).
## Weeks start Monday 00:00 college time. Semesters follow each other with no break, counted from `epoch_utc`.
## The same maths is in relay/src/rules/college.js (tests/econ/college_cases.json checks both).
##   const College := preload("res://scripts/world/college.gd")

const DAYS := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open("res://data/college.json", FileAccess.READ)
		_cfg = JSON.parse_string(f.get_as_text()) if f else {}
		if _cfg.is_empty():
			_cfg = {"real_days_per_college_week": 1.0, "epoch_utc": 1796360400, "weeks_per_semester": 15, "weeks_per_month": 4, "start_money_cents": 500000}
	return _cfg


## Real seconds in one college week / day / hour / semester / month.
static func week_s() -> float:
	return float(cfg().real_days_per_college_week) * 86400.0
static func day_s() -> float:
	return week_s() / 7.0
static func hour_s() -> float:
	return day_s() / 24.0
static func semester_s() -> float:
	return week_s() * float(cfg().weeks_per_semester)
static func month_s() -> float:
	return week_s() * float(cfg().weeks_per_month)


## College seconds elapsed since the epoch for a real unix time (UTC).
static func college_elapsed(unix_utc: float) -> float:
	return (unix_utc - float(cfg().epoch_utc)) * (7.0 * 86400.0 / week_s())


## {semester (1-based), week (1..15), dow (0 Mon .. 6 Sun), day ("Mon"), hour (float 0..24), semester_start (unix),
##  semester_end (unix)} for a real unix time. Before the epoch counts as semester 1 week 1.
static func at(unix_utc: float) -> Dictionary:
	var real := maxf(0.0, unix_utc - float(cfg().epoch_utc))
	var sem := int(floor(real / semester_s()))
	var in_sem := real - sem * semester_s()
	var week := int(floor(in_sem / week_s()))
	var in_week := in_sem - week * week_s()
	var dow := clampi(int(floor(in_week / day_s())), 0, 6)
	var hour := (in_week - dow * day_s()) / hour_s()
	var start := float(cfg().epoch_utc) + sem * semester_s()
	return {"semester": sem + 1, "week": week + 1, "dow": dow, "day": DAYS[dow], "hour": hour,
		"semester_start": start, "semester_end": start + semester_s()}


## Real unix time of a college moment in a semester (1-based semester and week, dow 0 = Mon, hour 0..24).
static func to_unix(semester: int, week: int, dow: int, hour: float) -> float:
	return float(cfg().epoch_utc) + (semester - 1) * semester_s() + (week - 1) * week_s() + dow * day_s() + hour * hour_s()


static func now() -> Dictionary:
	return at(Time.get_unix_time_from_system())


## "Week 3, Tue 10:40" (college time).
static func label(unix_utc: float) -> String:
	var c := at(unix_utc)
	var h := int(floor(c.hour))
	var m := int(floor((c.hour - h) * 60.0))
	return "Semester %d · Week %d · %s %d:%02d" % [c.semester, c.week, c.day, h, m]
