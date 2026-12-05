extends SceneTree
## Checks for the people system (scripts/people). Run:
##   godot --headless --path . --script res://tools/people/test_people.gd
## Prints PASS/FAIL lines and triangle counts; exits 1 on any failure.
const Look = preload("res://scripts/people/look.gd")
const Anim = preload("res://scripts/people/anim.gd")
const BM = preload("res://scripts/people/body_mesh.gd")
const CrowdMM = preload("res://scripts/people/crowd_mm.gd")
const Editor = preload("res://scripts/people/editor.gd")
const Rules = preload("res://scripts/crowds/rules.gd")
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# Old saved looks (three.js character.js cleanLook format) load; unknown values fall back; round trip.
	var old := '{"name":"Ana<b>","body":"f","skin":13212278,"hair":"braids","hat":"hijab","topColor":7357069,"bogus":1,"face":"angular","facialHair":"none","lanyard":"yes"}'
	var l := Look.from_old_json(old)
	check("old look: name cleaned", l.name == "Anab")
	check("old look: kept fields", l.body == "f" and l.hair == "braids" and l.hat == "hijab" and l.face == "angular" and l.lanyard == "yes")
	check("old look: unknown colour falls back", l.topColor == 0x006747 and l.skin == 0xc99a76)
	check("round trip", Look.from_old_json(Look.to_json(l)) == l)
	check("garbage -> defaults", Look.from_old_json("not json") == Look.defaults())
	var out: Dictionary = JSON.parse_string(Look.to_json(l))
	var has_old := true
	for k in Look.OLD_KINDS + Look.COLOURS + ["name"]:
		has_old = has_old and out.has(k)
	check("to_json carries every old field", has_old)
	# Random looks: every option appears over 2000 seeds; deterministic per seed.
	check("random_look deterministic", Look.random_look(42) == Look.random_look(42))
	var seen := {}
	for i in 2000:
		var r := Look.random_look(i)
		for k in ["hair", "hat", "face", "facialHair", "body", "bottom", "shoes", "glasses"]:
			seen[k + "=" + str(r[k])] = true
		seen["skin=" + str(r.skin)] = true
	var missing := []
	for k in ["hair", "hat", "face", "facialHair", "body", "bottom", "shoes", "glasses"]:
		for id in Look.ids(k):
			if not seen.has(k + "=" + id):
				missing.append(k + "=" + id)
	for c in Look.OPTIONS.skin:
		if not seen.has("skin=" + str(c)):
			missing.append("skin")
	check("random looks cover every option %s" % [missing], missing.is_empty())
	var w := Look.winter_dress(Look.random_look(3))
	check("winter dress: coat, scarf, boots", w.top == "coat" and w.scarf == "yes" and w.shoes == "boots" and w.hat != "none")
	check("is_winter: Dec yes, Jul no", Look.is_winter(12) and not Look.is_winter(7))
	# Poses: every animation, finite numbers.
	var p := PackedFloat32Array()
	p.resize(Anim.N * 3 + 3)
	var finite := true
	for a in Anim.ANIMS:
		for sp in [0.0, 1.4, 5.0]:
			Anim.pose(a, 1.3, 2.7, sp, p)
			for v in p:
				finite = finite and is_finite(v)
	check("poses finite for %d animations" % Anim.ANIMS.size(), finite)
	for req in ["walk", "run", "idle", "sit", "sit_eat", "carry_tray", "queue_idle", "jump", "wave"]:
		check("animation " + req, Anim.ANIMS.has(req))
	var tex := CrowdMM.bone_texture()
	check("bone texture %dx%d" % [tex.get_width(), tex.get_height()], tex.get_width() == preload("res://scripts/people/rig.gd").N * 3 and tex.get_height() == Anim.BAKED.size() * 32 + CrowdMM.emote_rows())
	# Triangle budget.
	for lod in 2:
		var hi := 0
		var lo := 99999
		var tot := 0
		for i in 300:
			var r := Look.random_look(i)
			if i % 3 == 0:
				r = Look.winter_dress(r)
			var t := BM.triangles(r, lod)
			hi = maxi(hi, t)
			lo = mini(lo, t)
			tot += t
		print("lod%d triangles over 300 looks: min %d avg %d max %d" % [lod, lo, tot / 300, hi])
		if lod == 0:
			check("wardrobe2 assembled close outfit averages 4–18k triangles", tot / 300 >= 4000 and tot / 300 <= 18000)
		else:
			check("wardrobe2 distant outfit averages under 3k", tot / 300 < 3000)
	_clothes_checks()
	_seated_checks()
	_day_checks()
	# Editor: build it, press a choice and a swatch, and check the look and the save.
	var keep := FileAccess.get_file_as_string(Look.DESKTOP_PATH) if FileAccess.file_exists(Look.DESKTOP_PATH) else ""
	var ed := Editor.new()
	root.add_child(ed)
	await process_frame
	ed.open(Look.defaults())
	var box := {"v": {}}
	ed.changed.connect(func(x): box.v = x)
	var pressed := 0
	for b in ed.find_children("*", "Button", true, false):
		if b.text == "Broad" or b.text == "Hijab" or b.tooltip_text == "Skin #54372a":
			b.pressed.emit()
			pressed += 1
	check("editor: three controls pressed", pressed == 3)
	var got: Dictionary = box.v
	check("editor: look changed", got.get("body") == "broad" and got.get("hat") == "hijab" and got.get("skin") == 0x54372a)
	check("editor: saved as csu.look", Look.load_saved() == got)
	var labels := []
	for lb in ed.find_children("*", "Label", true, false):
		labels.append(lb.text)
	var rows_ok := true
	for t in ["Build", "Height", "Face", "Facial hair", "Skin", "Hair", "Hair colour", "Head covering", "Eyewear", "Top", "Top colour", "Bottoms", "Bottoms colour", "Shoes", "Shoe colour", "Bag", "Lanyard", "Scarf", "Name"]:
		rows_ok = rows_ok and labels.has(t)
	check("editor: every old row plus new ones", rows_ok)
	if keep != "":
		var f := FileAccess.open(Look.DESKTOP_PATH, FileAccess.WRITE)
		f.store_string(keep)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Look.DESKTOP_PATH))
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


## Wears CSU green: the top (or the coat over it), or a hat / scarf (hatColor) in green.
func _green(l: Dictionary) -> bool:
	return l.topColor == Look.GREEN or ((l.hat != "none" or l.get("scarf", "no") == "yes") and l.hatColor == Look.GREEN)


## Clothing variety (owner, 3 Dec 2026): CSU green on at most 1 in 6; in December most outdoors wear a winter coat,
## some keep it on indoors. Uses a real crowd (crowd_mm.gd), so the dressing is the one drawn.
func _clothes_checks() -> void:
	Clock.set_local("2026-12-03T12:00")
	var n := 2000
	var out := CrowdMM.new()
	out.winter = Look.is_winter(12)
	var inn := CrowdMM.new()
	inn.indoor = true
	var summer := CrowdMM.new()
	root.add_child(out)
	root.add_child(inn)
	root.add_child(summer)
	var green := {"out": 0, "in": 0, "summer": 0, "random": 0}
	var coats := {"out": 0, "in": 0}
	var tops := {}
	var colours := {}
	for i in n:
		var look := CrowdMM.wardrobe_look(i)
		for c in [[out, "out"], [inn, "in"], [summer, "summer"]]:
			var id: int = c[0].add(look, Transform3D(), "idle", 0.0)
			var shape: Dictionary = c[0]._shapes[c[0]._people[id].shape].look
			var dressed: Dictionary = shape.duplicate()
			dressed.topColor = Look.coat_on(look).topColor if shape.top in Look.COATS else look.topColor
			dressed.hatColor = look.hatColor
			green[c[1]] += int(_green(dressed))
			if coats.has(c[1]):
				coats[c[1]] += int(shape.top in Look.COATS)
			tops[shape.top] = true
			colours[dressed.topColor] = true
		green.random += int(_green(Look.random_look(i)))
	for k in green:
		check("CSU green on %s: %d of %d (<= 1/6)" % [k, green[k], n], green[k] * 6 <= n)
	check("December outdoors: %d of %d in a winter coat (>= 60%%)" % [coats.out, n], coats.out * 10 >= n * 6)
	check("December indoors: %d of %d keep a coat on (some, not most)" % [coats.in, n], coats.in > n / 10 and coats.in < n / 2)
	var want := ["hoodie", "tee", "sweater", "jacket", "shirt", "coat", "puffer", "longcoat"]
	var missing := want.filter(func(t): return not tops.has(t))
	check("top styles worn %s (missing %s)" % [tops.keys(), missing], missing.is_empty())
	check("top colours worn: %d (>= 14)" % colours.size(), colours.size() >= 14)
	check("crowd shapes stay <= %d per crowd (out %d, in %d, summer %d)" % [CrowdMM.SHAPES, out._shapes.size(), inn._shapes.size(), summer._shapes.size()],
		out._shapes.size() <= CrowdMM.SHAPES and inn._shapes.size() <= CrowdMM.SHAPES and summer._shapes.size() <= CrowdMM.SHAPES)
	check("is_winter: Nov and Mar yes, Apr no", Look.is_winter(11) and Look.is_winter(3) and not Look.is_winter(4))
	check("player look unchanged: winter_dress without crowd fields is the plain coat", Look.winter_dress(Look.defaults()).top == "coat")
	for c in [out, inn, summer]:
		c.free()


## The day's rhythm (owner, 3 Dec 2026): seats fill over the last minutes before class and empty at the end;
## corridors fill at class change and empty during class; fewer people at night and at weekends.
func _day_checks() -> void:
	# Seat fill against minutes before a 12:30 to 13:45 class.
	var start := 12.5
	var end := 13.75
	var curve := []
	for m in [15, 10, 8, 6, 3, 1, 0, -3, -10]:
		curve.append(snappedf(Rules.seat_fill(start - m / 60.0, start, end), 0.01))
	print("seat fill at 15, 10, 8, 6, 3, 1, 0, -3, -10 min before: ", curve)
	var rising := true
	for k in curve.size() - 1:
		rising = rising and curve[k + 1] >= curve[k]
	check("seats: empty 10+ min before, rising, about full at the start", curve[0] == 0.0 and curve[1] == 0.0 and rising and curve[3] > 0.2 and curve[3] < 0.7 and curve[6] >= 0.85)
	check("seats: everyone up at the end", Rules.seat_fill(end, start, end) == 0.0 and Rules.seat_fill(end - 0.01, start, end) > 0.9)
	# Corridors by the real timetable: Wednesday 2 Dec 2026 (dow 3), 12:20 (classes about to start) vs 12:45.
	var model = load("res://scripts/school/model.gd").new()
	model.load_courses(JSON.parse_string(FileAccess.get_file_as_string("res://data/courses.json")))
	var cc_change := Rules.class_change(12.0 + 20.0 / 60.0, 3, model)
	var cc_mid := Rules.class_change(12.75, 3, model)
	var c_change := Rules.corridor_level(12.0 + 20.0 / 60.0, 3, cc_change)
	var c_mid := Rules.corridor_level(12.75, 3, cc_mid)
	check("corridors Wed 12:20 %.2f (class change %.2f) vs 12:45 %.2f (%.2f): at least twice as full" % [c_change, cc_change, c_mid, cc_mid], c_change >= 2.0 * c_mid and c_change > 0.5)
	var sessions_1220: Array = model.rooms_in_session(12.0 + 20.0 / 60.0 + Rules.ARRIVE_MIN / 60.0, 3)
	check("classes start 12:30 on Wed (arrivals at 12:20): %d meetings" % sessions_1220.size(), sessions_1220.size() > 5)
	# Night and weekend.
	var noon := Rules.day_scale(12.0, 3)
	var night := Rules.day_scale(23.5, 3)
	var sat := Rules.day_scale(12.0, 6)
	check("night (23:30) %.2f and Saturday noon %.2f well below weekday noon %.2f" % [night, sat, noon], night < noon * 0.2 and sat < noon * 0.5)
	check("lounges have people between classes (Wed 12:45: %.2f)" % Rules.lounge_level(12.75, 3, cc_mid), Rules.lounge_level(12.75, 3, cc_mid) > 0.5)


## Right hand height above the shoulder (m) in a pose.
func _hand_over_shoulder(anim: String, t: float) -> float:
	var p := PackedFloat32Array()
	p.resize(Anim.N * 3 + 3)
	Anim.pose(anim, 0.0, t, 0.0, p)
	var m: Array = Anim.skin_matrices(p)
	var hand: Vector3 = (m[Anim.ELBOW_R] as Transform3D) * Vector3(0.209, 0.86, -0.01)
	var sh: Vector3 = (m[Anim.ARM_R] as Transform3D) * Anim.REST[Anim.ARM_R]
	return hand.y - sh.y


## Seated people (owner, 3 Dec 2026): only a few in a class raise a hand, briefly; the rest write, type, read or
## listen with their hands low; diners lift a fork to the mouth only for a moment.
func _seated_checks() -> void:
	for a in ["sit", "sit_write", "sit_type", "sit_read", "sit_phone", "sit_talk"]:
		var hi := -9.0
		for f in 32:
			hi = maxf(hi, _hand_over_shoulder(a, Anim.LOOP * f / 32.0))
		check("%s: hand stays below the shoulder (max %+.2f m)" % [a, hi], hi < -0.1)
	var up := 0
	for f in 32:
		up += int(_hand_over_shoulder("sit_eat", Anim.LOOP * f / 32.0) > -0.12)
	check("sit_eat: fork at the mouth %d of 32 frames (short lifts)" % up, up > 0 and up <= 10)
	check("sit_raise: hand above the head", _hand_over_shoulder("sit_raise", 0.0) > 0.3)
	check("sit_write, sit_raise baked", Anim.BAKED.has("sit_write") and Anim.BAKED.has("sit_raise"))
	# Hands up over 2 hours of classes of 8 to 90 students, sampled every 0.5 s.
	var seated := 0
	var raised := 0
	var worst := 0.0
	var over := 0
	var longest := 0.0
	var mix := {}
	for room in 40:
		var n := 8 + (room * 37) % 83
		for i in n:
			var a := Rules.class_anim(room, i)
			mix[a] = mix.get(a, 0) + 1
		var run := {}
		for step in 14400:
			var t := 1.0e6 + step * 0.5
			var h := Rules.hands_up(room, n, t)
			seated += n
			raised += h.size()
			if h.size() > maxi(1, n / 15):
				over += 1
			if n >= 15:
				worst = maxf(worst, float(h.size()) / n)
			var now := {}
			for k in h:
				now[k] = run.get(k, 0.0) + 0.5
				longest = maxf(longest, now[k])
			run = now
	check("hands up: %.4f of seated on average (<= 1/15)" % (float(raised) / seated), raised > 0 and raised * 15 <= seated)
	check("hands up: at most 1 in 15 at any time in classes of 15+ (worst %.3f), never over the cap (%d)" % [worst, over], worst <= 1.0 / 15.0 + 1e-6 and over == 0)
	check("hands up: down again within 5 s (longest %.1f s)" % longest, longest <= 5.0)
	check("class poses: write %d, type %d, listen %d, read %d, phone %d; nobody raises by default" % [mix.get("sit_write", 0),
		mix.get("sit_type", 0), mix.get("sit", 0), mix.get("sit_read", 0), mix.get("sit_phone", 0)],
		not mix.has("sit_raise") and mix.get("sit_write", 0) > mix.get("sit_phone", 0) * 4)
