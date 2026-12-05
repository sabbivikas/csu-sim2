extends SceneTree
## godot --headless --path . -s tools/life/test_streets.gd
const Events := preload("res://scripts/life/streets/events.gd")
const Component := preload("res://scripts/life/event_streets.gd")
const Calendar := preload("res://scripts/life/calendar.gd")
const StreetLife := preload("res://scripts/downtown/street_life.gd")
const Riders := preload("res://scripts/life/streets/event_riders.gd")
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Rail := preload("res://scripts/downtown/street_rail.gd")

class World extends Node:
	var _args := {}
	var features := {}
	var interiors := {"outdoor_on":true,"inside":false}

class District extends Node:
	var street_crowd: Node
	var street_traffic: Node
	var street_rail: Node

class Walkers extends Node:
	var life: Dictionary
	var crowd: Node3D
	var state := {"walkers":11,"still":3}
	var _events_t := 0.0

class Traffic extends Node:
	var sim := {"event_pressure":0.0,"asleep":false,"fleet":[{"active":true,"bus":false,"city":true}]}
	var riders = Riders.new()
	var main: Node

class Schedule extends Node:
	var fixtures: Array
	var venues: Dictionary
	func games() -> Array:
		return fixtures
	func venue(id: String) -> Dictionary:
		return venues.get(id, {})

var failures := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	Clock.set_local("2026-12-06T13:00")
	var start := int(Clock.unix())
	var home := {"id":"test-football","venue":"browns","team":"browns","opponent":"Cincinnati Bengals",
		"start":start,"home":true,"on_site":true,"season_type":"regular"}
	var rows: Array = [home,home]
	for change: Dictionary in [{"home":false},{"on_site":false},{"start":null},{"status":"Postponed"},
		{"status":"Canceled"},{"status":"Suspended"},{"team":"unknown"},{"venue":"rocket"}]:
		var invalid := home.duplicate()
		invalid.merge(change,true)
		invalid.id = str(rows.size())
		rows.append(invalid)
	var venues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/venues.json"))
	var base: Dictionary = load("res://scripts/downtown/street.res").get_meta("life")
	var shipped: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/schedules.json"))
	var expected := {}
	for fixture: Dictionary in shipped.games:
		if Calendar.playable_fixture(fixture):
			expected[fixture.id] = true
	var actual := Events.calendar([], shipped.games, venues)
	check(not expected.is_empty() and actual.size() == expected.size(), "shipped schedule has one row per playable home date")
	for e: Dictionary in actual:
		check(expected.erase(e.id), "unique playable fixture " + str(e.id))
	check(expected.is_empty(), "all eligible fixtures covered")
	print("Full schedule: ", shipped.games.size(), " published rows, ", actual.size(), " on-site timed events")
	var calendar := Events.calendar(base.events,rows,venues)
	check(calendar.filter(func(e): return e.k == "nfl").size() == 1,"one football event, including all approaches")
	for k in ["theatre","market","college_basketball","concert"]:
		check(calendar.filter(func(e): return e.k == k) == base.events.filter(func(e): return e.k == k),"preserve existing " + k)
	var football: Dictionary = calendar.back()
	check(Events.inside_count(football, start-8000) == 0, "partners outside before gates open")
	check(Events.inside_count(football,start) == football.attendance,"simulated attendance at kickoff")
	check(Events.inside_count(football,Calendar.ends(home)+3600) < football.attendance,"spectators disperse")
	check(StreetLife.event_level(football,Vector2(-1427,-436),start-900) > 0.5,"fans on East 9th at the lake")
	var postseason := home.duplicate()
	postseason.merge({"id":"baseball","team":"guardians","venue":"guardians","season_type":"postseason"},true)
	var baseball: Dictionary = Events.calendar([], [postseason], venues)[0]
	check(baseball.gates == Calendar.opens(postseason),"shared postseason opening")
	for position in [Vector2(-1100,720),Vector2(-879,919),Vector2(-694,640)]:
		check(StreetLife.event_level(baseball,position,start-900) > 0.45,"Gateway access " + str(position))
	check(StreetLife.event_level(baseball,Events.TAILGATE,start-900) == 0.0,"baseball stays out of Muni Lot")
	check(Events.calendar(base.events,[],venues).all(func(e): return e.k not in Events.SPORT.values()),"no inferred games on an empty schedule")

	var world := World.new()
	root.add_child(world)
	var dt := District.new()
	world.add_child(dt)
	world.features["downtown"] = {"part":dt}
	var walk := Walkers.new()
	var crowd := Crowd.new()
	walk.crowd = crowd
	walk.life = base
	world.add_child(crowd)
	crowd.set_process(false)
	dt.add_child(walk)
	dt.street_crowd = walk
	var traffic := Traffic.new()
	traffic.main = world
	traffic.riders.tr = traffic
	traffic.riders._first = false
	dt.add_child(traffic)
	dt.street_traffic = traffic
	var rail := Rail.new()
	rail.rules = base.rail.duplicate(true)
	rail._today = "2026-12-06"
	dt.add_child(rail)
	rail.set_process(false)
	rail.set_physics_process(false)
	dt.street_rail = rail
	var supply := Schedule.new()
	supply.fixtures = rows
	supply.venues = venues
	world.add_child(supply)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	var event := Component.new()
	world.add_child(event)
	event.setup(world,supply)
	event.set_process(false)
	Clock.set_local("2026-12-06T11:45")
	cam.position = Vector3(Events.TAILGATE.x,2,Events.TAILGATE.y)
	event._process(1.0)
	var s := event.stats()
	check(s.venue == "browns" and s.phase == "arriving" and s.transaction == "none","normal entrance state")
	check(s.activity_counts.tailgate_canopies == 3 and s.activity_counts.featured_fans > 0,"tailgate visible with guests")
	check(crowd.count() == s.activity_counts.featured_fans and event._kit.mesh.get_surface_count() == 1,"single batched pitch mesh, shared crowd")
	var elevated: float = traffic.sim.event_pressure
	traffic.riders._clock()
	var bus_rate: float = traffic.riders.stats.rate
	traffic.riders.event_demand = 0.0
	traffic.riders._clock()
	check(elevated > 0 and bus_rate > traffic.riders.stats.rate, "local car pressure and bus rider increase at the same clock")
	s.activity_counts.clear()
	check(not event.stats().activity_counts.is_empty(),"stats read is independent")
	cam.position = Vector3(-1928,2,-327)
	event._process(1.0)
	check(event.stats().activity_counts.gate_walkers > 0 and not event._kit.visible,"gate arrivals, tailgate culled")
	cam.position = Vector3(-2002,2,-181)
	event._process(1.0)
	check(event.stats().activity_counts.rail_waiters > 0, "passengers approach the scheduled stadium train")
	rail.cars_now = [{"line":"Waterfront","x":-2002,"z":-180,"stand":true}]
	var before: int = event.stats().activity_counts.rail_waiters
	event._process(1.0)
	check(event.stats().activity_counts.rail_waiters < before, "boarding thins the station group")
	cam.position = Vector3(-1928,2,-327)
	Clock.set_local("2026-12-06T16:20")
	event._process(1.0)
	check(event.stats().phase == "departing" and event.stats().activity_counts.gate_walkers > 0,"outflow after modeled end")
	cam.set_cull_mask_value(1,false)
	event._process(1.0)
	check(event.stats().room == "interior" and crowd.count() == 0, "separate concourse camera layer hides the street")
	cam.set_cull_mask_value(1,true)
	world.interiors.outdoor_on = false
	event._process(1.0)
	check(crowd.count() == 0 and traffic.sim.event_pressure == 0.0, "hidden exterior clears its guest pool and demand")
	world.interiors.outdoor_on = true
	Clock.set_local("2026-12-07T12:00")
	cam.position = Vector3(Events.TAILGATE.x,2,Events.TAILGATE.y)
	event._process(1.0)
	check(event.stats().phase == "quiet" and crowd.count() == 0,"off day clears fixture activity")

	Clock.set_local("2026-12-05T19:00")
	cam.position = Vector3(-510,2,160)
	event._process(1.0)
	check(event.stats().venue == "playhouse_square" and event.stats().activity_counts.gate_walkers > 0,"existing theatre evening receives walkers")
	event._update_waterfront({"year":2026,"month":10,"day":1})
	rail._today = "2026-10-01"
	check(rail._headway({"line":"Waterfront"}, 18) > 0 and rail._headway({"line":"Waterfront"}, 7) == 0, "published evening Waterfront run")
	event._update_waterfront({"year":2026,"month":10,"day":2})
	rail._today = "2026-10-02"
	check(rail._headway({"line":"Waterfront"}, 0.5) > 0 and rail._headway({"line":"Waterfront"}, 1) == 0, "after-midnight service cutoff")
	event.free()
	check(walk.life == base and traffic.sim.event_pressure == 0.0,"detaching restores original rules")
	world.free()
	Crowd.release()
	print("EVENT STREETS ", checks, " checks, ",failures," failures")
	quit(1 if failures else 0)
