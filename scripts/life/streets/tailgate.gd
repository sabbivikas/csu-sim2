extends MeshInstance3D
## Three folding canopies, tables, coolers and camp chairs in one surface.
## No marks, lettering, uniforms or recorded audio.
const PITCHES := [Vector2(-7, 4), Vector2(0, 0), Vector2(7, -5)]

func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := Color("#828986")
	for i in PITCHES.size():
		var offset: Vector2 = PITCHES[i]
		var p := Vector3(offset.x, 0, offset.y)
		var fabric: Color = [Color("#c55b2f"), Color("#715440"), Color("#dfba83")][i]
		for x in [-1.4, 1.4]:
			for z in [-1.4, 1.4]:
				_box(surface, p + Vector3(x, 1.02, z), Vector3(0.055, 2.04, 0.055), steel)
		var corners := [Vector3(-1.53,2,-1.53), Vector3(1.53,2,-1.53), Vector3(1.53,2,1.53), Vector3(-1.53,2,1.53)]
		for j in 4:
			_tri(surface, p + corners[j], p + corners[(j + 1) % 4], p + Vector3(0,2.6,0), fabric)
		_box(surface, p + Vector3(0,0.82,-0.4), Vector3(1.8,0.09,0.75), Color("#d4c8b6"))
		for x in [-0.71, 0.71]:
			_box(surface, p + Vector3(x,0.39,-0.4), Vector3(0.07,0.78,0.58), steel)
		_box(surface, p + Vector3(1.4,0.19,0.55), Vector3(0.54,0.38,0.36), Color("#375869"))
		_box(surface, p + Vector3(1.4,0.41,0.55), Vector3(0.57,0.06,0.39), Color("#e7e4ce"))
		for x in [-1.1, 0.9]:
			_box(surface,p + Vector3(x,0.36,1.2),Vector3(0.46,0.08,0.45),fabric)
			_box(surface,p + Vector3(x,0.61,1.4),Vector3(0.46,0.46,0.06),fabric)
			for side in [-0.17,0.17]:
				_box(surface,p + Vector3(x+side,0.16,1.2),Vector3(0.04,0.32,0.34),steel)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	surface.generate_normals()
	mesh = surface.commit()

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color.srgb_to_linear())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	for axis in 3:
		var a := (axis + 1) % 3
		var b := (axis + 2) % 3
		for sign_value: int in [-1,1]:
			var face := center
			face[axis] += sign_value * h[axis]
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[a] = h[a] * sign_value
			v[b] = h[b]
			_tri(st, face-u-v, face-u+v, face+u+v, color)
			_tri(st, face-u-v, face+u+v, face+u-v, color)
