extends RefCounted

const Seasons := preload("res://scripts/downtown/seasons.gd")
const Food := preload("res://scripts/food/availability.gd")

## The observed holiday pattern is a simulation default for lobby staffing.
static func bank_holiday(d: Dictionary) -> bool:
	var md: int = d.month * 100 + d.day
	if md in [101, 619, 704, 1111, 1225]:
		return true
	if d.weekday == 1:
		return md in [102, 620, 705, 1112, 1226] or (d.month in [1, 2] and d.day in range(15, 22)) or (d.month == 5 and d.day >= 25) or (d.month == 9 and d.day <= 7) or (d.month == 10 and d.day in range(8, 15))
	return d.month == 11 and d.weekday == 4 and d.day in range(22, 29)

static func open(row: Dictionary, d: Dictionary, unix: int) -> bool:
	if row.kind == "food":
		return Food.open_at(row.name, unix)
	if row.kind in ["bank", "office"] and bank_holiday(d):
		return false
	if row.kind == "shop" and (d.month * 100 + d.day in [101, 1225] or (d.month == 11 and d.weekday == 4 and d.day in range(22, 29))):
		return false
	var minute: int = 60 * d.hour + d.minute
	for span in row.week:
		if str(span[0]).contains(str(d.weekday)) and minute >= span[1] and minute < span[2]:
			return true
	return false

## Use the same installation dates and sessions as the skaters, including holiday exceptions.
static func winterland_busy(d: Dictionary) -> bool:
	var civil := Time.get_unix_time_from_datetime_dict(d)
	return Seasons.rink_open(civil - Clock.utc_offset_h(civil) * 3600)

static func visitors(row: Dictionary, d: Dictionary) -> int:
	var weekday: bool = d.weekday in range(1, 6)
	var lunch: bool = d.hour in [12, 13]
	var evening: bool = d.hour in range(17, 21)
	match row.kind:
		"bank": return 3 if lunch else 1
		"office": return 4 if d.hour in [8, 9, 12, 17] else 1
		"dining": return 8 if lunch or evening else 3
		"food": return 4 if lunch or evening else 1
		"concourse", "shop": return 5 if lunch or evening or not weekday else 2
		"square":
			if winterland_busy(d):
				return 10
			return 6 if lunch or evening else 2
	return 0
