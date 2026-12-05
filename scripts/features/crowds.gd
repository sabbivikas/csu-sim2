extends Node
## Crowds (parity rows, People: "Outdoor crowd by the clock", "Walkers wait for the light", "Indoor walkers, seated
## students", "Teacher at the front of every class in session"; Dining: "Students queue, carry trays, sit and eat",
## "Busier at meal times, empty when closed"; Hours: "people leave at closing"). Notes, labels and sources:
## docs/parts/crowds.md, research/crowds-2026-12-03.md.
##
##   scripts/npc/population.gd    npc residents, visitors, scheduled trips and signal crossings
##   scripts/crowds/indoor.gd    corridor walkers, students on the rooms' chairs, teachers, dining queues and diners
##   scripts/crowds/rules.gd     the clock rules (busy hours, class change from the timetable, meal times)
## Bodies: scripts/people (crowd_mm.gd MultiMeshes; teachers are person.gd). Looks: CrowdMM.wardrobe_look(seed),
## stable per person; winter clothes in winter (Look.is_winter by the game's month and snow cover).
##
## API (main.features["crowds"]):
##   traffic_people() -> PackedVector2Array   walkers in the street at a crossing (traffic brakes for them)
##   counts() -> Dictionary                    outdoor/indoor numbers now (tests, HUD with --crowds-debug)
## Args (desktop --x=y, web ?x=y):
##   crowds=off               no crowds (same as nofeature=crowds)
##   crowds-walkers=N         npc fixed background visitor count (0–40). Default adapts to device and frame time.
##   crowds-floor=Y           indoors with a fixed camera: the floor height to fill (screenshots)
##   crowds-debug             a HUD line with the counts, nav build prints

const CrowdMM := preload("res://scripts/people/crowd_mm.gd")
const Look := preload("res://scripts/people/look.gd")
const Outdoor := preload("res://scripts/npc/population.gd") # npc scheduled residents and visitors
const Indoor := preload("res://scripts/npc/indoor.gd") # npc reserved seats and purposeful departures
const Bodies := preload("res://scripts/crowds/bodies.gd")
const OUTDOOR_WINDOW_POSE_INTERVAL := 0.10 # refresh street poses at 10 Hz from indoor windows
const Crowd := preload("res://scripts/npc/crowd_renderer.gd") # npc skips idle empty pools

var main: Node
var outdoor: Node
var indoor: Node
var out_crowd: Node3D
var in_crowd: Node3D
var bodies: Node3D               # people are solid: capsules and walker avoidance (scripts/crowds/bodies.gd)
var winter := false
var _winter_t := 0.0
var _hud: Label
var _hud_t := 0.0
var _print_t := 0.0
var _off := false
var _warm := []                   # [crowd, id] bodies drawn in front of the camera while loading (_warm_up)
var _warm_frames := 0


func setup(m: Node) -> void:
	main = m
	bodies = Bodies.new()            # also for roommates, teachers and other players when the crowds are off
	add_child(bodies)
	bodies.setup(main)
	if String(main._args.get("crowds", "")) == "off":
		_off = true
		return
	var phone: bool = main._is_phone() or main._args.has("phone")
	out_crowd = Crowd.new()
	out_crowd.name = "crowd_outdoor"
	in_crowd = Crowd.new()
	in_crowd.name = "crowd_indoor"
	in_crowd.indoor = true
	in_crowd.view_distance = 60.0
	in_crowd.lod_distance = 12.0 # codex/food: full-detail faces near the player, shared low-detail bodies across the hall
	if phone:
		out_crowd.view_distance = 120.0
		out_crowd.shadow_distance = 0.0
	add_child(out_crowd)
	add_child(in_crowd)
	winter = _winter_now()
	out_crowd.winter = winter
	in_crowd.winter = false          # indoors, coats and hats come off (placed by rule)
	# Build every wardrobe shape now, before chunks stream in, rather than as people first appear: no mesh building
	# mid-game (a hitch), and none while the chunk loader's thread is making meshes.
	var t0 := Time.get_ticks_msec()
	for c in [out_crowd, in_crowd]:
		for s in 600:
			if c._shapes.size() >= CrowdMM.SHAPES:
				break
			c.remove(c.add(CrowdMM.wardrobe_look(s), Transform3D(Basis(), Vector3(0, -500, 0)), "idle", 0.0))
	print("crowds: %d + %d body shapes built in %d ms" % [out_crowd._shapes.size(), in_crowd._shapes.size(), Time.get_ticks_msec() - t0])
	outdoor = Outdoor.new()
	outdoor.name = "outdoor"
	add_child(outdoor)
	outdoor.setup(main, out_crowd, phone)
	indoor = Indoor.new()
	indoor.name = "indoor"
	add_child(indoor)
	indoor.setup(main, in_crowd, phone)
	if main._args.has("crowds-hour"):
		outdoor.force_hour = float(main._args["crowds-hour"])
		indoor.force_hour = outdoor.force_hour
	if main._args.has("crowds-debug"):
		_hud = Label.new()
		_hud.add_theme_font_size_override("font_size", int(13 * main._hud_scale))
		_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_hud.add_theme_constant_override("outline_size", 4)
		_hud.position = Vector2(12, 120 * main._hud_scale)
		main._hud_layer.add_child(_hud)


func traffic_people() -> PackedVector2Array:
	return outdoor.road_people() if outdoor else PackedVector2Array()


func counts() -> Dictionary:
	if _off:
		return {}
	var o: Dictionary = outdoor.state
	var i: Dictionary = indoor.stats
	return {"busy": snappedf(o.busy, 0.01), "class_change": snappedf(o.cc, 0.01), "out_walkers": o.walkers,
		"out_still": o.still, "waiting": o.waiting, "in_walkers": i.walkers, "seated": i.seated, "teachers": i.teachers,
		"queued": i.queued, "carriers": i.carriers, "drawn": out_crowd.drawn + in_crowd.drawn,
		"draw_calls": out_crowd.draw_calls + in_crowd.draw_calls, "winter": winter}


func _winter_now() -> bool:
	var a: Dictionary = main._args
	if a.has("avatar-winter"):
		return String(a["avatar-winter"]) == "1"
	var av = main.features.get("avatar")
	if av and "winter" in av:
		return bool(av.winter)
	var d := Clock.local_dict()
	var snow := 0.0
	if main.sky and "weather" in main.sky:
		snow = float(main.sky.weather.get("snow_cover", 0.0))
	return Look.is_winter(int(d.month), snow)


func _process(dt: float) -> void:
	if not _off and _warm_frames >= 0:
		_warm_up()
	if _off or main.player == null or main.player.frozen or main.streamer.starting:
		return
	var t0 := Time.get_ticks_usec()
	_winter_t -= dt
	if _winter_t <= 0.0:
		_winter_t = 5.0
		var feed = main.features.get("weather") # styles
		var conditions: Dictionary = feed.current if feed and "current" in feed else {}
		var temp = conditions.get("temp_f")
		var summer: bool = Clock.local_dict().month in [6,7,8] if temp == null else float(temp) >= 72.0
		out_crowd.styles_weather = "rain" if conditions.get("rain",0.0) > 0.1 else ("warm" if summer else "")
		var w := _winter_now()
		if w != winter:
			winter = w
			out_crowd.winter = w
	var windowed: bool = main.interiors.inside and main.interiors.outdoor_on
	out_crowd.pose_interval = OUTDOOR_WINDOW_POSE_INTERVAL if windowed else 0.0 # codex/food
	outdoor.tick(dt, main.interiors.outdoor_on)
	indoor.tick(dt)
	if _hud:
		_hud_t -= dt
		if _hud_t <= 0.0:
			_hud_t = 0.5
			_hud.text = "crowds " + str(counts())
			_print_t -= 0.5
			if _print_t <= 0.0:
				_print_t = 2.0
				print("CROWDS ", JSON.stringify(counts()))
	Prof.add("crowds", Time.get_ticks_usec() - t0)


## While the loading screen is up, one body of each crowd stands just in front of the camera for a few frames, so
## the crowd shader's near and shadow variants compile behind it. Without this they compiled on the first walker to
## come within lod_distance: one 170 to 250 ms frame (Chrome and desktop, 12:25 class change, 5 Dec 2026).
func _warm_up() -> void:
	var cam := get_viewport().get_camera_3d()
	if _warm.is_empty():
		if main.streamer.starting and cam:
			var xf := Transform3D(cam.global_basis, cam.global_position - cam.global_basis.z * 3.0 - Vector3.UP * 1.0)
			for c in [out_crowd, in_crowd]:
				_warm.append([c, c.add(CrowdMM.wardrobe_look(0), xf, "walk", 1.4)])
		elif not main.streamer.starting:
			_warm_frames = -1        # play began before there was a camera to warm with
		return
	_warm_frames += 1
	if _warm_frames > 4 or not main.streamer.starting:
		for w in _warm:
			w[0].remove(w[1])
		_warm.clear()
		_warm_frames = -1


func _physics_process(_dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	if bodies and main.player and not main.player.frozen:
		bodies.tick()
	if _off or indoor == null:
		Prof.add("crowds_nav", Time.get_ticks_usec() - t0)
		return
	indoor.physics_step()
	Prof.add("crowds_nav", Time.get_ticks_usec() - t0)
