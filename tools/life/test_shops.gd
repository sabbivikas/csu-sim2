extends SceneTree
const Hours := preload("res://scripts/life/shops/hours.gd")
const People := preload("res://scripts/life/shops/people.gd")
const Catalog := preload("res://scripts/food/catalog.gd")
var fails := 0
var rows: Dictionary

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ", message)
		fails += 1

func check_time(key: String, local: String, yes: bool) -> void:
	var clock := Time.get_unix_time_from_datetime_string(local)
	var d := Time.get_datetime_dict_from_unix_time(clock)
	check(Hours.open(rows[key],d,clock-Clock.utc_offset_h(clock)*3600)==yes,key+" "+local)

func _init() -> void:
	rows = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/shops.json")).venues
	for key in rows:
		check(rows[key].source.begins_with("https://") and rows[key].at.size()==2,key+" source and coordinates")
	check_time("key","2026-12-07T16:29:00",true)
	check_time("key","2026-12-07T16:30:00",false)
	check_time("huntington","2026-12-05T10:00:00",false)
	check_time("huntington","2026-12-25T10:00:00",false)
	check_time("citizens","2026-12-08T16:00:00",false)
	check_time("office","2026-12-05T10:00:00",false)
	check_time("butcher","2026-12-11T12:00:00",true)
	check_time("butcher","2026-12-10T12:00:00",false)
	check_time("cordelia","2026-12-06T11:00:00",true)
	check_time("clothing","2026-12-05T19:30:00",true)
	check_time("tower","2026-12-06T17:00:00",false)
	check_time("arcade","2026-12-06T18:59:00",true)
	check_time("theatre","2026-12-10T12:00:00",true)
	check(not Catalog.items(rows.theatre.name).is_empty(),"reused local food menu")
	var lunch := Time.get_datetime_dict_from_datetime_string("2026-12-11T12:30:00",true)
	var morning := lunch.duplicate()
	morning.hour=9
	check(Hours.visitors(rows.butcher,lunch)>Hours.visitors(rows.butcher,morning),"lunch rush")
	var christmas := Time.get_datetime_dict_from_datetime_string("2026-12-25T14:59:00",true)
	check(not Hours.winterland_busy(christmas),"Christmas before rink opening")
	christmas.hour=15
	check(Hours.winterland_busy(christmas),"Christmas rink session")
	for key in rows:
		var row: Dictionary = rows[key]
		var staff := 2 if row.kind in ["dining","bank"] else int(row.kind in ["shop","office"])
		for i in staff+Hours.visitors(row,lunch):
			check(People._pose(key,row.kind,i,staff,1800000000).has("yaw"),key+" staffed lunch pose")
	for i in 10:
		check(People._pose("butcher","dining",i,2,1800000000)==People._pose("butcher","dining",i,2,1800000000),"shared clock pose")
	print("Downtown shop rules: ",fails," failures")
	quit(int(fails>0))
