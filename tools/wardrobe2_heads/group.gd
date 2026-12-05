extends SceneTree
const Day := preload("res://scripts/npc/day.gd")
const Routes := preload("res://scripts/npc/routes.gd")
const College := preload("res://scripts/world/college.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var hours := preload("res://scripts/features/hours.gd").new()
	hours.load_data()
	var day := Day.new(Routes.new(), hours)
	var best := {}
	var score := -1.0
	for dow in range(7):
		var start := College.to_unix(1, 4, dow, 0)
		day.begin(start + 1, "cool")
		day.advance(256)
		for j in range(0, int(College.day_s()), 5):
			var people := []
			var t := start + j
			for i in day.identities.size():
				var pose := day.sample(i, t)
				if pose.activity == "meet friends" and pose.target == "coffee":
					people.append([i, pose])
			for actor in people:
				var center: Vector3 = actor[1].p
				var neighbors := 0
				var friends := 0
				for other in people:
					var d := center.distance_to(other[1].p)
					if .65 < d and d < 3.8:
						neighbors += 1
						friends += int(day.cast[actor[0]].friends.has(day.cast[other[0]].id))
				var rank := neighbors + friends * 2.0
				if rank > score and neighbors >= 2:
					score = rank
					best = {"unix": t, "p": [center.x, center.y, center.z], "yaw": actor[1].yaw, "people": neighbors + 1, "weather": "cool"}
	print("GROUP ", JSON.stringify(best))
	hours.free()
	quit(0 if not best.is_empty() else 1)
