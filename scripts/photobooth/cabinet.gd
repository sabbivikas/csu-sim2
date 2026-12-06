extends Node3D
## One shared mesh for the cabinetry, curtain folds, screen, and print mechanism.
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
const INK := Color("#29223c")
const CHROME := Color("#b8c7e4")
const PINK := Color("#f957a5")
const MILK := Color("#fff0de")
static var shell: Mesh
var paper: MeshInstance3D

func _ready() -> void:
	var g := Geometry.new(self)
	if shell == null:
		g.block(Vector3(0,.06,0), Vector3(2.6,.12,1.75), INK)
		g.block(Vector3(0,1.34,-.83), Vector3(2.6,2.62,.1), CHROME)
		g.block(Vector3(-1.24,1.34,0), Vector3(.12,2.62,1.69), INK)
		g.block(Vector3(1.22,1.34,0), Vector3(.16,2.62,1.69), CHROME)
		g.block(Vector3(0,2.65,0), Vector3(2.69,.14,1.86), CHROME)
		g.block(Vector3(0,2.48,.84), Vector3(2.59,.33,.11), INK)
		g.block(Vector3(0,2.31,.905), Vector3(2.59,.035,.02), PINK)
		g.block(Vector3(.88,1.13,.79), Vector3(.72,2.26,.20), CHROME)
		g.block(Vector3(.88,1.54,.90), Vector3(.55,.82,.035), INK)
		for i in 4:
			g.block(Vector3(.88,1.78-.16*i,.925),Vector3(.35,.11,.02),[PINK,MILK,Color("#a9f1df"),CHROME][i])
		g.block(Vector3(.88,.99,.908), Vector3(.55,.11,.055), INK)
		g.block(Vector3(.88,.90,.945), Vector3(.56,.045,.10), MILK)
		g.block(Vector3(.03,1.56,-.739), Vector3(.66,.52,.1), INK)
		g.block(Vector3(.03,1.56,-.674), Vector3(.54,.38,.04), Color("#8fe7dc"))
		for i in 16:
			var u := i/16.0
			var v := (i+1)/16.0
			var z1 := .81 if i%2==0 else .72
			var z2 := .72 if i%2==0 else .81
			var shade := Color("#dc4e91") if i%2 else Color("#f46ca8")
			var tie_a := Vector3(-1.19+u*.36,1.19,z1)
			var tie_b := Vector3(-1.19+v*.36,1.19,z2)
			g.face(Vector3(-1.19+u*.93,2.29,z1),Vector3(-1.19+v*.93,2.29,z2),tie_b,tie_a,shade)
			g.face(tie_a,tie_b,Vector3(-1.19+v*.80,.23+.04*cos(i+1),z2),Vector3(-1.19+u*.80,.23+.04*cos(i),z1),shade)
		g.block(Vector3(-1.02,1.19,.81), Vector3(.38,.07,.06), Color("#ffc0cb"))
		g.finish()
		shell = (get_child(-1) as MeshInstance3D).mesh
	else:
		var surface := MeshInstance3D.new()
		surface.mesh = shell
		add_child(surface)
	g.collider(Vector3(0,1.3,-.84),Vector3(2.6,2.6,.12))
	g.collider(Vector3(-1.24,1.3,0),Vector3(.12,2.6,1.65))
	g.collider(Vector3(1.22,1.3,0),Vector3(.16,2.6,1.65))
	g.collider(Vector3(.88,1.13,.79),Vector3(.72,2.26,.2))
	g.label("✦  PHOTO BOOTH  ✦",Vector3(0,2.49,.914),.18,MILK)
	g.label("PRINTS",Vector3(.88,1.13,.916),.078,INK)
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 90.0
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func print_strip(texture: Texture2D) -> void:
	if is_instance_valid(paper): paper.free()
	paper = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	var width := .24 if texture.get_height()>texture.get_width() else .36
	sheet.size = Vector2(width,width*texture.get_height()/texture.get_width())
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/photobooth/paper.gdshader")
	mat.set_shader_parameter("print_image",texture)
	mat.set_shader_parameter("height",sheet.size.y)
	paper.mesh = sheet
	paper.material_override = mat
	add_child(paper)
	paper.position = Vector3(.88,.99-sheet.size.y*.5,1.007)
	var tween := paper.create_tween()
	tween.tween_method(func(feed: float): mat.set_shader_parameter("feed",feed),0.0,1.0,1.45)
	tween.tween_interval(2)
	tween.tween_callback(paper.queue_free)
