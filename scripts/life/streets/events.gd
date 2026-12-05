extends RefCounted
## One record per timed home fixture. A street segment is a catchment for the
## existing downtown walker pool, rather than a second population per street.
const Calendar := preload("res://scripts/life/calendar.gd")
const Streets := preload("res://scripts/downtown/street_life.gd")
const SPORT := {"browns":"nfl", "cavaliers":"nba", "monsters":"ahl", "guardians":"mlb"}
const HOME := {"browns":"browns", "cavaliers":"rocket", "monsters":"rocket", "guardians":"guardians"}
const TAILGATE := Vector2(-855, -966)
const TOWER_CITY := Vector2(-1529, 400)
const WEST_THIRD := Vector2(-2002, -181)
# Approximate model headcounts, with deterministic fixture-to-fixture variation.
const TYPICAL := {"browns": 62000, "guardians": 26000, "cavaliers": 18300, "monsters": 9500}
const GATEWAY := [
	{"street":"Ontario Street", "x":-1529, "z":400, "x2":-879, "z2":904, "r":48},
	{"street":"Carnegie Avenue", "x":-879, "z":919, "x2":-668, "z2":805, "r":56},
	{"street":"East 9th Street", "x":-825, "z":385, "x2":-624, "z2":780, "r":52},
	{"street":"Gateway plazas", "x":-1181, "z":614, "x2":-846, "z2":850, "r":80},
	{"street":"East 4th Street", "x":-1254, "z":348, "x2":-1198, "z2":446, "r":46},
]
const LAKEFRONT := [
	{"street":"East 9th Street", "x":-1215, "z":-30, "x2":-1427, "z2":-436, "r":56},
	{"street":"West 3rd Street", "x":-2057, "z":-138, "x2":-2002, "z2":-242, "r":55},
	{"street":"Alfred Lerner Way", "x":-2042, "z":-255, "x2":-1928, "z2":-327, "r":42},
	{"street":"Muni Lot", "x":-855, "z":-966, "r":75},
	{"street":"Tower City", "x":-1529, "z":400, "r":70},
]

# Additional dates in RTA's Aug 27–Jan 3 public service notice preceding
# downtown's December bake. Split evening service at local midnight.
const WATERFRONT_HOURS := {
	"2026-08-27":[17.0,24.0], "2026-08-28":[0.0,0.75],
	"2026-09-05":[8.5,17.5], "2026-09-06":[8.5,17.5], "2026-09-07":[8.5,17.5],
	"2026-09-27":[9.5,18.25], "2026-10-01":[17.0,24.0], "2026-10-02":[0.0,0.75],
	"2026-10-18":[9.5,18.25], "2026-11-15":[9.5,18.25], "2026-11-29":[9.5,18.25],
}

static func calendar(existing: Array, games: Array, venues: Dictionary) -> Array:
	var events: Array = []
	for e: Dictionary in existing:
		if not e.k in SPORT.values():
			events.append(e)
	var seen := {}
	for g: Dictionary in games:
		var team := str(g.get("team", ""))
		var venue := str(g.get("venue", ""))
		var id := str(g.get("id", ""))
		if not Calendar.playable_fixture(g) or HOME.get(team) != venue or not venues.has(venue):
			continue
		if not g.get("start") is float and not g.get("start") is int:
			continue
		if int(g.start) <= 0 or id.is_empty() or seen.has(id) or g.get("tbd", false):
			continue
		var entrance: Array = venues[venue].get("entrance", [])
		if entrance.size() != 2:
			continue
		seen[id] = true
		var attendance := roundi(TYPICAL[team] * (0.88 + float(id.hash() % 121) / 1000.0))
		events.append({"id":id, "venue":venue, "team":team, "n":"%s vs %s" % [team.capitalize(), g.get("opponent","")],
			"k":SPORT[team], "start":int(g.start), "end":Calendar.ends(g), "gates":Calendar.opens(g), "lead":10800 if team == "browns" else 9000,
			"out":4500 if team == "browns" else 3600, "crowd":clampf(sqrt(attendance / 22000.0), 0.35, 1.0),
			"open":false, "x":float(entrance[0]), "z":float(entrance[1]), "r":240,
			"attendance":attendance, "approaches":LAKEFRONT if team == "browns" else GATEWAY})
	return events

static func phase(e: Dictionary, now: int) -> String:
	if now < int(e.start):
		return "arriving"
	return "in_progress" if now < int(e.end) else "departing"

static func inside_count(e: Dictionary, now: int) -> int:
	var total := int(e.get("attendance", 0))
	if now < int(e.start):
		return roundi(total * smoothstep(e.get("gates", e.start - e.lead), e.start, now))
	return roundi(total * (1.0 - smoothstep(e.end, e.end + e.out, now)))

static func strongest(events: Array, eye: Vector2, now: int) -> Dictionary:
	var best := {}
	var pressure := 0.0
	for e: Dictionary in events:
		var level := Streets.event_level(e, eye, now)
		if level > pressure:
			pressure = level
			best = e
	return best
