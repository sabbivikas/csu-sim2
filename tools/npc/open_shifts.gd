extends SceneTree
## Printable subset of the jobs catalog on an ordinary in-term Monday in Cleveland.
const College := preload("res://scripts/world/college.gd")
const Day := preload("res://scripts/npc/day.gd")


func _init() -> void:
	var hours = preload("res://scripts/features/hours.gd").new()
	hours.load_data()
	var keys := {
		"mon-fri": [0, 1, 2, 3, 4], "mon-thu": [0, 1, 2, 3], "fri": [4], "sat-sun": [5, 6], "sat": [5], "sun": [6]
	}
	var result := {}
	for job in JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json")).jobs:
		if not Day.JOB_HOURS.has(job.id):
			continue
		result[job.id] = []
		for shift in job.slots:
			for day in keys[shift.days]:
				var start := College.to_unix(1, 4, day, shift.start)
				var end := College.to_unix(1, 4, day, shift.start + shift.hours)
				var key: String = Day.JOB_HOURS[job.id]
				if (
					hours.is_open(key, start - 60)
					and hours.is_open(key, end)
					and (job.id == "lib_desk" or hours.is_open("student_center", start - 60))
				):
					result[job.id].append(shift.merged({"workday": day}))
	print("OPEN_SHIFTS ", JSON.stringify(result))
	hours.free()
	quit()
