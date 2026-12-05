extends RefCounted
## Three coplanar surfaces use the same shader with three different layer uniforms.
## Bake their layer values per vertex, retaining both depth bias and surface lighting.
const Manifest := preload("res://scripts/world/manifest.gd")
const GROUND := preload("res://shaders/ground.gdshader")
const PATHS := ["Areas","Roads","Walks"]

static func bake(center: Vector2, radius: float) -> Dictionary:
	var result := {}
	for item in Manifest.load_all().chunks:
		if item.kind!="tile" or center.distance_to(Vector2(item.cx,item.cz))>radius+item.r+200.0:
			continue
		var chunk: Node3D = load(item.path).instantiate()
		var group := _tile(chunk)
		if not group.is_empty():
			result[item.id] = group
		chunk.free()
	return result

static func _tile(chunk: Node3D) -> Dictionary:
	var sources: Array[String] = []
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path: String in PATHS:
		var node := chunk.get_node_or_null(NodePath(path)) as MeshInstance3D
		if not node or not node.mesh or node.mesh.get_surface_count()!=1:
			continue
		var material := node.get_active_material(0) as ShaderMaterial
		if not material or material.shader!=GROUND or material.get_shader_parameter("albedo")!=null:
			continue
		var a := node.mesh.surface_get_arrays(0)
		var layer: float = material.get_shader_parameter("layer")
		var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in (pos.size() if order.is_empty() else order.size()):
			var v := i if order.is_empty() else order[i]
			builder.set_color(a[Mesh.ARRAY_COLOR][v])
			builder.set_normal(Vector3.UP)
			builder.set_uv(Vector2(layer,0))
			builder.add_vertex(node.transform*pos[v])
		sources.append(path)
	if sources.size()<2:
		return {}
	builder.index()
	return {"mesh":builder.commit(),"sources":sources}

static func save_material(path: String) -> Error:
	# The shader remains derived from the original, including its shared weather routines.
	var shader := Shader.new()
	var declaration := "uniform float layer = 0.0;"
	assert(GROUND.code.count(declaration)==1)
	shader.code = GROUND.code.replace(declaration,"varying flat float layer;").replace("void vertex() {","void vertex() {\n\tlayer = UV.x;")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return ResourceSaver.save(mat,path)
