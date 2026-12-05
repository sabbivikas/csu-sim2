extends Node3D
## Opt-in QA fixture (--styles-study=lawn or rec) in the normal campus scene.
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Pieces := preload("res://scripts/wardrobe/pieces.gd")
var crowd := Crowd.new()
var camera := Camera3D.new()
var points: Array[Vector3] = []
var measured := false
var proof_callback: JavaScriptObject


func setup(place: String) -> void:
	var rec := place == "rec"
	# wardrobe2: retain the previous 25 m threshold as a mixed-detail stress case.
	if place == "lawn-mixed":
		crowd.lod_distance = 25.0
	crowd.indoor = rec
	crowd.winter = not rec
	add_child(crowd)
	add_child(camera)
	camera.fov = 52
	if rec:
		# The modelled Rec interior is a corridor on level two.
		camera.look_at_from_position(Vector3(297, 7.12, -109.4), Vector3(281, 5.65, -111.5))
	else:
		camera.look_at_from_position(Vector3(-11, 23, -11), Vector3(-11, 0.95, -26))
	camera.current = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3872
	for i in 16 if rec else 200:
		var p: Vector3
		if rec:
			var x := 291.0 - (i / 2) * 1.15
			# wardrobe2: spread pairs across the real corridor width so back rows
			# remain visible between foreground walkers as the walking pose cycles.
			var half_width: float = [.46, 1.18, .80, 1.48][int(i / 2) % 4]
			var lane := -half_width if i % 2 == 0 else half_width
			p = Vector3(x, 4.60, -118.8 + (x - 223.0) * 0.131 + lane)
		else:
			p = Vector3(-24.2 + (i % 20) * 1.38 + rng.randf_range(-0.16, 0.16), 0.05, -35.0 + (i / 20) * 1.8)
			if i == 16: # Step clear of the tree trunk in the back row.
				p.z -= 1.8
			if i == 33: # wardrobe2: keep the moving silhouette clear of the tree at every pose.
				p.x += .65
		points.append(p)
		var look := Crowd.wardrobe_look(423 + i, "rec" if rec else "")
		crowd.add(
			look,
			Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-1.2, 1.2)), p),
			"walk" if i % 3 == 0 else "talk",
			1.1 if i % 3 == 0 else 0.0
		)


func _process(_dt: float) -> void:
	if measured:
		return
	if not preload("res://scripts/wardrobe2/library.gd").needed.is_empty(): # wardrobe2
		return
	if not preload("res://scripts/people/clips.gd").ready(): # wardrobe2: time the real Mixamo motion.
		return
	if not camera.current or Pieces.pieces.is_empty() or crowd.drawn != points.size():
		return
	var visible_count := 0
	for p in points:
		if camera.is_position_in_frustum(p) and camera.is_position_in_frustum(p + Vector3.UP * 1.95):
			visible_count += 1
	if visible_count != points.size():
		return
	measured = true
	print("Wardrobe study ready: ", visible_count)
	if OS.has_feature("web"):
		var near := 0 # wardrobe2: record the actual batch membership.
		for shape in crowd._shapes.values():
			near += shape.near_ids.size()
		JavaScriptBridge.eval("window.stylesNear = %d; window.stylesVisible = %d" % [near, visible_count])

		proof_callback = JavaScriptBridge.create_callback(_request_proof)
		JavaScriptBridge.get_interface("window").stylesProof = proof_callback


func _request_proof(_args: Array) -> void:
	verify_visibility.call_deferred()


## Freeze the dressed meshes and change only their material after timing. The
## two complementary ID frames retain campus depth and other occupants.
func verify_visibility() -> void:
	var material: ShaderMaterial = crowd._mat
	var old_shader := material.shader
	var bones = material.get_shader_parameter("bones")
	var palette := {}
	for id in crowd._people:
		palette[id] = crowd._people[id].pal_g
		crowd._people[id].pal_g = id
	material.shader = preload("res://scripts/wardrobe/visibility.gdshader")
	material.set_shader_parameter("bones", bones)
	crowd._changed = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	crowd.set_process(false)
	var first := get_viewport().get_texture().get_image()
	material.set_shader_parameter("inverted", true)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var second := get_viewport().get_texture().get_image()
	var counts := PackedInt32Array()
	counts.resize(points.size())
	for y in first.get_height():
		for x in first.get_width():
			var a := first.get_pixel(x, y)
			var b := second.get_pixel(x, y)
			# The inverted frame excludes any similar-coloured campus pixels.
			if absi(a.r8 + b.r8 - 255) > 4 or absi(a.g8 + b.g8 - 255) > 4 or absi(a.b8 + b.b8 - 255) > 4:
				continue
			var r := roundi((a.r8 - 35) / 25.0)
			var g := roundi((a.g8 - 35) / 25.0)
			var blue := roundi((a.b8 - 35) / 40.0)
			var i := r + 8 * g + 64 * blue
			if (
				r >= 0
				and r < 8
				and g >= 0
				and g < 8
				and i >= 0
				and i < counts.size()
				and absi(a.r8 - 35 - r * 25) <= 2
				and absi(a.g8 - 35 - g * 25) <= 2
				and absi(a.b8 - 35 - blue * 40) <= 2
			):
				counts[i] += 1
	material.shader = old_shader
	for id in palette:
		crowd._people[id].pal_g = palette[id]
	crowd._changed = true
	crowd.set_process(true)
	JavaScriptBridge.eval("window.stylesPixels = " + JSON.stringify(Array(counts)))
