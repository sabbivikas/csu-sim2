extends RefCounted
## Downtown's clock rules (stage 4), read by street_crowd.gd, street_sim.gd and street_rail.gd. The data is
## scripts/downtown/street.res meta "life", boiled down from data/downtown/streetlife.json by
## tools/downtown/build_street.py (research/downtown-2026-12-05-streetlife.md lists every source):
##   zones   [{k, n, x, z, r (or x, z, x2, z2, r: a street), base, wd, sa, su, w}]  a named place. base = its
##           weekday-noon crowd against Public Square's; wd / sa / su = 24 hourly multipliers for a weekday, a
##           Saturday, a Sunday; w = how many times as often a walker is put down on its footways
##   mods    [{z: [zone keys], t0, t1 (Unix), h0, h1, dows, f}]  dated changes: the quiet office fortnight over
##           Christmas, the rink and tree evenings on Public Square
##   dow     [7] weekday office-hours factor (Mondays and Fridays are quieter)
##   events  [{n, k, x, z, r, start, end (Unix), lead, out, crowd, open}]  a game, a show, a market: the streets
##           within r metres fill over `lead` seconds before it, thin while it is on (unless it is outdoors:
##           open), and fill again for `out` seconds after
##   flow    {wd, sa, su: [24]} cars on the streets by hour, 1 = the weekday evening rush
##   hl      {wd, sa, su: [6]} minutes between HealthLine buses in the hour bands `bands`
## Labels: the HealthLine, bus and train times are verified (RTA's timetable data of 20 Nov 2026); event dates and
## times verified where the research says so; every crowd size and hourly shape is APPROXIMATE (no count of people
## on these streets has been published).

const FADE := 160.0            # metres past a zone's edge over which its crowd thins to the background
const BACKGROUND := 0.4        # streets away from every named place: this share of Euclid Avenue's level


static func day_key(dow: int) -> String:
	return "su" if dow == 0 else ("sa" if dow == 6 else "wd")


## A 24-value table read at hour h (value i is the hour from i to i+1; read between the half hours).
static func hourly(T: Array, h: float) -> float:
	var x := h - 0.5
	var i := floori(x)
	return lerpf(float(T[posmod(i, 24)]), float(T[posmod(i + 1, 24)]), x - i)


## Which of the hour bands (life.bands, hours from 4 to 26) hour h falls in.
static func band(life: Dictionary, h: float) -> int:
	var B: Array = life.get("bands", [4, 6, 9, 15, 18, 22, 26])
	var x := h if h >= float(B[0]) else h + 24.0
	for i in B.size() - 1:
		if x < float(B[i + 1]):
			return i
	return B.size() - 2


## Lunch (and, less, dinner): 0..1.
static func meal(h: float) -> float:
	return maxf(maxf(0.0, 1.0 - absf(h - 12.4) / 1.3), 0.7 * maxf(0.0, 1.0 - absf(h - 18.8) / 1.6))


## Metres from q to a zone's edge (0 inside).
static func zone_gap(z: Dictionary, q: Vector2) -> float:
	var a := Vector2(z.x, z.z)
	var d: float
	if z.has("x2"):
		var b := Vector2(z.x2, z.z2)
		var ab := b - a
		d = q.distance_to(a + ab * clampf((q - a).dot(ab) / maxf(1.0, ab.length_squared()), 0.0, 1.0))
	else:
		d = q.distance_to(a)
	return maxf(0.0, d - float(z.r))


## How many times a footway point is offered when a walker is put down: 1, or a zone's weight.
static func weight(life: Dictionary, q: Vector2) -> int:
	var w := 1
	for z in life.get("zones", []):
		if zone_gap(z, q) < 12.0:
			w = maxi(w, int(z.get("w", 1)))
	return w


## The events that touch the streets at Unix time `unix` (building, on, or clearing).
static func events_now(life: Dictionary, unix: float) -> Array:
	var out := []
	for e in life.get("events", []):
		if unix >= float(e.start) - float(e.lead) and unix <= float(e.end) + float(e.out):
			out.append(e)
	return out


## How much an event adds to the streets at `at`: 0..1.
static func event_level(e: Dictionary, at: Vector2, unix: float) -> float:
	var r := float(e.r)
	var near := clampf(1.5 - Vector2(e.x, e.z).distance_to(at) / r, 0.0, 1.0)
	# downtown-life: one home game can be reached along several streets.
	for approach in e.get("approaches", []):
		near = maxf(near, 0.76 * clampf(1.0 - zone_gap(approach, at) / 110.0, 0.0, 1.0))
	if near <= 0.0:
		return 0.0
	var t0 := float(e.start)
	var t1 := float(e.end)
	var lv := 0.0
	if unix < t0:
		lv = clampf((unix - (t0 - float(e.lead))) / maxf(1.0, float(e.lead) - 600.0), 0.0, 1.0)     # arriving
	elif unix < t1:
		lv = 1.0 if e.get("open", false) else maxf(0.15, 1.0 - (unix - t0) / 900.0)               # most are inside
	else:
		lv = clampf(1.0 - (unix - t1) / float(e.out), 0.0, 1.0)                                    # leaving
	return lv * float(e.crowd) * near


## How busy the streets round `at` are, 0..1 (1 = Public Square at a weekday noon), at hour h (0..24) on weekday
## dow (0 Sunday). `unix` dates the seasonal changes; `events` are the ones on now (events_now), or [].
static func people(life: Dictionary, h: float, dow: int, at: Vector2, unix: float, events: Array) -> float:
	var day := day_key(dow)
	var office := 1.0
	if dow >= 1 and dow <= 5 and h >= 7.0 and h < 18.0:
		office = float((life.get("dow", [1, 1, 1, 1, 1, 1, 1]) as Array)[dow])
	var v := 0.0
	var bg := 0.0
	for z in life.get("zones", []):
		var lv: float = float(z.base) * hourly(z[day], h) * office
		for m in life.get("mods", []):
			if unix >= float(m.t0) and unix < float(m.t1) and h >= float(m.h0) and h < float(m.h1) and (m.z as Array).has(z.k) and (m.dows as Array).has(float(dow)):
				lv *= float(m.f)
		v = maxf(v, lv * clampf(1.0 - zone_gap(z, at) / FADE, 0.0, 1.0))
		if z.k == "euclid_e9_to_square":
			bg = lv * BACKGROUND
	v = maxf(v, bg)
	if life.get("zones", []).is_empty():
		v = 0.3 * (1.0 - absf(h - 13.0) / 13.0)
	for e in events:
		v += event_level(e, at, unix)
	return clampf(v, 0.0, 1.0)


## Cars on the streets, 0..1 (1 = the weekday evening rush), at hour h on weekday dow.
static func cars(life: Dictionary, h: float, dow: int) -> float:
	var f: Dictionary = life.get("flow", {})
	if f.is_empty():
		return -1.0
	return hourly(f[day_key(dow)], h)


## Seconds between HealthLine buses each way.
static func healthline(life: Dictionary, h: float, dow: int) -> float:
	var t: Dictionary = life.get("hl", {})
	if t.is_empty():
		return 900.0 if h >= 5.0 and h < 23.0 else 1800.0
	return maxf(300.0, float((t[day_key(dow)] as Array)[band(life, h)]) * 60.0)
