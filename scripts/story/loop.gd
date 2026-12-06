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

func next_goal(main: Node, st: Dictionary, f: Dictionary, now: float) -> Dictionary:
	if f.degree: return goal("See your graduation summary", "Wolstein Center")
	if not f.leased: return goal("Sign a lease at the desk", "1900 Euclid Lofts")
	if f.walked and not f.degree: return goal("You walked! View your ceremony summary", "Wolstein Center")
	if f.owed and st.money >= st.housing.owed: return goal("Pay your rent share in Housing", "Residence Life")
	if not f.job: return goal("Find your next shift" if f.earned else "Apply for your first shift", "Student Center Info Desk")
	if not f.enrolled: return goal("Choose a program in Classes", "Berkman Hall")
	var jobs = main.features.jobs
	var school = main.features.school
	if f.onshift:
		var j := Jobs.find_job(jobs.J, st.jobs.shift.job)
		return goal("Finish your shift", j.place)
	if f.owed and not f.earned:
		var workplace := Jobs.find_job(jobs.J,st.jobs.list.keys()[0])
		return goal("Pick up a shift toward rent",workplace.place)
	var n: Dictionary = school._now()
	var cls = school.model.next_up(n.h,n.dow,n.date) if school.ready_ else null
	var upcoming := Jobs.upcoming(st,jobs.data,int(now))
	var shift: Dictionary = upcoming.front() if not upcoming.is_empty() else {}
	if not shift.is_empty() and (shift.open or (College.at(shift.occ).dow == College.at(now).dow and shift.occ-now < College.day_s() and (cls == null or College.at(shift.occ).hour < cls.start))):
		var j := Jobs.find_job(jobs.J,shift.job)
		return goal("Shift %s at %s" % [College.at(shift.occ).day, Model.clock(College.at(shift.occ).hour)], j.place)
	if main.features.graduation.eligible() and n.week==15 and n.dow==6 and n.h>=12 and n.h<16:
		return goal("Commencement today · meet your crew", "Wolstein Center")
	if cls != null and cls.start-n.h<2 and pins.has(cls.building):
		return goal("%s at %s · %s" % [cls.code,Model.clock(cls.start),cls.room],cls.building)
	for exam in school.exams_due():
		var name: String = school.model.building_of(exam[2].room)
		if pins.has(name): return goal("Take %s · %s" % [exam[0],exam[2].room],name)
	if main.features.graduation.eligible() and n.week==15: return goal("Commencement · Saturday 12:30", "Wolstein Center")
	if f.lunch and not f.meal and float(st.get("last_meal_at",0)) < now-College.hour_s()*4:
		for id in ["chick_fil_a","Bombay Chaat","Subway","Rascal House Pizza"]:
			if Serving.open_at(id,int(now)) and st.money>=Food.items(id)[0][1]:
				return goal("Meet for lunch at the counter", Food.title(id))
	if not f.earned and shift.is_empty():
		var first := Jobs.find_job(jobs.J,st.jobs.list.keys()[0])
		return goal("Work a drop-in shift for your first paycheck",first.place)
	if cls != null and pins.has(cls.building):
		return goal("Next class %s · %s" % [Model.clock(cls.start),cls.room],cls.building)
	if f.term>=5 and f.december and f.night: return goal("Meet your crew at the tree", "Public Square tree")
	var life = main.features.downtown.get_node_or_null("Downtown/Life")
	if life:
		for id in ["browns","rocket","guardians"]:
			if not life.game_at(id,int(now)).is_empty(): return goal("Game time · check Phone tickets",venues[id].name)
	if f.morning or f.night:
		var home: Dictionary = main.features.housing.home()
		if not home.is_empty():
			var at: Vector3 = home.at
			return {"text":"Head home · "+str(home.name),"place":str(home.name),"pin":Vector2(at.x,at.z)}
	return goal("Meet a classmate to study", "Michael Schwartz Library")
