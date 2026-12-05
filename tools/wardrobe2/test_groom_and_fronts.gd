extends SceneTree
## Regression checks for the wardrobe review. Run against the shipped Godot meshes.
const Body := preload("res://scripts/people/body_mesh.gd")
const Wardrobe := preload("res://scripts/wardrobe2/inventory.gd")
const Library := preload("res://scripts/wardrobe2/library.gd")
const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func _init() -> void:
	exercise.call_deferred()


func exercise() -> void:
	var fronts := 0
	for id in Wardrobe.ITEMS.top:
		var key := "top-" + String(id)
		check(Library.fetch(key), key + " loads")
		for mesh in Library.meshes[key]:
			var mixed := 0
			for t in range(0, mesh.idx.size(), 3):
				var torso := true
				var has_white := false
				var has_dye := false
				for j in 3:
					var i: int = mesh.idx[t + j]
					torso = torso and mesh.reg[i] in [1, 11]
					has_white = has_white or mesh.slot[i] == Body.SLOT_WHITE
					has_dye = has_dye or mesh.slot[i] in [Body.SLOT_TOP, Body.SLOT_TRIM]
				if torso and has_white and has_dye:
					mixed += 1
			check(mixed == 0, "%s has %d white-to-dye torso triangles" % [key, mixed])
			fronts += 1

	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.65, 2), Vector3(0, 1.55, 0))
	var person := Person.new()
	person.always_near = true
	stage.add_child(person)
	var smallest_curl_weight := 1.0
	for cut in ["curly", "coily", "afro", "long", "wolf", "butterfly"]:
		var look := Look.defaults()
		look.hair = cut
		var arrays := Body.person_mesh(look).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var spring: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var peak := 0.0
		var pinned := 0
		var curly: bool = cut in ["curly", "coily", "afro"]
		for i in points.size():
			if roundi(spring[i].x) != 3:
				continue
			if spring[i].y < .001:
				pinned += 1
			if (curly and points[i].y > 1.68) or (not curly and points[i].y < 1.55):
				peak = maxf(peak, spring[i].y)
		check(pinned > 0, cut + " has attached roots")
		check(peak > (.02 if curly else .30), cut + " has mobile crown or ends")
		if curly:
			smallest_curl_weight = minf(smallest_curl_weight, peak)
		if cut == "coily":
			person.set_look(look)
	var travel := 0.0
	for frame in 60:
		person.position.x = .23 * sin(frame * .19)
		await physics_frame
		if person._cloth_motion and person._cloth_motion.modified:
			var delta: Vector3 = person._cloth_motion.modified.get_shader_parameter("wardrobe2_sway3")
			travel = maxf(travel, delta.length())
	check(travel * smallest_curl_weight > .00015, "crown receives measured hair-chain displacement")
	person.always_near = false
	person.position.x = 60
	await process_frame
	await process_frame
	check(person._cloth_motion == null, "distant hair releases the spring rig")
	print("Garment LODs=%d, six rooted haircuts, curl crown travel >= %.2f mm, failures=%d" %
		[fronts, travel * smallest_curl_weight * 1000, failures])
	stage.queue_free()
	quit(int(failures > 0))
