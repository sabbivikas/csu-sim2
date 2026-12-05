class_name Clock
## Game time follows the real clock in Cleveland (America/New_York) unless overridden for testing:
##   desktop: godot --path . -- --time=2026-12-02T21:30     (Cleveland local time)
##   web:     index.html?time=2026-12-02T21:30
## The sun is computed from UTC, so it is right whatever the device's own time zone is.

static var _offset_s := 0.0     # override minus real time, seconds


static func init_from_args(args: PackedStringArray) -> void:
	var t := ""
	for a in args:
		if a.begins_with("--time="):
			t = a.get_slice("=", 1)
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('time') || ''", true)
		if q:
			t = str(q)
	if t.contains(":"):     # "HH:MM" or a full time; preset names (morning, night...) are the weather module's
		set_local(t)


## Set the game clock to a Cleveland local time "YYYY-MM-DDTHH:MM" (or "HH:MM" for today).
static func set_local(t: String) -> void:
	var now := Time.get_datetime_dict_from_unix_time(int(unix() - _offset_s + float(utc_offset_h(unix() - _offset_s)) * 3600.0))
	if not t.contains("T"):
		t = "%04d-%02d-%02dT%s" % [now.year, now.month, now.day, t]
	var local_as_utc := Time.get_unix_time_from_datetime_string(t + ":00")
	var guess := local_as_utc - utc_offset_h(local_as_utc) * 3600.0
	var utc := local_as_utc - utc_offset_h(guess) * 3600.0
	_offset_s = utc - Time.get_unix_time_from_system()


static func unix() -> float:
	return Time.get_unix_time_from_system() + _offset_s


# codex/food: every schedule in a busy dining scene shares the same two yearly DST transitions.
static var _utc_year := -1
static var _year_start := 0.0
static var _year_end := 0.0
static var _dst_start := 0.0
static var _dst_end := 0.0

## Hours to add to UTC for Cleveland: -4 in US daylight time (2nd Sunday of March 2 am to 1st Sunday of November 2 am), else -5.
static func utc_offset_h(unix_utc: float) -> int:
	if _utc_year == -1 or unix_utc < _year_start or unix_utc >= _year_end:
		_utc_year = Time.get_datetime_dict_from_unix_time(floori(unix_utc)).year
		_year_start = Time.get_unix_time_from_datetime_dict({"year": _utc_year, "month": 1, "day": 1})
		_year_end = Time.get_unix_time_from_datetime_dict({"year": _utc_year + 1, "month": 1, "day": 1})
		_dst_start = _nth_sunday_utc(_utc_year, 3, 2) + 7 * 3600
		_dst_end = _nth_sunday_utc(_utc_year, 11, 1) + 6 * 3600
	return -4 if unix_utc >= _dst_start and unix_utc < _dst_end else -5


static func _nth_sunday_utc(year: int, month: int, n: int) -> float:
	var first := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var wd: int = Time.get_datetime_dict_from_unix_time(first).weekday   # 0 = Sunday
	var day := 1 + (7 - wd) % 7 + 7 * (n - 1)
	return Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0})


static func local_dict() -> Dictionary:
	var u := unix()
	return Time.get_datetime_dict_from_unix_time(int(u + utc_offset_h(u) * 3600.0))


static func local_string() -> String:
	var d := local_dict()
	var h: int = d.hour % 12
	return "%s %d %s, %d:%02d %s" % [["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.weekday], d.day,
		["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1],
		12 if h == 0 else h, d.minute, "am" if d.hour < 12 else "pm"]


## Direction towards the sun in world space (+x east, +y up, -z north) for a place at lat/lon (degrees).
## Low-precision solar position (Astronomical Almanac formula, about 0.01 degree): plenty for lighting.
static func sun_direction(unix_utc: float, lat := Geo.LAT0, lon := Geo.LON0) -> Vector3:
	var d := unix_utc / 86400.0 + 2440587.5 - 2451545.0
	var g := deg_to_rad(fposmod(357.529 + 0.98560028 * d, 360.0))
	var q := fposmod(280.459 + 0.98564736 * d, 360.0)
	var l := deg_to_rad(q + 1.915 * sin(g) + 0.020 * sin(2.0 * g))
	var e := deg_to_rad(23.439 - 0.00000036 * d)
	var ra := atan2(cos(e) * sin(l), cos(l))
	var dec := asin(sin(e) * sin(l))
	var gmst := fposmod(18.697374558 + 24.06570982441908 * d, 24.0) * 15.0
	var ha := deg_to_rad(gmst + lon) - ra
	var la := deg_to_rad(lat)
	var alt := asin(sin(la) * sin(dec) + cos(la) * cos(dec) * cos(ha))
	var az := atan2(-sin(ha), tan(dec) * cos(la) - sin(la) * cos(ha))   # from north, clockwise
	return Vector3(sin(az) * cos(alt), sin(alt), -cos(az) * cos(alt))


## True while deciduous trees are in leaf in Cleveland (approximate: leaf-out late April, bare by early November).
static func in_leaf() -> bool:
	var d := local_dict()
	var doy: int = Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day}) \
		- Time.get_unix_time_from_datetime_dict({"year": d.year, "month": 1, "day": 1})
	doy /= 86400
	return doy >= 114 and doy <= 307
