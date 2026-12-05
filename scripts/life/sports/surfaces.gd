extends RefCounted
## Approximate unbranded surfaces in metres. The baseball plate and football
## long axis follow the OSM landmarks baked by the downtown map.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const WHITE := Color("#faf4de")
const TURF := Color("#55864b")
const RED := Color("#af3c45")
const BLUE := Color("#336198")

static func draw(k: Kit, sport: String) -> void:
	match sport:
		"browns": _football(k)
		"guardians": _baseball(k)
		"monsters": _ice(k)
		"cavaliers": _court(k)

static func _football(k: Kit) -> void:
	k.box(Vector3(0,-0.16,0), Vector3(120,0.3,61), Color("#41693e"))
	for i in 12:
		var c := Color("#694634") if i in [0,11] else (TURF if i%2 == 0 else Color("#639450"))
		k.box(Vector3((i-5.5)*9.144,0,0),Vector3(9.144,0.08,48.76),c)
	for i in range(-50,51):
		var x := i * 0.9144
		if i%5 == 0:
			k.box(Vector3(x,0.055,0),Vector3(0.13,0.02,48.76),WHITE)
		else:
			for z in [-23.9,-2.85,2.85,23.9]:
				k.box(Vector3(x,0.055,z),Vector3(0.10,0.02,0.53),WHITE)
	for side in [-1,1]:
		k.box(Vector3(0,0.04,side*24.6),Vector3(110,0.06,0.48),WHITE)
		var x: float = side * 55.5
		var gold := Color("#f4c64d")
		k.beam(Vector3(x,0,0),Vector3(x,3.05,0),0.20,0.20,gold)
		k.box(Vector3(x,3.05,0),Vector3(0.16,0.16,5.64),gold)
		for z in [-2.82,2.82]:
			k.box(Vector3(x,6.9,z),Vector3(0.14,7.7,0.14),gold)

static func _baseball(k: Kit) -> void:
	var clay := Color("#c18c65")
	k.box(Vector3(0,-0.15,0),Vector3(149,0.24,117),TURF)
	for i in 11:
		k.box(Vector3(0,-0.025,-50+i*9.5),Vector3(147,0.02,4.7),Color("#619252"))
	var home := Vector3(0,0.03,48)
	k.disc(home + Vector3(0,0,-24),30,30,clay)
	k.box(Vector3(0,0.055,28.6),Vector3(21,0.025,21),TURF,Basis(Vector3.UP, PI/4))
	k.disc(Vector3(0,0.085,29.6),2.8,2.8,clay)
	k.box(Vector3(0,0.10,29.6),Vector3(0.85,0.02,0.24),WHITE)
	for side in [-1,1]:
		var pole := Vector3(side*68.0,0.085,-20)
		k.beam(home + Vector3.UP*0.055,pole,0.18,0.025,WHITE)
		k.box(pole+Vector3.UP*5,Vector3(0.2,10,0.2),Color("#f2d85d"))
	for p in [home, home+Vector3(-19.4,0,-19.4),home+Vector3(19.4,0,-19.4),home+Vector3(0,0,-38.8)]:
		k.box(p+Vector3.UP*0.10,Vector3(0.54,0.07,0.54),WHITE,Basis(Vector3.UP, PI/4))

static func _court(k: Kit) -> void:
	for i in 38:
		var wood := Color("#d9ab70").lerp(Color("#edc995"),fmod(i*0.618,1.0))
		k.box(Vector3(0,0,i*0.42-7.77),Vector3(29.5,0.08,0.419),wood)
	for side in [-1,1]:
		k.box(Vector3(0,0.07,side*7.62),Vector3(28.65,0.025,0.10),WHITE)
		var x: float = 14.32*side
		k.box(Vector3(x,0.07,0),Vector3(0.10,0.025,15.24),WHITE)
		k.box(Vector3(11.47*side,0.07,0),Vector3(5.70,0.025,4.88),Color("#762a42"))
		k.arc(Vector3(side*8.62,0.097,0),1.83,0,TAU,WHITE)
		k.arc(Vector3(side*12.68,0.10,0),7.23,PI/2 if side==1 else -PI/2,1.5*PI if side==1 else PI/2,WHITE)
		k.beam(Vector3(side*16,0,0),Vector3(side*13.2,3.5,0),0.22,0.22,Color("#313744"))
		k.box(Vector3(side*13.2,3.50,0),Vector3(0.09,1.08,1.8),Color("#dbe7eb"))
		k.arc(Vector3(side*12.67,3.05,0),0.28,0,TAU,Color("#e66429"),0.07)
		for i in 8:
			var edge := Vector3(cos(i*TAU/8),0,sin(i*TAU/8))
			var rim := Vector3(side*12.67,3.05,0)
			k.beam(rim+edge*0.28,rim+edge*0.16+Vector3.DOWN*0.42,0.03,0.03,WHITE)
	k.box(Vector3(0,0.07,0),Vector3(0.1,0.02,15.2),WHITE)
	k.arc(Vector3(0,0.09,0),1.83,0,TAU,WHITE)

static func _ice(k: Kit) -> void:
	var rink := PackedVector3Array()
	for i in 4:
		var angle := i * PI/2
		var center := Vector3(22.0*signf(cos(angle+PI/4)),0,4.5*signf(sin(angle+PI/4)))
		for j in 9:
			var a := angle + j * PI/16
			rink.append(center + Vector3(cos(a),0,sin(a))*8.5)
	rink.reverse()
	k.face(rink,Color("#e6f4fa"))
	for i in rink.size():
		var a := rink[i]
		var b := rink[(i+1)%rink.size()]
		k.beam(a+Vector3.UP*0.55,b+Vector3.UP*0.55,0.18,1.1,WHITE)
		k.beam(a+Vector3.UP*1.10,b+Vector3.UP*1.10,0.18,0.09,RED)
	for x in [-7.6,0,7.6]:
		k.box(Vector3(x,0.02,0),Vector3(0.23,0.03,25.7),RED if x==0 else BLUE)
	k.arc(Vector3(0,0.05,0),4.55,0,TAU,BLUE)
	for side in [-1,1]:
		for z in [-6.7,6.7]:
			k.arc(Vector3(side*19.8,0.05,z),4.55,0,TAU,RED)
			k.disc(Vector3(side*19.8,0.06,z),0.32,0.32,RED)
		var x: float = side*26.8
		k.box(Vector3(x,0.02,0),Vector3(0.10,0.02,19),RED)
		for z in [-0.92,0.92]:
			k.box(Vector3(x,0.61,z),Vector3(0.1,1.22,0.1),RED)
			k.beam(Vector3(x,1.22,z),Vector3(x+side*0.85,0.12,z),0.06,0.06,WHITE)
		k.box(Vector3(x,1.22,0),Vector3(0.1,0.10,1.93),RED)
