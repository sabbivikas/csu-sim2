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
