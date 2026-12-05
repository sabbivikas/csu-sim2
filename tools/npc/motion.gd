extends SceneTree
## Measure capsule clearances between the 5 Hz shared snapshots, including rendered frames.
const Day := preload("res://scripts/npc/day.gd")
const Routes := preload("res://scripts/npc/routes.gd")
const Space := preload("res://scripts/npc/space.gd")


func _init() -> void:
	call_deferred("run")


func samples(day: Day, time: float) -> Array:
	var result := []
	for i in day.built:
		result.append(day.sample(i, time))
	Space.resolve(result)
	return result


func run() -> void:
	var fixtures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var hours := preload("res://scripts/features/hours.gd").new()
	hours.load_data()
	var day := Day.new(Routes.new(), hours)
	var minimum := INF
	var frames := 0
	var failures := 0
	for scene in fixtures.values():
		day.begin(scene.unix, scene.weather)
		day.advance(999)
		var start := floorf(scene.unix * 5) / 5
		var current := samples(day, start)
		for tick in 60:
			var following := samples(day, start + (tick + 1) * .2)
			Space.prepare_motion(current, following)
			for frame in 12:
				var bins := {}
				for i in current.size():
					var s: Dictionary = current[i]
					if s.zone == "private":
						continue
					var pos: Vector3 = s.p + s.motion * (frame / 12.0)
					var bucket := Space.cell(pos)
					for x in range(-1, 2):
						for z in range(-1, 2):
							for near in bins.get(bucket + Vector2i(x, z), []):
								if absf(near.y - pos.y) < 1.3:
									var gap := Vector2(near.x - pos.x, near.z - pos.z).length()
									minimum = minf(minimum, gap)
									if gap < .60:
										failures += 1
					if not bins.has(bucket):
						bins[bucket] = []
					bins[bucket].append(pos)
				frames += 1
			current = following
	print("NPC MOTION frames=%d overlaps=%d min_gap_m=%.4f" % [frames, failures, minimum])
	hours.free()
	quit(1 if failures else 0)
