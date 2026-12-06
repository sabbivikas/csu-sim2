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
##   - skaters on Public Square's rink (scripts/downtown/skaters.gd): none while the rink is shut or away, 2 to 14
##     in every open half hour of the season; their oval is the rink module's; 14 of them moved for 90 s keep to
##     their lanes, go round counter-clockwise, never touch each other or a player standing on the ice
## Prints "TEST street: ..." lines and "STREET TEST PASS" or "STREET TEST FAIL".
const StreetSim := preload("res://scripts/downtown/street_sim.gd")
const Life := preload("res://scripts/downtown/street_life.gd")
const Skaters := preload("res://scripts/downtown/skaters.gd")
const Seasons := preload("res://scripts/downtown/seasons.gd")
const Rink := preload("res://tools/downtown/landmarks/se_square_rink.gd")

var fails := 0
var _pool_test := false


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
	_skaters()
	_pool_test = true            # on the first frame: its camera has to be in the tree


func _process(_dt: float) -> bool:
	if _pool_test:
		_pool_test = false
		_skater_pool()
		_end()
	return false


## Skaters on Public Square's rink: how many by day and hour, and the motion on its own (no pool, no crowd).
func _skaters() -> void:
	var want := func(when: String) -> int: return Skaters.wanted(Seasons.local_unix(when))
	ok(want.call("2026-12-05T19:30") == 14 and want.call("2026-12-06T15:00") == 14, "skaters: 14 on a Saturday evening and a Sunday afternoon")
	ok(want.call("2026-12-08T19:30") == 6 and want.call("2026-12-23T19:30") == 14, "skaters: 6 on a Tuesday evening, 14 on Wed 23 Dec")
	ok(want.call("2026-12-07T19:30") == 0 and want.call("2026-12-08T13:00") == 0 and want.call("2026-12-05T11:00") == 0 and want.call("2026-12-05T22:00") == 0,
		"skaters: none on a Monday, on a Tuesday at 1 pm, before noon or at closing time on a Saturday")
	ok(want.call("2026-07-10T13:00") == 0 and want.call("2026-11-20T19:30") == 0 and want.call("2027-02-20T15:00") == 0, "skaters: none while the rink is away")
	var lo := 99
	var hi := 0
	var agree := true
	var t := Seasons.local_unix("2026-11-20T00:00")
	while t < Seasons.local_unix("2027-02-20T00:00"):
		var k := Skaters.wanted(t)
		if (k > 0) != Seasons.rink_open(t):
			agree = false
		if k > 0:
			lo = mini(lo, k)
			hi = maxi(hi, k)
		t += 900.0
	ok(agree and lo >= 2 and hi == 14, "skaters: some exactly while the rink is open, all season (%d to %d)" % [lo, hi])
	ok(Skaters.C.is_equal_approx(Rink.C) and is_equal_approx(Skaters.A, Rink.A) and is_equal_approx(Skaters.B, Rink.B) and is_equal_approx(Skaters.YAW, Rink.YAW),
		"skaters: the oval is the rink module's")
	ok(Skaters.point(PI, 1.0).distance_to(Vector2(-1534.4, 348.7)) < 0.1, "skaters: the west tip is where the gate is")
	# The motion: 14 skaters for 90 s at 60 frames a second, a player standing still on the ice in an outer lane.
	var sk = Skaters.new()
	var player := Vector3(Skaters.point(1.2, 0.62).x, 0.1, Skaters.point(1.2, 0.62).y)
	for i in 14:
		sk._join(player, true)
	var start: PackedFloat64Array = sk._th.duplicate()
	var turned := PackedFloat64Array()
	turned.resize(14)
	var near_each := 1e9
	var near_player := 1e9
	var in_lane := true
	var ccw := true
	var fastest := 0.0
	var stopped := 0
	for f in 5400:
		var before: PackedFloat64Array = sk._th.duplicate()
		sk.step(1.0 / 60.0, player)
		for i in sk.n:
			var q := Vector2(sk._x[i], sk._z[i])
			var d: float = wrapf(before[i] - sk._th[i], -PI, PI)
			turned[i] += d
			if d < -1e-9:
				ccw = false
			if not Rink.inside(q, -1.45) or sk._s[i] < Skaters.S_MIN - 1e-6 or sk._s[i] > Skaters.S_OUT + 1e-6:
				in_lane = false
			if sk._home[i] < Skaters.S_MIN or sk._home[i] > Skaters.S_MAX:
				in_lane = false
			fastest = maxf(fastest, sk._cv[i])
			if sk._cv[i] < 0.05:
				stopped += 1
			near_player = minf(near_player, q.distance_to(Vector2(player.x, player.z)))
			for j in i:
				near_each = minf(near_each, q.distance_to(Vector2(sk._x[j], sk._z[j])))
	var laps := 1e9
	for i in 14:
		laps = minf(laps, turned[i] / TAU)
	ok(sk.n == 14, "skaters: 14 found room on the ice")
	ok(in_lane, "skaters: every lane is 2.5 to 8 m inside the boards (short axis), and nobody comes within 1.5 m of them")
	ok(ccw and laps > 2.0, "skaters: all go round counter-clockwise (the slowest made %.1f laps in 90 s)" % laps)
	ok(fastest <= 5.0 and fastest > 3.5, "skaters: the fastest went %.1f m/s" % fastest)
	ok(near_each > 0.6, "skaters: never closer than %.2f m to each other" % near_each)
	ok(near_player > 0.75, "skaters: never closer than %.2f m to a player standing on the ice (%d skater-frames stopped)" % [near_player, stopped])
	# seen from above, counter-clockwise: at the east tip they head north (towards smaller z along the grid)
	var e := Skaters.point(0.0, 0.5)
	var e2 := Skaters.point(-0.01, 0.5)
	ok((e2 - e).dot(Vector2(sin(Skaters.YAW), cos(Skaters.YAW))) < 0.0, "skaters: at the east tip they head the grid's north")
	sk.put_away()
	ok(sk.n == 0, "skaters: all off the ice when put away")


## A stand-in for the shared crowd and for street_crowd.gd's pool: what skaters.gd reads and writes of them.
class FakeCrowd extends Node3D:
	var xf := {}
	var speed := {}
	var anim := {}
	func set_xform(id: int, x: Transform3D) -> void:
		xf[id] = x
	func set_speed(id: int, v: float) -> void:
		speed[id] = v
	func set_anim(id: int, a: String) -> void:
		anim[id] = a


class FakePool extends Node:
	var walkers: Array = []
	var crowd: Node3D
	var state := {}
	func _far_xf() -> Transform3D:
		return Transform3D(Basis(), Vector3(1e6, -100.0, 1e6))


## Taking walkers from the pool and handing them back: at once when the camera comes near, out of sight only while
## it stays, everyone back when it leaves; a walker's rank is its own again afterwards.
func _skater_pool() -> void:
	var pool := FakePool.new()
	pool.crowd = FakeCrowd.new()
	for i in 170:
		pool.walkers.append({"i": i, "id": i + 1, "rank": i / 170.0, "on": i < 60, "placed": i < 60, "x": Skaters.C.x + 60.0, "z": Skaters.C.y + 300.0})
	var cam := Camera3D.new()
	root.add_child(cam)
	var towards := func(from: Vector3, to: Vector3) -> void: cam.look_at_from_position(from, to)
	var rink := Vector3(Skaters.C.x, 0.0, Skaters.C.y)
	var here := rink + Vector3(40.0, 6.0, 30.0)
	var away := here + (here - rink)
	var sk = Skaters.new(pool)
	var run := func(seconds: float, cap: float) -> void:
		for f in int(seconds * 20.0):
			sk.tick(0.05, cam, Vector3(0, 0, 0), cap)
	var ranks_back := func() -> bool:
		for i in 170:
			if not is_equal_approx(pool.walkers[i].rank, i / 170.0):
				return false
		return true
	Clock.set_local("2026-12-05T19:30")
	towards.call(here, rink)
	run.call(1.0, 1.0)
	var taken := 0
	var street := 0
	for w in pool.walkers:
		if w.rank >= Skaters.OUT:
			taken += 1
			if w.on or w.i < 156:
				street += 1
	ok(sk.n == 14 and taken == 14 and street == 0, "skater pool: 14 walkers taken at once when the camera comes near, from the end of the pool (%d, %d)" % [sk.n, taken])
	var on_ice := true
	for i in sk.n:
		var o: Vector3 = pool.crowd.xf[sk._id[i]].origin
		if not Rink.inside(Vector2(o.x, o.z), -1.45) or not is_equal_approx(o.y, Skaters.ICE_Y) or float(pool.crowd.speed[sk._id[i]]) > 5.0 or pool.crowd.anim[sk._id[i]] != "skate":
			on_ice = false
	ok(on_ice, "skater pool: each is written to the shared crowd on the ice (y %.3f), with the skating cycle at real speed" % Skaters.ICE_Y)
	run.call(6.0, 0.5)
	ok(sk.want == 7 and sk.n == 14, "skater pool: at half the frame-rate cap 7 are wanted; nobody leaves while watched (%d on the ice)" % sk.n)
	towards.call(here, away)
	run.call(1.0, 0.5)
	ok(sk.n == 7, "skater pool: ... and 7 leave when the camera looks away (%d left)" % sk.n)
	Clock.set_local("2026-12-07T19:30")
	run.call(6.0, 1.0)
	var walking_again := true
	for a in pool.crowd.anim.values():
		walking_again = walking_again and a == "walk"
	ok(sk.want == 0 and sk.n == 0 and ranks_back.call() and walking_again, "skater pool: a Monday: nobody wanted, everyone a walker again with its own rank and walk animation")
	var parked := true
	for w in pool.walkers:
		if w.rank > 150.0 / 170.0 and (pool.crowd.xf.has(w.id) and pool.crowd.xf[w.id].origin.x < 1e5 or w.on):
			parked = false
	ok(parked, "skater pool: handed back parked, for the pool's own relocation")
	Clock.set_local("2026-12-05T19:30")
	towards.call(here, rink)
	run.call(8.0, 1.0)
	ok(sk.want == 14 and sk.n == 0, "skater pool: the rink opens while watched: nobody pops onto the ice (%d)" % sk.n)
	towards.call(here, away)
	run.call(9.0, 1.0)
	ok(sk.n >= 4 and sk.n <= 6, "skater pool: ... they come one every two seconds while the camera looks away (%d after 9 s)" % sk.n)
	towards.call(rink + Vector3(400, 6, 0), rink)
	run.call(1.0, 1.0)
	ok(sk.n == 0 and ranks_back.call(), "skater pool: all walkers again when the camera is 400 m away")
	sk.forced = 9
	sk._want_t = 0.0             # (the game sets `forced` before the first frame)
	Clock.set_local("2026-07-10T13:00")
	towards.call(here, rink)
	run.call(1.0, 0.3)
	ok(sk.n == 9, "skater pool: --dt-skaters=9 puts 9 on the ice whatever the day and the cap (%d)" % sk.n)
	sk.put_away()
	ok(sk.n == 0 and ranks_back.call(), "skater pool: put away with the pool")
	cam.queue_free()
	pool.crowd.free()
	pool.free()


func _end() -> void:
	print("STREET TEST %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
