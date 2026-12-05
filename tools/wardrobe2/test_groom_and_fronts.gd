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


func check_facial_hair() -> void:
	var look := Look.defaults()
	for skin in Look.OPTIONS.skin:
		look.skin = skin
		for dye in Look.OPTIONS.hairColor + [0xffffff, 0x079f7d]:
			look.dyes2 = {"hairColor": dye}
			var colors := Body.palette(look)
			var previous := colors[Body.SLOT_SKIN]
			for band in range(44, 56):
				var c := colors[band]
				check(c.r < previous.r and c.g < previous.g and c.b < previous.b,
					"stubble darkens every skin channel at increasing density")
				previous = c
	look.dyes2 = {"hairColor": 0xff0000}
	var red := Body.palette(look)
	look.dyes2 = {"hairColor": 0x0000ff}
	var blue := Body.palette(look)
	check(red[55].r > blue[55].r and blue[55].b > red[55].b, "custom dye tints the stubble shadow")
	look.facialHair = "goatee"
	var goatee := Body.raw(look, 0)
	var colors: PackedColorArray = Body.person_mesh(look).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var dyed_tips := 0
	for i in goatee.slot.size():
		if goatee.slot[i] == Body.SLOT_HAIR and goatee.detail[i] == Body.HeadDetail.HEAD_SKIN and goatee.face_shade[i] == 255:
			check(colors[i].b > .78 and colors[i].r < .01, "dense fibres take the custom scalp dye")
			dyed_tips += 1
	check(dyed_tips > 0, "goatee has full-coverage tips")
	look.facialHair = "stubble"
	for face in Body.HeadDetail.NAMES:
		look.face = face
		var r := Body.raw(look, 0)
		var uv: PackedVector2Array = Body.person_mesh(look).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var covered := 0
		for i in r.slot.size():
			if r.slot[i] >= 44:
				covered += 1
				check(uv[i].is_equal_approx(Vector2(0, -1)), "stubble keeps the skin material")
		check(covered > 0, face + " has stubble on actual face vertices")
		for style in ["goatee", "pencil", "chevron", "moustache"]:
			var styled := look.duplicate()
			styled.facialHair = style
			for lod in 2:
				var b := Body.Builder.new()
				b.lod = lod
				b.face_length = Body.HeadDetail.LENGTH[Body.HeadDetail.NAMES.find(face)]
				check(Library.append(b, styled, "facialHair"), style + " loads")
				check(b.slot.count(Body.SLOT_HAIR) == b.pos.size(), style + " uses scalp dye")
				check(b.detail.count(Body.HeadDetail.HEAD_SKIN) == b.pos.size(), style + " follows expressions")
				check(b.bw.size() == 4 * b.pos.size(), style + " has four weights per vertex")
				var min_shading := 255
				var max_shading := 0
				for i in b.pos.size():
					min_shading = mini(min_shading, b.face_shade[i])
					max_shading = maxi(max_shading, b.face_shade[i])
					check(b.nrm[i].is_normalized() and b.pos[i].is_finite(), style + " finite fitted surface")
				check(max_shading - min_shading >= 20, style + " retains root-to-tip relief")
	print("Stubble: 144 skin/dye pairs. Sculpted facial hair: 6 heads × 4 styles × 2 LODs.")


func exercise() -> void:
	check_facial_hair()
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
