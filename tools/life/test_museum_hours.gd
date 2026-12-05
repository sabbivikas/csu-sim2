extends SceneTree
const Hours := preload("res://scripts/life/museum/hours.gd")

func _initialize() -> void:
	var h := Hours.new()
	var failed := 0
	# These timestamps are UTC. Included are winter, daylight time and a
	# local date boundary when UTC and Cleveland are on different days.
	for row in [
		["2026-12-05T14:59:59",false,4500],["2026-12-05T15:00:00",true,4500],
		["2026-12-05T21:59:59",true,4500],["2026-12-05T22:00:00",false,4500],
		["2026-12-11T01:59:59",true,4500],["2026-12-11T02:00:00",false,4500],
		["2026-12-17T21:00:00",false,4500],["2026-12-24T20:00:00",false,4500],
		["2026-12-25T18:00:00",false,4500],["2026-11-26T17:00:00",false,4500],
		["2027-11-25T17:00:00",false,4500],["2026-11-27T23:59:00",true,4500],
		["2027-07-10T23:59:59",true,4500],["2027-07-11T00:00:00",false,4500],
		["2027-07-22T21:00:00",false,4500],["2027-01-18T14:00:00",true,0]]:
		var t := Time.get_unix_time_from_datetime_string(row[0])
		if h.is_open(t)!=row[1] or h.adult_cents(t)!=row[2] or h.student_cents(t)!=(0 if row[2]==0 else 4000):
			failed+=1
			printerr("Hours or admission mismatch: ",row)
	if h.event_id(Time.get_unix_time_from_datetime_string("2026-12-06T03:30:00"))!="rockhall-2026-12-05":
		failed+=1
	print("MUSEUM 16 dated hours/price cases + Cleveland ticket date; failures ",failed)
	quit(int(failed>0))
