extends SceneTree
const Library := preload("res://scripts/wardrobe2/library.gd")
const Catalog := preload("res://scripts/wardrobe2/inventory.gd")
const Person := preload("res://scripts/people/person.gd")
const Body := preload("res://scripts/people/body_mesh.gd")
const Look := preload("res://scripts/people/look.gd")
const Wire := preload("res://scripts/net/protocol.gd")
var failures := 0
var vertices := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		if failures < 15:
			printerr("FAIL ", label)
		failures += 1


func _init() -> void:
	exercise.call_deferred()


func exercise() -> void:
	var kit := preload("res://scripts/wardrobe2_heads/kit.gd")
	for face in Body.HeadDetail.NAMES:
		var file: String = "face-%s.wface" % face
		check(kit.install(file, FileAccess.get_file_as_bytes("res://assets/wardrobe2/" + file)), file + " decodes")
		if not kit.levels.has(file):
			continue
		var fine: Array = kit.levels[file][0]
		var middle: Array = kit.levels[file][1]
		check(fine[3].size() >= 9000 and fine[3].size() <= 18000, file + " conversation detail")
		check(middle[3].size() < fine[3].size() / 2, file + " simplified silhouette")
		for level in [fine, middle]:
			for point: Vector3 in level[0]:
				check(point.is_finite() and absf(point.x) < .2 and absf(point.z) < .23
					and point.y > 1.4 and point.y < 1.85, file + " bind-space bounds")
			for i in level[3]:
				check(i >= 0 and i < level[0].size(), file + " triangle index")
	for group in Catalog.ITEMS:
		for id in Catalog.ITEMS[group]:
			var key: String = group + "-" + id
			check(Library.fetch(key), key + " decodes")
			var levels: Array = Library.meshes[key]
			check(
				levels.size() == 2 and levels[1].idx.size() < levels[0].idx.size(),
				key + " distance mesh"
			)
			for r in levels:
				for vertex in r.pos.size():
					if group == "hair":
						var point: Vector3 = r.pos[vertex]
						check(absf(point.x) < .27 and absf(point.z) < .27 and point.y > 1.15 and point.y < 2.0, key + " fits head bounds")
					var sum := 0.0
					for k in 4:
						var i: int = vertex * 4 + k
						check(r.bi[i] >= 0 and r.bi[i] < 22 and r.bw[i] >= 0, key + " joint")
						sum += r.bw[i]
					check(is_equal_approx(sum, 1.0) and r.pos[vertex].is_finite(), key + " binding")
					vertices += 1
				for i in r.idx:
					check(i >= 0 and i < r.pos.size(), key + " index")
			var l := Look.defaults()
			l[group] = id
			check(Look.clean(Wire.wire_look(l))[group] == id, key + " save and wire")
			check(Library.thumbnail(key).get_size() == Vector2(64, 64), key + " editor thumbnail")
	# A skirt needs actual visible legs between its hem and the boot.
	for id in ["skirt", "midi", "chima"]:
		var l := Look.defaults()
		l.bottom = id
		for lod in 2:
			var r := Body.raw(l, lod)
			var lower := INF
			var upper := -INF
			for i in r.idx:
				if r.slot[i] == 0 and r.region[i] in [7, 8, 9, 10]:
					lower = minf(lower, r.pos[i].y)
					upper = maxf(upper, r.pos[i].y)
			check(
				lower < .13 and upper > {"skirt": .62, "midi": .34, "chima": .14}[id],
				id + " visible lower legs"
			)
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.5, 3), Vector3(0, .9, 0))
	var p := Person.new()
	stage.add_child(p)
	var l := Look.defaults()
	l.merge(
		{
			"top": "hoodie",
			"bottom": "midi",
			"hair": "long",
			"bag": "sling",
			"dyes2": {"topColor": 0x99557c}
		},
		true
	)
	p.set_look(l)
	p.always_near = true
	var moved := 0.0
	var hair_travel := 0.0
	var cards := 0
	var max_weight := 0.0
	var visible_mesh := Body.person_mesh(l)
	var arrays := visible_mesh.surface_get_arrays(0)
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
		var spring_data: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][i]
		if uv.x > 7.5:
			cards += 1
			check(roundi(spring_data.x) == 3, "fringe follows the head spring")
			max_weight = maxf(max_weight,spring_data.y)
	check(cards > 0 and max_weight > .45, "tapered flyaways have tip movement")
	for i in 48:
		p.position.x = .23 * sin(i * .19)
		await physics_frame
		if p._cloth_motion and p._cloth_motion.modified:
			var d: Vector3 = p._cloth_motion.modified.get_shader_parameter("wardrobe2_sway1")
			moved = maxf(moved, d.length())
			var h: Vector3 = p._cloth_motion.modified.get_shader_parameter("wardrobe2_sway3")
			hair_travel = maxf(hair_travel,h.length())
	check(hair_travel > .0001 and hair_travel <= .0321, "hair spring reaches the material")
	print("Flyaway vertices ", cards, ", maximum spring-driven tip travel ", hair_travel*max_weight, " m")
	check(moved > .0001, "spring motion reaches the garment shader")
	p.always_near = false
	p.position.x = 60
	await process_frame
	await process_frame
	check(p._cloth_motion == null, "distant character releases its springs")
	print(
		"Wardrobe2 models=",
		Catalog.INDEX.size(),
		" bound vertices=",
		vertices,
		" spring excursion=",
		moved,
		" failures=",
		failures
	)
	stage.queue_free()
	quit(int(failures > 0))
