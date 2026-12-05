extends SceneTree
## Downtown seasons check (stage 5), headless, no scene: the date rules of scripts/downtown/seasons.gd.
##   tools/downtown/seasons.sh        (guarded)   or   godot --headless --path . --script res://tools/downtown/seasons_test.gd
## Checks, at Cleveland local times:
##   - the Public Square tree: off before its first lighting (28 Nov 2026, 5:30 pm), on from that minute, on at
##     Christmas, off on 6 Jan 2027 and in July; the tree lights' and the rink's later ends
##   - the rink's opening hours on set days (shut on Mondays, weekday evenings only, the holiday hours)
##   - the fountain's jets: on in July 2026, off in December 2026
##   - Tower City's tree: on 5 Dec 2026, off on 1 Jan 2027
##   - the Goodtime III and the marina's boats: at the pier in July, away in December
##   - the usual dates for a year nobody has looked up (2029): tree on at Christmas, off in March; jets on in July
##   - every seasonal chunk and Season_ node in the baked world has a key in the table
## Prints "TEST seasons: ..." lines and "SEASONS TEST PASS" or "SEASONS TEST FAIL".
const Seasons := preload("res://scripts/downtown/seasons.gd")

var fails := 0


func ok(cond: bool, what: String) -> void:
	print("TEST seasons: %s %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func at(key: String, when: String) -> bool:
	return Seasons.on(key, Seasons.local_unix(when))


func _initialize() -> void:
	ok(is_equal_approx(Seasons.local_unix("2026-12-05T12:00"), 1796490000.0), "5 Dec 2026 noon in Cleveland is 17:00 UTC")
	ok(is_equal_approx(Seasons.local_unix("2026-07-10T12:00"), 1783699200.0), "10 Jul 2026 noon in Cleveland is 16:00 UTC (summer time)")
	# the tree
	ok(not at("square_tree", "2026-11-28T17:29"), "tree: not lit a minute before its first lighting")
	ok(at("square_tree", "2026-11-28T17:30"), "tree: lit at 5:30 pm on 28 Nov 2026")
	ok(at("square_tree", "2026-12-05T19:00") and at("square_tree", "2026-12-25T10:00"), "tree: there on 5 Dec and at Christmas")
	ok(not at("square_tree", "2027-01-06T12:00") and not at("square_tree", "2026-07-10T12:00") and not at("square_tree", "2026-11-01T12:00"),
		"tree: gone on 6 Jan 2027, and not there in July or on 1 Nov")
	ok(at("square_lights", "2027-02-01T19:00") and not at("square_lights", "2027-03-01T19:00"), "tree lights and tunnels: still on 1 Feb 2027, off by March")
	ok(not at("square_rink", "2026-11-26T12:00") and at("square_rink", "2026-11-27T12:00") and at("square_rink", "2027-02-15T17:00") and not at("square_rink", "2027-02-16T12:00"),
		"rink: 27 Nov 2026 to 15 Feb 2027")
	ok(Seasons.rink_open(Seasons.local_unix("2026-12-05T19:00")) and not Seasons.rink_open(Seasons.local_unix("2026-12-05T10:00"))
		and not Seasons.rink_open(Seasons.local_unix("2026-12-07T19:00")) and Seasons.rink_open(Seasons.local_unix("2026-12-08T19:00"))
		and not Seasons.rink_open(Seasons.local_unix("2026-12-08T13:00")) and Seasons.rink_open(Seasons.local_unix("2026-12-25T16:00"))
		and not Seasons.rink_open(Seasons.local_unix("2026-12-24T17:00")) and not Seasons.rink_open(Seasons.local_unix("2027-01-05T19:00"))
		and Seasons.rink_open(Seasons.local_unix("2027-02-15T13:00")) and not Seasons.rink_open(Seasons.local_unix("2027-02-17T19:00")),
		"rink hours: Sat 5 Dec 7 pm open, 10 am shut; Mon 7 Dec shut; Tue 8 Dec open from 5 pm; Christmas 3 to 9 pm; Christmas Eve to 4 pm; Tuesdays in January shut; 15 Feb noon to 6 pm; gone after")
	# summer things
	ok(at("square_fountain", "2026-07-10T12:00") and not at("square_fountain", "2026-12-05T12:00") and not at("square_fountain", "2026-04-15T12:00"),
		"fountain jets: on in July, off in December and in mid April")
	ok(at("harbor_goodtime", "2026-07-10T12:00") and not at("harbor_goodtime", "2026-12-05T12:00") and not at("harbor_goodtime", "2026-05-22T12:00") and at("harbor_goodtime", "2027-05-29T12:00"),
		"Goodtime III: at the pier in July 2026, not in December, back on 29 May 2027")
	ok(at("harbor_boats", "2026-08-01T12:00") and not at("harbor_boats", "2026-12-05T12:00"), "marina boats: in August, not in December")
	# indoors
	ok(at("tower_city_tree", "2026-12-05T12:00") and at("tower_city_tree", "2026-12-31T20:00") and not at("tower_city_tree", "2027-01-01T12:00") and not at("tower_city_tree", "2026-11-27T12:00"),
		"Tower City's tree: 28 Nov to 31 Dec 2026")
	ok(at("arcade_holiday", "2026-12-05T12:00") and not at("arcade_holiday", "2026-07-10T12:00"), "the Arcade's decorations: in December, not in July")
	ok(at("voinovich_tree", "2026-12-05T12:00") and not at("voinovich_tree", "2026-11-27T12:00"), "Voinovich Park's tree: from 28 Nov 2026")
	# a year nobody has looked up: the usual dates
	ok(at("square_tree", "2029-12-25T19:00") and at("square_tree", "2030-01-02T19:00") and not at("square_tree", "2029-03-10T19:00") and not at("square_tree", "2029-11-20T19:00"),
		"tree in a later year: the usual dates (28 Nov to 5 Jan)")
	ok(at("square_fountain", "2029-07-10T12:00") and not at("square_fountain", "2029-01-10T12:00"), "fountain jets in a later year: May to September")
	ok(Seasons.on("no_such_key", 0.0), "a thing with no dates is always there")
	# every seasonal chunk and node in the baked world has dates
	var missing := []
	var seen := []
	for f in DirAccess.get_files_at("res://world/chunks"):
		if not f.ends_with(".scn"):
			continue
		var id := String(f).get_basename()
		if id.begins_with(Seasons.PREFIX):
			var key := id.trim_prefix(Seasons.PREFIX)
			seen.append(key)
			if not Seasons.WINDOWS.has(key):
				missing.append(key)
		elif id.begins_with("in_DT_"):
			var st: SceneState = (load("res://world/chunks/" + f) as PackedScene).get_state()
			for i in st.get_node_count():
				var n := String(st.get_node_name(i))
				if n.begins_with("Season_") and String(st.get_node_path(i, true)) == ".":
					seen.append(n.trim_prefix("Season_"))
					if not Seasons.WINDOWS.has(n.trim_prefix("Season_")):
						missing.append(n)
	ok(missing.is_empty() and seen.size() >= 1, "%d seasonal pieces in the baked world, all with dates: %s%s" % [seen.size(), ", ".join(seen), "" if missing.is_empty() else "; MISSING " + str(missing)])
	print("SEASONS TEST %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
