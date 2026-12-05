extends SceneTree
## codex/food: exercise shipped scenes and a saved assignment at the former counter.
const Dining := preload("res://scripts/features/dining.gd")
const Jobs := preload("res://scripts/features/jobs.gd")
const Econ := preload("res://scripts/econ/econ.gd")
var failed := 0

class Host extends Node:
	var player := CharacterBody3D.new()
	var streamer := {"loaded": {}}
	var features := {}
	var interiors := {"inside": false}

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL ", what)

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var host := Host.new()
	root.add_child(host)
	host.add_child(host.player)
	var hours := preload("res://scripts/features/hours.gd").new()
	host.add_child(hours)
	hours.load_data()
	host.features.hours = hours
	var dining := Dining.new()
	dining.main = host
	dining._hud = Label.new()
	host.add_child(dining._hud)
	for id in ["in_R_yum", "t_0_-1", "in_SC_hall"]:
		var chunk = load("res://world/chunks/%s.scn" % id).instantiate()
		host.streamer.loaded[id] = chunk
		host.add_child(chunk)
		dining._on_chunk(id)
	var visible_text := []
	for id in ["in_R_yum", "t_0_-1"]:
		for label in host.streamer.loaded[id].find_children("*", "Label3D", true, false):
			if label.visible:
				visible_text.append(label.text)
		if id == "in_R_yum":
			check(visible_text == ["Moved"], "old menu screens no longer advertise dishes")
	for text in ["YumVillage moved", "2207 CHESTER AVE", "Pizza Hut", "PIZZA"]:
		check(text in visible_text, "street sign " + text)
	check(not dining.serving("YumVillage"), "former counter closed")
	var indoor := preload("res://scripts/crowds/indoor.gd").new()
	check(not indoor._open({"id": "in_R_yum", "key": ""}), "old interior blocks ambient crowd spawns")
	indoor._food.free()
	indoor.free()
	var market: Dictionary = dining._places.filter(func(p): return p.d.key == "viking_marketplace")[0]
	check(not market.shutters.is_empty() and not market.gates.is_empty() and not market.boards.is_empty(), "shipped Marketplace fixtures found")
	for sample in [
		["2026-12-04T18:59", true, "Dinner until 7 pm"],
		["2026-12-04T19:00", false, "Closed"], ["2026-12-04T19:59", false, "Closed"],
		["2026-12-04T20:00", false, "Closed"], ["2026-12-05T08:00", true, "Brunch"],
		["2026-12-18T12:00", false, "Closed"],
	]:
		Clock.set_local(sample[0])
		dining._tick()
		check(dining.serving(market.d.key) == sample[1], "queue " + sample[0])
		for shutter in market.shutters:
			check(shutter.visible != sample[1], "shutter " + sample[0])
		for gate in market.gates:
			check(gate.visible != sample[1] and gate.get_node("Shape").disabled == sample[1], "gate " + sample[0])
		for board in market.boards:
			check(board.text.begins_with(sample[2]) and not board.text.begins_with("Closed: closes"), "board " + sample[0])
	check_jobs(host)
	dining.free()
	host.free()
	print("Legacy food service checks: ", failed, " failed")
	quit(1 if failed else 0)

func check_jobs(host: Host) -> void:
	var data := Econ.load_data()
	var epoch := int(data.college.epoch_utc)
	var player := Econ.new_player("p", "Tester", epoch, data)
	player.origin = "domestic"
	player.lease = "unit"
	var world := {"players": {"p": player}, "units": {}, "groups": {}}
	var jobs := Jobs.new()
	jobs.main = host
	jobs.J = data.jobs
	var old_job := Jobs.Rules.find_job(data.jobs, "yum")
	host.player.position = Vector3(old_job.at[0], old_job.at[1], old_job.at[2])
	check(jobs._job_here().is_empty() and jobs._blocked(old_job) != "", "closed storefront has no hiring interaction")
	var hired := Econ.apply(world, "p", "jobs.apply", {"job": "yum", "slots": ["mon-11"]}, epoch, data)
	check(hired.ok, "construct pre-closure assignment")
	world = JSON.parse_string(JSON.stringify(hired.world))
	jobs._st = world.players.p
	check(jobs._job_here().get("id") == "yum", "saved employee retains clock-in location")
	var clock_in := epoch + floori(11.0 * 86400.0 / 168.0)
	var started := Econ.apply(world, "p", "jobs.shift_start", {"job": "yum"}, clock_in, data)
	check(started.ok, "existing shift starts")
	var paid := Econ.apply(started.world, "p", "jobs.shift_end", {"done": 10}, clock_in + 120, data)
	check(paid.ok and paid.world.players.p.jobs.last.total == 4400, "existing four-hour shift pays full wage")
	var left := Econ.apply(paid.world, "p", "jobs.quit", {"job": "yum"}, clock_in + 121, data)
	check(left.ok, "existing worker can quit")
	var other := Econ.apply(left.world, "p", "jobs.apply", {"job": "subway", "slots": ["tue-11"]}, clock_in + 122, data)
	check(other.ok, "released worker can take another job")
	var next := Econ.apply(other.world, "p", "jobs.shift_start", {"job": "subway"}, clock_in + floori(86400.0 / 7.0), data)
	check(next.ok, "worker can clock in at next job")
	jobs.free()
