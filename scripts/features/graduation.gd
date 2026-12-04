extends Node
## Graduation (overnight build, 4 Dec 2026; school agent): commencement at the Wolstein Center.
##
## When: Saturday of week 15 of each semester, 12:30 to 4 pm college time (CSU's Fall 2026 ceremony is Saturday
## 12 Dec 2026, processional 12:30 pm, ceremony 1 pm, at the Wolstein Center: research/school-2026-12-04.md C11).
## Who walks: players whose earned credits plus this semester's reach their program's total (school_rules.gd); the
## server checks the time, credits and GPA (school.graduate). The degree itself is conferred at the end of the
## semester with the final grades (school.tick), as at CSU, where you walk before grades post.
## Where: the arena set baked by tools/interiors/wolstein.gd (world/chunks/in_WC_arena.scn). The exterior shell has
## no doorway, so near the building a button takes you in ("Enter the Wolstein Center") and out again.
## The ceremony: NPC family and friends fill the tiers and graduates fill the floor (simple figures), online players
## who are there are drawn by the net module as usual. A fictional announcer reads fictional names (captions); when
## yours is called, glowing markers lead you up the steps, to the podium (your diploma cover: school.graduate) and
## down; then caps are thrown (particles). Nobody real is named.
## Test switch: --graduation-test starts a ceremony now when you are in the arena (no server action; tours).
##   --graduation-enter also walks you in at start (tours).

const Rules := preload("res://scripts/econ/school_rules.gd")
const College := preload("res://scripts/world/college.gd")
const C := preload("res://scripts/ui/common.gd")
const ARENA := "in_WC_arena"
const CENTER := Vector2(-152.5, 361.0)
const NEAR := 85.0
const ANNOUNCER := "Dr. Avery Lindqvist, Provost (fictional)"
const FIRST := ["Jordan", "Maya", "Elijah", "Priya", "Marcus", "Sofia", "Darius", "Leah", "Omar", "Grace", "Tyler", "Nadia",
	"Caleb", "Imani", "Victor", "Hana", "Andre", "Lucia", "Ravi", "Brianna", "Mateo", "Keisha", "Noah", "Amara"]
const LAST := ["Ellison", "Okafor", "Brennan", "Castillo", "Haddad", "Novak", "Whitfield", "Tran", "Mbeki", "Kowalski",
	"Delgado", "Sato", "Fitzgerald", "Abernathy", "Quinlan", "Petrovic", "Morales", "Yilmaz", "Lindgren", "Osei"]
const DEGREES := ["Bachelor of Arts, Psychology", "Bachelor of Business Administration, Accounting", "Bachelor of Science, Biology",
	"Bachelor of Science in Nursing", "Master of Computer Science", "Bachelor of Engineering, Mechanical Engineering",
	"Master of Business Administration", "Bachelor of Arts, Communication", "Master of Urban Planning and Development"]

var main: Node
var test := false
var layer: CanvasLayer
var bar: HBoxContainer
var door_btn: Button
var info: Label
var caption: Label
var crowd: Node3D
var state := ""                  # "", "names", "called", "walking", "toss", "done"
var meta := {}
var _t := 0.0
var _check_t := 0.0
var _name_i := 0
var _step := 0
var markers: Array = []
var caps: CPUParticles3D
var _walked := false


func setup(m: Node) -> void:
	main = m
	test = m._args.has("graduation-test")
	layer = m._hud_layer
	var sc: float = m._hud_scale
	bar = HBoxContainer.new()
	bar.theme = C.theme(sc)
	bar.add_theme_constant_override("separation", int(8 * sc))
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_top = 110 * sc
	bar.offset_left = -260 * sc
	bar.offset_right = 260 * sc
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.visible = false
	layer.add_child(bar)
	info = C.label("", 14 * sc)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 300 * sc
	bar.add_child(info)
	door_btn = Button.new()
	door_btn.focus_mode = Control.FOCUS_NONE
	door_btn.pressed.connect(_door)
	bar.add_child(door_btn)
	caption = C.label("", 19 * sc)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	caption.offset_left = -440 * sc
	caption.offset_right = 440 * sc
	caption.offset_top = -120 * sc
	caption.offset_bottom = -64 * sc
	caption.add_theme_constant_override("outline_size", int(6 * sc))
	caption.visible = false
	layer.add_child(caption)
	if m._args.has("graduation-enter"):
		_enter_when_ready.call_deferred()


func _enter_when_ready() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	main.player.global_position = Vector3(CENTER.x - 70.0, 0.3, CENTER.y + 10.0)
	var t0 := Time.get_ticks_msec()
	while _arena() == null and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	_door()


# ---- state from the school record ----

func _school() -> Dictionary:
	var e = main.features.get("economy")
	if e != null and e.has_method("me"):
		var st: Dictionary = e.me()
		if st.get("school") is Dictionary:
			return Rules._sch(st.duplicate(true))
	var s = main.features.get("school")
	if s != null and "sch" in s and s.sch is Dictionary and not s.sch.is_empty():
		return s.sch
	return {}


## Credits earned + this semester's reach the program's total.
func eligible() -> bool:
	var sch := _school()
	if sch.is_empty() or int(sch.get("need", 0)) <= 0:
		return false
	var c := College.at(Clock.unix())
	var have: int = int(sch.credits) + (Rules.in_progress(sch) if int(sch.sem) == int(c.semester) else 0)
	return have >= int(sch.need) and int(sch.walked) != int(c.semester)


func ceremony_on() -> bool:
	if test:
		return true
	var c := College.at(Clock.unix())
	return int(c.week) == Rules.CEREMONY[0] and int(c.dow) == Rules.CEREMONY[1] and float(c.hour) >= Rules.CEREMONY[2] and float(c.hour) < Rules.CEREMONY[3]


## Real seconds until this semester's ceremony starts (negative once it has).
func until_ceremony() -> float:
	var c := College.at(Clock.unix())
	return College.to_unix(int(c.semester), Rules.CEREMONY[0], Rules.CEREMONY[1], Rules.CEREMONY[2]) - Clock.unix()


func player_name() -> String:
	var e = main.features.get("economy")
	if e != null and e.has_method("me") and String(e.me().get("name", "")) != "":
		return String(e.me().name)
	var av = main.features.get("avatar")
	if av != null and "look" in av and av.look is Dictionary and String(av.look.get("name", "")) != "":
		return String(av.look.name)
	return "You"


# ---- every frame ----

func _process(delta: float) -> void:
	if main.player == null:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.5
		_status()
	if state != "":
		_ceremony(delta)


func _arena() -> Node:
	return main.streamer.loaded.get(ARENA)


func in_arena() -> bool:
	var n := _arena()
	if n == null:
		return false
	var p: Vector3 = main.player.global_position
	for z in n.get_meta("zones", []):
		if p.y >= z.y0 and p.y <= z.y1 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), z.poly):
			return true
	return false


func _status() -> void:
	var p: Vector3 = main.player.global_position
	var inside := in_arena()
	var near := Vector2(p.x, p.z).distance_to(CENTER) < NEAR
	var el := eligible()
	var lines := []
	if inside:
		door_btn.text = "Leave the Wolstein Center"
		if ceremony_on():
			lines.append("Commencement is on." + (" Find a seat on the floor and wait for your name." if (el or test) and not _walked else ""))
			if state == "" and (el or test) and not _walked:
				_start()
		else:
			var s := until_ceremony()
			lines.append("Commencement: Saturday of week 15, 12:30 pm college time%s." % ((" (in %s)" % _real(s)) if s > 0 else ""))
	elif near:
		door_btn.text = "Enter the Wolstein Center"
		if el:
			lines.append("You can walk at commencement this semester.")
	elif el and until_ceremony() > 0 and until_ceremony() < College.week_s():
		lines.append("Commencement this week: Saturday 12:30 pm college time at the Wolstein Center (in %s)." % _real(until_ceremony()))
	door_btn.visible = inside or near
	info.text = " ".join(lines)
	info.visible = not lines.is_empty()
	bar.visible = door_btn.visible or info.visible
	if not inside and state != "":
		_stop()


func _real(s: float) -> String:
	if s < 3600.0:
		return "%d real min" % int(ceil(s / 60.0))
	return "%.1f real h" % (s / 3600.0)


func _door() -> void:
	var n := _arena()
	if n == null:
		return
	var g: Dictionary = n.get_meta("graduation", {})
	if in_arena():
		var e: Array = g.get("exit", [CENTER.x - 70.0, 0.3, CENTER.y])
		_place(Vector3(e[0], e[1], e[2]))
		main.interiors.set_inside(false)
	else:
		var s: Array = g.get("spawn", [CENTER.x, 0.1, CENTER.y])
		main.interiors.set_inside(true)
		_place(Vector3(s[0], s[1] + 0.2, s[2]))
		var f: Array = g.get("frame", {}).get("u", [1.0, 0.0])
		main.player.yaw = atan2(-float(f[0]), -float(f[1]))     # face the stage (along +u)
	_check_t = 0.0


func _place(p: Vector3) -> void:
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO


# ---- the ceremony ----

func _start() -> void:
	var n := _arena()
	if n == null:
		return
	meta = n.get_meta("graduation", {})
	state = "names"
	_t = 0.0
	_name_i = 0
	_step = 0
	_build_crowd(n)
	caption.visible = true
	caption.text = "%s: Welcome to Cleveland State University's commencement. Graduates, as I read your name, please cross the stage." % ANNOUNCER


func _stop() -> void:
	state = ""
	caption.visible = false
	if crowd:
		crowd.queue_free()
		crowd = null
	for mk in markers:
		mk.queue_free()
	markers.clear()
	if caps:
		caps.queue_free()
		caps = null


## A fictional name for the k-th graduate called (deterministic).
func _fake(k: int) -> String:
	return "%s %s, %s" % [FIRST[(k * 7 + 3) % FIRST.size()], LAST[(k * 11 + 5) % LAST.size()], DEGREES[(k * 5 + 1) % DEGREES.size()]]


func _ceremony(dt: float) -> void:
	_t += dt
	match state:
		"names":
			if _t > 3.0:
				_t = 0.0
				_name_i += 1
				if _name_i <= 3:
					caption.text = "%s: \"%s.\"" % [ANNOUNCER, _fake(_name_i)]
				else:
					state = "called"
					var sch := _school()
					var deg: String = {"undergrad": "Bachelor's degree", "masters": "Master's degree", "phd": "Doctor of Philosophy"}.get(String(sch.get("level", "")), "Bachelor's degree")
					var subj := String(sch.get("subject", ""))
					var sf = main.features.get("school")
					if sf != null and "model" in sf and sf.model != null and sf.model.subjects.has(subj):
						subj = String(sf.model.subjects[subj])
					caption.text = "%s: \"%s, %s%s.\"  Walk the stage: follow the lights." % [ANNOUNCER, player_name(), deg,
						(", " + subj) if subj != "" else ""]
					_markers()
		"called":
			var st: Array = meta.get("stage", [])
			if _step < st.size():
				var p: Vector3 = main.player.global_position
				var q := Vector3(st[_step][0], st[_step][1], st[_step][2])
				if Vector2(p.x - q.x, p.z - q.z).length() < 1.6 and absf(p.y - q.y) < 1.2:
					markers[_step].visible = false
					if _step == 2:
						_podium()
					_step += 1
					if _step < markers.size():
						markers[_step].visible = true
			else:
				state = "toss"
				_t = 0.0
				caption.text = "%s: \"Graduates, please move your tassels from right to left. Congratulations!\"" % ANNOUNCER
				_toss()
		"toss":
			if _t > 8.0:
				state = "done"
				_walked = true
				caption.text = "Commencement is over. Congratulations, %s!" % player_name()
		"done":
			if _t > 14.0:
				caption.visible = false


func _podium() -> void:
	caption.text = "%s hands you your diploma cover. Applause from the stands." % ANNOUNCER
	if test:
		return
	var e = main.features.get("economy")
	if e != null and e.has_method("request"):
		e.request("school.graduate", {})
	else:
		var s = main.features.get("school")
		if s != null and s.has_method("_req"):
			s._req("school.graduate", {})


func _markers() -> void:
	for mk in markers:
		mk.queue_free()
	markers.clear()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.3, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.2)
	for i in meta.get("stage", []).size():
		var q: Array = meta.stage[i]
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.7
		cyl.bottom_radius = 0.7
		cyl.height = 0.05
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(q[0], float(q[1]) + 0.04, q[2])
		mi.visible = i == 0
		main.add_child(mi)
		markers.append(mi)


## NPC families and friends in the tiers, graduates in gowns and caps on the floor (one MultiMesh each).
func _build_crowd(n: Node) -> void:
	if crowd:
		crowd.queue_free()
	crowd = Node3D.new()
	crowd.name = "CommencementCrowd"
	main.add_child(crowd)
	var g: Dictionary = n.get_meta("graduation", {})
	var seats: Array = g.get("crowd_seats", [])
	var grads: Array = g.get("grad_seats", [])
	var people := []
	for i in seats.size():
		if (i * 2654435761) % 100 < 62:          # about 62 % of the seats taken, the same ones every time
			people.append([seats[i], false])
	for i in grads.size():
		if (i * 40503) % 100 < 70 and i % 28 != 13:   # leave seats free near the aisle for the player
			people.append([grads[i], true])
	var body := CapsuleMesh.new()
	body.radius = 0.2
	body.height = 0.95
	body.radial_segments = 8
	body.rings = 2
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.22
	head.radial_segments = 8
	head.rings = 4
	var cap := BoxMesh.new()
	cap.size = Vector3(0.32, 0.03, 0.32)
	var mm_body := _mm(body, people.size())
	var mm_head := _mm(head, people.size())
	var n_grad := 0
	for p in people:
		if p[1]:
			n_grad += 1
	var mm_cap := _mm(cap, n_grad)
	var skin := [Color(0.96, 0.8, 0.66), Color(0.78, 0.57, 0.42), Color(0.55, 0.38, 0.26), Color(0.36, 0.24, 0.16), Color(0.9, 0.72, 0.58)]
	var cloth := [Color(0.1, 0.35, 0.25), Color(0.75, 0.75, 0.78), Color(0.2, 0.25, 0.45), Color(0.55, 0.15, 0.15), Color(0.85, 0.8, 0.65), Color(0.15, 0.15, 0.17)]
	var ci := 0
	for i in people.size():
		var s: Array = people[i][0]
		var grad: bool = people[i][1]
		var pos := Vector3(s[0], float(s[1]) + 0.45, s[2])
		var yaw := atan2(float(s[3]), float(s[4]))
		var b := Basis(Vector3.UP, yaw)
		mm_body.multimesh.set_instance_transform(i, Transform3D(b, pos))
		mm_body.multimesh.set_instance_color(i, Color(0.06, 0.06, 0.07) if grad else cloth[(i * 7) % cloth.size()])
		mm_head.multimesh.set_instance_transform(i, Transform3D(b, pos + Vector3(0, 0.6, 0)))
		mm_head.multimesh.set_instance_color(i, skin[(i * 13) % skin.size()])
		if grad:
			mm_cap.multimesh.set_instance_transform(ci, Transform3D(b, pos + Vector3(0, 0.73, 0)))
			mm_cap.multimesh.set_instance_color(ci, Color(0.04, 0.04, 0.05))
			ci += 1
	for mi in [mm_body, mm_head, mm_cap]:
		crowd.add_child(mi)


func _mm(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Caps in the air over the floor.
func _toss() -> void:
	if caps:
		caps.queue_free()
	caps = CPUParticles3D.new()
	var cap := BoxMesh.new()
	cap.size = Vector3(0.4, 0.03, 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.06)
	cap.material = mat
	caps.mesh = cap
	caps.amount = 700
	caps.lifetime = 4.0
	caps.one_shot = true
	caps.explosiveness = 0.85
	caps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	caps.emission_box_extents = Vector3(16, 0.5, 11)
	caps.direction = Vector3.UP
	caps.spread = 18.0
	caps.initial_velocity_min = 5.0
	caps.initial_velocity_max = 8.0
	caps.gravity = Vector3(0, -6.0, 0)
	caps.angular_velocity_min = -360.0
	caps.angular_velocity_max = 360.0
	caps.particle_flag_rotate_y = true
	var fr: Dictionary = meta.get("frame", {})
	var o: Array = fr.get("o", [CENTER.x, CENTER.y])
	var u: Array = fr.get("u", [1.0, 0.0])
	var c := Vector3(o[0], 1.6, o[1]) + Vector3(u[0], 0, u[1]) * -4.0
	caps.position = c
	caps.rotation.y = atan2(float(u[1]), float(u[0])) * -1.0
	main.add_child(caps)
	caps.emitting = true
