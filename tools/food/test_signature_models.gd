extends SceneTree
## godot --headless --path . -s tools/food/test_signature_models.gd
const Catalog = preload("res://scripts/food/catalog.gd")
const Props = preload("res://scripts/food/props.gd")
const Displays = preload("res://scripts/food/displays.gd")
const Sig = preload("res://scripts/food/signatures.gd")

const FOOD_KINDS := ["restaurant", "cafe", "bakery", "bar", "fast_food", "pizza"]
const CAMPUS_COUNTERS := ["chick_fil_a", "starbucks", "viking_express", "Barrio",
		"market_0", "market_1", "market_2", "market_3"]

var ids := {}
var fingerprints := {}
var failures := 0
var max_triangles := 0

func _fail(detail: String) -> void:
	failures += 1
	printerr("FAIL ", detail)

func _check_mesh(id: String) -> bool:
	var mesh := Props.mesh(id) as ArrayMesh
	if mesh == null or mesh.get_surface_count() != 1:
		_fail(id + " needs one ArrayMesh surface")
		return false
	var surface := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var element_count := mesh.surface_get_array_index_len(0)
	if element_count == 0: element_count = vertices.size()
	if mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES or element_count % 3 != 0 \
			or element_count < 3 or element_count > 800 * 3:
		_fail("%s has %d triangle elements" % [id, element_count])
		return false
	max_triangles = maxi(max_triangles, element_count / 3)
	var bounds := mesh.get_aabb()
	var longest := bounds.size[bounds.size.max_axis_index()]
	if not bounds.is_finite() or not bounds.has_volume() or longest < 0.025 or longest > 0.8:
		_fail("%s has invalid serving dimensions in metres: %s" % [id, bounds])
		return false
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(var_to_bytes(surface))
	var digest := hash_ctx.finish().hex_encode()
	if fingerprints.has(digest):
		_fail("%s duplicates the mesh for %s" % [id, fingerprints[digest]])
		return false
	fingerprints[digest] = id
	return true

func _check_coverage(groups: Dictionary, only: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
	if not data is Dictionary or not data.get("places") is Array or data.places.is_empty():
		_fail("Unable to read the independent campus places list")
		return
	var expected := CAMPUS_COUNTERS.duplicate()
	for place in data.places:
		if place.k in FOOD_KINDS:
			var venue := "chick_fil_a" if place.n == "Chick-fil-A" else str(place.n)
			if not expected.has(venue): expected.append(venue)
	for venue in expected:
		if not only.is_empty() and venue != only: continue
		if not groups.has(venue) or not Catalog.Locations.ALL.has(venue):
			_fail("Required venue missing from signature groups or counter locations: " + venue)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--venue="): only = arg.trim_prefix("--venue=")
	var venues := {}
	for group in Sig.GROUPS:
		for venue in Sig.GROUPS[group]:
			if not only.is_empty() and venue != only: continue
			venues[venue] = true
			if not Catalog.Locations.ALL.has(venue): _fail("Missing counter: " + venue)
	_check_coverage(venues, only)
	for venue in Catalog.Locations.ALL:
		if not only.is_empty() and venue != only: continue
		var menu := Catalog.items(venue)
		if not venues.has(venue) or menu.is_empty() or menu != Sig.items(venue):
			_fail("Missing signature menu fixture: " + venue)
			continue
		if menu.size() < 6 or menu.size() > 12:
			_fail("%s has %d menu rows; expected 6–12" % [venue, menu.size()])
		var valid := true
		var menu_meshes := {}
		for row in menu:
			if row.size() < 5 or not row[2] is String or not Sig.signature(row[2]):
				_fail("Malformed signature row in %s: %s" % [venue, row])
				valid = false
				continue
			var id: String = row[2]
			if ids.has(id) or Catalog.lookup(venue, row[0]) != row or Sig.info(id).get("venue") != venue:
				_fail("Ambiguous model mapping: %s / %s / %s" % [venue, row[0], id])
				valid = false
				continue
			ids[id] = venue
			if _check_mesh(id):
				menu_meshes[id] = Props.mesh(id)
			else:
				valid = false
		if valid:
			_check_fixture(parent, venue, menu_meshes)
	parent.free()
	print("Signature models: %d venues, %d model IDs, largest %d triangles, %d failures" % [
			venues.size(), ids.size(), max_triangles, failures])
	quit(int(failures > 0 or ids.is_empty()))

func _check_fixture(parent: Node3D, venue: String, menu: Dictionary) -> void:
	var anchor: Array = Catalog.Locations.ALL[venue]
	var fixture := Displays.make(parent, venue, anchor)
	var full := fixture.get_node_or_null("StockedCounter") as MeshInstance3D
	var mid := fixture.get_node_or_null("CounterSilhouettes") as MeshInstance3D
	var frame := fixture.get_node_or_null("Frame") as MeshInstance3D
	var stock: Dictionary = fixture.get_meta("stock", {})
	if stock.is_empty() or fixture.get_child_count() != 4 or full == null or mid == null or frame == null:
		_fail("Missing merged stock, distance levels or price label: " + venue)
	else:
		for node in [full, mid, frame]:
			if node.mesh.get_surface_count() != 1 or node.mesh.surface_get_material(0) != Props.MATERIAL:
				_fail("Counter must use one opaque food surface at each distance: " + venue)
		if full.visibility_range_end != 4.0 or mid.visibility_range_begin != full.visibility_range_end \
				or frame.visibility_range_begin != mid.visibility_range_end or mid.visibility_range_end <= 4.0 \
				or full.custom_aabb != mid.custom_aabb or mid.custom_aabb != frame.custom_aabb:
			_fail("Counter distance levels overlap or leave a gap: " + venue)
		var labels := fixture.find_children("*", "Label3D", false, false)
		if labels.size() != 1 or not labels[0].text.contains("$"):
			_fail("Stocked counter needs its price label: " + venue)
		var expected := frame.mesh.get_faces().size()
		var vertices: PackedVector3Array = full.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for id in stock:
			if not menu.has(id) or stock[id].is_empty():
				_fail("Unknown or empty stock: %s / %s" % [venue, id])
				continue
			var serving: Mesh = menu[id]
			expected += serving.get_faces().size() * stock[id].size()
			var first: Vector3 = serving.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0]
			for position in stock[id]:
				var target: Vector3 = first + position
				var present := false
				for vertex in vertices:
					if vertex.distance_squared_to(target) < 0.00000001:
						present = true
						break
				if not present: _fail("Serving missing at its shelf position: %s / %s" % [venue, id])
		if full.mesh.get_faces().size() != expected:
			_fail("Full detail must contain the frame and every serving: " + venue)
		if mid.mesh.get_faces().size() <= frame.mesh.get_faces().size() or mid.mesh.get_faces().size() >= expected:
			_fail("Middle distance needs simpler stock: " + venue)
	fixture.free()

	var closed := Displays.make(parent, venue, anchor, "closed")
	var bare := closed.get_node_or_null("Frame") as MeshInstance3D
	if closed.get_meta("serving_period") != "closed" or not closed.get_meta("stock").is_empty() \
			or closed.get_child_count() != 1 or bare == null or bare.mesh.get_surface_count() != 1 \
			or bare.mesh.get_faces().is_empty() or bare.visibility_range_begin != 0 or bare.visibility_range_end != 0:
		_fail("Closed counter needs only its empty fixture: " + venue)
	var reopened := Displays.make(parent, venue, anchor)
	if reopened.get_meta("stock") != stock:
		_fail("Reopening did not restore the original servings: " + venue)
	if venue in ["Subway", "Pizza Hut"] and bare != null:
		_check_pan_lids(venue, closed, bare.mesh, reopened.get_node("Frame").mesh)
	closed.free()
	reopened.free()

# Check the footprint against the actual baked room. Every top corner of every
# colored ingredient block must have metal just above it exclusively when closed.
func _check_pan_lids(venue: String, fixture: Node3D, closed_mesh: Mesh, open_mesh: Mesh) -> void:
	var subway := venue == "Subway"
	var palette := [0xc8402a, 0xe8d8a0, 0x4a8a3a, 0xf0e8c8, 0x8a5a3a] if subway else [0xc8402a, 0xe8d8a0, 0x4a8a3a, 0xd8a040]
	var colors: Array[Color] = []
	for rgb in palette:
		var color := Color.hex((int(rgb) << 8) | 255).srgb_to_linear()
		colors.append(color)
	var chunk: PackedScene = load("res://world/chunks/%s.scn" % Catalog.Locations.ALL[venue][2])
	var room := chunk.instantiate()
	fixture.get_parent().add_child(room)
	var corners := {}
	var top_y := 0.985 if subway else 0.95
	for node in room.find_children("KitMesh", "MeshInstance3D", true, false):
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var vertex_colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in vertices.size():
			var world: Vector3 = node.to_global(vertices[i])
			if absf(world.y - top_y) >= 0.002: continue
			for color in colors:
				var diff := color - vertex_colors[i]
				if maxf(absf(diff.r), maxf(absf(diff.g), absf(diff.b))) <= 1.0 / 255:
					corners[fixture.to_local(world)] = true
					break
	room.free()
	if corners.size() != (20 if subway else 32):
		_fail("%s: could not locate all baked ingredient corners (%d)" % [venue, corners.size()])
	for mesh in [closed_mesh, open_mesh]:
		var faces: PackedVector3Array = mesh.get_faces()
		for corner: Vector3 in corners:
			var covered := false
			for i in range(0, faces.size(), 3):
				if Geometry3D.segment_intersects_triangle(corner + Vector3.UP * 0.06, corner,
						faces[i], faces[i + 1], faces[i + 2]) != null:
					covered = true
					break
			if covered != (mesh == closed_mesh):
				_fail("%s: wrong lid coverage at %s" % [venue, corner])
				return
