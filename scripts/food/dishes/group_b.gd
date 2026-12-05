extends RefCounted
## All dimensions are metres. Small servings stay centred above a hand or countertop.

const PAPER := 0xffefd9
const KRAFT := 0xbf946a
const RICE := 0xffedc7
const GREEN := 0x63993d
const TOAST := 0xd79449
const RED := 0xbb4933
const MILK := 0xffe9c7

static func build(id: String, b) -> bool:
	match id:
		"b_pancakes":
			b.plate(Vector3.ZERO)
			for i in 3:
				_piece(b, Vector3(i * 0.003, 0.011 + i * 0.011, 0), 0.072, 0.012, TOAST, 13)
			_scatter(b, 8, 0.049, 0.045, 0.006, 0.005, [0x343459, 0x52577c])
		"b_hamburger":
			b.plate(Vector3.ZERO)
			b.food("burger", Vector3.UP * 0.012)
		"b_tso", "b_tandoor", "b_paneer", "b_tofu":
			_rice_bowl(b, id)
		"b_chicken_bun", "b_original", "b_spicy_deluxe":
			_fillet(b, id)
		"b_scramble", "b_tots":
			b.plate(Vector3.ZERO)
			if id == "b_tots":
				for i in 10:
					var p := _spot(i, 10, 0.072, 0.012)
					_piece(b, p, 0.017, 0.026 + 0.003 * (i % 3), [0xc89343,0xd9a954][i%2], 7)
			else:
				for i in 13:
					_piece(b, _spot(i,13,0.054,0.012) + Vector3.LEFT*0.028, 0.020, 0.017+0.002*(i%3), [0xffdb64,0xf3ce52][i%2])
				_oval(b, Vector3(0.061,0.012,0), Vector2(0.016,0.059), 0.026, 0xad7757, 10)
		"b_pepperoni", "b_cheese_slice", "b_mushroom", "b_whole_cheese", "b_whole_pepp":
			_pizza(b, id)
		"b_alfredo":
			_bowl(b, 0xddd7c3, 0xf4d995)
			for i in 14:
				var p := _spot(i,14,0.066,0.053)
				_penne(b,p, i*2.41)
		"b_chili", "b_noodles", "b_oatmeal", "b_dal", "b_overnight":
			_spoon_food(b, id)
		"b_turkey_swiss", "b_deli_pack", "b_gouda":
			_deli(b, id)
		"b_spring_mix":
			_bowl(b, 0xabae97, GREEN)
			b.food("salad", Vector3.UP * 0.051)
		"b_parfait", "b_fruit_cup":
			_fruit(b, id)
		"b_brownie", "b_cookie", "b_raisin", "b_croissant", "b_muffin":
			_bakery(b, id)
		"b_waffle": _waffle_carton(b)
		"b_nuggets", "b_strips":
			_fried(b, id)
		"b_latte", "b_coffee", "b_cold_brew", "b_smoothie", "b_lemonade", "b_caramel_frappuccino":
			_beverage(b, id)
		"b_boba": _milk_tea(b)
		"b_chips":
			var bag := _rect(0.065, 0.019)
			b.shell(Vector3.ZERO, bag, [[0.90,0,0xd3ac25],[0.82,0.009,0xffda42],
				[1.09,0.071,0xecc439],[0.90,0.128,0xffdc3d],[1,0.137,0xe5b720]], 0xe5b720)
			b.strip(Vector3(0,0.079,0.020),Vector2(0.041,0.001),0.028,0,RED)
			for i in 9:
				b.strip(Vector3((i-4)*0.013,0.136,0),Vector2(0.003,0.018),0.002,0,0xd6ab2d)
		"b_sushi":
			_boat(b, 0.101, 0.065, 0.014, 0x282f32)
			for i in 6:
				var p := Vector3((i%3-1)*0.055,0.012,(floori(i/3.0)-0.5)*0.051)
				b.shell(p,b.circle(9,0.023),[[1,0,0x354539],[1,0.030,0x253a2c],[0.88,0.031,RICE]],RICE)
				b.strip(p+Vector3.UP*0.031,Vector2(0.007,0.005),0.003,i,GREEN)
		"b_barbacoa", "b_pollo", "b_goddess":
			_taco(b,id)
		"b_nachos", "b_guac":
			_chips_and_dip(b,id)
		_:
			return false
	return true

static func _rect(x: float, z: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)])

static func _spot(i: int, count: int, radius: float, height: float) -> Vector3:
	var p := Vector2.from_angle(i*2.39996) * radius * sqrt((i+0.5)/count)
	return Vector3(p.x,height,p.y)

static func _oval(b, at: Vector3, axes: Vector2, height: float, tint: int, sides: int) -> void:
	var shape: PackedVector2Array = b.circle(sides, 1)
	for i in sides:
		shape[i] *= axes
	b.shell(at,shape,[[0.82,0,tint],[1,height*0.47,tint],[0.78,height,tint]],tint)

static func _piece(b, at: Vector3, radius: float, height: float, tint: int, sides := 6) -> void:
	_oval(b,at,Vector2.ONE*radius,height,tint,sides)

static func _scatter(b, count: int, radius: float, y: float, size: float, height: float, colors: Array) -> void:
	for i in count:
		_piece(b,_spot(i,count,radius,y),size,height,colors[i % colors.size()],5)

static func _paper(b, x := 0.092, z := 0.074, tint := PAPER) -> void:
	b.strip(Vector3.ZERO,Vector2(x,z),0.002,0.07,tint)

static func _boat(b, x: float, z: float, height: float, tint: int) -> void:
	b.shell(Vector3.ZERO,_rect(x,z),[[0.84,0,tint],[1,height,tint],[0.96,height+0.001,PAPER],
		[0.84,0.006,PAPER]],PAPER)

static func _bowl(b, color: int, food: int) -> void:
	b.shell(Vector3.ZERO,b.circle(14,0.088),[[0.54,0,color],[1,0.060,color],
		[0.95,0.061,PAPER],[0.89,0.051,color]],food)

static func _rice_bowl(b, id: String) -> void:
	var color: int = {"b_tso":0x9c3b22,"b_tandoor":0xbb422d,"b_paneer":0xe8c36a,"b_tofu":0xa46138}[id]
	_bowl(b, 0xc4aa87 if id == "b_tofu" else 0xe1d6ba, RICE)
	for i in 9:
		var p := _spot(i,9,0.048,0.052) + Vector3.LEFT * 0.013
		if id in ["b_tofu","b_paneer"]:
			b.strip(p,Vector2(0.012,0.015),0.019,i*0.7,color)
			b.strip(p+Vector3.UP*0.019,Vector2(0.007,0.009),0.001,i*0.7,0x955b37)
		else:
			_oval(b,p,Vector2(0.017,0.022),0.022+(i%3)*0.004,color,6 if id=="b_tso" else 5)
	for i in 11:
		var p := _spot(i,11,0.030,0.053) + Vector3.RIGHT*0.048
		b.strip(p,Vector2(0.005,0.0018),0.003,i,RICE if i%3 else 0xd6bd81)
	for i in (8 if id=="b_tofu" else 4):
		var p := _spot(i,8,0.037,0.077)
		b.strip(p,Vector2(0.009,0.002),0.002,i,0x985175 if id=="b_tofu" else GREEN)

static func _fillet(b, id: String) -> void:
	if id=="b_chicken_bun": b.plate(Vector3.ZERO)
	else: _boat(b,0.083,0.075,0.012,0xbfbfba)
	var at := Vector3.UP*0.012
	_piece(b,at,0.053,0.013,0xe2a666,12)
	for i in 2:
		_piece(b,at+Vector3((i-0.5)*0.043,0.014,0.025),0.020,0.004,0x7e913e,8)
	var breading := 0xb86734 if id=="b_spicy_deluxe" else 0xc28b4d
	var edge: PackedVector2Array = b.circle(13,0.058)
	for i in edge.size():
		edge[i] *= Vector2(1.13,0.88)*(1.0+0.085*sin(i*2.2))
	b.shell(at,edge,[[0.83,0.016,breading],[1,0.027,breading],[0.86,0.040,breading]],breading)
	var y := 0.039
	if id!="b_original":
		_piece(b,at+Vector3.UP*y,0.061,0.006,GREEN,9)
		y+=0.006
	if id=="b_spicy_deluxe":
		_piece(b,at+Vector3.UP*y,0.053,0.006,RED,11)
		b.strip(at+Vector3.UP*(y+0.006),Vector2(0.043,0.044),0.003,0.34,0xf5d691)
		y+=0.009
	b.shell(at+Vector3.UP*y,b.circle(13,0.056),[[1,0,0xe8b675],[0.91,0.013,TOAST],[0.61,0.024,0xd9984e]],0xe7a95d)

static func _pizza(b, id: String) -> void:
	var whole := id.begins_with("b_whole")
	var crust := PackedVector2Array([Vector2(-0.076,-0.068),Vector2(0.076,-0.068),Vector2(0,0.092)])
	var y := 0.004
	if whole:
		_boat(b,0.149,0.149,0.025,KRAFT)
		crust=b.circle(18,0.137)
		y=0.008
	else:
		_paper(b)
	b.shell(Vector3.UP*y,crust,[[1,0,0xc68a44],[1,0.012,0xddae66],[0.94,0.014,RED],[0.89,0.015,0xf6cc72]],0xf7ca68)
	if not whole: b.strip(Vector3(0,y+0.014,-0.063),Vector2(0.072,0.007),0.009,0,TOAST)
	var n := 14 if whole else 5
	for i in n:
		var p := _spot(i,n,0.107,y+0.016)
		if not whole:
			p=Vector3([-0.033,0.033,0.0,-0.016,0.0][i],y+0.016,[-0.040,-0.038,-0.019,0.004,0.039][i])
		if id=="b_mushroom":
			_oval(b,p,Vector2(0.015,0.009),0.005,0xb18965,6)
			b.strip(p+Vector3.FORWARD*0.008,Vector2(0.004,0.007),0.005,0,0xe9cfa8)
		elif id in ["b_pepperoni","b_whole_pepp"]:
			_piece(b,p,0.014,0.004,0xb7412f,7)
		else:
			_oval(b,p,Vector2(0.009,0.006),0.002,0xe9a849,5)

## An open oblique pasta tube. Its hollow ends remain visible above the sauce.
static func _penne(b, at: Vector3, angle: float) -> void:
	var rings := []
	for end in [-1,1]:
		var row := PackedVector3Array()
		for i in 6:
			var theta := i*TAU/6
			var v := Vector3(end*0.014 + cos(theta)*0.003,0.008+sin(theta)*0.006,cos(theta)*0.006)
			row.append(at+v.rotated(Vector3.UP,angle))
		rings.append(row)
	var color := Color("#f4d896").srgb_to_linear()
	for i in 6:
		var j := (i+1)%6
		b.triangle(rings[0][i],rings[1][i],rings[1][j],color)
		b.triangle(rings[0][i],rings[1][j],rings[0][j],color)


static func _spoon_food(b, id: String) -> void:
	var broth: int = {"b_chili":0x9d4630,"b_noodles":0xe4af62,"b_oatmeal":0xddc59b,
		"b_dal":0xe7af36,"b_overnight":0xd9c2a3}[id]
	if id=="b_overnight":
		b.shell(Vector3.ZERO,b.circle(12,0.058),[[0.77,0,0xede4ca],[1,0.051,0xe2d4bf],
			[1.04,0.054,0xedeee0],[0.96,0.052,0xcab899]],broth)
	else:
		_bowl(b,0xdbd1b5,broth)
	match id:
		"b_chili":
			for i in 18:
				_oval(b,_spot(i,18,0.066,0.051),Vector2(0.011,0.007),0.007,[0x923b32,0x53352e,0xd48b58][i%3],6)
		"b_noodles":
			for i in 8:
				var p := _spot(i,8,0.060,0.052)
				b.strip(p,Vector2(0.015,0.0025),0.003,i*0.7,0xf9db87)
				var joint := Vector2.from_angle(i*0.7)*0.015
				b.strip(p+Vector3(joint.x,0,joint.y),Vector2(0.009,0.0025),0.003,i*0.7+0.7,0xf9db87)
				_piece(b,p+Vector3.FORWARD*0.008,0.006,0.007,[0xf18f44,0xe9c68f][i%2],5)
		"b_dal":
			_scatter(b,17,0.067,0.052,0.005,0.003,[0xf3c03f,0xe49e2a,0xf0bd57])
			for i in 6:
				b.strip(_spot(i,6,0.050,0.054),Vector2(0.005,0.002),0.002,i,0x66502b)
		_:
			var spread := 0.049 if id=="b_overnight" else 0.067
			for i in 19:
				b.strip(_spot(i,19,spread,0.053),Vector2(0.005,0.0025),0.003,i,0xcab087)
			if id=="b_overnight":
				_scatter(b,4,0.029,0.055,0.008,0.007,[0x483f63,0xba4e55])

static func _deli(b, id: String) -> void:
	if id=="b_gouda":
		_paper(b)
		b.shell(Vector3.UP*0.003,_rect(0.054,0.046),[[0.86,0,TOAST],[1,0.013,0xe8bf83],
			[0.94,0.026,0xffd66f],[1.03,0.030,0xedaf46],[0.97,0.035,0xb66545],
			[1,0.044,0xf0bc79],[0.86,0.062,0xd1985a]],0xe1ad6b)
		for i in 3:
			b.strip(Vector3((i-1)*0.022,0.065,0),Vector2(0.002,0.025),0.001,0.4,0xc99253)
		return
	var pack := id=="b_deli_pack"
	if pack: _boat(b,0.092,0.070,0.022,KRAFT)
	else: b.plate(Vector3.ZERO)
	for i in 2:
		var shape := PackedVector2Array([Vector2(-0.040,-0.054),Vector2(0.040,-0.054),Vector2(-0.040,0.054)])
		for j in 3:
			shape[j]=shape[j].rotated(i*PI)
		b.shell(Vector3((i-0.5)*0.076,0.013,0),shape,[[0.97,0,TOAST],[1,0.013,0xe5be87],
			[1.06,0.021,0xc58f7c],[0.97,0.025,0xf5d48a],[1.08,0.029,GREEN],
			[1,0.034,0xb88b57],[0.97,0.046,0xe5c494]],0xebd4ad)
	if pack:
		b.strip(Vector3(0,0.060,0),Vector2(0.013,0.055),0.002,0.1,0xe2d2ab)
		b.strip(Vector3(0,0.062,-0.018),Vector2(0.010,0.007),0.001,0.1,0x528673)

static func _fruit(b, id: String) -> void:
	var parfait := id=="b_parfait"
	var tint := MILK if parfait else 0xdebb85
	b.shell(Vector3.ZERO,b.circle(12,0.055),[[0.7,0,0xded8c7],[0.79,0.024,tint],
		[0.87,0.042,0xb86b78 if parfait else 0xf3ba78],[1,0.067,tint],[1.04,0.071,PAPER]],tint)
	var colors := [0xc75656,0x5a5078,0xe9ac68] if parfait else [0xad473e,0xabbc52,0xf39a3f,0x574b70,0xc44742]
	for i in 11:
		var p := _spot(i,11,0.036 if parfait else 0.046,0.071)
		if i%3==0:
			b.strip(p,Vector2(0.010,0.007),0.010,i,colors[i%colors.size()])
		else:
			_piece(b,p,0.009,0.009 + (i%2)*0.005,colors[i%colors.size()],6)

static func _bakery(b, id: String) -> void:
	_paper(b,0.083,0.071)
	match id:
		"b_croissant": b.croissant(Vector3.UP*0.003)
		"b_brownie":
			b.shell(Vector3.UP*0.003,_rect(0.049,0.045),[[1,0,0x532e28],[1,0.025,0x683c30],
				[0.98,0.031,0x875444]],0x774737)
			for i in 9:
				b.strip(_spot(i,9,0.039,0.034),Vector2(0.010,0.001),0.001,i,0x4a302a)
		"b_muffin":
			var pleats: PackedVector2Array = b.circle(20,0.036)
			for i in range(0,20,2): pleats[i]*=0.91
			b.shell(Vector3.UP*0.003,pleats,[[0.79,0,KRAFT],[1,0.039,0xc4a27a]],0xebba72)
			_piece(b,Vector3.UP*0.040,0.048,0.028,TOAST,13)
			_scatter(b,8,0.031,0.067,0.004,0.004,[0x393551,0x534263])
		_:
			var raisin := id=="b_raisin"
			_oval(b,Vector3.UP*0.003,Vector2(0.051,0.048 if raisin else 0.052),0.011,0xbb8b53 if raisin else 0xd5a468,13)
			_scatter(b,9 if raisin else 7,0.037,0.014,0.005,0.005 if raisin else 0.003,[0x573c31,0x49342f])
			if raisin:
				for i in 9: b.strip(_spot(i,9,0.042,0.014),Vector2(0.005,0.002),0.001,i,0xe1be86)

static func _quad(b, a: Vector3, c: Vector3, d: Vector3, e: Vector3, color: Color) -> void:
	b.triangle(a, c, d, color)
	b.triangle(a, d, e, color)

static func _waffle_carton(b) -> void:
	_boat(b, 0.056, 0.031, 0.060, 0xfaf6ed)
	b.strip(Vector3(0, 0.033, 0.029), Vector2(0.017, 0.0007), 0.004, 0, RED)
	# Fan the oval slices out of the carton, as in the medium fries product photo.
	_waffle_slice(b, Vector3(-0.022, 0.068, -0.010), Vector3(-0.43, -0.28, 0.33))
	_waffle_slice(b, Vector3(0.021, 0.071, -0.008), Vector3(-0.29, 0.31, -0.35))
	_waffle_slice(b, Vector3(0.001, 0.062, 0.004), Vector3(-0.33, 0.18, 0.25))

static func _waffle_point(uv: Vector2, depth: float) -> Vector3:
	# Round the corners of the grid into the elliptical edge of a potato slice.
	return Vector3(0.032 * uv.x * sqrt(1.0 - 0.5 * uv.y * uv.y),
		0.041 * uv.y * sqrt(1.0 - 0.5 * uv.x * uv.x), depth)

static func _waffle_slice(b, at: Vector3, angles: Vector3) -> void:
	var pose := Transform3D(Basis.from_euler(angles), at)
	var gold := Color("#f2c771").srgb_to_linear()
	var toast := Color("#bc853b").srgb_to_linear()
	var corners := [Vector2(-1,-1), Vector2(-1,1), Vector2(1,1), Vector2(1,-1)]
	for y in 3:
		for x in 3:
			var center := Vector2(x-1, y-1) * (2.0/3.0)
			var outer := PackedVector3Array()
			var inner := PackedVector3Array()
			var back := pose.basis.z * -0.004
			for corner: Vector2 in corners:
				outer.append(pose * _waffle_point(center + corner / 3.0, 0.003))
				inner.append(pose * _waffle_point(center + corner * Vector2(0.19, 0.18), 0.002))
			for k in 4:
				var j := (k + 1) % 4
				_quad(b, outer[k], outer[j], inner[j], inner[k], gold)
				_quad(b, inner[k]+back, inner[j]+back, outer[j]+back, outer[k]+back, gold)
				_quad(b, inner[k], inner[j], inner[j]+back, inner[k]+back, toast)
				if (k==0 and x==0) or (k==1 and y==2) or (k==2 and x==2) or (k==3 and y==0):
					_quad(b, outer[j], outer[k], outer[k]+back, outer[j]+back, toast)

static func _fried(b, id: String) -> void:
	_boat(b,0.077,0.051,0.018,0xf1e8d8)
	b.strip(Vector3(0,0.015,0.049),Vector2(0.029,0.001),0.004,0,RED)
	match id:
		"b_nuggets":
			for i in 8:
				var p := Vector3(((i%4)-1.5)*0.031,0.009,(floori(i/4.0)-0.5)*0.036)
				_oval(b,p,Vector2(0.018,0.015+(i%3)*0.002),0.021+(i%2)*0.006,[0xbe8545,0xd9984c][i%2],7)
		"b_strips":
			for i in 3:
				var p := Vector3((i-1)*0.039,0.009,0)
				var crust: PackedVector2Array = b.circle(9,1)
				for j in 9:
					crust[j]*=Vector2(0.016+crust[j].y*0.006,0.044-i*0.003)
				b.shell(p,crust,[[0.78,0,TOAST],[1,0.013,0xb77c3c],[0.70,0.026,0xd6a15f]],0xdfab62)

static func _tea_panel_point(a: Vector3, c: Vector3, row: int, uv: Vector2) -> Vector3:
	var height := (row + uv.y) * 0.014
	return a.lerp(c, uv.x) * (0.030 + 0.12 * height) + Vector3.UP * height

## Build each pearl into a cup facet so the milk and pearl share an exact silhouette.
static func _milk_tea(b) -> void:
	var tea := Color("#c9a17d").srgb_to_linear()
	var pearl := Color("#493736").srgb_to_linear()
	var sides := 12
	var h := 0.145
	var rim := 0xe8e0ca
	var ring: PackedVector2Array = b.circle(sides, 1.0)
	var border := [Vector2(0,0),Vector2(0.5,0),Vector2(1,0),Vector2(1,0.5),
		Vector2(1,1),Vector2(0.5,1),Vector2(0,1),Vector2(0,0.5)]
	for face in sides:
		var a := Vector3(ring[face].x, 0, ring[face].y)
		var next := (face+1) % sides
		var c := Vector3(ring[next].x, 0, ring[next].y)
		b.triangle(Vector3.ZERO, c * 0.030, a * 0.030, tea)
		for row in 2:
			var offset := Vector2(0.5 + 0.09*sin(face*2.4+row*3.0), 0.5+0.10*cos(face+row))
			var outer := PackedVector3Array()
			var inner := PackedVector3Array()
			for uv: Vector2 in border:
				var disk := offset + (uv-Vector2(0.5,0.5)).normalized() * Vector2(0.30,0.31)
				outer.append(_tea_panel_point(a, c, row, uv))
				inner.append(_tea_panel_point(a, c, row, disk))
			for k in 8:
				var j := (k+1)%8
				_quad(b, outer[k], outer[j], inner[j], inner[k], tea)
			for k in range(1,7):
				b.triangle(inner[0], inner[k], inner[k+1], pearl)
	# The bottom ring meets the decorated panels along their shared top edge.
	b.shell(Vector3.ZERO,ring,[[0.03336,0.028,0xc9a17d],[0.044,h-0.004,0xc9a17d],
		[0.046,h,rim],[0.042,h+0.001,rim]],0xc9a17d)
	_piece(b, Vector3(0.015,h,0), 0.006, 0.049, 0x493b3d, 8)

static func _beverage(b, id: String) -> void:
	var iced := id in ["b_smoothie","b_cold_brew","b_lemonade","b_caramel_frappuccino"]
	var liquid: int = {"b_smoothie":0xf8b92d,"b_cold_brew":0x58382c,
		"b_lemonade":0xf1db82,"b_caramel_frappuccino":0xd29d71,"b_latte":0xc08d5e,"b_coffee":0x422e28}[id]
	var edge := 0xe8e0ca if iced else PAPER
	var h := 0.145 if iced else 0.131
	b.shell(Vector3.ZERO,b.circle(14,0.045),[[0.66,0,edge],[0.71,0.012,liquid if iced else edge],
		[0.85,0.057,liquid if iced else 0xb18c62],[0.94,0.098,liquid if iced else 0xb18c62],
		[1,h-0.003,liquid if iced else edge],[1.035,h,edge],[0.94,h+0.001,edge]],liquid)
	match id:
		"b_latte":
			for i in 5:
				_oval(b,Vector3(0,h+0.002,(i-2)*0.008),Vector2(0.021-i*0.003,0.005),0.001,MILK,8)
		"b_coffee":
			b.shell(Vector3.UP*h,b.circle(14,0.047),[[1,0,0xe9e3d3],[0.97,0.004,PAPER],
				[0.85,0.010,PAPER]],0xf7f0df)
			b.strip(Vector3(0,h+0.010,0.031),Vector2(0.009,0.003),0.001,0,0x43382e)
		"b_cold_brew":
			for i in 5:
				b.strip(_spot(i,5,0.030,h+0.001),Vector2(0.009,0.008),0.006,i,0xba9f85)
		"b_lemonade":
			for i in 7:
				b.strip(_spot(i,7,0.030,h+0.001),Vector2(0.007,0.009),0.005+i%3*0.001,i,0xffedb8)
			_piece(b,Vector3(-0.015,h+0.005,0.004),0.003,0.037,RED,8)
		"b_caramel_frappuccino":
			for i in 4:
				_piece(b,Vector3(0.003*cos(i),h+i*0.008,0.004*sin(i)),0.039-i*0.008,0.013,MILK,12)
				b.strip(Vector3(0,h+0.012+i*0.008,0.004*sin(i)),Vector2(0.025-i*0.005,0.002),0.002,i*0.5,0xb67537)
			_piece(b,Vector3(-0.028,h+0.004,0),0.003,0.052,0x307855,7)
		"b_smoothie":
			b.shell(Vector3.UP*h,b.circle(14,0.044),[[1,0,edge],[0.91,0.009,0xf9cd59],
				[0.52,0.017,0xfaca4b]],0xfacf62)
			_piece(b,Vector3(-0.011,h+0.017,0),0.003,0.039,GREEN,7)


## Sweep a folded tortilla along the taco; the open mouth exposes its filling.
static func _shell(b, width: float, length: float, height: float, tint: int) -> void:
	var previous := PackedVector3Array()
	var color := Color.hex((tint<<8)|255).srgb_to_linear()
	for j in 6:
		var x := (float(j)/2.5-1.0)*length
		var rise := 0.37+0.63*sin(j*PI/5)
		var row := PackedVector3Array()
		for i in 9:
			var angle := PI*i/8
			row.append(Vector3(x,0.008+(1-sin(angle))*height*rise,cos(angle)*width))
		if j>0:
			for i in 8:
				b.triangle(previous[i],row[i],row[i+1],color)
				b.triangle(previous[i],row[i+1],previous[i+1],color)
				# Both faces are visible along the folded rim.
				b.triangle(previous[i],row[i+1],row[i],color)
				b.triangle(previous[i],previous[i+1],row[i+1],color)
		previous=row

static func _taco(b, id: String) -> void:
	_boat(b,0.092,0.055,0.014,KRAFT)
	var hard := id=="b_pollo"
	_shell(b,0.031 if hard else 0.036,0.072,0.059 if hard else 0.049,0xe2a943 if hard else 0xe8c689)
	if id=="b_goddess":
		_shell(b,0.029,0.070,0.061,0xd8a951)
	for i in 9:
		var p := Vector3((i-4)*0.014,0.029,0.009*sin(i*1.8))
		if id=="b_barbacoa":
			b.strip(p,Vector2(0.013,0.0055),0.011,i*0.4,0x854b32)
			b.strip(p+Vector3.UP*0.009,Vector2(0.008,0.0025),0.004,i,0xb48468)
		elif id=="b_pollo":
			b.strip(p,Vector2(0.009,0.010),0.016,i*0.3,0xb87946)
		else:
			_piece(b,p,0.009,0.011,0x4d3938,5)
		var garnish: int = [GREEN,0xf5e5c5][i%2]
		if hard: garnish=[RED,0xf1bd62][i%2]
		if id=="b_goddess": garnish=[0x9ab343,0x697e38][i%2]
		b.strip(p+Vector3(0.002,0.014,-0.004),Vector2(0.008,0.003),0.003,i,garnish)

static func _chips_and_dip(b, id: String) -> void:
	_boat(b,0.109,0.074,0.020,KRAFT)
	var dip := id=="b_guac"
	for i in 10:
		var p := _spot(i,10,0.058,0.008+(i%3)*0.006)
		if dip: p.x-=0.030
		var shape: PackedVector2Array = b.circle(3,0.029)
		for j in 3: shape[j]=shape[j].rotated(i*0.48)
		b.shell(p,shape,[[0.99,0,0xc59943],[1,0.004,0xe9bf61]],0xf0c971)
		if not dip:
			_oval(b,p+Vector3.UP*0.005,Vector2(0.015,0.010),0.004,MILK,5)
			b.strip(p+Vector3.UP*0.010,Vector2(0.005,0.004),0.003,i,[RED,GREEN][i%2])
	if dip:
		var p := Vector3(0.059,0.008,0)
		b.shell(p,b.circle(12,0.033),[[0.69,0,PAPER],[1,0.027,0xd5c6ac],[0.93,0.028,PAPER]],0x85a44a)
		for i in 6:
			_piece(b,p+_spot(i,6,0.023,0.027),0.008,0.008,[0x94ab52,0x738b3f][i%2],5)

