extends RefCounted
## Recipe dimensions are millimetres. Only the shared builder emits surfaces.
const CREAM := 0xffefd0
const WHITE := 0xf9f3df
const LEAF := 0x57843c
const SCALLION := 0x8fbb58
const TOMATO := 0xd64b36
const FISH := 0xf09568
const ONION := 0xaa4f80
const CRUST := 0xc7803e
const GOLD := 0xe8ad50
const RED := 0xad3824
const BEEF := 0x66402e
const NORI := 0x293d36


static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x,y,z) * 0.001


static func _oval(b, at: Vector3, rx: float, rz: float, rings: Array, color: int, sides := 8, angle := 0.0) -> void:
	var edge: PackedVector2Array = b.circle(sides,1.0)
	for i in edge.size():
		edge[i] = (edge[i] * Vector2(rx,rz) * 0.001).rotated(angle)
	var levels := []
	for level in rings:
		levels.append([level[0],level[1] * 0.001,level[2]])
	b.shell(at,edge,levels,color)


static func _piece(b, at: Vector3, rx: float, rz: float, h: float, color: int, angle := 0.0, sides := 7) -> void:
	_oval(b,at,rx,rz,[[0.78,0,color],[1,h*0.47,color],[0.64,h,color]],color,sides,angle)


static func _bar(b, at: Vector3, x: float, z: float, h: float, angle: float, color: int) -> void:
	b.strip(at,Vector2(x,z)*0.001,h*0.001,angle,color)


## Small flat toppings need only a top face on the food beneath them.
static func _patch(b, at: Vector3, rx: float, rz: float, angle: float, color: int, sides := 5) -> void:
	var tint := Color.hex((color << 8) | 255).srgb_to_linear()
	var edge: PackedVector2Array = b.circle(sides,1)
	for i in edge.size():
		edge[i] = (edge[i]*Vector2(rx,rz)).rotated(angle)
	for i in range(1,sides-1):
		b.triangle(at+_v(edge[0].x,0,edge[0].y), at+_v(edge[i].x,0,edge[i].y),
			at+_v(edge[i+1].x,0,edge[i+1].y),tint)


static func _vessel(b, rx: float, rz: float, h: float, outside: int, inside: int, sides := 14) -> void:
	_oval(b,Vector3.ZERO,rx,rz,[[0.72,0,outside],[1,h,outside],[0.95,h+1,inside],[0.84,h*0.48,inside]],inside,sides)


static func _boat(b, rx: float, rz: float, h: float, color: int) -> void:
	var rim := PackedVector2Array()
	for p in [Vector2(-0.89,-1),Vector2(0.89,-1),Vector2(1,-0.78),Vector2(1,0.78),
			Vector2(0.89,1),Vector2(-0.89,1),Vector2(-1,0.78),Vector2(-1,-0.78)]:
		rim.append(p*Vector2(rx,rz)*0.001)
	b.shell(Vector3.ZERO,rim,[[0.85,0,color],[1,h*0.001,color],[0.96,(h+1)*0.001,WHITE],[0.84,0.004,color]],color)


static func _garnish(b, at: Vector3, count: int, spread: float, colors: Array, length := 6.0) -> void:
	for i in count:
		var p := Vector2.from_angle(i * 2.4) * sqrt(float(i)/count) * spread
		_bar(b,at+_v(p.x,0,p.y),length,2.3,2,i*1.7,colors[i%colors.size()])


static func _dip(b, at: Vector3, radius: float, color: int) -> void:
	_oval(b,at,radius,radius,[[0.75,0,WHITE],[1,16,CREAM],[0.86,17,WHITE],[0.83,13,WHITE]],color)


## Faceted tube swept along an arc in the horizontal plane. Open arcs have capped ends.
static func _arc(b, at: Vector3, rx: float, rz: float, tube: float, start: float, span: float, color: int, steps := 9) -> void:
	var tint := Color.hex((color << 8) | 255).srgb_to_linear()
	var prev := PackedVector3Array()
	for i in steps + 1:
		var a := start + span * i / steps
		var center := at + _v(rx*cos(a),0,rz*sin(a))
		var ring := PackedVector3Array()
		for j in 4:
			var t := TAU*j/4
			ring.append(center + _v(tube*cos(a)*cos(t),tube*sin(t),tube*sin(a)*cos(t)))
		for j in 4:
			var k := (j+1)%4
			if i > 0:
				b.triangle(prev[j],ring[k],prev[k],tint)
				b.triangle(prev[j],ring[j],ring[k],tint)
			if span < TAU and i == 0:
				b.triangle(center,ring[k],ring[j],tint)
			if span < TAU and i == steps:
				b.triangle(center,ring[j],ring[k],tint)
		prev = ring


static func _triangle_slice(b, at: Vector3, size: float, h: float, side: int, top: int, angle: float) -> void:
	var edge := PackedVector2Array()
	for p in [Vector2(-1,-0.6),Vector2(1,-0.6),Vector2(-0.65,0.95)]:
		edge.append(p.rotated(angle)*size*0.001)
	b.shell(at,edge,[[1,0,side],[1,h*0.001,side]],top)


static func _burger(b, at: Vector3, r: float) -> void:
	_oval(b,at,r,r,[[0.84,0,CRUST],[1,r*0.26,GOLD],[0.94,r*0.5,BEEF],[1,r*0.56,0xe6bc70],
		[0.92,r*0.64,0x85504a],[1,r*0.7,CRUST],[0.87,r*0.99,GOLD],[0.51,r*1.13,0xd9954b]],GOLD,10)


static func build(id: String,b) -> bool:
	match id:
		"d_public_club":
			_boat(b,117,80,14,0xb8bcba)
			# Two halves stand on the cut edge, exposing the filling at both ends.
			for x in [-37,20]:
				var base := _v(x,4,0)
				var offset := -22
				for layer in [[10,CREAM],[3,CRUST],[4,LEAF],[3,TOMATO],[5,0xe5ad99],[4,0xf3c7ae],[2,GOLD],[9,CREAM]]:
					var half_width: float = layer[0]*0.5
					var level := base+_v(offset+half_width,0,0)
					var edge := PackedVector2Array([Vector2(-half_width,-36),Vector2(half_width,-36),Vector2(half_width,36),Vector2(-half_width,36)])
					for j in edge.size(): edge[j] *= 0.001
					b.shell(level,edge,[[1,0,layer[1]],[1,0.042,layer[1]],[0.8,0.054+0.001*(offset%4),layer[1]]],layer[1])
					offset += layer[0]
			_piece(b,_v(70,4,3),15,34,11,0x99aa51,0.35)
		"d_buffalo_pizza":
			_oval(b,Vector3.ZERO,123,123,[[1,0,0x999b94],[1,4,0xb7b8ae]],0xb7b8ae,16)
			_oval(b,_v(0,4,0),114,114,[[0.98,0,CRUST],[1,8,CRUST],[0.94,13,GOLD]],0xd97e39,14)
			for i in 22:
				var p := Vector2.from_angle(i*2.4)*sqrt(i+0.5)*20
				_patch(b,_v(p.x,17.2,p.y),24-i%4*2,13+i%3,i,0xf4c287 if i%3 else 0xf7dcad)
			for i in 9:
				var p := Vector2.from_angle(i*2.4)*sqrt(i+0.5)*30
				_piece(b,_v(p.x,17.4,p.y),15,9,5,0xc28d60,i,5)
				_patch(b,_v(p.x-8,18,p.y+14),8,4,i,0xab6046)
				_bar(b,_v(p.x+4,22,p.y),10,2,2,i+0.6,SCALLION if i%2 else ONION)
			for i in range(-2,3):
				for j in range(-2,3):
					var x := j*(28-absi(i)*2)
					_patch(b,_v(x,22.6,i*32+4*sin(j*1.4+i)),17,3.1,0.32*cos(j+i),CREAM,4)
		"d_mediterranean_salad":
			_vessel(b,122,108,25,WHITE,WHITE)
			for i in 12:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*21
				_piece(b,_v(p.x,13,p.y),24,17,17,SCALLION if i%2 else LEAF,i,5)
			for i in 10:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*20
				var colors := [0x382e39,0xc99a48,TOMATO,WHITE,ONION,0x9fba66,CREAM]
				_piece(b,_v(p.x,30,p.y),9,7,8,colors[i%7],i,5)
		"d_signature_fish":
			b.plate(Vector3.ZERO)
			b.fries(_v(58,10,0))
			for i in 2:
				_piece(b,_v(-27,10+i*12,-16+i*29),60,22,24,CRUST if i == 0 else GOLD,0.24,9)
			_dip(b,_v(41,10,-59),17,CREAM)
			_garnish(b,_v(-6,11,59),10,22,[CREAM,SCALLION,ONION],10)
		"d_onion_tower":
			b.plate(Vector3.ZERO)
			_bar(b,_v(0,10,0),3,3,130,0,0x777c7b)
			for i in 7:
				_arc(b,_v(sin(i)*3,19+15*i,cos(i)*2),39-i*1.8,37-i*1.5,8,0,TAU,CRUST if i%2 else GOLD)
			_dip(b,_v(-65,10,27),22,RED)
			_dip(b,_v(65,10,-22),22,CREAM)
		"d_texas_melt":
			_boat(b,120,75,14,0xc6c8c3)
			for i in 2:
				var at := _v(-54+48*i,4,-3+9*i)
				_triangle_slice(b,at,42,13,CRUST,CREAM,i*PI)
				_triangle_slice(b,at+_v(0,13,0),44,5,0xf3a72c,0xf3a72c,i*PI)
				_triangle_slice(b,at+_v(0,18,0),42,14,CRUST,0xe4ae69,i*PI)
			b.fries(_v(68,4,0))
		"d_craft_sliders":
			_boat(b,135,80,8,0xae8254)
			for x in [-68,5]:
				_burger(b,_v(x,4,2),35)
				_bar(b,_v(x,43,2),1.8,1.8,20,0,GOLD)
			for i in 5:
				_piece(b,_v(67+sin(i*2.4)*14,5,(i-2)*16),16,12,18,CRUST,i,5)
		"d_bin_flatbread":
			_boat(b,139,80,9,0xf0e5d4)
			_bar(b,_v(0,5,0),110,54,9,0,CRUST)
			_bar(b,_v(0,14,0),106,50,3,0,RED)
			for i in 8:
				var at := _v((i%4-1.5)*47,17,(i/4-0.5)*40)
				_piece(b,at,23,17,4,CREAM,i)
				_piece(b,at+_v(5,4,-3),7,4,3,LEAF,i,5)
		"d_patatas_bravas":
			_vessel(b,96,92,31,0xc98b66,CREAM)
			for i in 11:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*17
				var at := _v(p.x,16,p.y)
				_piece(b,at,22,20,22,GOLD if i%3 else CRUST,i,5)
				_bar(b,at+_v(0,22,0),10,3,3,i,0xe89566)
			_garnish(b,_v(0,40,0),10,60,[LEAF,WHITE])
		"d_crab_cakes":
			b.plate(Vector3.ZERO)
			for i in 3:
				var p := Vector2.from_angle(i*TAU/3-0.4)*48
				var at := _v(p.x,10,p.y)
				_piece(b,at,32,30,23,CRUST,i,10)
				_piece(b,at+_v(2,23,0),12,9,4,CREAM)
				_garnish(b,at+_v(0,27,0),4,12,[LEAF,SCALLION])
		"d_panna_cotta":
			_vessel(b,73,73,31,0x68534f,CREAM)
			_oval(b,_v(0,15,0),56,56,[[1,0,0x634136],[0.85,36,0x81584b]],0x795047,12)
			_piece(b,_v(-9,51,0),20,18,16,WHITE)
			_triangle_slice(b,_v(12,55,0),22,6,0xb7732e,GOLD,-0.4)
			_garnish(b,_v(7,61,-2),4,9,[0x727d42],3)
		"d_wellington_bites":
			_boat(b,120,74,8,WHITE)
			for i in 4:
				var at := _v((i%2-0.5)*85,4,(i/2-0.5)*48)
				_oval(b,at,33,20,[[0.91,0,CRUST],[1,11,GOLD],[0.85,24,0xe9bb78]],CREAM,8,0.1)
				_piece(b,at+_v(0,24,0),20,11,3,FISH,0.1)
				_garnish(b,at+_v(0,27,0),4,15,[NORI,SCALLION],3)
		_:
			return _build_remaining(id,b)
	return true


## Coloured cross-sections on the front face of a cut roll.
static func _cut_face(b, at: Vector3, width: float, height: float, color: int) -> void:
	var tint := Color.hex((color << 8) | 255).srgb_to_linear()
	var a := at+_v(-width,0,0)
	var c := at+_v(width,height,0)
	b.triangle(a,at+_v(-width,height,0),c,tint)
	b.triangle(a,c,at+_v(width,0,0),tint)


static func _roll(b, id: String) -> void:
	_boat(b,139,52,8,WHITE)
	if id == "d_broadway_roll":
		for x in [-105,105]:
			_piece(b,_v(x,4,8),12,20,16,GOLD,0,6)
	for i in 6:
		var at := _v((i-2.5)*33,4,sin(i*0.65)*5)
		# Each slice has its cut end facing the near edge of the serving plate.
		_oval(b,at,16,22,[[0.87,0,WHITE],[1,9,WHITE],[0.94,29,WHITE]],WHITE,8)
		_cut_face(b,at+_v(0,9,22.1),9,11,NORI)
		_cut_face(b,at+_v(-3,11,22.3),4,7,0xe6b598 if id == "d_broadway_roll" else FISH)
		_cut_face(b,at+_v(4,11,22.3),3,8,SCALLION)
		if id == "d_california_roll":
			_bar(b,at+_v(0,29,0),6,8,2,0.18,0xf4ad88)
		elif id == "d_broadway_roll":
			_bar(b,at+_v(0,29,0),15,18,4,0.04,FISH)
			_patch(b,at+_v(2,33.2,4),7,4,i,0x7fa24b,6)
			_patch(b,at+_v(-5,33.4,0),3,18,0.23,0xf5ba72,4)
			_bar(b,at+_v(3,33,0),10,1.7,2,-0.6,0xa0355a)
			_bar(b,at+_v(0,0.5,24),10,1.8,2,-0.34,0x982e53)
		else:
			_bar(b,at+_v(0,29,0),15,17,5,-0.08,0x8eb54d)
			_piece(b,at+_v(-2,34,0),7,6,5,0xf08031,i,5)


static func _nigiri(b, id: String) -> void:
	_boat(b,81,50,8,WHITE)
	_oval(b,_v(0,4,0),40,19,[[0.8,0,WHITE],[1,12,WHITE],[0.83,23,WHITE]],WHITE,10)
	match id:
		"d_salmon_nigiri":
			_oval(b,_v(0,21,0),47,21,[[1,0,FISH],[0.96,6,FISH],[0.81,12,0xe88863]],FISH,10,-0.08)
			for x in [-22,-7,9,24]:
				_bar(b,_v(x,33,0),1.5,13,1,-0.4,0xffcfaa)
		"d_tamago_nigiri":
			_bar(b,_v(0,24,0),43,19,15,0,0xf2bd43)
			for z in [-19,19]:
				_bar(b,_v(0,6,z),8,1,33,0,NORI)
			_bar(b,_v(0,39,0),8,20,1.5,0,NORI)
		"d_ikura_nigiri":
			_oval(b,_v(0,4,0),42,21,[[0.92,0,NORI],[1,32,NORI],[0.94,34,NORI]],0xbc4c24,10)
			for i in 13:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*8.3
				_piece(b,_v(p.x,36,p.y*0.51),6.5,5.8,6,0xeb7133 if i%3 else 0xff9652,0,6)
	_piece(b,_v(54,4,12),9,8,9,0xa4b46d)


static func _greens(b, at: Vector3, color: int) -> void:
	for i in 7:
		var p := Vector2.from_angle(i*2.4)*sqrt(i)*9
		_piece(b,at+_v(p.x,0,p.y),18,10,10,color if i%2 else LEAF,i,5)


static func _broccoli(b, at: Vector3) -> void:
	for i in 3:
		var p := at+_v(i*10,0,5*sin(i))
		_bar(b,p,3,17,6,-0.28,0x769749)
		_piece(b,p+_v(5,2,-17),12,10,12,0x497644,i,6)


static func _build_remaining(id: String,b) -> bool:
	match id:
		"d_broadway_roll","d_caterpillar_roll","d_california_roll":
			_roll(b,id)
		"d_salmon_nigiri","d_tamago_nigiri","d_ikura_nigiri":
			_nigiri(b,id)
		"d_half_chicken":
			_vessel(b,122,111,14,0x8b522e,0xb57141)
			_oval(b,_v(24,8,-8),49,62,[[0.78,0,0xa36336],[1,24,0xc58446],[0.59,51,0xc07738]],0xc48040,9,0.33)
			_piece(b,_v(48,14,30),25,40,29,0xb96b31,-0.48)
			_piece(b,_v(64,11,59),10,23,13,0x90552d,-0.4)
			for i in 14:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*6.2
				_patch(b,_v(24+p.x,59.4,-8+p.y),3+i%4,2,i,0xa05d32 if i%3 else 0xdb9a56)
			_greens(b,_v(-44,9,-6),SCALLION)
			for i in 5:
				_piece(b,_v(-50+i*13,9,34+8*sin(i)),10,9,10,TOMATO if i%2 else GOLD)
		"d_republic_poutine":
			_vessel(b,106,97,30,0x997255,CREAM)
			for i in 3:
				b.fries(_v((i-1)*43,16+4*(i%2),cos(i*PI)*13))
			for i in 7:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*20
				_bar(b,_v(p.x,34,p.y),22,5,3,i*0.75,0x895338)
				_piece(b,_v(p.x,37,p.y),9,7,9,WHITE,i,5)
			_garnish(b,_v(0,45,0),4,39,[SCALLION],5)
		"d_pierogi":
			b.plate(Vector3.ZERO)
			for i in 3:
				var at := _v(-55+i*52,10,8+12*sin(i))
				# A half-moon dough pocket pinched along its curved seam.
				var edge := PackedVector2Array()
				for j in 8:
					var a := PI*j/7
					edge.append(Vector2(cos(a)*0.035,sin(a)*0.043).rotated(-0.4))
				b.shell(at,edge,[[1,0,0xe6bd85],[1,0.008,CREAM],[0.69,0.021,0xeac68e]],0xf2d39e)
				for j in 4:
					var p := Vector2(cos((j+1)*PI/5)*31,sin((j+1)*PI/5)*37).rotated(-0.4)
					_bar(b,at+_v(p.x,8,p.y),2,4,2,j*0.6,GOLD)
			for i in 6:
				_bar(b,_v((i-2.5)*16,11,-27+5*sin(i)),11,4,8,i*0.5,BEEF)
			_garnish(b,_v(0,20,-26),6,32,[ONION,LEAF,CREAM])
		"d_onion_crock":
			_vessel(b,76,76,64,0x87492e,0xaa7852)
			_arc(b,_v(75,36,0),18,17,6,-1.6,3.2,0x935435)
			_oval(b,_v(0,31,0),66,66,[[1,0,0x754530],[1,24,0x864e32]],0x7a492e,12)
			_piece(b,_v(-1,55,0),59,57,8,0xf2d59b)
			for i in 9:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*13
				_piece(b,_v(p.x,63,p.y),7,5,1.5,0xb98242,i,5)
		"d_ahi_nachos":
			b.plate(Vector3.ZERO)
			for i in 6:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*23
				var at := _v(p.x,10+2*i,p.y)
				_triangle_slice(b,at,34,4,CRUST,GOLD,i*1.3)
				_bar(b,at+_v(0,4,0),11,8,11,i,0xc96968)
				_bar(b,at+_v(3,15,0),9,2,3,i+0.3,0xc5d899)
				_piece(b,at+_v(-11,4,4),5,4,5,WHITE,i,5)
		"d_short_rib":
			b.plate(Vector3.ZERO)
			_piece(b,_v(-18,9,6),60,45,23,CREAM)
			_oval(b,_v(-18,29,6),49,34,[[0.94,0,0x6e4438],[1,25,BEEF],[0.83,40,0x694135]],0x773e2b,6,0.23)
			for i in 4:
				_bar(b,_v(-42+i*14,69,6),2,16,1.6,0.2,0x9b6046)
			_broccoli(b,_v(46,11,-18))
		_:
			return _build_gochujang_brels(id,b)
	return true


static func _build_gochujang_brels(id: String,b) -> bool:
	match id:
		"d_street_chicken":
			_vessel(b,106,96,24,0x9dbfab,0xf7f0dc)
			for i in 5:
				var at := _v((i-2)*27,12,-4+sin(i)*12)
				_piece(b,at,15,47,19,GOLD if i%2 else 0xd59649,0.32,8)
				_garnish(b,at+_v(0,19,0),3,9,[0xe9bc75,CRUST],3.5)
			_dip(b,_v(-18,13,49),22,0xf3daaa)
			for i in 3:
				_bar(b,_v(-28+i*8,27,49+4*sin(i)),4,4,5,i,WHITE)
		"d_sweet_tteok":
			_boat(b,75,49,43,0xd7a58c)
			for i in 5:
				_piece(b,_v((i-2)*22,14+i%2*12,0),12,43,29,0xf0d69f,0.35-0.13*i,8)
		"d_potato_corn_dog":
			_boat(b,130,48,12,0xe6cead)
			_bar(b,_v(76,9,0),32,3,4,0,0xc79c62)
			_piece(b,_v(-14,5,0),78,26,41,CRUST,0,10)
			for i in 17:
				var p := Vector2.from_angle(i*2.4)*sqrt(i/17.0)
				_bar(b,_v(-14+p.x*66,35-p.length_squared()*10,p.y*22),8,7,12,i*0.8,GOLD if i%2 else 0xe3ba73)
		"d_tteokbokki":
			_vessel(b,99,94,45,0x85482d,0xba643c)
			_oval(b,_v(0,22,0),85,81,[[1,0,RED],[1,14,RED]],0xb53e22,12)
			for i in 8:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*20
				_piece(b,_v(p.x,36,p.y),26,8,11,0xe5843d,i,7)
			_piece(b,_v(-41,37,-18),23,18,12,WHITE)
			_piece(b,_v(-41,49,-18),10,8,3,0xf2bc36)
			_triangle_slice(b,_v(25,42,-26),21,4,CRUST,0xdb9a57,0.6)
			_garnish(b,_v(0,49,0),7,17,[LEAF,SCALLION])
		"d_street_toast":
			_boat(b,96,79,7,0xc2a078)
			for i in 2:
				var at := _v(-8+10*i,4+i*44,3*i)
				var y := 0
				for layer in [[8,GOLD],[3,0xdf9290],[10,0xf0c95d],[3,0xe7b26a],[4,SCALLION],[2,TOMATO],[12,CREAM]]:
					_bar(b,at+_v(0,y,0),50,35,layer[0],-0.08+0.15*i,layer[1])
					y += layer[0]
				_bar(b,at+_v(0,y,0),50,35,2,-0.08+0.15*i,GOLD)
				_patch(b,at+_v(0,y+2.3,0),46,32,-0.08+0.15*i,0xecc48c,8)
				for j in 13:
					var p := Vector2.from_angle(j*2.4)*sqrt(j)*9
					_patch(b,at+_v(p.x,y+2.5,p.y*0.77),4,2.2,j,0xd9ac74)
		"d_chicken_katsu":
			_vessel(b,105,98,38,WHITE,CREAM)
			_piece(b,_v(0,19,4),80,67,21,WHITE)
			for i in 5:
				var at := _v((i-2)*22,40,4+sin(i)*6)
				var length := 39-4*absi(i-2)
				_oval(b,at,11,length,[[0.94,0,GOLD],[1,13,0xf2d4b2],[0.87,18,CRUST]],0xcf914e,8,0.16)
				for j in 4:
					_patch(b,at+_v(2*cos(j),18.3,(j-1.5)*9),4,3,j,0xb97d43)
				_patch(b,at+_v(0,18.6,0),2.5,23,0.16,0x9b6240,4)
			_garnish(b,_v(-25,36,-43),6,22,[SCALLION,0xdca05a,CREAM])
			_piece(b,_v(30,37,-40),16,8,4,0xf0c747,0.4)
		"d_shrimp_alfredo":
			_vessel(b,112,103,35,WHITE,CREAM)
			_piece(b,_v(0,18,0),83,72,15,0xe8d8a5)
			for i in 5:
				_arc(b,_v((i-2)*18,35,7*sin(i)),27,16,3,i*0.8,4.9,0xcbb97d,6)
			for i in 5:
				var p := Vector2.from_angle(i*2.4)*sqrt(i+0.5)*26
				_arc(b,_v(p.x,40,p.y),12,10,5,i,4.7,0xf1a16f,5)
			_garnish(b,_v(0,43,0),5,42,[LEAF],3)
		"d_bourbon_salmon":
			_vessel(b,121,109,16,0x243b4e,0x344e61)
			for i in 5:
				var at := _v(-45+i*18,9,27+9*sin(i))
				_piece(b,at,16,13,15,0xbc824d if i%2 else GOLD,i,6)
			_oval(b,_v(-14,15,-2),52,32,[[0.94,0,0x766354],[1,17,FISH],[0.92,28,0xb8693f]],0xb5693c,6,0.35)
			for i in 4:
				_bar(b,_v(-38+i*15,43,-1),2,16,1,0.65,0xe29a65)
			_broccoli(b,_v(42,9,-22))
			_dip(b,_v(49,9,45),16,0x744b34)
		"d_chicken_gnocchi":
			_vessel(b,103,97,32,WHITE,CREAM)
			_piece(b,_v(0,16,0),81,71,11,0xe0d0a2)
			for i in 9:
				var p := Vector2.from_angle(i*2.4)*sqrt(i)*20
				_piece(b,_v(p.x,25,p.y),14,9,10,0xf3dba2,i,6)
			for i in 4:
				var at := _v(-28+18*i,34,(i-1)*7)
				_piece(b,at,11,33,12,GOLD,-0.25,6)
			_garnish(b,_v(0,46,0),6,28,[SCALLION,0xf1d25f],4)
		"d_theater_burger":
			b.plate(Vector3.ZERO)
			var at := _v(-26,10,0)
			_oval(b,at,53,53,[[0.9,0,CRUST],[1,14,GOLD],[0.98,21,LEAF],[1,27,TOMATO],
				[0.95,43,BEEF],[0.94,46,0xda973f]],GOLD,12)
			_bar(b,at+_v(0,46,0),38,38,3,0.35,0xf0b34d)
			_oval(b,at+_v(0,49,0),52,53,[[1,0,CRUST],[0.91,13,CRUST],[0.55,26,GOLD]],0xe1a357,12)
			b.fries(_v(57,10,0))
		"d_lobster_bisque":
			_vessel(b,86,86,57,WHITE,CREAM)
			_oval(b,_v(0,28,0),76,76,[[1,0,0xc47854],[1,19,0xda906c]],0xd58b67,14)
			_arc(b,_v(0,48,0),27,17,2.6,-0.4,5.2,CREAM,10)
			_piece(b,_v(8,48,0),9,6,2,WHITE)
		"d_cleveland_cobb":
			_vessel(b,116,102,32,WHITE,WHITE)
			_piece(b,_v(0,16,0),92,78,16,LEAF)
			for i in 4:
				var z := -40+i*24
				_piece(b,_v(-49,32,z),13,11,10,TOMATO,0,5)
				_piece(b,_v(-21,32,z+4),14,10,12,0xb9c974,-0.5,5)
				_bar(b,_v(5,32,z),9,10,12,-0.2,CRUST)
				_bar(b,_v(22,32,z+3),6,7,6,0.4,0xaa6654)
			for i in 2:
				_piece(b,_v(49,32,i*31-14),16,13,9,WHITE,0.25)
				_piece(b,_v(49,41,i*31-14),8,6,2,0xefbf49,0.25)
			_garnish(b,_v(0,42,0),6,47,[ONION,CREAM,0xadc2ba],3.5)
		_:
			return false
	return true
