extends SceneTree
## godot --headless --path . --script res://tests/test_clock.gd
## Sun position and Cleveland time zone against published values.

var failed := 0


func check(name: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  " + detail))
	if not ok:
		failed += 1


func alt_az(v: Vector3) -> Vector2:
	var alt := rad_to_deg(asin(v.y))
	var az := fposmod(rad_to_deg(atan2(v.x, -v.z)), 360.0)
	return Vector2(alt, az)


func _init() -> void:
	# Time zone: DST 2026 runs 8 March 07:00 UTC to 1 November 06:00 UTC.
	var u := func(s): return Time.get_unix_time_from_datetime_string(s)
	check("EST in December", Clock.utc_offset_h(u.call("2026-12-02T17:00:00")) == -5)
	check("EDT in July", Clock.utc_offset_h(u.call("2026-07-01T17:00:00")) == -4)
	check("EST just before DST starts", Clock.utc_offset_h(u.call("2026-03-08T06:59:00")) == -5)
	check("EDT just after DST starts", Clock.utc_offset_h(u.call("2026-03-08T07:00:00")) == -4)
	check("EST after DST ends", Clock.utc_offset_h(u.call("2026-11-01T06:00:00")) == -5)

	# Sun at Cleveland (41.5025, -81.6752). Expected values derived by hand (noon altitude = 90 - lat +/- 23.44;
	# sunrise from the usual -0.83 deg horizon), not read from a published calculator.
	# Solar noon 2026-06-21: 12:00 + 81.675/15 h - equation of time (-1.8 min) = 17:28 UTC; altitude 90-41.5+23.44 = 71.9.
	var s := alt_az(Clock.sun_direction(u.call("2026-06-21T17:28:00")))
	check("summer solstice noon altitude ~71.9 (got %.2f)" % s.x, absf(s.x - 71.9) < 0.5)
	check("summer solstice noon azimuth ~180 (got %.1f)" % s.y, absf(s.y - 180.0) < 3.0)
	# 2026-12-21 12:34 EST (17:34 UTC): altitude ~25.0 deg.
	s = alt_az(Clock.sun_direction(u.call("2026-12-21T17:34:00")))
	check("winter solstice noon altitude ~25.0 (got %.2f)" % s.x, absf(s.x - 25.0) < 0.5)
	# Sunrise 2026-12-02 is about 7:35 EST (12:35 UTC): altitude about -0.8 (refraction) at that moment, sun in the ESE.
	s = alt_az(Clock.sun_direction(u.call("2026-12-02T12:35:00")))
	check("sunrise Dec 2 near horizon (got %.2f)" % s.x, absf(s.x + 0.8) < 1.0)
	check("sunrise Dec 2 azimuth ~119 (got %.1f)" % s.y, absf(s.y - 119.0) < 3.0)

	# Overriding the clock with a Cleveland local time.
	Clock.set_local("2026-12-02T21:30")
	var d := Clock.local_dict()
	check("set_local gives 21:30 local (got %d:%02d)" % [d.hour, d.minute], d.hour == 21 and d.minute == 30)
	check("not in leaf on Dec 2", not Clock.in_leaf())
	Clock.set_local("2026-07-01T12:00")
	check("in leaf on Jul 1", Clock.in_leaf())

	print("RESULT: ", "OK" if failed == 0 else "%d FAILED" % failed)
	quit(failed)
