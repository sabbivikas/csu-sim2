extends Node3D
## Room geometry uses the storefront's local frame. The visitor side of each desk faces the door.
## Separate the furnished cell from the landmark's solid decorative facade and canopy.
const FLOOR := -8.0
var lamps: Array[MeshInstance3D] = []
var materials := {}
var open_light: OmniLight3D

func block(center: Vector3, size: Vector3, tone: String, solid := false) -> MeshInstance3D:
	if not materials.has(tone):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		materials[tone] = mat
	var box := BoxMesh.new()
	box.size = size
	box.material = materials[tone]
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.position = center
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	if solid:
		var body := StaticBody3D.new()
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hit.shape = shape
		body.add_child(hit)
		piece.add_child(body)
	return piece

func sign_at(p: Vector3, words: String, size: float, outward := false) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = 48
	label.pixel_size = size / 48.0
	label.position = p
	label.rotation.y = PI if outward else 0.0
	label.modulate = Color("fff2d8")
	label.outline_size = 6
	label.visibility_range_end = 36
	add_child(label)
	return label

func machine(x: float, z: float, level := 0.0) -> void:
	block(Vector3(x,level+0.76,z), Vector3(0.84,1.52,0.53),"414f56",true)
	block(Vector3(x,level+1.19,z-0.28), Vector3(0.55,0.37,0.04),"7ca5aa")
	block(Vector3(x,level+0.88,z-0.34), Vector3(0.62,0.08,0.22),"cad0c8")
	sign_at(Vector3(x,level+1.43,z-0.28),"ATM",0.08,true)

func build(row: Dictionary) -> void:
	# A recessed entrance, an unobstructed center aisle and a separate staff side.
	block(Vector3(0,0,8),Vector3(9.2,0.18,10),"a99278",true)
	block(Vector3(0,3.45,8),Vector3(9.2,0.14,10),"e7e1d1",true)
	for x in [-4.55,4.55]:
		block(Vector3(x,1.72,8),Vector3(0.14,3.44,10),"d4cabb",true)
	for z in [3.06,12.94]:
		block(Vector3(0,1.72,z),Vector3(9.2,3.44,0.12),"c3b6a1",true)
	block(Vector3(0,1.16,3.15),Vector3(1.65,2.2,0.10),"4c6468")
	sign_at(Vector3(0,2.48,3.2),"Street exit",0.17)
	block(Vector3(0,1.91,12.83),Vector3(6.9,0.9,0.08),"364e50")
	sign_at(Vector3(0,1.96,12.76),row.name,0.25,true)
	for x: float in [-3.98,3.98]:
		block(Vector3(x,0.42,11.9),Vector3(0.62,0.67,0.62),"aa745b",true)
		block(Vector3(x,1.06,11.9),Vector3(0.10,0.87,0.10),"665845")
		for j in 3:
			var leaf := block(Vector3(x,1.2+0.18*j,11.9),Vector3(0.22,0.2,0.62),"496e57")
			leaf.rotation.y = 2.1*j
	for x: float in [-3.35,3.35]:
		block(Vector3(x,1.8,12.78),Vector3(0.3,3.0,0.18),"8f715c")
	block(Vector3(0,0.63,12.79),Vector3(7.7,0.72,0.16),"956e50")
	var office: bool = row.kind == "office"
	var retail: bool = row.kind == "shop"
	var title := "Security · reception" if office else ("Checkout" if retail else "Teller services")
	block(Vector3(0,0.55,10),Vector3(5.1,0.94,0.86),"765540",true)
	block(Vector3(0,1.05,10),Vector3(5.3,0.10,1.02),"d8c5a4")
	sign_at(Vector3(0,0.72,9.55),title,0.15,true)
	for x: float in [-1.55,1.55]:
		block(Vector3(x,1.26,10.1),Vector3(0.47,0.32,0.08),"313b3d")
		block(Vector3(x,1.13,10.1),Vector3(0.12,0.15,0.14),"313b3d")
	for z: float in [5.7,7.4]:
		if retail:
			block(Vector3(-3.65,1.15,z),Vector3(1.0,2.1,0.75),"786149",true)
			for layer in 3:
				block(Vector3(-3.57,0.5+0.55*layer,z-0.36),Vector3(0.7,0.2,0.2),["748c80","9485a0","b27860"][layer])
		else:
			block(Vector3(-3.45,0.34,z),Vector3(0.78,0.49,0.77),"5a7773",true)
			block(Vector3(-3.81,0.71,z),Vector3(0.13,0.64,0.77),"47615f")
	for z: float in [5.5,8.5,11.4]:
		lamps.append(block(Vector3(0,3.35,z),Vector3(2.2,0.05,0.34),"fff4ce"))
	open_light = OmniLight3D.new()
	open_light.position = Vector3(0,2.8,8)
	open_light.omni_range = 14
	open_light.shadow_enabled = false
	add_child(open_light)
	if row.get("atm") == "lobby":
		machine(3.65,7.2)
	if row.get("atm") == "walk_up":
		machine(2.1,-0.8,-FLOOR)
	if office:
		lamps.append(block(Vector3(0,2.45-FLOOR,-0.35),Vector3(2.1,0.08,0.32),"fce1a3"))

func light(on: bool) -> void:
	open_light.light_energy = 1.25 if on else 0.16
	for lamp in lamps:
		lamp.visible = on
