extends RefCounted
## One opaque surface and one glass surface per room. Colliders are separate from the exhibit details.
var opaque := SurfaceTool.new()
var glass := SurfaceTool.new()
var body := StaticBody3D.new()
var has_glass := false
var host: Node3D

func _init(parent: Node3D) -> void:
	host = parent
	body.collision_layer = 1
	host.add_child(body)
	opaque.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)

func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, glazed := false) -> void:
	has_glass = has_glass or glazed
	var normal := (b - a).cross(c - a).normalized()
	var shade := 0.83 + 0.17 * normal.dot(Vector3(-0.3,0.8,0.5).normalized())
	var color := Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a)
	var surface := glass if glazed else opaque
	for point: Vector3 in [a,b,c,a,c,d]:
		surface.set_color(color)
		surface.set_normal(normal)
		surface.add_vertex(point)

func block(center: Vector3, size: Vector3, tint: Color, solid := false, rot := Basis.IDENTITY) -> void:
	var corners: Array[Vector3] = []
	for s in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),
			Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
		corners.append(center + rot * (s * size * 0.5))
	for side in [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[3,7,6,2],[0,1,5,4]]:
		face(corners[side[0]],corners[side[1]],corners[side[2]],corners[side[3]],tint)
	if solid:
		collider(center, size, rot)

func collider(center: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(rot, center)
	body.add_child(shape)

func beam(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var axis := (b-a).normalized()
	var ref := Vector3.RIGHT if absf(axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var right := axis.cross(ref).normalized()
	block((a+b)*0.5,Vector3(width,a.distance_to(b),width),tint,false,Basis(right,axis,right.cross(axis)))

func label(words: String, point: Vector3, height: float, ink := Color.WHITE, yaw := 0.0) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.font_size = 64
	sign.pixel_size = height / 64.0
	sign.modulate = ink
	sign.outline_size = 0
	sign.position = point
	sign.rotation.y = yaw
	sign.double_sided = false
	host.add_child(sign)

func finish() -> void:
	for surface in [opaque,glass]:
		if surface == glass and not has_glass:
			continue
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.disable_fog = true
		if surface == glass:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		surface.set_material(material)
		var part := MeshInstance3D.new()
		part.mesh = surface.commit()
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(part)
