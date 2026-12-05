extends SceneTree
## Downtown street-life check (stage 4), headless, no scene: the baked rules and the traffic simulation alone.
##   tools/downtown/street.sh        (guarded)   or   godot --headless --path . --script res://tools/downtown/street_test.gd
## Checks:
##   - scripts/downtown/street.res loads with its network, footways, rail lines and clock rules
##   - traffic round Public Square at a weekday lunch: cars and city buses are out, no car is ever on the bus-only
##     roadway through the Square, buses are only on roads of a bus route; more cars at 5 pm than at 3 am
##   - the HealthLine's headway follows the timetable bands (15 minutes by day, longer overnight)
##   - the Red, Blue and Green lines are in the baked rail; the Blue and Green lines end at Tower City; the
##     Waterfront Line runs on a Browns game day and not on an ordinary day
##   - people on foot: Public Square is busiest at weekday lunch, East 4th in the evening, the stadium on a game
##     day; every level stays within 0..1
## Prints "TEST street: ..." lines and "STREET TEST PASS" or "STREET TEST FAIL".
const StreetSim := preload("res://scripts/downtown/street_sim.gd")
const Life := preload("res://scripts/downtown/street_life.gd")

var fails := 0


func ok(cond: bool, what: String) -> void:
	print("TEST street: %s %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func _initialize() -> void:
	var res = load("res://scripts/downtown/street.res")
	ok(res != null, "street.res loads")
	if res == null:
		_end()
		return
	var net: Dictionary = res.get_meta("net")
	var nav: Dictionary = res.get_meta("nav")
	var rail: Array = res.get_meta("rail")
	var life: Dictionary = res.get_meta("life")
	ok(net.roads.size() > 300 and nav.paths.size() > 800, "%d roads, %d footways" % [net.roads.size(), nav.paths.size()])
	ok((life.get("zones", []) as Array).size() >= 5 and (life.get("events", []) as Array).size() > 50,
		"%d zones, %d events" % [(life.get("zones", []) as Array).size(), (life.get("events", []) as Array).size()])
	var n_busonly := 0
	for R in net.roads:
		if R.get("busonly", false):
			n_busonly += 1
	ok(n_busonly >= 1, "%d bus-only road pieces (Superior Avenue through Public Square)" % n_busonly)

	# ---- traffic ------------------------------------------------------------------------------------------
	var counts := {}
	for spec in [["lunch", 12.5, 2], ["rush", 17.2, 2], ["night", 3.0, 2]]:
		var sim = StreetSim.new(net, false)
		sim.life = life
		sim.cam = Vector2(-1542, 315)
		var on_busonly := 0
		var off_route := 0
		var cars := 0
		var city := 0
		for i in 1500:
			sim.hour = spec[1]
			sim.dow = spec[2]
			sim.update(1.0 / 30.0)
			if i % 50 == 49:
				cars = 0
				city = 0
				for v in sim.fleet:
					if not v.active:
						continue
					var R: Dictionary = sim.roads[v.road]
					if v.city:
						city += 1
						if not R.chester:
							off_route += 1
					elif not v.bus:
						cars += 1
						if R.get("busonly", false):
							on_busonly += 1
		counts[spec[0]] = [cars, city]
		ok(on_busonly == 0, "%s: no car on the bus-only roadway (%d cars, %d city buses out)" % [spec[0], cars, city])
		ok(off_route == 0, "%s: every city bus on a bus route" % spec[0])
	ok(counts.lunch[0] >= 30 and counts.lunch[1] >= 3, "weekday lunch at Public Square: %d cars, %d city buses" % counts.lunch)
	ok(counts.rush[0] > counts.night[0] * 2, "more cars at the evening rush (%d) than at 3 am (%d)" % [counts.rush[0], counts.night[0]])
	ok(is_equal_approx(Life.healthline(life, 12.0, 2), 900.0) and Life.healthline(life, 3.0, 2) > 1000.0,
		"HealthLine every %d s at noon, %d s at 3 am" % [int(Life.healthline(life, 12.0, 2)), int(Life.healthline(life, 3.0, 2))])

	# ---- rail ---------------------------------------------------------------------------------------------
	var by := {}
	for r in rail:
		by[r.line] = int(by.get(r.line, 0)) + 1
		if r.line == "Blue" or r.line == "Green":
			var names := []
			for st in r.stations:
				names.append(String(st.name))
			ok(names == ["Tower City"], "%s piece stops only at Tower City (%s)" % [r.line, str(names)])
	ok(by.has("Red") and by.has("Blue") and by.has("Green") and by.has("Waterfront"), "rail lines: %s" % str(by))
	var wf: Dictionary = (life.get("rail", {}) as Dictionary).get("Waterfront", {})
	ok((wf.get("dates", []) as Array).has("2026-12-06") and not (wf.get("dates", []) as Array).has("2026-12-08"),
		"Waterfront Line runs on 6 Dec 2026 (a home game) and not on 8 Dec")
	ok(is_equal_approx(float(life.rail.Red.headway), 900.0) and is_equal_approx(float(life.rail.Blue.headway), 1800.0), "Red Line every 15 minutes, Blue every 30")

	# ---- people on foot -----------------------------------------------------------------------------------
	var sq := Vector2(-1542, 315)
	var e4 := Vector2(-1250, 365)
	var stadium := Vector2(-2033, -389)
	var tue := 1796749200.0          # Tue 8 Dec 2026, 12:00 EST
	var lo := 1.0
	var hi := 0.0
	for h in 24:
		for at in [sq, e4, stadium, Vector2(-900, -200)]:
			for dow in [0, 2, 6]:
				var v := Life.people(life, h + 0.5, dow, at, tue, [])
				lo = minf(lo, v)
				hi = maxf(hi, v)
	ok(lo >= 0.0 and hi <= 1.0 and hi > 0.8, "levels within 0..1 (%.2f to %.2f)" % [lo, hi])
	var noon := Life.people(life, 12.5, 2, sq, tue, [])
	ok(noon > Life.people(life, 3.0, 2, sq, tue, []) * 5.0 and noon > Life.people(life, 10.0, 2, sq, tue, []),
		"Public Square busiest at weekday lunch (%.2f; 10 am %.2f; 3 am %.2f)" % [noon, Life.people(life, 10.0, 2, sq, tue, []), Life.people(life, 3.0, 2, sq, tue, [])])
	ok(Life.people(life, 19.5, 5, e4, tue, []) > Life.people(life, 15.0, 5, e4, tue, []),
		"East 4th busier at 7:30 pm than at 3 pm on a Friday (%.2f against %.2f)" % [Life.people(life, 19.5, 5, e4, tue, []), Life.people(life, 15.0, 5, e4, tue, [])])
	# a Browns home game: Sunday 6 Dec 2026, 1 pm kick-off; an hour before
	var game := 0.0
	for e in life.events:
		if String(e.k) == "nfl" and Vector2(e.x, e.z).distance_to(stadium) < 50.0:
			game = float(e.start)
			break
	ok(game > 0.0, "a stadium game is in the events list")
	if game > 0.0:
		var t := game - 3600.0
		var ev := Life.events_now(life, t)
		var with_game := Life.people(life, 12.0, 0, stadium, t, ev)
		var without := Life.people(life, 12.0, 0, stadium, t, [])
		ok(ev.size() >= 1 and with_game > without + 0.4, "the stadium an hour before kick-off: %.2f (an ordinary Sunday noon %.2f)" % [with_game, without])
		ok(Life.events_now(life, game - 86400.0 * 3.0 + 7200.0).filter(func(e): return String(e.k) == "nfl").is_empty(), "no game three days earlier")
	_end()


func _end() -> void:
	print("STREET TEST %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
