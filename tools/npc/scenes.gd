extends SceneTree
## Find moments in an ordinary week for reproducible views. Never place or move an actor.
const Day := preload("res://scripts/npc/day.gd")
const Routes := preload("res://scripts/npc/routes.gd")
const College := preload("res://scripts/world/college.gd")
var scenes := {}


func offer(key: String, score: float, t: float, s: Dictionary, weather: String, i: int) -> void:
	if scenes.has(key) and score <= scenes[key].score:
		return
	var p: Vector3 = s.p
	scenes[key] = {
		"score": score, "unix": t, "p": [p.x, p.y, p.z], "yaw": s.yaw, "who": i, "weather": weather, "target": s.target
	}


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var hours = preload("res://scripts/features/hours.gd").new()
	hours.load_data()
	var day := Day.new(Routes.new(), hours)
	var bridge_a := Vector2(19.48, 7.7)
	var bridge_b := Vector2(52.59, 3.34)
	for dow in range(2, 7):
		var start := College.to_unix(1, 4, dow, 0)
		for band in ["cool", "wet"]:
			day.begin(start + 1, band)
			day.advance(999)
			for j in range(0, int(College.day_s()), 6):
				var t := start + j
				var loc := Time.get_datetime_dict_from_unix_time(int(t + Clock.utc_offset_h(t) * 3600))
				var states := []
				var lawn_walkers := 0
				var classes := 0
				var to_class := []
				var outdoor := []
				var queued := 0
				var reading := 0
				for i in day.built:
					var s := day.sample(i, t)
					states.append(s)
					var xz := Vector2(s.p.x, s.p.z)
					if s.zone == "outside" and s.pace > 0:
						outdoor.append(xz)
						if " " in s.target:
							to_class.append(xz)
					if s.zone == "outside" and s.pace > 0 and xz.distance_to(Vector2(-15, -15)) < 52:
						lawn_walkers += 1
						classes += int(" " in s.target)
					if s.activity == "queue":
						queued += 1
					if s.target == "library" and s.activity == "study":
						reading += 1
				for i in 64:
					var s: Dictionary = states[i]
					var xz := Vector2(s.p.x, s.p.z)
					if band == "wet":
						if s.zone == "innerlink" and s.pace > 0:
							var near := Geometry2D.get_closest_point_to_segment(xz, bridge_a, bridge_b)
							if (
								xz.distance_to(near) < 1.5
								and near.distance_to(bridge_a) > 6
								and near.distance_to(bridge_b) > 6
							):
								offer("rain", 10 - absf(near.distance_to(bridge_a) - 17), t, s, band, i)
						continue
					if s.zone == "outside" and s.pace > 0:
						if " " in s.target:
							var around := 0
							for q in outdoor:
								if xz.distance_squared_to(q) < 145 * 145:
									around += 1
							var going := 0
							for q in to_class:
								if xz.distance_squared_to(q) < 145 * 145:
									going += 1
							offer("peak", going * 100 + around, t, s, band, i)
						if classes and xz.distance_to(Vector2(-15, -15)) < 35:
							offer(
								"lawn",
								lawn_walkers + classes * .2 - xz.distance_to(Vector2(-15, -15)) * .01,
								t,
								s,
								band,
								i
							)
						var friend: Dictionary = states[i ^ 1]
						var d: float = s.p.distance_to(friend.p)
						if " " in s.target and s.target == friend.target and friend.pace > 0 and d > .8 and d < 3.2:
							offer("friends", 8 - absf(d - 1.7) + .4 * lawn_walkers, t, s, band, i)
					if loc.hour in [11, 12, 13] and s.activity == "queue":
						var later := day.sample(i, t + 3.2)
						var forward := 1 if later.p.distance_to(s.p) > .75 else 0
						offer("lunch", queued + forward * .8 + (i % 2) * .01, t, s, band, i)
					if loc.hour >= 17 and s.target == "library" and s.activity == "study":
						offer("library", reading + loc.hour * .15, t, s, band, i)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(scenes, "  "))
	print("NPC SCENES ", scenes.keys())
	hours.free()
	quit(0 if scenes.size() == 6 else 1)
