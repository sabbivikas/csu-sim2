extends RefCounted
## Sun-shadow proxies (desktop): one shadow-only mesh per chunk in place of its many static casters.
##
## Measured (3 Dec 2026, spawn bench, --noproxy for A/B): on the desktop (OpenGL 4.1 on Metal) every shadow caster
## draw costs about 4-5 us of frame, CPU and GPU together, and each caster is drawn once per cascade it touches
## (four cascades). At the spawn the landmark buildings (one draw per material surface: lm_campus_buildings alone
## is 151 surfaces) and the street furniture (one MultiMesh per kind per tile) were ~520 of 880 caster draws.
## Here the static casters of a chunk are merged into one position-only mesh that casts shadows only, and the
## originals stop casting: the shadows are the same triangles, in one draw per chunk per cascade.
##
## Left alone: trees (wind in the vertex shader, leaf cut-outs), the Buildings facades (near/far copies switched in
## the vertex shader), anything moving (people, traffic) and interiors.

## Tile parts that cast and are static, with plain vertex shaders (shaders/prop.gdshader, the lamp and pole MultiMeshes).
const TILE_PARTS := ["furniture_blades", "transit_stations", "skybridges_shell", "places_fronts", "Lamps",
	"streets_signal_poles", "furniture_racks", "furniture_signs", "furniture_benches", "furniture_bins", "furniture_posts"]

static var _soups := {}      # shared prop mesh -> triangle soup (mesh space), kept: the same few meshes in every tile
static var _mat: StandardMaterial3D


## Merge root's static casters (pick(node) -> bool) into one shadow-only child. Returns [casters merged, triangles].
static func build(root: Node3D, pick: Callable, cache_meshes: bool) -> Array:
	var all := PackedVector3Array()
	var inv := root.global_transform.affine_inverse()
	var merged: Array = []
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not g.is_visible_in_tree() or not pick.call(g):
			continue
		var rel: Transform3D = inv * g.global_transform
		if g is MeshInstance3D and g.mesh:
			all.append_array(rel * _soup(g.mesh, cache_meshes))
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			var mm: MultiMesh = g.multimesh
			if mm.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			var s := _soup(mm.mesh, true)
			var buf := mm.buffer
			var stride := 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)
			var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			n = mini(n, buf.size() / stride)
			for i in n:
				var o := i * stride
				var t := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]),
					Vector3(buf[o + 2], buf[o + 6], buf[o + 10])), Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
				all.append_array((rel * t) * s)
		else:
			continue
		merged.append(g)
	if all.is_empty():
		return [0, 0]
	for g in merged:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = all
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if _mat == null:
		_mat = StandardMaterial3D.new()      # cull back, like the merged materials (prop, landmark: Godot's default)
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.name = "shadow_proxy"
	mi.mesh = mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(mi)
	return [merged.size(), all.size() / 3]


## Triangle list of a mesh's triangle surfaces, in mesh space (index buffers expanded).
static func _soup(mesh: Mesh, cache: bool) -> PackedVector3Array:
	if cache and _soups.has(mesh):
		return _soups[mesh]
	var out := PackedVector3Array()
	for si in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a := mesh.surface_get_arrays(si)
		if a.is_empty():
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			out.append_array(v)
			continue
		var base := out.size()
		out.resize(base + idx.size())
		for i in idx.size():
			out[base + i] = v[idx[i]]
	if cache:
		_soups[mesh] = out
	return out
