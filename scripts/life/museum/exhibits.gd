extends RefCounted
## Original generic objects. All positions are relative to a case plinth, facing +Z.
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
const METAL := Color("#b9c4c7")
const DARK := Color("#222a2d")
const IVORY := Color("#f4e2c5")
const WOOD := Color("#ae7245")

static func instrument(g: Geometry, base: Vector3, color: Color) -> void:
	# The outline narrows at the waist. A contrasting edge binds the soundboard.
	var outline := PackedVector2Array([Vector2(-.16,0),Vector2(.18,0),Vector2(.33,.12),Vector2(.34,.30),
		Vector2(.21,.45),Vector2(.17,.54),Vector2(.23,.66),Vector2(.18,.79),Vector2(.07,.83),
		Vector2(-.09,.83),Vector2(-.24,.73),Vector2(-.24,.60),Vector2(-.18,.51),
		Vector2(-.22,.42),Vector2(-.34,.28),Vector2(-.33,.12)])
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0,indices.size(),3):
		var a := outline[indices[i]]
		var b := outline[indices[i+1]]
		var c := outline[indices[i+2]]
		g.face(base+Vector3(a.x,a.y,.1),base+Vector3(b.x,b.y,.1),base+Vector3(c.x,c.y,.1),base+Vector3(c.x,c.y,.1),color)
	for j in outline.size():
		var a := outline[j]
		var b := outline[(j+1)%outline.size()]
		g.face(base+Vector3(a.x,a.y,0),base+Vector3(b.x,b.y,0),base+Vector3(b.x,b.y,.1),base+Vector3(a.x,a.y,.1),WOOD)
	# Soundhole and rosette sit behind the strings on the soundboard.
	for band in 2:
		var r := .105 if band==0 else .085
		var center := base+Vector3(0,.51,.112+band*.006)
		for j in 16:
			var a := TAU*j/16
			var b := TAU*(j+1)/16
			g.face(center,center+Vector3(cos(a)*r,sin(a)*r,0),center+Vector3(cos(b)*r,sin(b)*r,0),center,IVORY if band==0 else DARK)
	g.block(base+Vector3(0,.96,.07),Vector3(.095,.98,.07),DARK)
	g.block(base+Vector3(.01,1.48,.07),Vector3(.14,.24,.075),WOOD)
	g.block(base+Vector3(0,.29,.112),Vector3(.20,.045,.025),DARK)
	for i in 9:
		g.block(base+Vector3(0,.72+i*.075,.112),Vector3(.093,.008,.012),IVORY)
	for i in 4:
		g.beam(base+Vector3(-.033+i*.021,.29,.135),base+Vector3(-.033+i*.021,1.49,.135),.006,METAL)
	for i in 3:
		g.block(base+Vector3(0,1.4+i*.072,.07),Vector3(.21,.022,.03),METAL)

static func drum(g: Geometry, p: Vector3, r: float, depth: float, shell: Color, upright := false) -> void:
	var rot := Basis(Vector3.RIGHT,PI/2) if upright else Basis.IDENTITY
	for i in 16:
		var a := TAU*i/16
		var b := TAU*(i+1)/16
		var q := Vector3(cos(a)*r,sin(a)*r,0)
		var t := Vector3(cos(b)*r,sin(b)*r,0)
		var front := Vector3(0,0,depth/2)
		g.face(p+rot*front,p+rot*(q+front),p+rot*(t+front),p+rot*front,IVORY)
		g.face(p+rot*(q-front),p+rot*(t-front),p+rot*(t+front),p+rot*(q+front),shell)
		g.beam(p+rot*(q+front),p+rot*(t+front),.022,METAL)
		if i%4==0:
			g.beam(p+rot*(q-front),p+rot*(q+front),.025,METAL)

static func display(g: Geometry, kind: String, p: Vector3, accent: Color) -> void:
	match kind:
		"strings":
			instrument(g,p+Vector3(-.65,0,0),accent)
			instrument(g,p+Vector3(.65,.1,-.06),IVORY)
		"drums":
			drum(g,p+Vector3(0,.43,.12),.43,.4,accent)
			drum(g,p+Vector3(-.46,.80,-.13),.24,.25,accent)
			drum(g,p+Vector3(.44,.85,-.16),.26,.26,accent)
			for x: float in [-.85,.87]:
				g.beam(p+Vector3(x,0,0),p+Vector3(x,1.16,0),.04,METAL)
				drum(g,p+Vector3(x,1.18,0),.31,.035,Color.GOLD,true)
		"costume":
			g.beam(p,p+Vector3.UP*1.63,.06,METAL)
			g.block(p+Vector3(0,1.24,0),Vector3(.53,.69,.22),accent)
			for side: float in [-1,1]:
				g.block(p+Vector3(.32*side,1.26,0),Vector3(.16,.62,.20),accent,false,Basis(Vector3.BACK,.27*side))
				g.beam(p+Vector3(side*.21,1.53,.13),p+Vector3(0,1.18,.13),.045,IVORY)
				g.block(p+Vector3(side*.13,.64,0),Vector3(.22,.58,.19),DARK)
		"radio","console":
			g.block(p+Vector3(0,.47,0),Vector3(1.84,.92,.48),WOOD if kind=="radio" else DARK)
			for i in 10:
				var x := -.74 + i*.164
				g.block(p+Vector3(x,.47,.25),Vector3(.038,.50,.035),METAL)
				if kind=="console":
					g.block(p+Vector3(x,.34+.23*sin(i),.28),Vector3(.10,.08,.045),accent)
			g.block(p+Vector3(0,.83,.25),Vector3(1.50,.095,.035),IVORY)
