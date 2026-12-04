extends SceneTree
## College time: tests/econ/college_cases.json (shared with relay/test/college.test.mjs).
const College := preload("res://scripts/world/college.gd")

func _init() -> void:
	var fails := 0
	var cases = JSON.parse_string(FileAccess.get_file_as_string("res://tests/econ/college_cases.json"))
	for c in cases:
		var r := College.at(float(c.unix))
		var ok: bool = r.semester == int(c.semester) and r.week == int(c.week) and r.dow == int(c.dow) and absf(r.hour - float(c.hour)) < 0.01
		print("%s %d -> %s" % ["PASS" if ok else "FAIL", int(c.unix), College.label(float(c.unix))])
		if not ok: fails += 1
	var u := College.to_unix(2, 3, 4, 10.5)
	var back := College.at(u)
	if not (back.semester == 2 and back.week == 3 and back.dow == 4 and absf(back.hour - 10.5) < 0.001): fails += 1; print("FAIL round trip")
	else: print("PASS round trip")
	if absf(College.semester_s() - 15 * 86400.0) > 0.1: fails += 1; print("FAIL semester is 15 real days")
	if absf(College.month_s() - 4 * 86400.0) > 0.1: fails += 1; print("FAIL month is 4 real days")
	print("RESULT: %s" % ("OK" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
