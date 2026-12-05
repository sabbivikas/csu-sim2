extends RefCounted
## A deterministic day of appointments and need-driven visits. Times are Unix seconds so a newly
## joined client can sample the same trip without replaying frames or waiting for the host.
const College := preload("res://scripts/world/college.gd")
const Routes := preload("res://scripts/npc/routes.gd")
const SignalCycle := preload("res://scripts/traffic/signals.gd")
const BACKGROUND_COUNT := 40
const JOB_HOURS := {
	"lib_desk": "library", "sc_info": "student_center_info_desk", "vm_food": "viking_marketplace", "cfa": "chick_fil_a"
}
const CAPS := {"library": 16, "dining": 18, "retail": 7, "lounge": 8, "coffee": 10, "queue": 5}
var routes: Routes
var hours: Node
var cast: Array
var identities := {}
var plans := []
var locks := {}
var hour_cache := {}
var weather := "cool"
var calendar: Dictionary
var dawn := 0.0
var minute := 0.0
var built := 0
var historical := false
var closures := 0
var tickets := []


func _init(geometry: Routes, access: Node) -> void:
	routes = geometry
	hours = access
	cast = JSON.parse_string(FileAccess.get_file_as_string("res://data/npc/cast.json"))
	var named := cast.size()
	for i in named:
		identities[cast[i].id] = i
	for i in BACKGROUND_COUNT:
		var p: Dictionary = cast[(i * 19 + 7) % named].duplicate(true)
		p.id = "visitor%03d" % i
		p.name = ""
		p.job = null
		p.meetings = []
		p.look_seed = 88300 + i * 97
		cast.append(p)


func begin(unix: float, band: String) -> void:
	calendar = College.at(unix)
	minute = College.hour_s() / 60.0
	dawn = College.to_unix(calendar.semester, calendar.week, calendar.dow, 0)
	historical = unix < float(College.cfg().epoch_utc)
	if historical:
		# Archived Fall timetable previews predate the accelerated epoch. Replay their posted local day.
		var local := Time.get_datetime_dict_from_unix_time(int(unix + Clock.utc_offset_h(unix) * 3600))
		minute = 60
		dawn = floor(unix) - float(local.hour * 3600 + local.minute * 60 + local.second)
		calendar.dow = posmod(int(local.weekday) - 1, 7)
	weather = band
	plans.clear()
	locks.clear()
	hour_cache.clear()
	built = 0
	closures = 0
	tickets.clear()


func advance(count: int) -> void:
	for i in range(built, mini(cast.size(), built + count)):
		plans.append(_plan(i))
		built += 1
		if built == cast.size():
			_service_line()


func _open(key: String, t: float) -> bool:
	if key.is_empty():
		return true
	var k := key + str(floori(t / 60))
	if not hour_cache.has(k):
		hour_cache[k] = hours.is_open(key, t, false)
	return hour_cache[k]


func allowed(place: String, t: float) -> bool:
	var dest: Dictionary = routes.places[place]
	if dest.site == "SC_hall" and not _open("student_center", t):
		return false
	return _open(dest.hours, t)


func _via(t: float) -> Array:
	if weather != "wet" or not _open("innerlink", t):
		return []
	var result := []
	for site in routes.links:
		var key: String = {"SC_hall": "student_center", "CB_FH": "fenn_hall", "BH": "berkman"}[site]
		if _open(key, t) and _open(key, t - 420) and _open("innerlink", t - 420):
			result.append(site)
	return result


func _stop(place: String, seat: int, start: float, finish: float, activity: String) -> Dictionary:
	return {
		"place": place,
		"seat": seat,
		"start": dawn + start * minute,
		"end": dawn + finish * minute,
		"activity": activity
	}


func _travel(a: Dictionary, b: Dictionary, pace: float) -> Dictionary:
	var via := [] if routes.places[a.place].site == routes.places[b.place].site else _via(b.start)
	var r := routes.route(a, b, via)
	# Spare time makes a relaxed trip possible. A tight class connection takes priority.
	var available: float = maxf(0, b.start - a.end)
	if b.activity in ["class", "work"] and available > 0 and available < r.length / pace + 12 * minute:
		pace = minf(2.05, pace * 1.25)
	elif b.place in ["queue", "dining", "retail"] and r.length > 0:
		pace *= .91
	var walking: float = r.length / pace
	var points := []
	for at in r.lifts:
		points.append([maxf(0, float(at) - 2.5), "lift queue", 0, 0])
	for gate in r.gates:
		points.append([gate[0], "crossing", gate[2], gate[3]])
	points.sort_custom(func(x, y): return x[0] < y[0])
	# Red phases make arrival a nondecreasing, discontinuous function of departure. Work back
	# from the deadline, keeping a known feasible lower bound when an earlier light is necessary.
	var latest: float = b.start - walking - 4.0 * r.lifts.size()
	var trip := _forward(r, points, pace, latest)
	if trip.end <= b.start + .001:
		return trip
	var low: float = latest - 46.0 * r.gates.size() - .1
	var best := _forward(r, points, pace, low)
	for iteration in 14:
		var mid: float = (low + latest) * .5
		trip = _forward(r, points, pace, mid)
		if trip.end <= b.start:
			low = mid
			best = trip
		else:
			latest = mid
	return best


func _forward(r: Dictionary, points: Array, pace: float, departure: float) -> Dictionary:
	var waited := 0.0
	var waits := []
	for point in points:
		var reach: float = departure + float(point[0]) / pace + waited
		var delay := 4.0
		if point[1] == "crossing":
			delay = 0.0
			if SignalCycle.phase(reach, point[2], point[3]) != 2:
				var phase := fposmod(reach + float(point[2]), SignalCycle.CYCLE)
				delay = (23.0 if point[3] == 0 else 43.0) - phase + .02
		if delay > 0:
			waits.append([point[0], delay, point[1]])
			waited += delay
	return {"path": r, "start": departure, "end": departure + r.length / pace + waited, "pace": pace, "waits": waits}


func _claimable(place: String, seat: int, start: float, end: float) -> bool:
	var visits: Array = locks.get(place, [])
	var cap := int(CAPS.get(place, 6 if place.begins_with("lawn") else 12))
	var count := 0
	for v in visits:
		if v[0] < end and v[1] > start:
			if v[2] == seat:
				return false
			count += 1
	return count < cap


func _claim(s: Dictionary) -> void:
	if not locks.has(s.place):
		locks[s.place] = []
	locks[s.place].append([s.start, s.end, s.seat])


## Try a seat and check that both neighboring trips fit before changing the calendar.
func _insert(stops: Array, s: Dictionary, pace: float, favorite: int, exact := false) -> bool:
	if not allowed(s.place, s.start - 30) or not allowed(s.place, s.end):
		return false
	var at := 1
	while at < stops.size() and stops[at].start < s.start:
		at += 1
	if at == stops.size() or stops[at - 1].end > s.start or s.end > stops[at].start:
		return false
	var seats: Array = routes.places[s.place].slots
	for j in 1 if exact else seats.size():
		s.seat = posmod(favorite + j, seats.size())
		if not _claimable(s.place, s.seat, s.start, s.end):
			continue
		var inbound := _travel(stops[at - 1], s, pace)
		var outbound := _travel(s, stops[at], pace)
		if inbound.start < stops[at - 1].end or outbound.start < s.end:
			return false
		stops.insert(at, s)
		_claim(s)
		return true
	return false


func _needs(p: Dictionary, stops: Array, at: float) -> Dictionary:
	var last_food := 6.5
	var last_friend := 6.0
	var last_book := 5.0
	var exercise := 0.0
	var cash := float(p.food_budget_cents)
	if p.worry == "rent" or p.goal == "save a rent cushion":
		cash -= 100  # cents kept back from this day's discretionary food budget
	for v in stops:
		var h: float = (v.end - dawn) / minute / 60
		if h > at:
			continue
		match v.activity:
			"breakfast", "lunch", "supper", "packed lunch":
				last_food = h
				cash -= float(v.get("cost", 0))
			"meet friends", "walk to class together":
				last_friend = h
			"study", "class":
				last_book = h
			"work":
				cash += 200
			"exercise":
				exercise += .28
	return {
		"hunger": clampf((at - last_food) / 6, 0, 1),
		"energy": clampf(1 - (at - 7) / 20 - exercise, 0, 1),
		"social": clampf((at - last_friend) / 13 + p.traits.extraversion / 180.0, 0, 1),
		"stress":
		clampf(
			(
				(at - last_book) / 16
				+ p.traits.neuroticism / 220.0
				+ (.12 if p.worry == "exams" else 0.0)
				+ (.25 if calendar.week == 15 else 0.0)
			),
			0,
			1
		),
		"money": cash
	}


func _plan(i: int) -> Dictionary:
	var p: Dictionary = cast[i]
	var companion: int = identities.get(p.roommate, i) if not p.name.is_empty() else i
	var pair := floori(mini(i, companion) / 2.0)
	var home: String = "home_" + p.home
	var pace := 1.28 + float(pair % 5) * .055
	var paired_pace := (float(p.traits.conscientiousness) + float(cast[companion].traits.conscientiousness)) * .5
	pace += (paired_pace - 55.0) * .0014 # wardrobe2: conscientious housemates share a brisker stride
	if weather == "wet":
		pace += .16
	if calendar.week == 15:
		pace += p.traits.neuroticism * .0035
	var wake := 360 if "early riser" in p.habits else (555 if "night owl" in p.habits else 435)
	var sleep := (1390 if "night owl" in p.habits else 1285) + (pair * 7) % 37
	var stops := [_stop(home, 0, 0, wake, "sleep"), _stop(home, 0, sleep, 1440, "sleep")]
	var classes := []
	for m in p.meetings:
		if int(m.day) != int(calendar.dow):
			continue
		var s := _stop(m.room, m.seat, m.start - 2, m.end, "class")
		s.course = m.code
		# An early class is a reason to set an alarm.
		stops[0].end = minf(stops[0].end, s.start - 100 * minute)
		if _insert(stops, s, pace, int(m.seat), true):
			classes.append(s)
		else:
			closures += 1
	if p.job is Dictionary:
		var job: Dictionary = p.job
		var days: Array = {
			"sat-sun": [5, 6], "sun": [6], "sat": [5], "mon-fri": [0, 1, 2, 3, 4], "mon-thu": [0, 1, 2, 3], "fri": [4]
		}[job.days]
		if calendar.dow in days and calendar.dow == int(job.workday):
			var s := _stop("work_" + String(job.id), 0, job.start * 60, (job.start + job.hours) * 60, "work")
			if _open(JOB_HOURS[job.id], s.start) and _open(JOB_HOURS[job.id], s.end - 1):
				stops[0].end = minf(stops[0].end, s.start - 100 * minute)
				_insert(stops, s, pace, i)
	for s in classes:
		var together := false
		for meeting in cast[companion].meetings:
			if meeting.code == s.course and int(meeting.day) == int(calendar.dow):
				together = true
		if not together:
			continue
		# Roommates meet at the same place with enough time for their shared walk to class.
		var h: float = (s.start - dawn) / minute
		var where := "lounge" if weather == "wet" else "lawn" + str(pair % 5)
		_insert(stops, _stop(where, 0, h - 57, h - 44, "walk to class together"), pace, (pair % 3) * 2 + i % 2)
	# Each free-time decision competes with meals, appointments and the journey home.
	for window in [480, 710, 910, 1080, 1250]:
		var at: int = window + (pair * 13 + calendar.dow * 7) % 34
		if window == 480 and "early riser" in p.habits:
			at = 480
		if at <= wake or at >= sleep:
			continue
		if calendar.dow >= 5 and window in [480, 910] and i % 3 != 0:
			continue
		var real := dawn + at * minute
		var local := Time.get_datetime_dict_from_unix_time(int(real + Clock.utc_offset_h(real) * 3600))
		if (local.hour < 6 or local.hour >= 22) and ("night owl" not in p.habits or i % 4 != 0):
			continue
		var n := _needs(p, stops, at / 60.0)
		var lawn := "lawn" + str(pair % 5)
		var social := lawn if weather == "warm" else "coffee"
		var options := [
			[
				(
					n.stress
					+ (.12 if p.worry == "job hunt" or p.goal == "finish a portfolio" else 0.0)
					+ (.8 if window == 480 and "early riser" in p.habits else 0)
				),
				"library",
				"study",
				0
			],
			[n.social + (.23 if p.goal == "start a reading group" else 0), social, "meet friends", 0],
			[n.energy + (.48 if "gym regular" in p.habits else -.75), "gym", "exercise", 0],
			[n.hunger + (.58 if window in [710, 1080] else 0), "dining", "lunch" if window == 710 else "supper", 650],
			[n.hunger + (.22 if p.traits.openness > 65 else -.2), "retail", "lunch", 825],
			[
				n.hunger + (.48 if "packs lunch" in p.habits or n.money < 650 else -.15),
				lawn if weather != "wet" else "lounge",
				"packed lunch",
				0
			]
		]
		options.sort_custom(func(a, b): return a[0] > b[0])
		for o in options:
			if o[3] > n.money:
				continue
			var s := _stop(o[1], 0, at, at + (27 if window == 710 else 34), o[2])
			s.cost = o[3]
			var favorite := i
			# Pick the nearest free physical chair to a friend already planning the same meal.
			if window == 710 and p.traits.extraversion > 35:
				for friend in p.friends:
					var nfriend: int = identities[friend]
					if nfriend >= plans.size():
						continue
					for v in plans[nfriend].appointments:
						if v.place != s.place or v.end < s.start or v.start > s.end:
							continue
						var slots: Array = routes.places[s.place].slots
						var distance := INF
						for seat in slots.size():
							var d: float = slots[seat].p.distance_squared_to(slots[v.seat].p)
							if d > .7 and d < distance and _claimable(s.place, seat, s.start, s.end):
								favorite = seat
								distance = d
			if _insert(stops, s, pace, favorite):
				break
	for s in stops:
		if s.place == "dining" and s.activity in ["lunch", "supper"]:
			tickets.append({"i": i, "meal": s})
	return _itinerary(stops, pace, home)


func _itinerary(appointments: Array, pace: float, home: String) -> Dictionary:
	var stops := appointments.duplicate()
	# Fill long gaps at home. Otherwise sample() would keep an NPC in the preceding café
	# until the next appointment, after their meal reservation or even after closing.
	var visits := stops.duplicate()
	for k in range(1, visits.size()):
		var a: Dictionary = visits[k - 1]
		var b: Dictionary = visits[k]
		if a.place == home:
			continue
		var back := _stop(home, 0, 0, 0, "home")
		back.start = a.end
		var returning := _travel(a, back, pace)
		# A later light can need a longer wait. Leave enough time for every red phase on this leg.
		back.start = (
			a.end + returning.path.length / pace + returning.path.lifts.size() * 4 + returning.path.gates.size() * 46
		)
		back.end = back.start
		if b.place == home:
			back.activity = "home"
			if back.start < b.start:
				stops.insert(stops.find(b), back)
		elif back.start + 4 * minute < _travel(back, b, pace).start:
			stops.insert(stops.find(b), back)
	var trips := []
	for k in range(1, stops.size()):
		var trip := _travel(stops[k - 1], stops[k], pace)
		if stops[k - 1].activity == "queue":
			# Vacate each reserved berth as soon as the customer ahead leaves.
			var duration: float = trip.end - trip.start
			trip.start = stops[k - 1].end
			trip.end = trip.start + duration
		trips.append(trip)
	return {"stops": stops, "trips": trips, "pace": pace, "appointments": appointments}


## The till issues one ticket every twelve real seconds. Build the FIFO from actual diners. A
## gap between customers leaves the head free; simultaneous arrivals take successive berths.
func _service_line() -> void:
	for ticket in tickets:
		var plan: Dictionary = plans[ticket.i]
		var head := _stop("queue", 0, 0, 0, "queue")
		ticket.latest = _travel(head, ticket.meal, plan.pace).start
	tickets.sort_custom(func(a, b): return a.latest < b.latest if a.latest != b.latest else a.i < b.i)
	var next_service := INF
	for n in range(tickets.size() - 1, -1, -1):
		var ticket: Dictionary = tickets[n]
		ticket.service = minf(ticket.latest, next_service - 12)
		next_service = ticket.service
	var previous := []
	for ticket in tickets:
		var plan: Dictionary = plans[ticket.i]
		var meal: Dictionary = ticket.meal
		var at: int = plan.appointments.find(meal)
		var before: Dictionary = plan.appointments[at - 1]
		var arrival: float = ticket.service - 32
		while not previous.is_empty() and previous[0] <= arrival:
			previous.pop_front()
		var index := previous.size()
		var stops := []
		var start := arrival
		for departure in previous + [ticket.service]:
			var s := _stop("queue", index, 0, 0, "queue")
			s.start = start
			s.end = departure
			stops.append(s)
			index -= 1
			start = departure + 2.8  # moving up one berth takes about one second
		if (
			stops[0].seat >= routes.places.queue.slots.size()
			or _travel(before, stops[0], plan.pace).start < before.end
			or not allowed("queue", arrival)
		):
			# A tight appointment can still take a packed meal without joining or cutting the line.
			meal.activity = "packed lunch"
			meal.cost = 0
			continue
		previous.append(ticket.service)
		for s in stops:
			plan.appointments.insert(at, s)
			at += 1
		plans[ticket.i] = _itinerary(plan.appointments, plan.pace, "home_" + cast[ticket.i].home)


func sample(i: int, t: float) -> Dictionary:
	var plan: Dictionary = plans[i]
	var dest: Dictionary = plan.stops[0]
	for k in plan.trips.size():
		var trip: Dictionary = plan.trips[k]
		if t < trip.start:
			break
		dest = plan.stops[k + 1]
		if t < trip.end and trip.path.length > .01:
			var distance: float = (t - trip.start) * trip.pace
			var halt := ""
			var joined: float = trip.start
			for waiting in trip.waits:
				var stop_at: float = waiting[0]
				if distance < stop_at:
					break
				if distance < stop_at + waiting[1] * trip.pace:
					distance = stop_at
					joined += stop_at / trip.pace
					halt = waiting[2]
					break
				distance -= waiting[1] * trip.pace
				joined += waiting[1]
			var s := routes.sample(trip.path, distance, .36 + .66 * (i % 2))
			if halt == "lift queue":
				# Each rider boards four seconds after arrival. People reaching the same shaft
				# during that interval line up in arrival order along their walkable approach.
				var landing := routes.sample(trip.path, minf(distance + 2.51, trip.path.length), 0.0)
				s.lift = Vector3i(landing.p.round())
				s.joined = joined
				s.approach = trip.path
				s.distance = distance
			s.activity = halt if halt != "" else "walk"
			s.road = false
			for gate in trip.path.gates:
				if distance >= gate[0] and distance <= gate[1]:
					s.road = true
					break
			s.target = dest.place
			s.pace = 0.0 if halt != "" else trip.pace
			s.anim = "queue_idle" if halt != "" else "walk"
			return s
	var place: Dictionary = routes.places[dest.place]
	var slot: Dictionary = place.slots[dest.seat]
	var z := Routes.zone(place.site)
	var anim := "sit_read"
	match dest.activity:
		"home", "sleep", "exercise":
			z = "private"
		"work":
			anim = "idle"
		"meet friends", "walk to class together":
			anim = "sit_floor" if dest.place.begins_with("lawn") else "sit_talk"
		"queue":
			anim = "queue_idle"
		"packed lunch", "lunch", "supper":
			anim = "sit_floor" if dest.place.begins_with("lawn") else "sit_eat"
		"class":
			anim = ["sit_type", "sit_read", "sit_write"][i % 3]
	var action: String = dest.activity
	if dest.place.begins_with("home_"):
		var clock_min := (t - dawn) / minute
		var wake: float = (plan.stops[0].end - dawn) / minute
		var bed: float = (plan.stops[-1].start - dawn) / minute
		if clock_min < wake or clock_min >= bed:
			action = "sleep"
		elif clock_min < wake + 10:
			action = "wake"
		elif clock_min < wake + 35:
			action = "breakfast"
		elif clock_min > 1070 and clock_min < 1140:
			action = "supper"
		else:
			action = "home"
	return {
		"p": slot.p, "yaw": slot.yaw, "activity": action, "target": dest.place, "pace": 0.0, "anim": anim, "zone": z
	}
