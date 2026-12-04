extends MultiMeshInstance3D
## Copies of one mesh, filled in when the tile loads. Tiles are baked by a headless build whose renderer does not
## keep MultiMesh instance data, so the transforms are saved here (12 floats each, MultiMesh buffer layout) instead.

@export var mesh: Mesh
@export var buffer := PackedFloat32Array()


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = buffer.size() / 12
	mm.buffer = buffer
	multimesh = mm
