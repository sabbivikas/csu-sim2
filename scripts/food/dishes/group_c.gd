extends RefCounted
## Metres, y-up. The calling builder owns the surface and shared vertex-colour material.
const PAPER := 0xfff1d6
const KRAFT := 0xbc915f
const BREAD := 0xd99a53
const CREAM := 0xffebc9
const CHEESE := 0xe9b758
const RED := 0xbb4232
const LEAF := 0x689240
const BEEF := 0x714431


static func build(id: String, b) -> bool:
	match id:
		"c_steak_philly", "c_black_forest_ham", "c_meatball_sub", "c_bmt": _sub(b, id)
		"c_chicken_nachos": _nachos(b)
		"c_footlong_club": _footlong(b)
		"c_cookie_box": _cookies(b)
		"c_iced_coffee", "c_bacon_egg_bagel", "c_hash_browns", "c_loaded_hash", "c_avocado_toast", "c_strawberry_donut":
			_dunkin(b, id)
		"c_personal_pan", "c_breadsticks", "c_cinnamon_sticks", "c_boneless_wings", "c_mini_rolls", "c_dinner_box":
			_pizza_hut(b, id)
		"c_jumbo_pretzel", "c_flammenkuchen", "c_stroganoff", "c_bratwurst", "c_goulash", "c_pierogi":
			_hof(b, id)
		"c_moes_meat", "c_moes_margherita", "c_sourdough_pretzel", "c_waffle_basket", "c_gyro", "c_mozz_triangles":
			_moes(b, id)
		"c_cassata", "c_sfogliatelle", "c_cannoli", "c_lobster_tail", "c_tiramisu", "c_cream_puff":
			_corbos(b, id)
		_: return false
	return true


static func _oval(b, at: Vector3, x: float, z: float, rings: Array, cap: int, sides := 10, angle := 0.0) -> void:
	var outline := PackedVector2Array()
	for i in sides:
		outline.append((Vector2.from_angle(i * TAU / sides) * Vector2(x, z)).rotated(angle))
	b.shell(at, outline, rings, cap)


static func _morsel(b, at: Vector3, x: float, z: float, h: float, color: int, angle := 0.0, sides := 7) -> void:
	_oval(b, at, x, z, [[0.86,0,color],[1,h*0.55,color],[0.66,h,color]], color, sides, angle)


static func _carton(b, x: float, z: float, wall: float, color := KRAFT) -> void:
	var outline := PackedVector2Array([Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)])
	b.shell(Vector3.ZERO, outline, [[0.90,0,color],[1,wall,color],[0.98,wall,PAPER],[0.89,0.003,PAPER]], PAPER)


static func _paper(b, x: float, z: float) -> void:
	b.strip(Vector3.ZERO, Vector2(x,z), 0.002, -0.05, PAPER)


static func _sub(b, id: String) -> void:
	_paper(b, 0.098, 0.058)
	var roll := PackedVector2Array([Vector2(-0.080,-0.020),Vector2(-0.069,-0.031),
		Vector2(0.067,-0.031),Vector2(0.080,-0.022),Vector2(0.081,0.018),
		Vector2(0.069,0.032),Vector2(-0.068,0.031),Vector2(-0.081,0.018)])
	b.shell(Vector3.UP*0.002, roll, [[0.91,0,BREAD],[1,0.012,BREAD],[0.99,0.020,CREAM]], CREAM)
	for i in 4:
		var x := (i-1.5)*0.037
		match id:
			"c_meatball_sub":
				_morsel(b, Vector3(x,0.019,0.007), 0.023, 0.026, 0.034, 0xa03c27, i)
				_morsel(b, Vector3(x-0.005,0.042,0.015), 0.015, 0.014, 0.006, CREAM)
			"c_steak_philly":
				_morsel(b, Vector3(x,0.019,0.008), 0.026, 0.027, 0.025, BEEF, i, 6)
				b.strip(Vector3(x,0.041,0.012), Vector2(0.018,0.011),0.003,0.4,CREAM)
			_:
				_morsel(b,Vector3(x,0.020,0.008),0.027,0.029,0.007,LEAF,i,6)
				_morsel(b,Vector3(x,0.027,0.014),0.022,0.021,0.005,RED)
				_morsel(b,Vector3(x,0.031,0.010),0.023,0.028,0.013,0xd99083,-0.3)
				if id == "c_bmt":
					_morsel(b,Vector3(x+0.006,0.042,0.012),0.019,0.022,0.005,0xa24937,0.0,5)
	var lid_y := 0.049 if id == "c_meatball_sub" else 0.044
	b.shell(Vector3(0,lid_y,-0.011),roll,[[0.98,0,CREAM],[1,0.010,BREAD],[0.90,0.021,BREAD],[0.69,0.026,0xe1ad6c]],0xdfaa69)
	for i in 3:
		b.strip(Vector3((i-1)*0.042,lid_y+0.026,-0.012),Vector2(0.002,0.014),0.001,0.5,0xbc834c)


static func _nachos(b) -> void:
	_carton(b,0.090,0.076,0.016,PAPER)
	for i in 11:
		var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.020
		_oval(b,Vector3(p.x,0.004+i*0.001,p.y),0.030,0.026,[[1,0,0xac6426],[1,0.003,0xea9836]],0xe99832,3,i)
		if i % 2 == 0:
			_morsel(b,Vector3(p.x,0.009+i*0.001,p.y),0.016,0.012,0.010,0xc99460,i)
		b.strip(Vector3(p.x,0.020+i*0.001,p.y),Vector2(0.014,0.003),0.002,0.4*i,RED if i%2 else CHEESE)


static func _cookies(b) -> void:
	_carton(b,0.091,0.053,0.024)
	for i in 6:
		var p := Vector3((i%3-1)*0.053,0.005+(i%2)*0.003,(floori(i/3.0)-0.5)*0.040)
		_morsel(b,p,0.029,0.026,0.009,BREAD,0.0,10)
		for j in 3:
			var spot := Vector2.from_angle(j*2.2+i)*0.013
			_oval(b,p+Vector3(spot.x,0.009,spot.y),0.004,0.003,[[1,0,BEEF],[0.8,0.001,BEEF]],BEEF,4,j)


## Follow an open rope centreline with hexagonal cross-sections in a vertical plane.
static func _rope(b, points: PackedVector3Array, radius: float, color: int, top := -1) -> void:
	var prev := PackedVector3Array()
	var shade := Color.hex((color << 8) | 255).srgb_to_linear()
	var glaze := Color.hex(((color if top == -1 else top) << 8) | 255).srgb_to_linear()
	for i in points.size():
		var tangent := points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]
		var side := Vector3(-tangent.z,0,tangent.x).normalized()
		var row := PackedVector3Array()
		for j in 8:
			var angle := j*TAU/8
			row.append(points[i]+radius*(side*cos(angle)+Vector3.UP*sin(angle)))
		for j in 8:
			var k := (j+1)%8
			var face := glaze if j in [0,1,2,3] else shade
			if i > 0:
				b.triangle(prev[j],prev[k],row[k],face)
				b.triangle(prev[j],row[k],row[j],face)
			if i == 0: b.triangle(points[i],row[k],row[j],shade)
			if i == points.size()-1: b.triangle(points[i],row[j],row[k],shade)
		prev = row


static func _ring(b, y: float, radius: float, width: float, color: int, icing: int) -> void:
	var points := PackedVector3Array()
	for i in 17:
		points.append(Vector3(cos(i*TAU/16)*radius,y,sin(i*TAU/16)*radius))
	_rope(b,points,width,color,icing)


static func _dunkin(b, id: String) -> void:
	match id:
		"c_iced_coffee":
			_oval(b,Vector3.ZERO,0.047,0.047,[[0.69,0,0xb69b7e],[0.72,0.009,0xc4a78b],
				[1,0.142,0x653426],[1.04,0.146,0xd6c9ad],[1.02,0.150,0xf0d9be]],0x663726,12)
			for i in 5:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.013
				b.strip(Vector3(p.x,0.150,p.y),Vector2(0.009,0.007),0.006,i,0xbe936e)
		"c_bacon_egg_bagel":
			_paper(b,0.070,0.067)
			_ring(b,0.017,0.037,0.015,BREAD,BREAD)
			_morsel(b,Vector3.UP*0.028,0.051,0.048,0.014,CREAM)
			b.strip(Vector3.UP*0.043,Vector2(0.038,0.038),0.003,0.42,CHEESE)
			for i in [-1,1]:
				b.strip(Vector3(0,0.046,i*0.022),Vector2(0.056,0.008),0.005,i*0.18,0xa84e36)
			_ring(b,0.060,0.036,0.016,BREAD,0xdd9d55)
		"c_hash_browns", "c_loaded_hash":
			var loaded := id == "c_loaded_hash"
			var y := 0.055 if loaded else 0.005
			if loaded:
				_oval(b,Vector3.ZERO,0.049,0.049,[[0.66,0,PAPER],[1,0.060,PAPER],[0.96,0.062,CREAM],[0.91,y,PAPER]],CHEESE)
			else:
				_carton(b,0.064,0.040,0.014,PAPER)
			for i in 6:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*(0.012 if loaded else 0.016)
				var at := Vector3(p.x,y+i*0.001,p.y)
				_morsel(b,at,0.022,0.016,0.010,0xd6953c,i)
				b.strip(at+Vector3.UP*0.010,Vector2(0.009,0.003),0.002,i,0xae512e if loaded else 0xbd7937)
				if loaded: b.strip(at+Vector3(0.002,0.011,0.002),Vector2(0.012,0.004),0.002,0.3,CHEESE)
		"c_avocado_toast":
			_paper(b,0.086,0.052)
			_oval(b,Vector3.UP*0.002,0.076,0.041,[[0.96,0,0x9d663c],[1,0.012,BREAD],[0.91,0.014,CREAM]],CREAM)
			_morsel(b,Vector3.UP*0.016,0.069,0.035,0.006,0x9faa4a)
			for i in 9:
				var at := Vector3(cos(i*2.4)*sqrt(float(i))*0.021,0.022,sin(i*2.4)*sqrt(float(i))*0.010)
				b.strip(at,Vector2(0.009,0.005),0.004,i,0xa54c36)
				b.strip(at+Vector3(0.006,0.002,0.006),Vector2(0.002,0.001),0.001,i,CREAM)
		"c_strawberry_donut":
			_paper(b,0.065,0.062)
			_ring(b,0.020,0.037,0.018,BREAD,0xe58aa7)
			for i in 16:
				var a := i*TAU/16
				var r := 0.037+0.005*cos(i*2)
				b.strip(Vector3(cos(a)*r,0.037,sin(a)*r),Vector2(0.004,0.0013),0.0015,i,[0xeecc54,0xefeee0,0x734936,0x64a9bc][i%4])


static func _dip(b, at: Vector3, r: float, color: int) -> void:
	_oval(b,at,r,r,[[0.78,0,PAPER],[1,0.020,PAPER],[0.90,0.021,CREAM],[0.84,0.017,PAPER]],color,9)


static func _pizza_hut(b, id: String) -> void:
	match id:
		"c_personal_pan":
			_carton(b,0.086,0.086,0.019)
			_oval(b,Vector3.UP*0.003,0.076,0.076,[[0.94,0,0xaa6232],[1,0.018,BREAD],
				[0.91,0.022,BREAD],[0.83,0.018,RED]],CHEESE,16)
			for i in 7:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.021
				_morsel(b,Vector3(p.x,0.021,p.y),0.013,0.012,0.003,RED,i)
		"c_breadsticks", "c_cinnamon_sticks":
			var sweet := id == "c_cinnamon_sticks"
			_carton(b,0.094,0.064,0.016)
			for i in 5:
				for j in (2 if sweet else 1):
					var z := (j-0.5)*0.048 if sweet else 0.0
					var at := Vector3(-0.070+i*0.025,0.004,z)
					var half_z := 0.023 if sweet else 0.048
					b.strip(at,Vector2(0.0118,half_z),0.012,0,BREAD)
					b.strip(at+Vector3.UP*0.012,Vector2(0.010,half_z*0.98),0.003,0,0xb47744 if sweet else 0xe6b571)
					for k in 2:
						b.strip(at+Vector3((k-0.5)*0.007,0.015,(k-0.5)*half_z),Vector2(0.0013,0.003),0.001,0.8,CREAM if sweet else 0x858246)
			_dip(b,Vector3(0.061,0.004,0),0.020,CREAM if sweet else RED)
		"c_boneless_wings":
			_oval(b,Vector3.ZERO,0.086,0.070,[[0.73,0,0x564c46],[1,0.030,0x3c3431],[0.93,0.032,0x645a54],[0.78,0.012,0x443d39]],0x493c35)
			for i in 8:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.018
				_morsel(b,Vector3(p.x,0.013+i%3*0.003,p.y),0.024,0.017,0.024,0xbb6533,i)
				_morsel(b,Vector3(p.x+0.003,0.032+i%3*0.003,p.y),0.011,0.008,0.005,0xcc8346,i,5)
		"c_mini_rolls":
			_carton(b,0.104,0.054,0.024)
			for i in 10:
				var at := Vector3((i%5-2)*0.037,0.003,(floori(i/5.0)-0.5)*0.041)
				_oval(b,at,0.019,0.020,[[0.93,0,BREAD],[1,0.022,BREAD],[0.82,0.025,CREAM]],CREAM,7)
				var prev_left := at+Vector3(0.001,0.0255,0)
				var prev_right := at+Vector3(0.002,0.0255,0)
				var spice := Color.hex(0x9e693eff).srgb_to_linear()
				for j in range(1,10):
					var a := j*0.82
					var axis := Vector3(cos(a),0,sin(a))
					var center := at+Vector3.UP*0.0255+axis*(0.001+j*0.0011)
					var left := center-axis*0.001
					var right := center+axis*0.001
					b.triangle(prev_left,prev_right,right,spice)
					b.triangle(prev_left,right,left,spice)
					prev_left = left
					prev_right = right
		"c_dinner_box":
			_carton(b,0.184,0.086,0.025)
			for side in [-1,1]:
				var at := Vector3(side*0.115,0.004,0)
				_oval(b,at,0.058,0.058,[[0.95,0,BREAD],[1,0.012,BREAD],[0.86,0.016,BREAD]],CHEESE,12)
				for i in 6:
					_oval(b,at+Vector3((i%2-0.5)*0.035,0.016,(floori(i/2.0)-1)*0.028),0.011,0.011,
						[[1,0,RED],[1,0.002,RED]],RED if side<0 else BEEF,5)
			for i in 5:
				b.strip(Vector3((i-2)*0.018,0.005,-0.033),Vector2(0.008,0.030),0.013,0,BREAD)
			for i in 8:
				_morsel(b,Vector3((i%4-1.5)*0.022,0.004,(floori(i/4.0))*0.022+0.022),0.013,0.011,0.014,0xbc6937,i,5)


static func _footlong(b) -> void:
	_paper(b,0.166,0.058)
	var bread := PackedVector2Array([Vector2(-0.152,-0.017),Vector2(-0.143,-0.031),Vector2(0.142,-0.031),
		Vector2(0.152,-0.017),Vector2(0.152,0.019),Vector2(0.141,0.031),Vector2(-0.141,0.031),Vector2(-0.152,0.018)])
	b.shell(Vector3.UP*0.002,bread,[[0.98,0,BREAD],[1,0.017,BREAD],[1,0.020,CREAM]],CREAM)
	for i in 6:
		var x := (i-2.5)*0.046
		_morsel(b,Vector3(x,0.022,0.008),0.027,0.028,0.008,LEAF,i,5)
		b.strip(Vector3(x,0.030,0.008),Vector2(0.026,0.026),0.004,0.12,0xdb9c8c)
		b.strip(Vector3(x,0.034,0.009),Vector2(0.025,0.026),0.004,-0.11,0xd4b18c)
		b.strip(Vector3(x,0.039,0.018),Vector2(0.030,0.011),0.005,0.16,0x9e4735)
	b.shell(Vector3(0,0.044,-0.008),bread,[[0.99,0,CHEESE],[1,0.007,CREAM],[0.99,0.015,BREAD],[0.90,0.028,BREAD]],0xe4b075)


static func _pretzel(b, center: Vector3, scale_factor: float, salt: bool) -> void:
	# Both free ends turn back onto the bottom arc. Raise the centre crossing.
	var shape := PackedVector2Array([Vector2(-0.052,0.038),Vector2(-0.025,0.015),Vector2(0.012,-0.012),
		Vector2(0.044,-0.049),Vector2(0.068,-0.044),Vector2(0.080,-0.021),Vector2(0.073,0.012),
		Vector2(0.055,0.036),Vector2(0.025,0.046),Vector2(-0.021,0.046),Vector2(-0.053,0.038),
		Vector2(-0.077,0.015),Vector2(-0.081,-0.016),Vector2(-0.068,-0.043),Vector2(-0.044,-0.050),
		Vector2(-0.021,-0.032),Vector2(0.013,0.009),Vector2(0.048,0.037)])
	var rope := PackedVector3Array()
	for i in shape.size():
		var p := shape[i]
		rope.append(center+Vector3(p.x,0.014+(0.011 if i in [0,1,16,17] else 0.0),p.y)*scale_factor)
	_rope(b,rope,0.013*scale_factor,0x995329,0xb46b31)
	if salt:
		for i in range(1,rope.size(),2):
			b.strip(rope[i]+Vector3.UP*0.012*scale_factor,Vector2(0.002,0.0018),0.002,i,CREAM)


static func _hof(b, id: String) -> void:
	if id == "c_flammenkuchen":
		b.strip(Vector3.ZERO,Vector2(0.124,0.062),0.007,0,0xa97f54)
		b.strip(Vector3.UP*0.007,Vector2(0.119,0.058),0.002,0,PAPER)
	else:
		b.plate(Vector3.ZERO)
	match id:
		"c_jumbo_pretzel":
			_pretzel(b,Vector3(0,0.012,0),1.17,true)
		"c_flammenkuchen":
			_oval(b,Vector3.UP*0.009,0.110,0.052,[[1,0,BREAD],[1,0.011,BREAD],[0.93,0.014,CREAM]],CREAM,8)
			for i in 15:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*Vector2(0.025,0.011)
				b.strip(Vector3(p.x,0.023,p.y),Vector2(0.009,0.004),0.004,i,0xa9513c if i%3 else 0xc39a61)
				b.strip(Vector3(p.x+0.003,0.027,p.y),Vector2(0.004,0.0018),0.002,i+1,LEAF)
		"c_stroganoff":
			_morsel(b,Vector3.UP*0.010,0.084,0.065,0.025,0xd6b16f,0.0,10)
			for i in 10:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.023
				b.strip(Vector3(p.x,0.029,p.y),Vector2(0.016,0.005),0.009,i,0xe3c68b)
			for i in 6:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.020
				_morsel(b,Vector3(p.x,0.034,p.y),0.023,0.014,0.017,BEEF,i)
			_garnish(b,Vector3.UP*0.051)
		"c_bratwurst":
			for z in [-0.016,0.016]:
				_morsel(b,Vector3(-0.022,0.012,z),0.070,0.019,0.027,BREAD)
			var sausage := PackedVector3Array([Vector3(-0.091,0.035,0),Vector3(-0.066,0.041,-0.004),
				Vector3(-0.029,0.043,-0.005),Vector3(0.011,0.043,-0.002),Vector3(0.050,0.037,0.006)])
			_rope(b,sausage,0.014,0x8f5235)
			for i in 7:
				b.strip(Vector3(-0.079+i*0.019,0.053,0.001),Vector2(0.010,0.002),0.002,0.42 if i%2 else -0.42,0xdfbd57)
			b.fries(Vector3(0.075,0.012,0.005))
		"c_goulash":
			_oval(b,Vector3.UP*0.009,0.077,0.077,[[0.61,0,CREAM],[1,0.052,0xf3ebe0],[0.93,0.054,CREAM],[0.89,0.047,CREAM]],0x9a442c,14)
			for i in 6:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.022
				_morsel(b,Vector3(p.x,0.054,p.y),0.012,0.010,0.006,[BEEF,0xd6a350,0xc4733c][i%3],i,5)
			_garnish(b,Vector3.UP*0.059)
		"c_pierogi":
			for i in 6:
				var a := i*TAU/6
				var p := Vector3(cos(a)*0.055,0.011,sin(a)*0.055)
				var half_moon := PackedVector2Array()
				for j in 7:
					half_moon.append((Vector2(cos(j*PI/6)*0.040,sin(j*PI/6)*0.035-0.013)).rotated(a+1.57))
				b.shell(p,half_moon,[[0.96,0,BREAD],[1,0.008,0xd9ad69],[0.71,0.018,0xc68c4f]],0xe1b477)
				b.strip(p+Vector3.UP*0.018,Vector2(0.014,0.003),0.002,a,0xa77640)
			_garnish(b,Vector3.UP*0.017)


static func _garnish(b, at: Vector3) -> void:
	_morsel(b,at,0.024,0.021,0.011,CREAM)
	for i in 4:
		b.strip(at+Vector3(cos(i*2)*0.012,0.011,sin(i*2)*0.012),Vector2(0.004,0.002),0.002,i,LEAF)


static func _moes(b, id: String) -> void:
	match id:
		"c_moes_meat", "c_moes_margherita":
			_oval(b,Vector3.ZERO,0.145,0.141,[[0.96,0,0x986b44],[1,0.006,0xa67b52]],0xb98b5a,16)
			var rim := PackedVector2Array()
			for i in 16:
				rim.append(Vector2.from_angle(i*TAU/16)*(0.123+0.004*sin(i*1.83)))
			var meat := id == "c_moes_meat"
			b.shell(Vector3.UP*0.006,rim,[[0.96,0,BREAD],[1,0.008,0xbc803c],[0.95,0.016,BREAD],[0.86,0.010,RED]],0xebc880 if meat else RED)
			for i in 9:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.031
				var at := Vector3(p.x,0.016,p.y)
				_oval(b,at,0.017,0.016,[[1,0,RED],[0.94,0.002,RED]],RED if meat else CREAM,6)
				if meat:
					_morsel(b,at+Vector3(0.012,0.003,0.006),0.010,0.009,0.009,BEEF,i,4)
					b.strip(at+Vector3(-0.007,0.002,0.008),Vector2(0.008,0.003),0.002,i,0xb66e4b)
				else:
					_morsel(b,at+Vector3(0.006,0.002,0.006),0.013,0.006,0.003,LEAF,i,4)
		"c_sourdough_pretzel":
			_carton(b,0.110,0.085,0.015,PAPER)
			_pretzel(b,Vector3(0,0.004,-0.017),0.98,true)
			_dip(b,Vector3(-0.046,0.004,0.053),0.017,0xcba24d)
			_dip(b,Vector3(0.044,0.004,0.053),0.017,0xa1854d)
		"c_waffle_basket":
			_carton(b,0.068,0.066,0.022)
			# Four circular lattice cuts with actual openings and alternating axes.
			for i in 4:
				var p := Vector3((i%2-0.5)*0.048,0.005+i*0.001,(floori(i/2.0)-0.5)*0.050)
				var a := i*0.42
				for j in range(-1,2):
					var half_length := sqrt(0.030*0.030-pow(j*0.015,2))
					var u := Vector2(j*0.015,0).rotated(a)
					var v := Vector2(0,j*0.015).rotated(a)
					b.strip(p+Vector3(u.x,0,u.y),Vector2(0.004,half_length),0.005,a,0xe2a24b)
					b.strip(p+Vector3(v.x,0.004,v.y),Vector2(half_length,0.004),0.005,a,0xe8b256)
		"c_gyro":
			b.plate(Vector3.ZERO)
			_folded_pita(b)
			for i in 5:
				var at := Vector3(-0.074+i*0.027,0.031,0.004)
				b.strip(at,Vector2(0.019,0.013),0.018,0.4+i*0.1,0x865031)
				_morsel(b,at+Vector3(0.003,0.016,0.009),0.011,0.007,0.005,RED,i,5)
				b.strip(at+Vector3(-0.004,0.022,0.003),Vector2(0.012,0.004),0.003,i,CREAM)
			for i in 5:
				_morsel(b,Vector3(0.067+0.011*cos(i*2),0.010+i*0.003,(i-2)*0.018),0.023,0.019,0.005,0xc68e48,i,6)
		"c_mozz_triangles":
			b.plate(Vector3.ZERO)
			for i in 4:
				var at := Vector3((i%2-0.5)*0.063,0.010+(i%2)*0.004,(floori(i/2.0)-0.5)*0.053-0.010)
				_oval(b,at,0.044,0.041,[[0.96,0,0xb5773b],[1,0.012,0xd29a4e],[0.85,0.016,BREAD]],0xd6a059,3,i*1.1)
				for j in 3:
					b.strip(at+Vector3(cos(j*2)*0.011,0.016,sin(j*2)*0.011),Vector2(0.003,0.001),0.001,i+j,0xb78342)
			_dip(b,Vector3(0.014,0.010,0.071),0.024,RED)


static func _folded_pita(b) -> void:
	# The front edge sits lower so the filling is visible over the folded bread.
	var previous := PackedVector3Array()
	for i in 7:
		var x := -0.090+0.146*i/6
		var width := 0.63+0.37*sin(i*PI/6)
		var row := PackedVector3Array()
		for edge in [Vector2(-0.025,0.059),Vector2(-0.032,0.042),Vector2(-0.017,0.012),
				Vector2(0.018,0.012),Vector2(0.033,0.026),Vector2(0.037,0.041),
				Vector2(0.033,0.041),Vector2(0.029,0.027),Vector2(0.016,0.016),
				Vector2(-0.015,0.016),Vector2(-0.028,0.042),Vector2(-0.021,0.059)]:
			row.append(Vector3(x,0.010+(edge.y-0.010)*width,edge.x*width))
		if i > 0:
			for j in row.size():
				var k := (j+1)%row.size()
				var color := Color.hex(0xd9a968ff if j<6 else 0xf1d39fff).srgb_to_linear()
				b.triangle(previous[j],previous[k],row[k],color)
				b.triangle(previous[j],row[k],row[j],color)
		if i == 0 or i == 6:
			for j in 5:
				var k := row.size()-1-j
				var edge_color := Color.hex(0xe7c086ff).srgb_to_linear()
				if i == 0:
					b.triangle(row[j],row[j+1],row[k-1],edge_color)
					b.triangle(row[j],row[k-1],row[k],edge_color)
				else:
					b.triangle(row[j],row[k-1],row[j+1],edge_color)
					b.triangle(row[j],row[k],row[k-1],edge_color)
		previous = row


static func _corbos(b, id: String) -> void:
	if id == "c_cassata":
		_carton(b,0.072,0.054,0.019,0xe0dcd0)
	elif id == "c_tiramisu" or id == "c_cannoli":
		_oval(b,Vector3.ZERO,0.092,0.075,[[0.78,0,0x302b2b],[1,0.009,0x433d3e],[0.84,0.006,0x302c2e]],0x312e31,14)
	else:
		_paper(b,0.078,0.056)
	match id:
		"c_cassata", "c_tiramisu":
			var sponge := 0xdfba70 if id == "c_cassata" else 0x8e6848
			var outline := PackedVector2Array([Vector2(-0.053,-0.031),Vector2(0.053,-0.031),Vector2(0.053,0.031),Vector2(-0.053,0.031)])
			var top := CREAM if id == "c_cassata" else 0x875a43
			var at := Vector3.UP*(0.002 if id == "c_cassata" else 0.006)
			b.shell(at,outline,[[1,0,sponge],[1,0.014,sponge],[1,0.024,CREAM],[1,0.036,sponge],
				[1,0.046,CREAM],[1,0.058,sponge],[1,0.067,CREAM],[1,0.068,top]],top)
			if id == "c_cassata":
				for side in [-1,1]:
					for i in 3:
						b.strip(at+Vector3((i-1)*0.032,0.016,side*0.031),Vector2(0.008,0.001),0.006,0,RED)
				for i in 7:
					var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*Vector2(0.017,0.009)
					_morsel(b,at+Vector3(p.x,0.060,p.y),0.021,0.018,0.013,0xd95748,i)
				for i in 5:
					var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*Vector2(0.015,0.009)
					_morsel(b,at+Vector3(p.x,0.072,p.y),0.025,0.021,0.020,CREAM,i)
			else:
				for i in 8:
					b.strip(at+Vector3(cos(i*2.4)*0.036,0.068,sin(i*2.4)*0.020),Vector2(0.003,0.002),0.001,i,0x704936)
		"c_sfogliatelle", "c_lobster_tail":
			var lobster := id == "c_lobster_tail"
			_laminated_shell(b,lobster)
			if lobster:
				for i in 6:
					_morsel(b,Vector3(-0.049+i*0.014,0.043-i*0.002,0.002),0.013,0.014,0.013,CREAM,i)
			else:
				for i in 7:
					b.strip(Vector3(-0.039+i*0.010,0.044-i*0.004,0.003),Vector2(0.002,0.006),0.001,i,PAPER)
		"c_cannoli":
			var points := PackedVector3Array([Vector3(-0.056,0.027,-0.002),Vector3(-0.024,0.027,0),
				Vector3(0.020,0.027,0.001),Vector3(0.054,0.027,-0.001)])
			_rope(b,points,0.021,0xa77141)
			for side in [-1,1]:
				_morsel(b,Vector3(side*0.054,0.012,0),0.011,0.018,0.030,CREAM)
			for i in 7:
				b.strip(Vector3((i-3)*0.012,0.048,0),Vector2(0.003,0.002),0.001,i,PAPER)
		"c_cream_puff":
			_oval(b,Vector3.UP*0.003,0.043,0.037,[[0.65,0,BREAD],[1,0.013,BREAD],[0.87,0.021,0xedc283],
				[0.98,0.025,CREAM],[1.02,0.034,CREAM],[0.99,0.037,BREAD],[0.94,0.048,0xe1b272],
				[0.59,0.061,0xd5a365]],0xe4ba83,9)
			for i in 5:
				var p := Vector2.from_angle(i*2.4)*sqrt(float(i))*0.013
				_morsel(b,Vector3(p.x,0.051,p.y),0.017,0.013,0.012,0xe4bc86,i,5)


## Cross sections step in and out to show the overlapping lamination of a shell pastry.
static func _laminated_shell(b, lobster: bool) -> void:
	var previous := PackedVector3Array()
	for i in 18:
		var t := i/17.0
		var scale_factor := (1.0-0.82*t)*(1.0 if i%2 else 0.88)
		if lobster: scale_factor = (0.85+0.18*sin(t*PI)-0.38*t)*(1.0 if i%2 else 0.90)
		var row := PackedVector3Array()
		var x := lerpf(-0.061,0.062,t)
		for j in 9:
			var a := j*PI/8
			row.append(Vector3(x,0.003+sin(a)*0.053*scale_factor,cos(a)*0.039*scale_factor))
		var c := Color.hex(0xd19758ff if i%2 else 0xefd1a0ff).srgb_to_linear()
		for j in row.size():
			var k := (j+1)%row.size()
			if i>0:
				b.triangle(previous[j],previous[k],row[k],c)
				b.triangle(previous[j],row[k],row[j],c)
			if j>0 and j<row.size()-1:
				if i == 0: b.triangle(row[0],row[j+1],row[j],c)
				if i == 17: b.triangle(row[0],row[j],row[j+1],c)
		previous = row
