extends RefCounted
const Catalog = preload("res://scripts/food/catalog.gd")
const Props = preload("res://scripts/food/props.gd")

static func block(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)

static func make(parent: Node3D, venue: String, anchor: Array) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = anchor[0]
	root.global_basis = Basis.looking_at(-Vector3(anchor[1]),Vector3.UP)
	if anchor[3]:
		block(root,Vector3(1.65,0.92,0.55),Vector3(0,-0.46,0),Color("#675449"))
	var items := Catalog.items(venue)
	var lines := PackedStringArray()
	for i in mini(3,items.size()):
		var row: Array = items[i]
		var food := MeshInstance3D.new()
		food.mesh = Props.mesh(row[2])
		food.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		food.position = Vector3((i-1)*0.42,0.004,0.06)
		root.add_child(food)
		lines.append("%s   %s%s" % [row[0], "~" if row[3] else "", Catalog.dollars(row[1])])
	if not lines.is_empty():
		block(root,Vector3(1.65,0.44,0.035),Vector3(0,0.22,-0.21),Color("#203531"))
		var board := Label3D.new()
		board.text = "\n".join(lines)
		board.font_size = 32
		board.pixel_size = minf(0.0028,1.56/(19*float(maxi(1,board.text.split("\n")[0].length()))))
		board.position = Vector3(0,0.22,-0.188)
		board.outline_size = 0
		root.add_child(board)
	return root
