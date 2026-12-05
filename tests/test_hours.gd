extends SceneTree
## godot --headless --path . --script res://tests/test_hours.gd
## scripts/features/hours.gd against data/hours.json (expected values read off the sources in
## research/hours-2026-12-03.md, by hand).

var failed := 0
var h


func check(name: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  " + detail))
	if not ok:
		failed += 1


func at(local: String) -> float:
	Clock.set_local(local)
	return Clock.unix()


func st(key: String, local: String) -> String:
	return h.state(key, at(local))


func _init() -> void:
	h = load("res://scripts/features/hours.gd").new()
	h.load_data()
	check("every place parsed", h.keys().size() >= 50, str(h.keys().size()))
	# Student Center: Mon-Fri 6 am-10 pm, Sat-Sun 7:30 am-10 pm. 3 Dec 2026 is a Thursday.
	check("SC Thu 05:59 closed", st("student_center", "2026-12-03T05:59") == "closed")
	check("SC Thu 06:00 open", st("student_center", "2026-12-03T06:00") == "open")
	check("SC Thu 21:59 open", st("student_center", "2026-12-03T21:59") == "open")
	check("SC Thu 22:00 closed", st("student_center", "2026-12-03T22:00") == "closed")
	check("SC Sat 07:00 closed", st("student_center", "2026-12-05T07:00") == "closed")
	check("SC Sat 07:30 open", st("student_center", "2026-12-05T07:30") == "open")
	# Innerlink 6 am-midnight.
	check("Innerlink 23:59 open", st("innerlink", "2026-12-03T23:59") == "open")
	check("Innerlink 00:30 closed", st("innerlink", "2026-12-04T00:30") == "closed")
	check("Innerlink 06:00 open", st("innerlink", "2026-12-04T06:00") == "open")
	# The Student Center's Euclid Ave. entrance is an Innerlink access point (S1, viewed 4 Dec 2026): a Viking Card
	# opens it until midnight, after the building's own 10 pm close (owner, bug 4: "until midnight").
	check("SC building closed Fri 23:55", st("student_center", "2026-12-04T23:55") != "open")
	check("SC Euclid door (innerlink) open Fri 23:55", h.is_open("innerlink", at("2026-12-04T23:55"), true))
	check("SC Euclid door (innerlink) shut Sat 00:05", not h.is_open("innerlink", at("2026-12-05T00:05"), true))
	# Berkman, as the old hard-coded rule.
	check("BH Sun 15:59 open", st("berkman", "2026-12-06T15:59") == "open")
	check("BH Sun 16:00 closed", st("berkman", "2026-12-06T16:00") == "closed")
	check("BH Sat 08:30 open", st("berkman", "2026-12-05T08:30") == "open")
	# Card access.
	check("Business card", st("business", "2026-12-03T12:00") == "card")
	check("is_open business no card", not h.is_open("business", at("2026-12-03T12:00")))
	check("is_open business with card", h.is_open("business", at("2026-12-03T12:00"), true))
	check("Fenn Hall Sun card", st("fenn_hall", "2026-12-06T12:00") == "card")
	# Library: finals and holidays.
	check("Library Fri 4 Dec 21:00 open (finals)", st("library", "2026-12-04T21:00") == "open")
	check("Library Fri 11 Dec 18:00 closed (regular Fri)", st("library", "2026-12-11T18:00") == "closed")
	check("Library Thanksgiving closed", st("library", "2026-11-26T12:00") == "closed")
	check("Library Sat closed", st("library", "2026-11-21T12:00") == "closed")
	check("Library Dec 15 intersession open", st("library", "2026-12-15T10:00") == "open")
	check("Library Dec 28 closed", st("library", "2026-12-28T10:00") == "closed")
	# Rec Center: winter break and closures.
	check("Rec winter Mon 19:59 open", st("rec_center", "2026-12-14T19:59") == "open")
	check("Rec winter Mon 20:30 closed", st("rec_center", "2026-12-14T20:30") == "closed")
	check("Rec Christmas closed", st("rec_center", "2026-12-25T10:00") == "closed")
	# Dining.
	check("Marketplace Thu 12:00 open", st("viking_marketplace", "2026-12-03T12:00") == "open")
	check("Marketplace winter break closed", st("viking_marketplace", "2026-12-16T12:00") == "closed")
	check("Starbucks after 20 Dec unknown", st("starbucks", "2026-12-22T09:00") == "unknown")
	check("Chick-fil-A Mon 21:00 open", st("chick_fil_a", "2026-11-30T21:00") == "open")
	check("Chili's gone", st("chilis", "2026-12-03T12:00") == "closed")
	check("South Garage 24h", st("garage_south", "2026-12-03T03:00") == "open")
	check("Prospect 23:58 open", st("garage_prospect", "2026-12-03T23:58") == "open")
	check("SGA 30 Nov 19:30", st("sga_senate", "2026-11-30T19:30") == "open")
	check("SGA 1 Dec 19:30 none", st("sga_senate", "2026-12-01T19:30") == "closed")
	# Lights: 15-minute ease centred on 10 pm at the Student Center.
	var c0: float = h.closing("student_center", at("2026-12-03T21:50"))
	var c1: float = h.closing("student_center", at("2026-12-03T22:00"))
	var c2: float = h.closing("student_center", at("2026-12-03T22:10"))
	check("closing 21:50 = 0", c0 < 0.001, str(c0))
	check("closing 22:00 ~ 0.5", absf(c1 - 0.5) < 0.05, str(c1))
	check("closing 22:10 = 1", c2 > 0.999, str(c2))
	check("light open = 1", h.light("berkman", at("2026-12-03T12:00")) > 0.999)
	check("light closed = DIM", absf(h.light("berkman", at("2026-12-03T23:30")) - h.DIM) < 0.001)
	check("card-only building lit by Innerlink rule", h.light("business", at("2026-12-03T23:00")) > 0.999)
	check("card-only building dim at 2 am", h.light("business", at("2026-12-04T02:00")) < 0.5)
	# Texts.
	at("2026-12-03T21:00")
	var nc: String = h.next_change("student_center")
	check("next_change SC 9 pm", nc == "closes at 10 pm", nc)
	at("2026-12-05T18:00")
	nc = h.next_change("berkman")
	check("next_change BH Sat 6 pm", nc == "opens Sun 10 am", nc)
	at("2026-12-03T23:00")
	nc = h.next_change("innerlink")
	check("next_change Innerlink 11 pm", nc == "closes at midnight", nc)
	var ht: String = h.hours_text("berkman")
	check("hours_text BH", ht == "Berkman Hall: Mon–Fri 7 am–10 pm, Sat 8:30 am–5:30 pm, Sun 10 am–4 pm", ht)
	print(h.hours_text("library"))
	at("2026-12-16T12:00")
	print(h.hours_text("rec_center"))
	print(h.hours_text("innerlink"), " / ", h.hours_text("chilis"))
	check("unknown key open", h.is_open("no_such_place"))
	# Film & Media Arts (S20 FAQ: Euclid doors 8 am-6 pm Mon-Fri; otherwise student ID, card) and the Magnet Building
	# (S1: "Ceramics - CM (MAGNET Building) | CARD ACCESS ONLY"). Both had no entry before (logged "treated as open").
	check("FMA has an entry", h.has("film_media_arts"))
	check("Magnet has an entry", h.has("magnet_building"))
	check("FMA Thu 07:59 card", st("film_media_arts", "2026-12-03T07:59") == "card")
	check("FMA Thu 08:00 open", st("film_media_arts", "2026-12-03T08:00") == "open")
	check("FMA Thu 17:59 open", st("film_media_arts", "2026-12-03T17:59") == "open")
	check("FMA Thu 18:00 card", st("film_media_arts", "2026-12-03T18:00") == "card")
	check("FMA Sat 12:00 card", st("film_media_arts", "2026-12-05T12:00") == "card")
	check("FMA Sat with card", h.is_open("film_media_arts", at("2026-12-05T12:00"), true))
	check("FMA Sat no card", not h.is_open("film_media_arts", at("2026-12-05T12:00")))
	check("Magnet Thu 12:00 card", st("magnet_building", "2026-12-03T12:00") == "card")
	check("Magnet Sun 03:00 card", st("magnet_building", "2026-12-06T03:00") == "card")
	check("Magnet no card shut", not h.is_open("magnet_building", at("2026-12-03T12:00")))
	print(h.hours_text("film_media_arts"), " / ", h.hours_text("magnet_building"))
	h.free()
	print("FAILED %d" % failed if failed else "ALL PASS")
	quit(1 if failed else 0)
