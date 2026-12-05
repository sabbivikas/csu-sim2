extends RefCounted
## This catalog is shared with the ticket seller. Every input is a UTC instant.
const CLOCK := preload("res://scripts/world/clock.gd")
var catalog: Dictionary

func _init() -> void:
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/museum.json"))

func _local(unix: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(unix + CLOCK.utc_offset_h(unix) * 3600)

func _date(d: Dictionary) -> String:
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

func event_id(unix: int) -> String:
	return "rockhall-" + _date(_local(unix))

func adult_cents(unix: int) -> int:
	return 0 if _date(_local(unix)) in catalog.admission.free_dates else 100 * int(catalog.admission.adult_usd)

func student_cents(unix: int) -> int:
	return 0 if _date(_local(unix)) in catalog.admission.free_dates else 100 * int(catalog.admission.student_usd)

func _window(d: Dictionary) -> Array:
	var hours: Dictionary = catalog.hours
	var date := _date(d)
	if hours.exceptions.has(date):
		return hours.exceptions[date]
	if (d.month == 12 and d.day == 25) or (d.month == 11 and d.weekday == 4 and d.day >= 22 and d.day <= 28):
		return []
	var week: Array = hours.summer if float(d.month) in hours.summer_months else hours.standard
	return week[d.weekday]

func window_at(unix: int) -> Array:
	return _window(_local(unix)).duplicate()

func is_open(unix: int) -> bool:
	var d := _local(unix)
	var window := _window(d)
	var minute: int = d.hour * 60 + d.minute
	return not window.is_empty() and minute >= window[0] and minute < window[1]
