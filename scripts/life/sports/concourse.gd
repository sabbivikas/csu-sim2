extends RefCounted
## Concourse coordinates use the public floor as y=0 and the service wall at
## z=8.5. The shared gate, toilet and cash-register routes run through z<=2.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const People := preload("res://scripts/people/crowd_mm.gd")
const Props := preload("res://scripts/food/props.gd")
const FLOORS := {"browns":Color("#525861"),"guardians":Color("#b1a590"),"rocket":Color("#d8d0bf")}
const CEILINGS := {"browns":Color("#7b8081"),"guardians":Color("#ddd7be"),"rocket":Color("#394352")}
const IRON := Color("#373e47")
const CREAM := Color("#fcf0d6")
const ALLOY := Color("#879398")
const OAK := Color("#bb8a58")
const ORANGE := Color("#db5b23")
const GREEN := Color("#345c53")
const WINE := Color("#8b334c")
var root: Node3D
var k: Kit
var origin: Vector3
var people: People

func dress(parent: Node3D, kit: Kit, venue: String, z: float) -> void:
	root = parent
	k = kit
	origin = Vector3(0,8,z)
	people = People.new()
	people.name = "ConcoursePeople"
	people.indoor = true
	people.variety = false
	people.view_distance = 34
	people.shadow_distance = 10
	people.pose_interval = 0.12 if root.seating.phone else 0.065
	people.top_level = true
	people.child_entered_tree.connect(_interior_layer.bind(root.LAYER))
	root.add_child(people)
	people.global_transform = Transform3D.IDENTITY
	_person("Cashier",Vector3(-6.0,0,4.58),0.08,0xf2efe7,"talk")
	_person("Cook",Vector3(-10.35,0,4.95),-0.36,0x70757d,"carry_tray")
	_person("Ordering",Vector3(-9.1,0,2.59),PI-0.28,0x4a6a8f,"queue_idle",false)
	_person("Waiting",Vector3(-10.4,0,1.83),PI-0.46,0xb08a5e,"idle",false)
	var poses := []
	for x in [-11.3,-10.6,-9.9]:
		poses.append(Transform3D(Basis.IDENTITY,origin+Vector3(x,1.213,3.75)))
	Kit.instances(root,"FoodTrays",Props.mesh("tray_burger"),poses,root.LAYER)
	match venue:
		"browns": _football()
		"guardians": _baseball()
		"rocket": _arena()
	_bin(Vector3(-13.55,0,4.6))
	_bin(Vector3(11.25,0,4.6))

static func _interior_layer(child: Node, layer: int) -> void:
	if child is VisualInstance3D: child.layers = layer

func box(p: Vector3, size: Vector3, c: Color) -> void:
	k.box(origin+p,size,c)

func solid(p: Vector3, size: Vector3, c: Color) -> void:
	root._block(origin+p,size,c)

func beam(a: Vector3,b: Vector3,w: float,h: float,c: Color) -> void:
	k.beam(origin+a,origin+b,w,h,c)

# The centre argument denotes the actual panel, so the lettering always sits
# 8 mm in front of the finished face, including when the panel is rotated.
func panel(p: Vector3, size: Vector3, c: Color, words: String, height: float, yaw := PI) -> void:
	var facing := Basis(Vector3.UP,yaw)
	k.box(origin+p,size,c,facing)
	Kit.sign_at(root,origin+p+facing.z*(size.z*0.5+0.008),words,height,root.LAYER,yaw)

func _bin(at: Vector3) -> void:
	solid(at+Vector3.UP*0.47,Vector3(0.62,0.94,0.56),IRON)
	box(at+Vector3.UP*0.95,Vector3(0.66,0.07,0.61),ALLOY)
	box(at+Vector3.UP*0.99,Vector3(0.39,0.02,0.30),IRON)

func _person(role: String, p: Vector3, yaw: float, shirt: int, pose: String, staff := true) -> void:
	var look := People.Look.defaults()
	look.top = "shirt" if staff else "jacket"
	look.lanyard = "yes" if staff else "no"
	look.hat = "cap" if role in ["Cook","Ordering"] else "none"
	look.hair = "bun" if role in ["Cashier","Waiting"] else "short"
	look.body = "f" if role in ["Cashier","Waiting"] else "m"
	look.skin = People.Look.OPTIONS.skin[role.hash()%People.Look.OPTIONS.skin.size()]
	look.topColor = shirt
	var xf := root.global_transform*Transform3D(Basis(Vector3.UP,yaw),origin+p)
	people.add(look,xf,pose,0.0)

func _pendant(p: Vector3) -> void:
	box(p+Vector3.UP*0.43,Vector3(0.035,0.86,0.035),IRON)
	var points := PackedVector3Array()
	for i in 10:
		var a := i*TAU/10
		var b := (i+1)*TAU/10
		var edge := Vector3(cos(a),0,sin(a))
		var next := Vector3(cos(b),0,sin(b))
		var low := origin+p-Vector3.UP*0.23
		k.face([low+edge*0.25,low+next*0.25,origin+p+next*0.085,origin+p+edge*0.085],CREAM)
		points.append(low+edge*0.25)
	k.face(points,Color.WHITE)


func _football() -> void:
	# Broad orange valance, cream pier faces with oversized section numerals,
	# counter pendants and dark patterned floor like the lakefront food hall.
	for z in [-1.45,0.1,1.65]:
		box(Vector3(-6,4.72,z),Vector3(31.5,0.30,0.33),Color("#8f9495"))
	for x in range(-18,12,5):
		box(Vector3(x,4.51,0.10),Vector3(1.76,0.10,0.63),IRON)
		for j in 7:
			box(Vector3(x-0.72+j*0.24,4.45,0.10),Vector3(0.05,0.05,0.53),ALLOY)
	for x in [-13.1,-2.9]:
		solid(Vector3(x,2.35,4.25),Vector3(0.82,4.70,1.37),CREAM)
		panel(Vector3(x,2.14,3.54),Vector3(0.70,1.48,0.07),ORANGE,"3\n0\n4",0.36)
	box(Vector3(-8,3.52,4.68),Vector3(10.8,0.76,2.6),ORANGE)
	panel(Vector3(-8,3.48,3.34),Vector3(5.9,0.62,0.12),IRON,"LAKEFRONT GRILL",0.37)
	for x in range(-12,-3):
		_pendant(Vector3(x,2.90,3.37))
	for x in range(-21,12,2):
		box(Vector3(x,0.012,0.85),Vector3(1.33,0.014,0.06),ORANGE.darkened(0.17))
		box(Vector3(x+0.65,0.012,1.14),Vector3(0.04,0.014,0.58),ALLOY)
	for z in [-5.0,-1.0,3.0,7.0]:
		box(Vector3(-22.19,2.12,z),Vector3(0.16,4.23,3.90),Color("#dad5c7"))
		box(Vector3(-22.07,0.43,z),Vector3(0.12,0.86,3.9),Color("#594136"))
	# Original two-tone skyline relief along the west end. Its plinth, stepped
	# towers and bridge deck are fixed to the wall behind the information host.
	for i in 26:
		var h := 0.4+posmod(i*37,17)*0.085
		var z := -7.4+i*0.59
		box(Vector3(-22.04,0.83+h*0.5,z),Vector3(0.10,h,0.55),Color("#a09c91"))
		if i%4==0:
			box(Vector3(-21.97,1.02+h*0.5,z+0.16),Vector3(0.08,h+0.38,0.21),Color("#685e57"))
	beam(Vector3(-21.96,1.04,-6.3),Vector3(-21.96,1.04,6.3),0.14,0.16,ORANGE)
	for z in [-5.1,0.0,5.1]:
		beam(Vector3(-21.91,1.07,z-1.5),Vector3(-21.91,2.06,z),0.09,0.09,ORANGE)
		beam(Vector3(-21.91,2.06,z),Vector3(-21.91,1.07,z+1.5),0.09,0.09,ORANGE)
	# Equipment lockers and a grounded sideline-style bench.
	for i in 5:
		var x := 3.0+i*0.83
		box(Vector3(x,1.24,8.11),Vector3(0.79,2.48,0.69),Color("#774733"))
		for j in 3:
			box(Vector3(x,2.13-j*0.11,7.752),Vector3(0.51,0.04,0.025),IRON)
		box(Vector3(x+0.24,1.14,7.72),Vector3(0.045,0.23,0.07),ALLOY)
	_table(Vector3(4.6,0,6.0),3.5,0.47,0.46,ORANGE)
	_person("GuestServices",Vector3(-16.6,0,1.8),-0.80,0xd7a739,"talk")

func _baseball() -> void:
	# Open market structure with high white lattice beams, a service island
	# and a field-facing standing ledge in the end bay.
	for x in range(-21,12,2):
		box(Vector3(x,4.75,1.98),Vector3(0.10,0.18,8.12),CREAM)
	for x in [-17.7,-3.5,9.4]:
		solid(Vector3(x,2.45,5.7),Vector3(0.42,4.90,0.42),CREAM)
		beam(Vector3(x,3.35,5.7),Vector3(x-1.85,4.78,5.7),0.17,0.17,CREAM)
		beam(Vector3(x,3.35,5.7),Vector3(x+1.85,4.78,5.7),0.17,0.17,CREAM)
	for z in [3.2,6.5]:
		box(Vector3(-5,4.70,z),Vector3(31,0.15,0.17),CREAM)
		box(Vector3(-5,3.92,z),Vector3(31,0.11,0.13),CREAM)
		for x in range(-20,10):
			beam(Vector3(x,3.92 if x%2==0 else 4.70,z),Vector3(x+1,4.70 if x%2==0 else 3.92,z),0.09,0.09,CREAM)
	for x in [-11.5,-5.0]:
		box(Vector3(x,3.46,3.2),Vector3(0.045,0.95,0.045),IRON)
	panel(Vector3(-8.25,3.00,3.2),Vector3(7.15,0.65,0.15),GREEN,"RIGHT FIELD MARKET",0.36)
	for i in 15:
		box(Vector3(-12.16+i*0.59,0.56,3.19),Vector3(0.56,0.93,0.09),OAK.darkened(0.07*(i%3)))
	for x in [-17.2,-15.8,-2.8,-1.4]:
		var top := Vector3(x,3.93,3.2)
		k.face([origin+top,origin+top+Vector3(0.82,0,0),origin+top+Vector3(0.41,-0.73,0)],GREEN)
	for z in range(-6,8,3):
		solid(Vector3(-21.87,2.38,z),Vector3(0.19,4.76,0.19),CREAM)
	box(Vector3(-21.85,1.16,0.4),Vector3(0.69,0.11,15.9),OAK)
	for x in [3.0,6.1,9.2]:
		_table(Vector3(x,0,4.60),2.8,1.08,0.52,OAK)
	for x in [-18.4,-16.6,-14.8]:
		solid(Vector3(x,0.51,3.0),Vector3(0.09,1.02,0.09),IRON)
		box(Vector3(x,0.06,3.0),Vector3(0.42,0.12,0.42),IRON)
	box(Vector3(-16.6,0.93,3.0),Vector3(3.6,0.10,0.035),GREEN)
	_person("MarketSteward",Vector3(-15.35,0,4.25),-0.27,0x006747,"talk")

func _table(at: Vector3, width: float, height: float, depth: float, c: Color) -> void:
	solid(at+Vector3.UP*height,Vector3(width,0.11,depth),c)
	for side in [-1,1]:
		box(at+Vector3(side*width*0.38,height*0.5,0),Vector3(0.095,height,depth*0.70),IRON)

func _arena() -> void:
	# Faceted luminous ribs wrap the service bay. The perimeter glazing has
	# pale mullions; dark plinths carry the light bands to the terrazzo edge.
	# Wrap an occupied lounge bay with the faceted shape of the entry portal.
	for z in [-1.62,-1.04,0.64]:
		box(Vector3(-4,4.78,z),Vector3(35.0,0.16,0.23),IRON)
		box(Vector3(-4,4.69,z),Vector3(34.8,0.035,0.09),Color("#f5d6cb"))
	# Backlit, gridded glass beyond the portal and tables.
	for i in 12:
		var z := -7.1+i*1.32
		box(Vector3(-22.18,2.30,z),Vector3(0.12,4.54,1.30),Color(["#71959f","#a8c5cb","#87aeb7"][i%3]))
		box(Vector3(-22.05,2.30,z-0.64),Vector3(0.13,4.58,0.05),ALLOY)
	for h in [1.22,2.54,3.86]:
		box(Vector3(-22.02,h,0.15),Vector3(0.12,0.065,15.88),CREAM)
	for i in 8:
		var x := -21.75+i*1.05
		var tint := WINE.lightened([0.06,0.13,0.24,0.10][i%4])
		for side in [-1,1]:
			var z: float = 2.15+side*2.75
			box(Vector3(x,1.64,z),Vector3(1.025,3.28,0.12),tint)
			beam(Vector3(x,3.22,z),Vector3(x,4.27,z-side*0.90),1.025,0.14,tint)
			box(Vector3(x,0.46,z-side*0.11),Vector3(1.05,0.55,0.16),IRON)
			box(Vector3(x,2.85,z-side*0.08),Vector3(1.05,0.075,0.06),Color("#f6cfda"))
			if i%2==0:
				box(Vector3(x,1.79,z-side*0.09),Vector3(0.08,2.86,0.06),Color("#ec99ba"))
				beam(Vector3(x,3.20,z-side*0.09),Vector3(x,4.19,z-side*0.97),0.08,0.04,Color("#f4b8d0"))
		box(Vector3(x,4.27,2.15),Vector3(1.025,0.14,3.7),tint)
	for z in [0.02,4.30]:
		solid(Vector3(-18.15,1.59,z+(-0.42 if z<1 else 0.42)),Vector3(8.3,3.18,0.16),WINE)
	_table(Vector3(-18.5,0,3.73),3.2,0.46,0.52,OAK)
	for i in 6:
		var x := -13.25+2.1*i
		box(Vector3(x,3.88,8.26),Vector3(2.03,1.89,0.10),WINE.lightened(0.035*(i%3)))
		beam(Vector3(x,4.71,7.95),Vector3(x,4.93,5.1),0.15,0.10,CREAM)
	for side in [-1,1]:
		var x: float = -8.0+side*5.4
		solid(Vector3(x,1.5,4.3),Vector3(0.48,3.0,1.8),WINE)
		beam(Vector3(x,2.85,3.53),Vector3(x-side*0.84,3.85,3.53),0.34,0.28,Color("#dc7892"))
		beam(Vector3(x-side*0.84,3.85,3.53),Vector3(-8.0,3.85,3.53),0.34,0.28,WINE)
		box(Vector3(x,1.65,3.36),Vector3(0.095,2.68,0.06),CREAM)
	panel(Vector3(-8,3.83,3.31),Vector3(6.28,0.57,0.20),IRON,"STREET LEVEL KITCHEN",0.32)
	for i in 6:
		var x := 2.32+i*1.54
		box(Vector3(x,2.32,8.36),Vector3(1.50,4.48,0.10),Color(["#85aab3","#abc3c7","#91b3bf"][i%3]))
		box(Vector3(x-0.76,2.32,8.26),Vector3(0.09,4.55,0.12),ALLOY)
	box(Vector3(6.17,2.70,8.24),Vector3(9.24,0.08,0.12),ALLOY)
	for x in [3.5,7.6]:
		_table(Vector3(x,0,5.1),3.15,0.82,0.94,OAK)
		_table(Vector3(x,0,6.02),2.72,0.45,0.41,WINE)
	for z in [1.2,1.48]:
		box(Vector3(-5,0.018,z),Vector3(32,0.018,0.08),WINE)
	_person("ArenaHost",Vector3(-14.0,0,1.0),-0.82,0x6b1f2e,"talk")
