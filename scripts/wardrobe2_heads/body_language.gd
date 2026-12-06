extends RefCounted
## wardrobe2: gestures change at the shared clock boundary, with each character on a different phase.

static func pose(person: Dictionary, sample: Dictionary, now: float) -> String:
	if sample.anim == "sit_floor":
		return sample.anim # Keep a seated conversation grounded for its whole appointment.
	var phase := fposmod(now + (int(person.look_seed) % 19), 18.0)
	match sample.activity:
		"meet friends", "walk to class together":
			if not String(sample.target).begins_with("lawn"):
				return sample.anim
			if phase < 4.0 and person.traits.extraversion > 62:
				return "laugh"
			return "talk" if phase < 9.0 else "weight_shift"
		"work":
			return "stretch" if phase < 3 and "gym regular" in person.habits else "weight_shift"
		"lift queue", "crossing":
			if phase > 12.0 and person.traits.openness > 50:
				return "phone"
			if phase < 6.0:
				return "pockets"
			return "crossed"
	return sample.anim


static func head_turn(person: Dictionary, now: float) -> float:
	return sin(now * .82 + float(int(person.look_seed) % 23)) * (.08 + .0012 * person.traits.openness)


## Shared-clock social attention. This reads the same immutable route samples on every
## client; it never uses the camera, visibility budget, physics, or local encounter save.
## A stationary appointment faces its nearest companion. Walkers occasionally glance at
## a nearby group, but keep their route and pace. Indices provide stable tie-breaking.
static func interactions(states: Array, people: Array, now: float) -> Dictionary:
	var out := {}
	for i in states.size():
		var s: Dictionary = states[i]
		if s.zone == "private":
			continue
		var social: bool = s.activity in ["meet friends", "walk to class together", "packed lunch", "lunch", "supper", "queue", "lift queue", "crossing"]
		var nearest := -1
		var best := 3.4 * 3.4 if s.pace <= 0.0 else 5.5 * 5.5
		for j in states.size():
			if i == j:
				continue
			var other: Dictionary = states[j]
			if other.zone != s.zone or other.zone == "private" or absf(other.p.y - s.p.y) > 1.3:
				continue
			if s.pace <= 0.0 and (not social or other.pace > 0.0 or other.target != s.target):
				continue
			if s.pace > 0.0 and (other.pace > 0.0 or not (other.activity in ["meet friends", "walk to class together", "lunch", "supper"])):
				continue
			var d2: float = s.p.distance_squared_to(other.p)
			if d2 < 0.16 or d2 >= best:
				continue
			nearest = j
			best = d2
		if nearest < 0:
			continue
		if s.pace <= 0.0:
			if not social:
				continue
			var other: Dictionary = states[nearest]
			var phase := fposmod(now + float(int(people[i].look_seed) % 29), 16.0)
			var gesture := "talk"
			if phase >= 5.0 and phase < 8.0:
				gesture = "laugh" if int(people[i].traits.extraversion) > 55 else "talk"
			elif phase >= 8.0 and phase < 11.0:
				gesture = "point" if int(people[i].traits.openness) > 60 else "talk"
			elif phase >= 11.0:
				gesture = "weight_shift"
			if String(s.anim).begins_with("sit_"):
				gesture = "sit_talk" if phase < 11.0 else s.anim
			elif s.anim == "sit_floor":
				gesture = s.anim
			out[i] = {"yaw": atan2(other.p.x - s.p.x, other.p.z - s.p.z), "anim": gesture, "pitch": 0.035 * sin(now * 2.1 + i)}
		elif fposmod(now + float(int(people[i].look_seed) % 17), 9.0) < 1.5:
			var other: Dictionary = states[nearest]
			var glance := atan2(other.p.x - s.p.x, other.p.z - s.p.z)
			out[i] = {"turn": clampf(wrapf(glance - float(s.yaw), -PI, PI), -.38, .38), "pitch": 0.025}
	return out
