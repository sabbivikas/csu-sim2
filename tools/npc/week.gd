extends SceneTree
const Day := preload("res://scripts/npc/day.gd")
const College := preload("res://scripts/world/college.gd")
const Routes := preload("res://scripts/npc/routes.gd")
const Space := preload("res://scripts/npc/space.gd")
var failures := 0
var checks := 0


func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 15:
			printerr("FAIL ", why)


func _init() -> void:
	call_deferred("run")


func run() -> void:
	var hours = preload("res://scripts/features/hours.gd").new()
	hours.load_data()
	var routes := Routes.new()
	var day := Day.new(routes, hours)
	var other := Day.new(Routes.new(), hours)
	var visits := 0
	var long_waits := 0
	var lift_waits := 0
	var shifts := 0
	var sensitive_stops := 0
	var moving := 0
	var queued := 0
	var bridges := 0
	var closed_samples := 0
	var zones := {
		"in_BH": "berkman",
		"in_CB_FH": "fenn_hall",
		"in_CB_WH": "washkewicz",
		"in_CB_PE": "physical_education",
		"in_SC_hall": "student_center",
		"in_LB_MSL": "library",
		"innerlink": "innerlink"
	}
	var high := 0
	var best := 0.0
	var interval := 30.0
	var doors := {}
	for h in routes.clearances:
		var p := Routes.vector(h.p)
		var k := Vector2i(floori(p.x / 5), floori(p.z / 5))
		if not doors.has(k):
			doors[k] = []
		doors[k].append(p)
	for dow in 7:
		# Week four begins on a real Monday. A college week spans that real day.
		var start := College.to_unix(1, 4, dow, 0)
		var band: String = ["warm", "cool", "wet", "warm", "cool", "wet", "cool"][dow]
		day.begin(start + 1, band)
		other.begin(start + 1, band)
		day.advance(999)
		while other.built < other.cast.size():
			other.advance(3)
		for i in 64:
			var job = day.cast[i].job
			if job is Dictionary and int(job.workday) == dow:
				var duty := day.sample(i, start + (job.start * 60 + 1) * day.minute)
				check(duty.activity == "work" and duty.target == "work_" + job.id, "missed shift " + day.cast[i].id)
			for m in day.cast[i].meetings:
				if int(m.day) == dow:
					var t: float = start + m.start * day.minute
					var s := day.sample(i, t)
					var chair: Dictionary = routes.places[m.room].slots[int(m.seat)]
					var early := day.sample(i, t - day.minute)
					check(early.activity == "class" and early.p.distance_to(chair.p) < .01, "late for " + m.code)
					var attendees := []
					for j in day.built:
						attendees.append(day.sample(j, t))
					Space.resolve(attendees)
					check(attendees[i].p.distance_to(chair.p) < .01, "displaced from classroom chair")
					check(
						s.activity == "class" and s.target == m.room and s.p.distance_to(chair.p) < .01,
						"%s %s %s at %s" % [i, m.code, m.room, s]
					)
					visits += 1
		for i in day.built:
			var prev: float = -INF
			var trip_index: int = 0
			for trip in day.plans[i].trips:
				check(
					trip.end >= trip.start and trip.start >= prev - .05,
					(
						"trip overlaps previous i=%d by %.2f %s"
						% [i, prev - trip.start, day.plans[i].stops.slice(maxi(0, trip_index - 1), trip_index + 2)]
					)
				)
				prev = trip.end
				trip_index += 1
				if trip.path.zones.has("innerlink"):
					bridges += 1
				for wait in trip.waits:
					if wait[2] == "lift queue":
						lift_waits += 1
					if wait[1] <= 3 or wait[2] == "lift queue":
						continue
					long_waits += 1
					var wp := routes.sample(trip.path, wait[0], .36 + .66 * (i % 2))
					for h in routes.clearances:
						check(wp.p.distance_to(Routes.vector(h.p)) > .85, "long wait in threshold")

			for stop in day.plans[i].stops:
				if stop.activity == "work":
					shifts += 1
				if stop.activity == "queue":
					queued += 1
				if stop.place.begins_with("home_") or stop.activity == "exercise" or stop.activity == "queue":
					continue
				var dest: Dictionary = routes.places[stop.place]
				var pos: Vector3 = dest.slots[stop.seat].p
				sensitive_stops += 1
				for h in routes.clearances:
					if h.site == dest.site:
						check(pos.distance_to(Routes.vector(h.p)) > .85, "reserved spot in threshold")
				for area in routes.restricted:
					if area.site != dest.site or pos.y < area.y0 or pos.y > area.y1:
						continue
					var poly := PackedVector2Array()
					for pt in area.poly:
						poly.append(Vector2(pt[0], pt[1]))
					check(not Geometry2D.is_point_in_polygon(Vector2(pos.x, pos.z), poly), "stationary in stairs/lift")
		for j in ceili(College.day_s() / interval):
			var t := start + j * interval
			var states := []
			var twins := []
			for i in day.built:
				states.append(day.sample(i, t))
				twins.append(other.sample(i, t))
			Space.resolve(states)
			Space.resolve(twins)
			var bins := {}
			var walking := 0
			for i in states.size():
				var s: Dictionary = states[i]
				check(s.p.is_equal_approx(twins[i].p) and s.activity == twins[i].activity, "clock divergence")
				if s.zone == "private":
					continue
				if zones.has(s.zone) and not day._open(zones[s.zone], t):
					closed_samples += 1
					check(
						false,
						"closed area " + s.zone + " " + s.activity + " " + s.target + " i=" + str(i) + " t=" + str(t)
					)
				if s.pace == 0 and s.activity not in ["crossing", "lift queue"]:
					check(day.allowed(s.target, t), "closed destination " + s.target)
				check(Space.clear(bins, s.p), "overlap %s %s" % [i, s])
				var key := Space.cell(s.p)
				if not bins.has(key):
					bins[key] = []
				bins[key].append(s.p)
				if s.pace > 0:
					moving += 1
					walking += int(s.zone == "outside")
				elif s.activity not in ["queue", "lift queue"]:
					var k := Vector2i(floori(s.p.x / 5), floori(s.p.z / 5))
					for dx in range(-1, 2):
						for dz in range(-1, 2):
							for hazard in doors.get(k + Vector2i(dx, dz), []):
								check(s.p.distance_to(hazard) > .85, "stationary near threshold %s" % s)
			if walking > high:
				high = walking
				best = t
	check(visits >= 64, "missing attendance coverage")
	check(queued > 0 and bridges > 0, "missing queue or wet trips")
	print(
		"NPC WEEK ",
		JSON.stringify(
			{
				"checks": checks,
				"failed": failures,
				"meetings": visits,
				"moving_samples": moving,
				"checked_public_stops": sensitive_stops,
				"long_crosswalk_waits": long_waits,
				"lift_queue_waits": lift_waits,
				"work_shifts": shifts,
				"closed_samples": closed_samples,
				"queue_stops": queued,
				"covered_trips": bridges,
				"peak_outdoor_walkers": high,
				"peak_unix": best,
				"sample_seconds": interval
			}
		)
	)
	hours.free()
	quit(1 if failures else 0)
