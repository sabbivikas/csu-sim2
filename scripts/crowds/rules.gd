extends RefCounted
## The crowd's clock rules, in one place so outdoor and indoor people agree. Labels (DESIGN.md "Status labels"):
##   busy_at      the three.js game's src/crowd.js busyAt table (busiest at noon, few at night): placed by rule
##   gather_old   src/crowd.js: entrances fill at "class change, ten to the hour" (minute >= 45 or < 5): placed by rule
##   class_change from the real Fall 2026 timetable (data/courses.json through the school model): how many meetings
##                end in the last 10 minutes or start in the next 10, scaled 0..1 by the busiest such minute of the
##                week. CSU's meetings do not change at ten to the hour (they start at 12:30, 2:00, 10:00, 4:30 ...,
##                research/crowds-2026-12-03.md), so this replaces the old rule whenever the timetable is loaded.
##   meal         how busy dining is by the hour: no reference (no CSU count found), placed by rule
## Everything is static: no state but the per-weekday class-change tables.

static var _cc := {}             # dow -> PackedFloat32Array(1440) of 0..1
static var _cc_src = null        # the model the tables were built from

const BUSY := [[0, 0.06], [6, 0.08], [8, 0.6], [10, 0.85], [12, 1.0], [14, 0.9], [17, 0.6], [20, 0.35], [22, 0.15], [24, 0.06]]
const MEAL := [[0, 0.0], [7, 0.15], [8, 0.4], [9.5, 0.25], [11, 0.5], [12, 1.0], [13, 0.95], [14, 0.45], [16, 0.3],
	[17, 0.6], [18, 0.85], [19.5, 0.4], [21, 0.15], [24, 0.0]]


static func _curve(K: Array, h: float) -> float:
	h = fposmod(h, 24.0)
	var i := 0
	while i < K.size() - 2 and h >= K[i + 1][0]:
		i += 1
	return lerpf(K[i][1], K[i + 1][1], (h - K[i][0]) / (K[i + 1][0] - K[i][0]))


## How busy campus is at this hour, 0..1 (old busyAt).
static func busy_at(h: float) -> float:
	return _curve(BUSY, h)


## How busy the dining places are at this hour, 0..1 (when open).
static func meal(h: float) -> float:
	return _curve(MEAL, h)


static func gather_old(h: float) -> float:
	var minute := fmod(h, 1.0) * 60.0
	return 1.0 if minute >= 45.0 or minute < 5.0 else 0.5


## 0..1: how much of a class change it is now. model: scripts/school/model.gd with courses loaded, or null
## (then the old ten-to-the-hour rule, as 0 or 1).
static func class_change(h: float, dow: int, model) -> float:
	if model == null or not ("sections" in model) or model.sections.is_empty():
		return 1.0 if gather_old(h) >= 1.0 else 0.0
	if _cc_src != model or _cc.is_empty():
		_build(model)
	var t: PackedFloat32Array = _cc.get(dow, PackedFloat32Array())
	if t.is_empty():
		return 0.0
	return t[clampi(int(h * 60.0), 0, 1439)]


static func _build(model) -> void:
	_cc.clear()
	_cc_src = model
	var peak := 1.0
	var raw := {}
	for dow in 7:
		var starts := PackedFloat32Array()
		var ends := PackedFloat32Array()
		starts.resize(1440)
		ends.resize(1440)
		for s in model.sections:
			if dow in s.days:
				starts[clampi(int(round(s.start * 60.0)), 0, 1439)] += 1.0
				ends[clampi(int(round(s.end * 60.0)), 0, 1439)] += 1.0
		var t := PackedFloat32Array()
		t.resize(1440)
		for m in 1440:
			var n := 0.0
			for k in range(maxi(0, m - 10), m + 1):
				n += ends[k]
			for k in range(m, mini(1440, m + 11)):
				n += starts[k]
			t[m] = n
			peak = maxf(peak, n)
		raw[dow] = t
	for dow in raw:
		var t: PackedFloat32Array = raw[dow]
		for m in 1440:
			t[m] = minf(1.0, t[m] / (peak * 0.6))       # the busiest changes all count as full
		_cc[dow] = t


## Clock now: {h, dow, month}.
static func now() -> Dictionary:
	var d := Clock.local_dict()
	return {"h": d.hour + d.minute / 60.0 + d.second / 3600.0, "dow": int(d.weekday), "month": int(d.month)}


## A stable 0..1 number from any value (per person, per room, per seat).
static func h01(v) -> float:
	return float(hash(v) & 0xffffff) / float(0x1000000)


## Seated students' upper bodies in a class (placed by rule, no reference): most write, type on a laptop or
## listen; a few read; one in twenty looks at a phone. By seat, stable.
const CLASS_MIX := [["sit_write", 0.38], ["sit_type", 0.22], ["sit", 0.27], ["sit_read", 0.08], ["sit_phone", 0.05]]


static func class_anim(room_seed: int, seat: int) -> String:
	var u := h01(room_seed * 7919 + seat * 104729 + 17)
	for m in CLASS_MIX:
		u -= m[1]
		if u < 0.0:
			return m[0]
	return "sit"


## Which of a class's `n` seated students (indices 0..n-1) have a hand up at time `t` (seconds, any running clock):
## a few, briefly (owner, 3 Dec 2026). Time runs in 20 s slots; each slot, each of max(1, n / 15) "lanes" has a 40%
## chance of one student raising a hand for 3 to 5 s, starting 0 to 13 s into the slot. So at most 1 in 15 (1 in a class under 15) at once, and a
## hand stays up only a few seconds. Placed by rule.
const HAND_SLOT := 20.0


static func hands_up(room_seed: int, n: int, t: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if n <= 0:
		return out
	var slot := int(floor(t / HAND_SLOT))
	var local := t - slot * HAND_SLOT
	var lanes := maxi(1, n / 15)
	for lane in lanes:             # each lane has its own students, so no one's hand stays up across two lanes
		var h := hash(room_seed * 92821 + slot * 131 + lane * 7) & 0x7fffffff
		if h % 100 >= 40:
			continue
		var start := float((h >> 7) % 14)
		var dur := 3.0 + float((h >> 12) % 3)
		if local >= start and local < start + dur:
			var who := ((h >> 15) % (n / lanes)) * lanes + lane
			if not out.has(who):
				out.append(who)
	return out


## How busy campus is at this hour and day, 0..1: busy_at, scaled by WEEKEND on Saturday and Sunday (placed by
## rule: CSU's timetable has few weekend meetings). dow: 0 Sunday .. 6 Saturday (Time weekday).
const WEEKEND := 0.4


static func day_scale(h: float, dow: int) -> float:
	return busy_at(h) * (WEEKEND if dow == 0 or dow == 6 else 1.0)


## Students arrive over the last ARRIVE_MIN minutes before class, a few come late, and all leave at the end.
## Fraction of the class seated at hour h for a meeting start..end (hours). Placed by rule.
const ARRIVE_MIN := 10.0


static func seat_fill(h: float, start: float, end: float) -> float:
	if h >= end:
		return 0.0
	var m := (start - h) * 60.0           # minutes to the start
	if m > ARRIVE_MIN:
		return 0.0
	if m > 0.0:
		var u := 1.0 - m / ARRIVE_MIN
		return 0.9 * u * u * (3.0 - 2.0 * u)
	return minf(1.0, 0.9 + 0.1 * (-m) / 5.0)     # latecomers in the first 5 minutes


## Corridor walkers, 0..1 of a floor's full count: full at class change, a fifth of that while classes meet.
static func corridor_level(h: float, dow: int, cc: float) -> float:
	return day_scale(h, dow) * (0.2 + 0.8 * clampf(cc, 0.0, 1.0))


## Lounge and library seats, 0..1: people between classes sit there all day, a little fuller while classes meet
## (those with a gap) than at the change itself.
static func lounge_level(h: float, dow: int, cc: float) -> float:
	return day_scale(h, dow) * (0.85 - 0.25 * clampf(cc, 0.0, 1.0))
