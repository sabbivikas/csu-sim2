extends SceneTree
## Deterministic social presentation and stable right-of-way checks.
const BodyLanguage := preload("res://scripts/wardrobe2_heads/body_language.gd")
const Space := preload("res://scripts/npc/space.gd")
var fails := 0


func check(label: String, condition: bool) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		fails += 1


func _init() -> void:
	var people := []
	for i in 3:
		people.append({"look_seed": 17 + i * 11, "traits": {"extraversion": 70, "openness": 65}})
	var states := []
	for i in 3:
		states.append({"p": Vector3(i * 1.1, 0, 0), "zone": "outside", "pace": 0.0, "activity": "meet friends", "target": "lawn", "anim": "idle", "yaw": 0.0})
	var original := JSON.stringify(states)
	var a := BodyLanguage.interactions(states, people, 100.0)
	var b := BodyLanguage.interactions(states, people, 100.0)
	check("social interactions deterministic", a == b)
	check("social interactions never mutate shared route samples", JSON.stringify(states) == original)
	check("three neighbours receive conversation attention", a.size() == 3)
	var faced := true
	for i in 3:
		var target: Vector3 = states[0 if i != 0 else 1].p
		var expected := atan2(target.x - states[i].p.x, target.z - states[i].p.z)
		faced = faced and absf(wrapf(float(a[i].yaw) - expected, -PI, PI)) < 0.001
	check("companions face one another", faced)
	var later := BodyLanguage.interactions(states, people, 106.0)
	check("conversation gestures change on the shared clock", JSON.stringify(a) != JSON.stringify(later))

	var walker := states.duplicate(true)
	walker.append({"p": Vector3(0, 0, 2.5), "zone": "outside", "pace": 1.2, "activity": "walk", "target": "class", "anim": "walk", "yaw": 0.0})
	people.append({"look_seed": 17, "traits": {"extraversion": 50, "openness": 50}})
	var walking := BodyLanguage.interactions(walker, people, 0.5)
	check("walker can glance without a route or pace change", walking.has(3) and walking[3].has("turn") and walker[3].pace == 1.2)

	var current := [
		{"p": Vector3(0, 0, 0), "zone": "outside", "motion": Vector3.ZERO},
		{"p": Vector3(0, 0, -0.6), "zone": "outside", "motion": Vector3.ZERO},
	]
	var following := [
		{"p": Vector3(0, 0, -0.3), "zone": "outside"},
		{"p": Vector3(0, 0, -0.3), "zone": "outside"},
	]
	Space.prepare_motion(current, following)
	check("doorway conflict has one stable yield, not a stand-off", current[0].motion.length() > 0.0 and current[1].motion == Vector3.ZERO)
	print("NPC SOCIAL TEST: %d failed" % fails)
	quit(0 if fails == 0 else 1)
