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
		var menu_meshes := []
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
				menu_meshes.append(Props.mesh(id))
			else:
				valid = false
		if valid:
			var fixture := Displays.make(parent, venue, Catalog.Locations.ALL[venue])
			var meshes := fixture.find_children("*", "MeshInstance3D", true, false)
			if meshes.is_empty() or meshes[0].mesh == null or meshes[0].mesh.get_faces().is_empty():
				_fail("Empty counter display: " + venue)
			var batches := fixture.find_children("*", "MultiMeshInstance3D", true, false)
			if batches.is_empty(): _fail("Missing stocked dishes: " + venue)
			for batch in batches:
				if batch.multimesh == null or batch.multimesh.instance_count < 1 or batch.multimesh.mesh not in menu_meshes:
					_fail("Display stock does not match the menu: " + venue)
			fixture.free()
	parent.free()
	print("Signature models: %d venues, %d model IDs, largest %d triangles, %d failures" % [
			venues.size(), ids.size(), max_triangles, failures])
	quit(int(failures > 0 or ids.is_empty()))
