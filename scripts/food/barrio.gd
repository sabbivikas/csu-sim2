extends RefCounted
## Historical Berkman Hall counter. Floor is documented; suite coordinates are reconstructed.
const Props = preload("res://scripts/food/props.gd")
const Hours = preload("res://scripts/features/hours.gd")
const VENUE := "Barrio"
const HOURS_KEY := "barrio"
const WALL := Vector3(33.31,0.012,-82.55)
const ANCHOR := [Vector3(34.56,1.055,-82.55),Vector3.RIGHT,"in_BH",false]

## The offline domain also runs without a scene tree. Resolve the same schedule as the UI.
static func open_at(at_unix: int) -> bool:
	var hours := Hours.new()
	hours.load_data()
	var serving := hours.has(HOURS_KEY) and hours.is_open(HOURS_KEY,at_unix)
	hours.free()
	return serving

static func install(floor_node: Node3D) -> void:
	if floor_node.has_node("HistoricalBarrio"): return
	var counter := StaticBody3D.new()
	counter.name = "HistoricalBarrio"
	floor_node.add_child(counter)
	counter.global_position = WALL
	counter.rotation.y = PI/2.0
	var b := Props.Builder.new()
	b.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(b,Vector3(0,0,0.06),Vector3(3.6,2.75,0.10),0xe1d8c1)
	_box(b,Vector3(0,0,1.15),Vector3(3.50,0.98,0.62),0x42464a)
	_box(b,Vector3(0,0.98,1.15),Vector3(3.57,0.055,0.68),0xa8acad)
	_box(b,Vector3(0,2.49,0.23),Vector3(3.65,0.20,0.41),0x34383c)
	for i in 29:
		var tint := 0xadaeac if i%3 else 0x797d7b
		b.strip(Vector3((i-14)*0.122,2.51+(i%3)*0.028,0.438),Vector2(0.033,0.003),0.084,0,tint)
	for i in 2:
		_box(b,Vector3(-1.2+i*0.54,1.77,0.14),Vector3(0.49,0.34,0.038),0x303437)
		_box(b,Vector3(-1.2+i*0.54,1.80,0.165),Vector3(0.43,0.28,0.016),0x636b70)
	# Two uprights and the steel header outline the service window.
	for x in [-1.48,1.48]:
		_box(b,Vector3(x,1.035,0.93),Vector3(0.034,0.46,0.034),0x9b9f9e)
	_box(b,Vector3(0,1.49,0.93),Vector3(3.0,0.038,0.04),0x929797)
	for x in [-1.3,1.3]:
		var at := Vector3(x,0,1.95)
		b.shell(at,b.circle(10,0.12),[[1,0,0x363638],[0.94,0.025,0x333336],
			[0.15,0.04,0x484849],[0.15,0.80,0x363638],[0.25,0.82,0x414143]],0x484849)
	_box(b,Vector3(0,0.76,1.95),Vector3(2.60,0.035,0.007),0x27282a)
	b.surface.index()
	b.surface.set_material(Props.MATERIAL)
	var fixture := MeshInstance3D.new()
	fixture.mesh=b.surface.commit()
	counter.add_child(fixture)
	_collision(counter,Vector3(0,0.52,1.15),Vector3(3.56,1.04,0.68))
	_collision(counter,Vector3(0,0.40,1.95),Vector3(2.64,0.8,0.07))
	_sign(counter,"barrio",Vector3(0.65,2.03,0.13),0.0065,Color("#272522"))
	_sign(counter,"Historical counter  ·  Opened 2023\nNo current service listed",Vector3(0.65,1.69,0.13),0.0016,Color("#36322c"))

static func _box(b, base: Vector3, size: Vector3, tint: int) -> void:
	b.strip(base,Vector2(size.x,size.z)*0.5,size.y,0,tint)

static func _collision(parent: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=size
	collision.shape=box
	collision.position=at
	parent.add_child(collision)

static func _sign(parent: Node3D, words: String, at: Vector3, scale_m: float, color: Color) -> void:
	var sign := Label3D.new()
	sign.text=words
	sign.font_size=64
	sign.outline_size=0
	sign.pixel_size=scale_m
	sign.modulate=color
	sign.position=at
	parent.add_child(sign)

