extends SceneTree
## Bake only geometry potentially visible from either public gate or its ticket office.
## Source scenes and their materials remain the authority for lighting, signage and collision.
const Pavement := preload("res://tools/life/bake_mobile_pavement.gd")
const DIR := "res://assets/life/mobile_exterior/"
const SHELLS := {"browns":"dt_lm_stadium","guardians":"dt_lm_progressive_field","rocket":"dt_lm_rocket_arena"}
const MARGIN := 52.0
const REACH := 1500.0
const LOW := -6.0
const HIGH := 16.0

func _initialize() -> void:
	var venues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/venues.json"))
	if Pavement.save_material(DIR+"pavement.tres")!=OK:
		quit(1)
		return
	var index := Resource.new()
	for id in SHELLS:
		var gate: Array = venues[id].entrance
		var office: Array = venues[id].box_offices.values()[0].point
		var a := Vector2(gate[0],gate[1])
		var b := Vector2(office[0],office[2])
		var district := (a+b)*.5
		var radius := a.distance_to(b)*.5 + MARGIN
		var pack := Resource.new()
		var replacements := {}
		var nodes := {"dt_far_city":["Buildings"],"far_city":["Buildings"],"dt_lake":["Quay"],
			"dt_lm_harbor":["Props","Walls"]}
		for shell in SHELLS.values():
			nodes[shell] = ["Walls","Props"]
		for chunk in nodes:
			var scene: Node3D = load("res://world/chunks/%s.scn" % chunk).instantiate()
			var parts := {}
			for path in nodes[chunk]:
				var part: MeshInstance3D = scene.get_node(path)
				assert(part.transform == Transform3D.IDENTITY)
				parts[path] = _bake(part.mesh,district,radius,path=="Props")
			scene.free()
			replacements[chunk] = parts
		pack.set_meta("meshes",replacements)
		pack.set_meta("pavement",Pavement.bake(district,radius))
		index.set_meta(id,Vector3(district.x,radius,district.y))
		var err := ResourceSaver.save(pack,DIR+id+".res",ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_BUNDLE_RESOURCES)
		if err != OK:
			printerr("Failed to save ", id, " ",err)
			quit(1)
			return
		print("Baked ",id," around ",district," radius ",radius)
	quit(ResourceSaver.save(index,DIR+"index.tres"))

func _bake(mesh: ArrayMesh, center: Vector2, radius: float, props: bool) -> ArrayMesh:
	assert(mesh.get_surface_count()==1 and mesh.surface_get_primitive_type(0)==Mesh.PRIMITIVE_TRIANGLES)
	var src := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX] if src[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var count := pos.size() if indices.is_empty() else indices.size()
	var eye := Vector3(center.x,(LOW+HIGH)*.5,center.y)
	var kept := PackedInt32Array()
	for face in range(0,count,3):
		var i := face if indices.is_empty() else indices[face]
		var j := face+1 if indices.is_empty() else indices[face+1]
		var k := face+2 if indices.is_empty() else indices[face+2]
		var a := pos[i]
		var b := pos[j]
		var c := pos[k]
		var bounds := AABB(a,Vector3.ZERO).expand(b).expand(c)
		var closest := eye.clamp(bounds.position,bounds.end)
		var distance := Vector2(eye.x-closest.x,eye.z-closest.z).length()-radius
		if distance > REACH:
			continue
		# Godot fronts are clockwise. Maximize the signed distance to the face across
		# the whole camera cylinder, so turning or crossing the plaza cannot uncover a hole.
		var normal := (c-a).cross(b-a)
		if normal.dot(eye-a)+radius*Vector2(normal.x,normal.z).length()+absf(normal.y)*(HIGH-LOW)*.5 < -.001:
			continue
		# The prop kit emits independent triangles for rivets, fittings and seat detail.
		# Retain emitting faces (UV.x), close detail, and any long thin silhouette edge.
		if props and distance>80 and bounds.size.length() < distance*.004:
			var uv: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
			if maxf(uv[i].x,maxf(uv[j].x,uv[k].x)) <= 0:
				continue
		kept.append(i)
		kept.append(j)
		kept.append(k)
	if kept.is_empty():
		return null
	# Weld on every attribute, including facade custom channels, packed tangents,
	# vertex colour and emission UVs. Vertices at hard edges and seams stay distinct.
	var out := src.duplicate()
	var channels: Array[int] = []
	var strides := {}
	for channel in Mesh.ARRAY_INDEX:
		if src[channel] != null:
			channels.append(channel)
			strides[channel] = src[channel].size()/pos.size()
			out[channel] = src[channel].slice(0,0)
	var remap := {}
	var result := PackedInt32Array()
	for i in kept:
		var key := []
		for channel in channels:
			for s in strides[channel]:
				key.append(src[channel][i*strides[channel]+s])
		if not remap.has(key):
			remap[key] = remap.size()
			for channel in channels:
				var dest = out[channel]
				for s in strides[channel]:
					dest.append(src[channel][i*strides[channel]+s])
		result.append(remap[key])
	out[Mesh.ARRAY_INDEX] = result
	var reduced := ArrayMesh.new()
	reduced.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],{},mesh.surface_get_format(0))
	return reduced
