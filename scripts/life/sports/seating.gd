extends Node3D
## Detailed chairs and spectators are pooled around the viewer. Each distant
## row is one illustrated strip in a single mesh for the entire building.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const DISTANCE := 30.0
const PITCH := 0.54
const WIDTH := 0.48
const PAN_HEIGHT := 0.46
const CELL := 12.0
var seat_color: Color
var shirt_colors: Array
var phone: bool
var cells := {}
var capacity := 0
var chairs: MultiMeshInstance3D
var fans: Array[MultiMeshInstance3D] = []
var _ribbons := Kit.new()
var _uv := PackedVector2Array()
var _material := ShaderMaterial.new()
var _eye := Vector3.INF
var _occupancy := -1

func setup(c: Color, mobile: bool) -> void:
	seat_color = c
	phone = mobile
	shirt_colors = [c,c.lightened(0.24),Color("#ddd1ac"),Color("#58677e")]

static func chair(k: Kit, at: Vector3, facing: Basis, c: Color, simple: bool) -> void:
	k.box(at+facing*Vector3(0,PAN_HEIGHT-0.045,0),Vector3(WIDTH,0.09,0.46),c,facing)
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	for xy in [Vector2(-0.215,0.44),Vector2(0.215,0.44),Vector2(0.24,0.77),Vector2(0.18,0.85),Vector2(-0.18,0.85),Vector2(-0.24,0.77)]:
		var vertex := at+facing*Vector3(xy.x,xy.y,0.15+(xy.y-0.44)*0.17)
		front.append(vertex)
		rear.append(vertex+facing.z*0.055)
	k.face(front,c.lightened(0.09))
	k.face(rear,c)
	for i in front.size():
		var j := (i+1)%front.size()
		k.face([front[i],rear[i],rear[j],front[j]],c.lightened(0.14))
	k.box(at+facing*Vector3(0,0.19,0.07),Vector3(0.13,0.38,0.18),Color("#49535a"),facing)
	if not simple:
		for side in [-1,1]:
			k.box(at+facing*Vector3(side*0.226,0.59,0.06),Vector3(0.028,0.045,0.30),Color("#3f4549"),facing)

func row(a: Vector3, b: Vector3, outward: Vector3) -> void:
	var span := a.distance_to(b)
	var count := floori(span/PITCH)
	if count<1: return
	var along := a.direction_to(b)
	var back := along.cross(Vector3.UP)
	if back.dot(outward)<0: back = -back
	var facing := Basis(Vector3.UP,atan2(back.x,back.z))
	var start := a+along*((span-count*PITCH)*0.5)
	var end := start+along*count*PITCH
	var seed_index := capacity
	_ribbons.face([start,end,end+Vector3.UP*1.43,start+Vector3.UP*1.43],Color.WHITE)
	_uv.append_array([Vector2(seed_index,0),Vector2(seed_index+count,0),Vector2(seed_index+count,1),Vector2(seed_index,1)])
	for i in count:
		var pos := start+along*((i+0.5)*PITCH)
		add_chair(pos,facing,capacity)
		capacity += 1

# A reserved ticket-platform chair has no spectator assigned.
func add_chair(pos: Vector3, facing: Basis, index := -1) -> void:
	var key := Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))
	if not cells.has(key): cells[key] = []
	cells[key].append([Transform3D(facing,pos),index])

func finish(layer: int) -> void:
	var k := Kit.new()
	chair(k,Vector3.ZERO,Basis.IDENTITY,seat_color,phone)
	chairs = Kit.instances(self,"NearbyChairs",k.mesh(),[],layer)
	for i in 4:
		k = Kit.new()
		k.box(Vector3(0,0.83,-0.02),Vector3(0.40,0.55,0.28),shirt_colors[i])
		k.box(Vector3(0,1.24,-0.04),Vector3(0.23,0.28,0.23),Color(["#b57c5d","#d0a083","#80553f","#dcb391"][i]))
		k.box(Vector3(0,0.51,-0.12),Vector3(0.37,0.14,0.38),Color("#38434e"))
		if not phone:
			for side in [-1,1]:
				k.box(Vector3(side*0.115,0.24,-0.25),Vector3(0.13,0.45,0.15),Color("#38434e"))
		fans.append(Kit.instances(self,"NearbyFans%d"%i,k.mesh(),[],layer))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _ribbons.vertices
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _ribbons.indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_material.shader = preload("res://scripts/life/sports/distant_rows.gdshader")
	_material.set_shader_parameter("seat",seat_color)
	_material.set_shader_parameter("phone",phone)
	_material.set_shader_parameter("detail_distance",DISTANCE)
	mesh.surface_set_material(0,_material)
	Kit.finish(self,mesh,layer).name = "DistantRows"
	_ribbons = null
	_uv.clear()

func update_view(eye: Vector3, occupancy: int) -> void:
	if _occupancy==occupancy and eye.is_equal_approx(_eye): return
	_eye = eye
	_occupancy = occupancy
	_material.set_shader_parameter("occupancy",occupancy)
	var seated := []
	var groups := [[],[],[],[]]
	for x in range(floori((eye.x-DISTANCE)/CELL),floori((eye.x+DISTANCE)/CELL)+1):
		for z in range(floori((eye.z-DISTANCE)/CELL),floori((eye.z+DISTANCE)/CELL)+1):
			for record in cells.get(Vector2i(x,z),[]):
				var pose: Transform3D = record[0]
				if pose.origin.distance_squared_to(eye)>DISTANCE*DISTANCE: continue
				seated.append(pose)
				var index: int = record[1]
				if index>=0 and (not phone or index%3!=0) and (index*37+13)%50 < occupancy*4:
					groups[(index*7+index/9)%4].append(pose)
	_set_poses(chairs.multimesh,seated)
	for i in 4:
		_set_poses(fans[i].multimesh,groups[i])

func _set_poses(mm: MultiMesh, poses: Array) -> void:
	if poses.size()>mm.instance_count:
		mm.instance_count = ceili(poses.size()/128.0)*128
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
	mm.visible_instance_count = poses.size()
