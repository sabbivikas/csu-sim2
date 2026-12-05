extends RefCounted
## Geometry-only stadium kit. Bake lighting into opaque vertex colours so each
## stand, aisle, fascia and concession fixture shares one surface even at night.
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func face(points: PackedVector3Array, color: Color) -> void:
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	var shade := 0.69 + 0.31 * maxf(0, normal.dot(Vector3(-0.3, 0.86, 0.4)))
	var first := vertices.size()
	vertices.append_array(points)
	for i in points.size():
		colors.append(Color(color.r * shade, color.g * shade, color.b * shade))
	for i in range(1, points.size()-1):
		indices.append_array([first, first+i+1, first+i])

func box(at: Vector3, size: Vector3, c: Color, basis := Basis.IDENTITY) -> void:
	for axis in 3:
		for sign_ in [-1,1]:
			var n: Vector3 = basis[axis] * size[axis] * 0.5 * sign_
			var i := (axis + 1) % 3
			var j := (axis + 2) % 3
			var u := basis[i] * size[i] * 0.5
			var v := basis[j] * size[j] * 0.5 * float(sign_)
			face([at+n-u-v, at+n+u-v, at+n+u+v, at+n-u+v], c)

func beam(a: Vector3, b: Vector3, width: float, depth: float, c: Color) -> void:
	var forward := a.direction_to(b)
	var up := Vector3.RIGHT if absf(forward.y) > 0.95 else Vector3.UP
	box((a+b)*0.5, Vector3(width,depth,a.distance_to(b)), c, Basis.looking_at(forward,up))

func disc(p: Vector3, rx: float, rz: float, c: Color, count := 36) -> void:
	var ring := PackedVector3Array()
	for i in count:
		var a := -TAU * i / count
		ring.append(p + Vector3(cos(a)*rx, 0, sin(a)*rz))
	face(ring, c)

func arc(p: Vector3, r: float, a: float, b: float, c: Color, width := 0.12) -> void:
	var old := p + Vector3(cos(a),0,sin(a))*r
	for i in range(1,33):
		var angle := lerpf(a,b,i/32.0)
		var next := p + Vector3(cos(angle),0,sin(angle))*r
		beam(old,next,width,0.025,c)
		old = next

func mesh() -> ArrayMesh:
	# ResourceLoader reuses the live resource while mesh surfaces own it. The
	# script holds no RenderingServer resource past scene teardown.
	var material := load("res://scripts/life/sports/vertex_color.tres") as StandardMaterial3D
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out

static func instances(parent: Node3D, label: String, model: Mesh, poses: Array, layer: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = model
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func finish(parent: Node3D, model: Mesh, layer: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = model
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func sign_at(parent: Node3D, pos: Vector3, words: String, height: float, layer: int, yaw := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 3
	label.line_spacing = 0
	label.layers = layer
	label.double_sided = false
	label.position = pos
	label.rotation.y = yaw
	parent.add_child(label)
	return label
