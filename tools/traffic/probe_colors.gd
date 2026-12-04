extends SceneTree
## Probe: the HealthLine mesh as a plain MeshInstance3D (left) and in a MultiMesh (right), to check vertex colours.
const Vehicles := preload("res://scripts/traffic/vehicles.gd")
var n := 0
func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/traffic/vehicle.gdshader")
	var root := Node3D.new()
	get_root().add_child(root)
	var sky = load("res://scripts/world/sky.gd").new()
	root.add_child(sky)
	sky.setup(false)
	var m := Vehicles.build("healthline", mat)
	var a := MeshInstance3D.new()
	a.mesh = m
	a.position = Vector3(-3, 0, 0)
	root.add_child(a)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(), Vector3(3, 0, 0)))
	mm.set_instance_custom_data(0, Color(1, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(14, 6, 22), Vector3(0, 1.5, 0))
	cam.current = true
func _process(_d: float) -> bool:
	n += 1
	if n == 30:
		get_root().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/traffic/probe_colors.png"))
		return true
	return false
