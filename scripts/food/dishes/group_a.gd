extends RefCounted
## Handheld servings. All rings are metres above the bottom of the dish.

const CREAM := 0xffefd1
const CRUST := 0xce8a43
const LEAF := 0x639d39
const TOMATO := 0xd34832
const ONION := 0xb36291
const BEEF := 0x70432a
const CHICKEN := 0xb77a43
const CHEESE := 0xffbc46
const BASE := Vector3(0, 0.012, 0)


static func _oval(b, at: Vector3, width: float, depth: float, rings: Array, cap: int, sides := 10, angle := 0.0) -> void:
	var outline := PackedVector2Array()
	for i in sides:
		var point := Vector2.from_angle(i * TAU / sides) * Vector2(width, depth)
		outline.append(point.rotated(angle))
	b.shell(at, outline, rings, cap)


static func _piece(b, at: Vector3, x: float, z: float, h: float, color: int, sides := 7, angle := 0.0) -> void:
	_oval(b, at, x, z, [[0.82, 0, color], [1, h * 0.42, color], [0.72, h, color]], color, sides, angle)


static func _bowl(b, at: Vector3, radius: float, h: float, filling: int, ceramic := 0xe6e2cc) -> void:
	_oval(b, at, radius, radius, [[0.58, 0, ceramic], [1, h, ceramic],
			[0.94, h, CREAM], [0.86, h * 0.79, ceramic]], filling, 14)


static func _carton(b, color := 0xf1e5ca) -> void:
	var corners := PackedVector2Array([Vector2(-0.121,-0.069),Vector2(-0.108,-0.081),
			Vector2(0.108,-0.081),Vector2(0.121,-0.069),Vector2(0.121,0.069),
			Vector2(0.108,0.081),Vector2(-0.108,0.081),Vector2(-0.121,0.069)])
	b.shell(Vector3.ZERO, corners, [[0.89,0,color],[1,0.028,color],[0.97,0.028,CREAM],
			[0.87,0.009,color]], color)


## A few flat slivers for individual grains, sesame seeds, herbs and shreds.
static func _flecks(b, at: Vector3, spread: Vector2, size: Vector2, count: int, colors: Array) -> void:
	for i in count:
		var direction := Vector2.from_angle(i * 2.4)
		var pos := direction * spread * sqrt((i + 0.4) / count)
		var p := at + Vector3(pos.x, 0, pos.y)
		var u := Vector3(direction.x, 0, direction.y) * size.x
		var v := Vector3(-direction.y, 0, direction.x) * size.y
		var col := Color.hex((int(colors[i % colors.size()]) << 8) | 255).srgb_to_linear()
		b.triangle(p - u, p - v, p + u, col)
		b.triangle(p + u, p + v, p - u, col)


static func _roll(b, p: Vector3, r: float, filling: int) -> void:
	_oval(b, p, r, r * 0.94, [[0.84,0,CRUST],[1,0.012,CREAM],[0.92,0.018,filling],
			[1,0.022,CREAM],[1,0.032,CRUST],[0.68,0.042,CRUST]], 0xd69953)


static func _bombay(id: String, b) -> void:
	match id:
		"a_pani_puri":
			_carton(b)
			for i in 6:
				var p := Vector3((i % 3 - 1) * 0.049, 0.010, (i / 3) * 0.042 - 0.048)
				_oval(b,p,0.024,0.022,[[0.55,0,CRUST],[1,0.021,0xd39951],
						[0.64,0.037,0xeab970],[0.31,0.036,0xe6b46c],[0.28,0.022,0xa76c35]],0x654226,9)
			_bowl(b,Vector3(-0.042,0.009,0.047),0.028,0.024,0x554124)
			_flecks(b,Vector3(0.042,0.013,0.043),Vector2(0.028,0.021),Vector2(0.005,0.004),21,[ONION,CREAM,LEAF])
		"a_samosa_ragda":
			_bowl(b,Vector3.ZERO,0.104,0.045,0xad7736)
			for i in 3:
				var p := Vector3(cos(i*2.1)*0.045,0.036,sin(i*2.1)*0.045)
				_oval(b,p,0.035,0.033,[[1,0,CRUST],[0.91,0.012,0xd39a4c],[0.19,0.038,0xdca855]],0xe6b868,3,i)
			_flecks(b,Vector3.UP*0.051,Vector2(0.082,0.075),Vector2(0.010,0.003),48,[LEAF,CREAM,0xeabe53,ONION])
		"a_vada_pav":
			_carton(b)
			for x in [-0.052,0.052]:
				_roll(b,Vector3(x,0.011,-0.012),0.047,0xb58c32)
				for i in 3:
					b.strip(Vector3(x+(i-1)*0.009,0.053,-0.012),Vector2(0.0014,0.022),0.001,-0.43,0x935c2e)
			_bowl(b,Vector3(-0.049,0.01,0.051),0.024,0.019,LEAF)
			_bowl(b,Vector3(0.045,0.01,0.051),0.024,0.019,0x523324)
		"a_pav_bhaji":
			b.plate(Vector3.ZERO)
			_bowl(b,Vector3(-0.040,0.012,0),0.061,0.033,0xaa7339)
			_flecks(b,Vector3(-0.04,0.039,0),Vector2(0.05,0.05),Vector2(0.005,0.003),32,[0xc38b49,0x977037,LEAF])
			for z in [-0.032,0.033]: _roll(b,Vector3(0.057,0.012,z),0.032,CREAM)
		"a_biryani":
			_carton(b,0x574338)
			_oval(b,Vector3.UP*0.009,0.103,0.065,[[1,0,0xcc9b51],[0.83,0.025,0xddaf61]],0xe0b767)
			_flecks(b,Vector3.UP*0.035,Vector2(0.085,0.052),Vector2(0.005,0.0016),70,[CREAM,0xf2cc6c,0xa97030])
			_piece(b,Vector3(-0.064,0.031,-0.022),0.027,0.023,0.028,0xfff3d7)
			_piece(b,Vector3(0.054,0.030,0.008),0.027,0.021,0.018,CHICKEN)
		"a_butter_chicken":
			_bowl(b,Vector3.ZERO,0.093,0.066,0xe78328)
			for i in 4:
				var p := Vector3(cos(i*2.4)*0.052,0.051,sin(i*2.4)*0.051)
				_piece(b,p,0.022,0.015,0.009,0xe59036)
		"a_masala_chai":
			# The cup itself is the container. Its rim meets the animated sip contact.
			_oval(b,Vector3.ZERO,0.048,0.041,[[0.69,0,CREAM],[0.91,0.022,CREAM],
					[1,0.124,0xe6dec9],[0.92,0.124,CREAM],[0.90,0.119,CREAM]],0xb78046,14)
			b.strip(Vector3(0.052,0.094,0),Vector2(0.015,0.005),0.007,0,CREAM)
			b.strip(Vector3(0.053,0.032,0),Vector2(0.016,0.005),0.007,0,CREAM)
			b.strip(Vector3(0.066,0.036,0),Vector2(0.004,0.005),0.064,0,CREAM)
## Tilt the end cuts toward the viewer; colored cross sections sit inside the tortilla edge.
static func _wrap_half(b, at: Vector3, angle: float, bread: int, fillings: Array, length := 0.098) -> void:
	var axis := Vector3(sin(angle), 0, cos(angle))
	var across := Vector3(cos(angle), 0, -sin(angle))
	var front := at + Vector3.UP * 0.024 + axis * length * 0.5
	var rear := front - axis * length
	var tortilla := Color.hex((bread << 8) | 255).srgb_to_linear()
	var cut := Color.hex((int(fillings[0]) << 8) | 255).srgb_to_linear()
	for i in 10:
		var a := Vector2.from_angle(i * TAU / 10)
		var c := Vector2.from_angle((i + 1) * TAU / 10)
		var u := across * a.x * 0.029 + Vector3.UP * a.y * 0.024
		var v := across * c.x * 0.029 + Vector3.UP * c.y * 0.024
		var lip_a := front + u - axis * a.y * 0.014
		var lip_c := front + v - axis * c.y * 0.014
		b.triangle(rear + u, lip_c, rear + v, tortilla)
		b.triangle(rear + u, lip_a, lip_c, tortilla)
		b.triangle(rear, rear + u, rear + v, tortilla)
		b.triangle(front, lip_c, lip_a, cut)
		var p := front + (u - axis * a.y * 0.014) * 0.54 + axis * 0.0006
		var col := Color.hex((int(fillings[1 + i % (fillings.size()-1)]) << 8) | 255).srgb_to_linear()
		b.triangle(p - across * 0.006, p + Vector3.UP * 0.006 - axis * 0.0036, p + across * 0.006, col)


static func _wrap(b, bread: int, fillings: Array) -> void:
	b.plate(Vector3.ZERO)
	_wrap_half(b,Vector3(-0.034,0.013,0.008),-0.20,bread,fillings)
	_wrap_half(b,Vector3(0.031,0.013,-0.012),0.20,bread,fillings)


static func _greens(b, at: Vector3, colors: Array, count := 15) -> void:
	for i in count:
		var offset := Vector2.from_angle(i * 2.4) * sqrt(float(i)/count) * Vector2(0.078,0.063)
		_piece(b,at + Vector3(offset.x,0,offset.y),0.023,0.018,0.015 + (i%3)*0.003,colors[i%colors.size()],5,i)


static func _rascal(id: String, b) -> void:
	match id:
		"a_pepperoni_extreme":
			b.plate(Vector3.ZERO)
			_oval(b,BASE,0.112,0.112,[[0.94,0,CRUST],[1,0.012,CRUST],[0.92,0.016,0xcc5833]],0xf0aa4a,16)
			for i in 27:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i)/27)*0.090
				_oval(b,Vector3(p.x,0.028,p.y),0.017,0.017,[[1,0,0xb13e22],[0.94,0.002,0xd3562b]],0xd66338,5)
		"a_breadsticks":
			b.plate(Vector3.ZERO)
			_oval(b,BASE,0.093,0.075,[[0.94,0,CRUST],[1,0.013,0xd6984d],[0.94,0.019,0xf1c47f]],0xf2ce92,14)
			for i in range(-3,4):
				var z := i*0.019
				b.strip(Vector3(0,0.031,z),Vector2(0.084*sqrt(1.0-pow(z/0.073,2)),0.0013),0.001,0,0xc29962)
			_flecks(b,Vector3.UP*0.033,Vector2(0.085,0.065),Vector2(0.0022,0.001),44,[CREAM,0xb88c53])
			_bowl(b,Vector3(0.080,0.011,-0.068),0.025,0.028,TOMATO)
		"a_waffle_fries":
			_carton(b)
			for i in 3:
				var center := Vector3((i-1)*0.067,0.018,(i%2)*0.032-0.014)
				var angle := (i-1)*0.60+0.25
				for lane in range(-2,3):
					var span := sqrt(0.041*0.041 - pow(lane*0.014,2))
					var offset := Vector2(lane*0.014,0).rotated(angle)
					b.strip(center+Vector3(offset.x,0,offset.y),Vector2(0.0037,span),0.006,angle,0xdf983d)
					offset=Vector2(0,lane*0.014).rotated(angle)
					b.strip(center+Vector3(offset.x,0.006,offset.y),Vector2(span,0.0037),0.005,angle,0xf2b85b)
		"a_rascal_burger":
			_carton(b)
			_oval(b,BASE,0.069,0.061,[[0.86,0,CRUST],[1,0.014,CREAM],[1.05,0.022,LEAF],
					[0.99,0.042,BEEF]],BEEF)
			b.strip(Vector3(0,0.054,0),Vector2(0.05,0.049),0.004,0.32,CHEESE)
			_oval(b,Vector3.UP*0.058,0.064,0.060,[[0.91,0,TOMATO],[1,0.007,TOMATO],
					[0.96,0.012,ONION],[1,0.018,CREAM],[0.90,0.035,CRUST],[0.48,0.043,CRUST]],0xe4aa62)
		"a_roman_wrap":
			_wrap(b,0xd1b189,[0xcd9c76,TOMATO,0xc27765,CHEESE,LEAF])
		"a_side_salad":
			_carton(b)
			_greens(b,BASE,[0xbed46f,0xb3c768,0x8eb44f,0xd4e09c])
			_flecks(b,Vector3.UP*0.034,Vector2(0.072,0.061),Vector2(0.019,0.002),15,[0xef8c44,ONION])
			for x in [-0.045,0.047]: _piece(b,Vector3(x,0.030,0.036),0.015,0.010,0.011,TOMATO)
		"a_pepperoni_slice":
			# Diners lift this mesh to their mouth. Fold the paper beneath the crust end.
			b.strip(Vector3(0,0,-0.071),Vector2(0.065,0.030),0.002,0.04,CREAM)
			var base := Vector3(0,0.002,-0.040)
			var slice := PackedVector2Array([Vector2(-0.061,-0.082),Vector2(0,-0.092),
					Vector2(0.061,-0.082),Vector2(0,0.109)])
			b.shell(base,slice,[[1,0,CRUST],[1,0.008,0xcb8741],[0.98,0.012,TOMATO]],0xefa64e)
			for side in [-1,1]:
				b.strip(base+Vector3(side*0.030,0.012,-0.084),Vector2(0.032,0.007),0.008,side*0.13,CRUST)
			for p in [Vector2(-0.029,-0.048),Vector2(0.022,-0.043),Vector2(0,-0.005),Vector2(0,0.039)]:
				_piece(b,base+Vector3(p.x,0.012,p.y),0.019,0.018,0.003,0xb84c2c)


static func _sittoos(id: String, b) -> void:
	match id:
		"a_shawarma":
			_wrap(b,0xe4cba5,[0xd5b391,CHICKEN,0x874e32,ONION,LEAF,CREAM])
		"a_falafel":
			_wrap(b,0xebd6b4,[0x837444,0x484927,LEAF,0xcc68a2,CREAM])
			# The exposed split falafel shows a dark fried crust and a green interior.
			_oval(b,Vector3(0.057,0.012,0.044),0.019,0.016,[[0.65,0,0x674729],
					[1,0.011,0x684228],[0.88,0.023,0x866039]],0x7d823d,7)
		"a_lentil":
			_bowl(b,Vector3.ZERO,0.092,0.067,0x62642c)
			_flecks(b,Vector3.UP*0.054,Vector2(0.070,0.066),Vector2(0.005,0.004),60,[0x99a137,0xa88947,0x405b28])
		"a_fattoush":
			b.plate(Vector3.ZERO)
			_greens(b,BASE,[LEAF,0x92b451,0x49683c,0x722e47])
			for i in 7:
				var p := Vector3(cos(i*2.4)*0.057,0.033,sin(i*2.4)*0.050)
				_oval(b,p,0.021,0.015,[[1,0,0xa07342],[1,0.004,CRUST]],0xdbad69,3,i*0.78)
			_flecks(b,Vector3.UP*0.038,Vector2(0.065,0.056),Vector2(0.008,0.003),23,[TOMATO,0xcae1a6,LEAF])
		"a_sittoos_combo":
			b.plate(Vector3.ZERO)
			for i in 3:
				_piece(b,Vector3(-0.054,0.013,(i-1)*0.031),0.042,0.012,0.023,[0x563626,0x69452d,CHICKEN][i],7,-0.22)
			for z in [-0.024,0.012]:
				_piece(b,Vector3(0.002,0.014,z),0.018,0.017,0.025,0x5f432c)
			_piece(b,Vector3(0.043,0.012,0.033),0.049,0.038,0.018,0xcdb78b)
			_flecks(b,Vector3(0.043,0.031,0.033),Vector2(0.036,0.024),Vector2(0.004,0.0015),26,[CREAM,CHICKEN])
			_bowl(b,Vector3(0.056,0.012,-0.038),0.024,0.020,CREAM)
			_flecks(b,Vector3(0,0.016,-0.064),Vector2(0.041,0.014),Vector2(0.009,0.005),19,[LEAF,TOMATO])
		"a_baklava":
			b.plate(Vector3.ZERO)
			for i in 6:
				var p := Vector3((i%3-1)*0.043,0.012,(i/3-0.5)*0.06)
				if i%3 == 1:
					_piece(b,p,0.013,0.033,0.024,0xe1bb77)
					b.strip(p+Vector3.UP*0.024,Vector2(0.002,0.027),0.001,0,0xfad69b)
				else:
					for n in 4:
						b.strip(p+Vector3.UP*n*0.006,Vector2(0.018,0.025),0.006,0,[0xb08243,0xd3ac60,0x92814a,0xe8c87b][n])
				_flecks(b,p+Vector3.UP*0.025,Vector2(0.012,0.013),Vector2(0.003,0.002),6,[0xb0a660,CREAM])


static func _plantain(b, at: Vector3, angle: float) -> void:
	var shape := PackedVector2Array()
	for p in [Vector2(-0.035,-0.006),Vector2(-0.016,-0.014),Vector2(0.015,-0.013),
			Vector2(0.036,-0.006),Vector2(0.023,0.008),Vector2(-0.008,0.013),Vector2(-0.029,0.008)]:
		shape.append(p.rotated(angle))
	b.shell(at,shape,[[0.78,0,0x6b3625],[1,0.011,0x874329],[0.80,0.018,0xb96b28]],0xe4a13a)
	b.strip(at+Vector3.UP*0.018,Vector2(0.014,0.002),0.001,angle,0xb35e24)


static func _pickle(b, at: Vector3) -> void:
	for i in 5:
		var angle := i*2.4
		b.strip(at+Vector3(cos(angle)*0.014,0,sin(angle)*0.011),Vector2(0.009,0.004),
				0.006,angle,[0xf0c648,0xd95a39,0x98a646][i%3])


static func _yum(id: String, b) -> void:
	match id:
		"a_plantains":
			b.plate(Vector3.ZERO)
			for i in 5:
				_plantain(b,Vector3((i%3-1)*0.051,0.012,(i/3-0.5)*0.065),0.62+0.43*i)
		"a_chickpeas":
			_carton(b,0xc7ae85)
			for i in 17:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i)/17)*Vector2(0.090,0.061)
				_piece(b,Vector3(p.x,0.012,p.y),0.017,0.016,0.019,[0xae702f,0xb3823b,0x976634][i%3],6,i)
			_pickle(b,Vector3(0,0.03,0))
		"a_fufu":
			_carton(b,0xe9cfaa)
			for i in 3:
				var p := Vector3(cos(i*2.1)*0.041,0.010,sin(i*2.1)*0.033)
				_oval(b,p,0.042,0.031,[[0.64,0,0xe0c57c],[1,0.016,0xe9d38f],
						[0.79,0.031,0xf5df98],[0.35,0.038,0xf6e5ad]],0xf8e6aa,9,i)
			_pickle(b,Vector3(0,0.035,0))
		"a_greens":
			_carton(b,0xc4a883)
			_greens(b,Vector3.UP*0.012,[0x414a25,0x575532,0x6c6440,0x404829],19)
			_flecks(b,Vector3.UP*0.031,Vector2(0.084,0.057),Vector2(0.019,0.002),38,[0x8c8253,0x47532a,0x545831])
			_pickle(b,Vector3(0.015,0.034,-0.004))
		"a_egusi":
			_carton(b,0xccb68f)
			_piece(b,BASE,0.098,0.067,0.023,0xad8956,12)
			_flecks(b,Vector3.UP*0.036,Vector2(0.071,0.047),Vector2(0.008,0.005),58,[0xc5a477,0xcbad72,0x625b38,0x977444])
			_pickle(b,Vector3(0.012,0.038,0))
		"a_cool_village":
			b.plate(Vector3.ZERO)
			_piece(b,BASE,0.099,0.072,0.022,0xc87c33,12)
			_flecks(b,Vector3.UP*0.035,Vector2(0.080,0.052),Vector2(0.006,0.0015),48,[0xe1a542,0xbb6a2a])
			for i in 5:
				_piece(b,Vector3(-0.026+0.027*cos(i*1.5),0.034,0.032*sin(i*1.5)),
						0.021,0.022,0.019,[0x856133,0x996f43][i%2],6,i)
			for z in [-0.022,0.019]: _plantain(b,Vector3(0.05,0.035,z),0.74)
			_pickle(b,Vector3(-0.009,0.055,0))


## Two separated half rings expose both breakfast fillings and the actual bagel hole.
static func _bagel(b, seeded: bool) -> void:
	b.plate(Vector3.ZERO)
	var bread := 0xb18148 if seeded else 0xd59345
	var filling := 0x735037 if seeded else 0xb56340
	var rings := [[0.024,0.0,CREAM],[0.055,0.0,CRUST],[0.063,0.010,bread],
			[0.060,0.016,CREAM],[0.061,0.027,filling],[0.064,0.034,0xf4d676],
			[0.063,0.042,CREAM],[0.054,0.053,bread],[0.038,0.054,bread],
			[0.020,0.043,bread],[0.018,0.009,CREAM]]
	for side in 2:
		var center := Vector3(0,0.012,0.008 if side==0 else -0.008)
		for i in 7:
			var a := PI*(side+i/7.0)
			var c := PI*(side+(i+1)/7.0)
			for j in rings.size():
				var r: Array = rings[j]
				var s: Array = rings[(j+1)%rings.size()]
				var p := center + Vector3(cos(a)*r[0],r[1],sin(a)*r[0])
				var q := center + Vector3(cos(c)*r[0],r[1],sin(c)*r[0])
				var u := center + Vector3(cos(a)*s[0],s[1],sin(a)*s[0])
				var v := center + Vector3(cos(c)*s[0],s[1],sin(c)*s[0])
				var col := Color.hex((int(s[2]) << 8) | 255).srgb_to_linear()
				b.triangle(p,q,v,col)
				b.triangle(p,v,u,col)
				# Close the two cut ends of each half. The center point is inside the bread section.
				if i==0:
					var mid := center + Vector3(cos(a)*0.04,0.027,sin(a)*0.04)
					b.triangle(mid,p,u,col)
				if i==6:
					var mid := center + Vector3(cos(c)*0.04,0.027,sin(c)*0.04)
					b.triangle(mid,v,q,col)
		if seeded:
			for i in 13:
				var angle := PI*(side+(i+0.5)/13.0)
				var p := center+Vector3(cos(angle)*0.046,0.054,sin(angle)*0.046)
				_flecks(b,p,Vector2(0.003,0.003),Vector2(0.002,0.0012),2,[0x554638,CREAM])


static func _whip(b, at: Vector3, radius: float) -> void:
	for i in 5:
		var scale := 1.0-i*0.17
		var p := at + Vector3(cos(i*1.7)*0.004,i*0.008,sin(i*1.7)*0.004)
		_piece(b,p,radius*scale,radius*scale,0.013,0xffedd0,9)


static func _cafe(id: String, b) -> void:
	match id:
		"a_feisty_bagel": _bagel(b,true)
		"a_cleveland_bagel": _bagel(b,false)
		"a_cranberry_wrap": _wrap(b,0xdfbd78,[0xbd7284,0xa43a53,CREAM,LEAF,0xebbaac])
		"a_veggie_baguette":
			b.strip(Vector3.ZERO,Vector2(0.152,0.056),0.002,0,0xf5e7cd)
			# Both halves keep the same bias cut. The smaller end rings round only the heels.
			var profile := PackedVector2Array([Vector2(-1,0),Vector2(1,0),Vector2(1,0.30),
					Vector2(0.7,0.81),Vector2(0.23,1),Vector2(-0.32,0.98),Vector2(-0.79,0.72)])
			var crust := Color.hex(0xd1934fff).srgb_to_linear()
			var crown := Color.hex(0xe2ac63ff).srgb_to_linear()
			var crumb := Color.hex(0xf0d39aff).srgb_to_linear()
			for half in [-1,1]:
				var center := Vector3(half*0.073,0.002,-half*0.018)
				for lid in [false,true]:
					var base_y := 0.030 if lid else 0.0
					var height := 0.028 if lid else 0.010
					var previous := PackedVector3Array()
					for station in 4:
						var t: float = [0.0,0.10,0.24,1.0][station if half < 0 else 3-station]
						var scale := minf(1.0,0.48+t*2.6)
						var ring := PackedVector3Array()
						for section in profile:
							var z := section.x*0.031*scale
							var x: float = half*(0.067-0.134*t)-0.47*z*t
							ring.append(center+Vector3(x,base_y+section.y*height*scale,z-(0.009 if lid else 0.0)))
						for k in ring.size():
							var n := (k+1)%ring.size()
							if station > 0:
								var tint := crown if k in [3,4] else crust
								b.triangle(previous[k],previous[n],ring[n],tint)
								b.triangle(previous[k],ring[n],ring[k],tint)
						if station in [0,3]:
							for k in range(1,ring.size()-1):
								var tint := crumb if t==1.0 else crust
								if station==0: b.triangle(ring[0],ring[k+1],ring[k],tint)
								else: b.triangle(ring[0],ring[k],ring[k+1],tint)
						previous=ring
				for i in 3:
					var p := center+Vector3((i-1)*0.036,0.009,0.011)
					_piece(b,p,0.033,0.027,0.009,[LEAF,0x91b845,LEAF][i],5,i*0.7)
					_oval(b,p+Vector3(0,0.010,0.010),0.026,0.019,
							[[1,0,TOMATO],[1,0.005,TOMATO]],0xe36c45,6)
				_oval(b,center+Vector3(0.009,0.024,0.018),0.027,0.019,
						[[1,0,0x5e843d],[1,0.005,0x78a147]],0xc7dd82,8)
				b.strip(center+Vector3(-0.028,0.023,0.027),Vector2(0.023,0.003),0.007,0.34,ONION)
				b.strip(center+Vector3(0.028,0.027,0.023),Vector2(0.024,0.003),0.009,-0.30,0x87ae35)
				_flecks(b,center+Vector3(0,0.032,0.027),Vector2(0.030,0.010),Vector2(0.008,0.001),8,[CREAM,0xd7d68e])
				_flecks(b,center+Vector3(0,0.058,-0.010),Vector2(0.034,0.004),Vector2(0.002,0.001),5,[0xbf894b,0xf2cd8e])
				# Shallow diagonal scores across the exposed length of the upper crust.
				for x in [-0.024,0.018]:
					b.strip(center+Vector3(x,0.058,-0.009),Vector2(0.002,0.009),0.001,-0.65,0xbb823f)
		"a_cafe_mocha":
			_oval(b,Vector3.ZERO,0.036,0.036,[[1,0,0xcac5af],[1,0.005,0xe2d7b8],
					[0.30,0.013,0xd0c5aa],[0.53,0.033,0xc0ad8d],[0.87,0.039,0xae8d65],
					[1,0.112,0x946c46],[1.06,0.115,0xdbc9a5]],0x8e633c,12)
			for y in [0.050,0.095]:
				b.strip(Vector3(0.044,y,0),Vector2(0.012,0.004),0.006,0,0xc9b99a)
			b.strip(Vector3(0.054,0.052,0),Vector2(0.003,0.004),0.049,0,0xc9b99a)
			_whip(b,Vector3.UP*0.114,0.034)
			_flecks(b,Vector3.UP*0.143,Vector2(0.013,0.012),Vector2(0.003,0.001),10,[0x95693e])
		"a_smoothie":
			_oval(b,Vector3.ZERO,0.047,0.047,[[0.75,0,0xba6a66],[0.78,0.005,0xbd465a],
					[0.96,0.108,0xb72e4c],[1,0.118,0xc14158],[1.04,0.121,0xf3b0a4]],
					0xb83250,12)
			_whip(b,Vector3.UP*0.122,0.043)


static func _toast(b, at: Vector3, angle: float) -> void:
	_oval(b,at,0.047,0.029,[[0.96,0,0x9b6d3c],[1,0.009,0xaf824b],[0.93,0.010,0xc7a164]],0xf2ddb1,8,angle)


static func _yours(id: String, b) -> void:
	match id:
		"a_notso":
			b.plate(Vector3.ZERO)
			for i in 11:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i)/11)*0.084
				_piece(b,Vector3(p.x,0.012,p.y),0.029,0.023,0.014,0xd1a04c,7,i)
			_flecks(b,Vector3.UP*0.027,Vector2(0.084,0.076),Vector2(0.017,0.007),25,[CHEESE,0xf2ba54])
			_flecks(b,Vector3.UP*0.028,Vector2(0.073,0.068),Vector2(0.005,0.004),26,[0x904a33,0x84412b])
			_piece(b,Vector3(0.002,0.029,0),0.026,0.022,0.022,CREAM)
		"a_tuscan":
			b.plate(Vector3.ZERO)
			_wrap_half(b,Vector3(-0.046,0.013,0.012),-0.32,0xbc7650,[0xc5a478,CHICKEN,0x923e2d,CREAM,LEAF],0.091)
			_wrap_half(b,Vector3(0.013,0.013,0.010),0.18,0xb97043,[0xc5a478,CHICKEN,0x923e2d,CREAM,LEAF],0.091)
			_bowl(b,Vector3(0.059,0.012,-0.047),0.037,0.031,0xe0dec0)
			_flecks(b,Vector3(0.059,0.037,-0.047),Vector2(0.028,0.024),Vector2(0.007,0.002),15,[0xb7be88,CREAM])
		"a_veggie_omelet":
			b.plate(Vector3.ZERO)
			_toast(b,Vector3(-0.059,0.012,0.020),0.4)
			_toast(b,Vector3(-0.055,0.023,-0.029),-0.25)
			var fold := PackedVector2Array([Vector2(-0.013,-0.076),Vector2(0.021,-0.068),
					Vector2(0.057,-0.040),Vector2(0.067,0.007),Vector2(0.046,0.048),
					Vector2(0.009,0.072),Vector2(-0.013,0.072)])
			b.shell(Vector3(0.016,0.012,0),fold,[[1,0,0xd9ae57],[1,0.011,LEAF],
					[1.03,0.017,0xf1cf6e],[0.85,0.031,0xf5d97c]],0xf3d675)
		"a_apple_pie":
			b.plate(Vector3.ZERO)
			var wedge := PackedVector2Array([Vector2(-0.080,-0.054),Vector2(0.014,-0.055),Vector2(-0.019,0.083)])
			b.shell(BASE,wedge,[[1,0,0xbc8649],[1,0.009,0xe4bb7c],[0.96,0.037,0xe3c486],
					[1.04,0.043,0xd1a263],[0.92,0.049,0xeac995]],0xe7cb95)
			for i in 5:
				_piece(b,Vector3(-0.077+i*0.009,0.023,-0.047+i*0.023),0.013,0.010,0.016,0xeddaac,5,i)
			_piece(b,Vector3(0.054,0.012,0.006),0.040,0.037,0.048,0xe0cbaa,10)
			_flecks(b,Vector3(0.052,0.061,0.005),Vector2(0.024,0.022),Vector2(0.003,0.001),14,[0xb59672])
		"a_sliders":
			_carton(b,0xe3b643)
			for i in 4:
				var p := Vector3((i%2-0.5)*0.083,0.010,(i/2-0.5)*0.063)
				_oval(b,p,0.038,0.031,[[0.87,0,CREAM],[1,0.009,0xd6a767],
						[0.94,0.019,BEEF],[1.04,0.021,CHEESE],[0.96,0.023,0x96a257],
						[1,0.028,CREAM],[0.82,0.036,CRUST],[0.57,0.039,0xd99e60]],0xe5ad6d,9)
		"a_napa":
			_bowl(b,Vector3.ZERO,0.109,0.036,0x3b612f,0x494e3e)
			_greens(b,Vector3.UP*0.028,[0x325e2c,0x45843c,0x617736],12)
			_piece(b,Vector3(0,0.046,0),0.056,0.027,0.024,0xc3915f,9,-0.30)
			for i in range(-2,3):
				b.strip(Vector3(i*0.013,0.071,-i*0.002),Vector2(0.002,0.014),0.001,-0.36,0x693c29)
			for i in 5:
				var p := Vector3(cos(i*1.3)*0.071,0.047,sin(i*1.3)*0.050)
				_piece(b,p,0.015,0.011,0.011,0xcf383c,5,i)
			_flecks(b,Vector3.UP*0.049,Vector2(0.084,0.060),Vector2(0.005,0.003),17,[CREAM,0x924e39])


static func build(id: String, b) -> bool:
	match id:
		"a_pani_puri", "a_samosa_ragda", "a_vada_pav", "a_pav_bhaji", "a_biryani", "a_butter_chicken", "a_masala_chai":
			_bombay(id, b)
		"a_pepperoni_extreme", "a_breadsticks", "a_waffle_fries", "a_rascal_burger", "a_roman_wrap", "a_side_salad", "a_pepperoni_slice":
			_rascal(id, b)
		"a_shawarma", "a_falafel", "a_lentil", "a_fattoush", "a_sittoos_combo", "a_baklava":
			_sittoos(id, b)
		"a_plantains", "a_chickpeas", "a_fufu", "a_greens", "a_egusi", "a_cool_village":
			_yum(id, b)
		"a_feisty_bagel", "a_cleveland_bagel", "a_cranberry_wrap", "a_veggie_baguette", "a_cafe_mocha", "a_smoothie":
			_cafe(id, b)
		"a_notso", "a_tuscan", "a_veggie_omelet", "a_apple_pie", "a_sliders", "a_napa":
			_yours(id, b)
		_: return false
	return true
