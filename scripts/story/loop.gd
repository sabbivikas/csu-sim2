extends RefCounted

const College := preload("res://scripts/world/college.gd")
const Jobs := preload("res://scripts/econ/jobs_rules.gd")
const Food := preload("res://scripts/food/catalog.gd")
const Serving := preload("res://scripts/food/availability.gd")
const Model := preload("res://scripts/school/model.gd")
var beats: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beats.json"))
var pins := {}
var venues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/venues.json"))

func setup(main: Node) -> void:
	for b in main.features.housing.data.buildings:
		pins[b.name] = Vector2(b.at[0], b.at[1])
	for b in main._names:
		var name := Model.school_building(b.name)
		if name != "":
			pins[name] = b.center
	for name in Model.PLACES:
		pins[name] = Vector2(Model.PLACES[name][0], Model.PLACES[name][1])
	for j in main.features.jobs.J.jobs:
		pins[j.place] = Vector2(j.at[0], j.at[2])
	for id in Food.Locations.ALL:
		var till: Vector3 = Food.Locations.ALL[id][0]
		pins[Food.title(id)] = Vector2(till.x,till.z)
	for id in venues:
		pins[venues[id].name] = Vector2(venues[id].entrance[0], venues[id].entrance[1])
	pins["Public Square tree"] = Vector2(-1551,298)
	pins["Wolstein Center"] = Vector2(-152.5,361)
	for office in main.features.housing.offices:
		if office.kind == "campus":
			pins["Residence Life"] = Vector2(office.at[0], office.at[2])

func facts(st: Dictionary, now: float, pos: Vector2) -> Dictionary:
	var c := College.at(now)
	var sch: Dictionary = st.get("school", {})
	var js: Dictionary = st.get("jobs", {})
	var social: Dictionary = st.get("social", {})
	var h: Dictionary = st.get("housing", {})
	var term := maxi(1, int(c.semester) - int(College.at(st.get("created", now)).semester) + 1)
	var leased := str(st.get("lease","")) != ""
	var job: bool = not js.get("list",{}).is_empty()
	var enrolled: bool = int(sch.get("sem",0)) == int(c.semester) and not sch.get("items",[]).is_empty()
	var f := {"term":term, "week":c.week, "unhoused":not leased, "leased":leased, "nojob":not job, "job":job,
		"unenrolled":not enrolled, "enrolled":enrolled, "earned":int(js.get("earned",0))>0,
		"friend":not social.get("friends",{}).is_empty(), "studied":not sch.get("study",{}).is_empty(),
		"low":int(st.get("money",0))<50000, "meal":not st.get("meal",{}).is_empty(),
		"good_grades":sch.get("att_cr",0)>0 and float(sch.get("qp10",0))>=30*int(sch.get("att_cr",0)),
		"probation":sch.get("standing","")=="probation", "onshift":not js.get("shift",{}).is_empty(), "owed":int(h.get("owed",0))>0,
		"latefee":int(h.get("late_fee",0))>0, "ra":js.get("list",{}).has("ra"),
		"outing":not social.get("outings",[]).is_empty(), "walked":int(sch.get("walked",0))>0,
		"degree":not sch.get("degrees",[]).is_empty(), "morning":c.hour<10, "night":c.hour>=20,
		"lunch":c.hour>=11 and c.hour<14, "december":Time.get_datetime_dict_from_unix_time(now+Clock.utc_offset_h(now)*3600).month==12}
	for rec in sch.get("rec",{}).values():
		if int(rec.get("on",0))+int(rec.get("late",0))>0: f.attended = true
		if int(rec.get("miss",0))>0: f.missed = true
		if not rec.get("ex",{}).is_empty(): f.exam = true
	for rec in js.get("list",{}).values():
		if int(rec.get("misses",0))>0: f.warning = true
	for t in st.get("life_tickets",{}).values():
		f[t.venue] = true
	if pos.distance_to(pins["Michael Schwartz Library"])<45: f.place = "library"
	if pos.distance_to(pins[venues.rockhall.name])<65: f.place = "rockhall"
	return f

func next_beat(f: Dictionary, seen: Array) -> Dictionary:
	for beat in beats:
		var w: Dictionary = beat.when
		if (f.degree or f.walked) and not (w.has("degree") or w.has("walked")): continue
		if beat.id in seen or f.term < w.term_min or f.term > w.term_max: continue
		var match_all := true
		for key in w:
			if key in ["term_min","term_max"]: continue
			if key == "week":
				match_all = match_all and f.week >= w.week
			elif w[key] is String:
				match_all = match_all and f.get(key,"") == w[key]
			else:
				match_all = match_all and bool(f.get(key,false))
		if match_all: return beat
	return {}

func goal(text: String, place: String) -> Dictionary:
	return {"text":text, "place":place, "pin":pins[place]}

## Ordered by what a player can still do. The HUD and the expanded agenda share this list.
func goals(main: Node, st: Dictionary, f: Dictionary, now: float) -> Array[Dictionary]:
	var agenda: Array[Dictionary] = []
	if f.degree:
		agenda.append(goal("Graduated! See your graduation summary", "Wolstein Center"))
		return agenda
	if f.walked:
		agenda.append(goal("You walked! View your ceremony summary", "Wolstein Center"))
		return agenda
	if not f.leased:
		agenda.append(goal("Sign a lease at the desk", "1900 Euclid Lofts"))
		return agenda

	var jobs = main.features.jobs
	var school = main.features.school
	var n: Dictionary = school._now()
	if f.onshift:
		agenda.append(goal("Finish your shift", Jobs.find_job(jobs.J, st.jobs.shift.job).place))
	var ceremony: bool = main.features.graduation.eligible() and n.week == 15
	if ceremony and n.dow == 6 and n.h >= 12 and n.h < 16:
		agenda.append(goal("Commencement today · meet your crew", "Wolstein Center"))
		ceremony = false

	var timed: Array = []
	var cls = school.model.next_up(n.h,n.dow,n.date) if f.enrolled and school.ready_ else null
	if cls != null and pins.has(cls.building):
		timed.append([cls.start - n.h, goal("Class %s · %s at %s" % [cls.code, cls.room, Model.clock(cls.start)], cls.building)])
	var shifts := Jobs.upcoming(st,jobs.data,int(now)) if f.job and not f.onshift else []
	if not shifts.is_empty():
		var shift: Dictionary = shifts.front()
		var slot := College.at(shift.occ)
		timed.append([(shift.occ - now) / College.hour_s(), goal("Shift %s at %s" % [slot.day, Model.clock(slot.hour)], Jobs.find_job(jobs.J,shift.job).place)])
	timed.sort_custom(func(a,b): return a[0] < b[0])
	for item in timed:
		if item[0] <= 2: agenda.append(item[1])
	if f.owed and st.money >= st.housing.owed:
		agenda.append(goal("Pay your rent share in Housing", "Residence Life"))
	if f.enrolled:
		for exam in school.exams_due():
			var name: String = school.model.building_of(exam[2].room)
			if pins.has(name): agenda.append(goal("Take %s · %s" % [exam[0],exam[2].room],name))
	if ceremony: agenda.append(goal("Commencement · Saturday 12:30", "Wolstein Center"))
	if not f.job:
		agenda.append(goal("Find your next shift" if f.earned else "Apply for your first shift", "Student Center Info Desk"))
	if not f.enrolled: agenda.append(goal("Choose a program in Classes", "Berkman Hall"))
	if f.lunch and not f.meal and float(st.get("last_meal_at",0)) < now-College.hour_s()*4:
		for id in ["chick_fil_a","Bombay Chaat","Subway","Rascal House Pizza"]:
			if Serving.open_at(id,int(now)) and st.money>=Food.items(id)[0][1]:
				agenda.append(goal("Meet for lunch at the counter", Food.title(id)))
				break
	if f.job and not f.onshift and shifts.is_empty() and not f.earned:
		var job := Jobs.find_job(jobs.J,st.jobs.list.keys()[0])
		agenda.append(goal("Pick up a shift toward rent" if f.owed else "Work a drop-in shift for your first paycheck",job.place))
	for item in timed:
		if item[0] > 2: agenda.append(item[1])
	if f.term>=5 and f.december and f.night: agenda.append(goal("Meet your crew at the tree", "Public Square tree"))
	var life = main.features.downtown.get_node_or_null("Downtown/Life")
	if life:
		for id in ["browns","rocket","guardians"]:
			if not life.game_at(id,int(now)).is_empty(): agenda.append(goal("Game time · check Phone tickets",venues[id].name))
	if f.morning or f.night:
		var home: Dictionary = main.features.housing.home()
		if not home.is_empty():
			var at: Vector3 = home.at
			agenda.append({"text":"Head home","place":str(home.name),"pin":Vector2(at.x,at.z)})
	if agenda.is_empty(): agenda.append(goal("Meet a classmate to study", "Michael Schwartz Library"))
	return agenda
