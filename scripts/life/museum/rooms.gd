extends Node3D
const Geometry := preload("res://scripts/life/museum/fabrication.gd")
const Exhibits := preload("res://scripts/life/museum/exhibits.gd")
const STEP := 4.8
const ENTRY := Vector3(0,STEP,24)
const TIMBER := Color("#af7952")
const SLATE := Color("#465461")
const LINEN := Color("#e9dfc8")
const FLOOR := Color("#c6b7a0")
const STEEL := Color("#d3dbd7")
const GLAZE := Color(.51,.81,.89,.36)
const CASE_GLASS := Color(.68,.88,.92,.12)
var display_count := 0

func build(levels: Array) -> void:
	for level in levels.size():
		var floor_node := Node3D.new()
		floor_node.name = "Level%d" % level
		floor_node.position.y = STEP*level
		add_child(floor_node)
		var g := Geometry.new(floor_node)
		_gallery(g,level,levels[level])
		_floor_features(g,level)
		if level==0:
			_main_hall(g)
		if level==1:
			_atrium(g)
		g.finish()

func _gallery(g: Geometry, n: int, row: Dictionary) -> void:
	var accent := Color(row.accent)
	g.block(Vector3(-2.5,-.14,0),Vector3(21,.28,21),FLOOR,true)
	g.block(Vector3(-13,2.35,0),Vector3(.22,4.7,21),SLATE,true)
	g.block(Vector3(1,2.35,-10.55),Vector3(28,.22+4.5,.25),SLATE,true)
	g.block(Vector3(15,2.35,0),Vector3(.22,4.7,21),SLATE,true)
	if n!=1:
		g.block(Vector3(1,2.35,10.55),Vector3(28,4.7,.25),SLATE,true)
	if n==6:
		g.block(Vector3(1,4.75,0),Vector3(28,.2,21),SLATE)
	for z: float in [-8.75,8.75]:
		g.block(Vector3(11.5,-.14,z),Vector3(7,.28,3.5),FLOOR,true)
		g.label("L%d" % n,Vector3(14.86,1.5,z),.40,LINEN,-PI/2)
	# Switchback flights share landings at alternate ends. All slopes are under 20 degrees.
	if n < 6:
		var start_z := 7.0 if n%2==0 else -7.0
		var rot := Basis(Vector3.RIGHT, atan(STEP/(2*start_z)))
		var length := Vector2(14,STEP).length()
		var lane := 9.75 if n%2==0 else 13.25
		g.block(Vector3(lane,STEP/2,0)-rot.y*.12,Vector3(3.5,.24,length),LINEN,true,rot)
		g.block(Vector3(lane-1.67,STEP/2+.47,0),Vector3(.13,.94,length),STEEL,true,rot)
		g.beam(Vector3(lane+1.59,1,start_z),Vector3(lane+1.59,STEP+1,-start_z),.09,STEEL)
	# Rail at the open side of the gallery. The landings remain open at both ends.
	g.block(Vector3(7.96,.53,0),Vector3(.12,1.06,14),SLATE,true)
	g.block(Vector3(7.96,1.09,0),Vector3(.20,.07,14),STEEL)
	for x: float in [-10,-3,4]:
		g.block(Vector3(x,4.50,-5.5),Vector3(.16,.22,8.6),SLATE)
		for z: float in [-8.5,-5.7,-2.8]:
			g.block(Vector3(x,4.22,z),Vector3(.42,.27,.40),Color("#586366"))
			g.block(Vector3(x,4.07,z+.02),Vector3(.33,.045,.32),Color("#fff4cf"))
	g.block(Vector3(-2.5,4.51,0),Vector3(21,.05,21),Color("#ded9c9"))
	g.block(Vector3(-2.5,.13,-10.37),Vector3(21,.26,.11),Color("#a8a39a"))
	g.block(Vector3(-3,2,-10.35),Vector3(17,3.45,.14),accent)
	g.label(str(row.title),Vector3(-3,3.49,-10.24),.65,LINEN)
	g.label(str(row.caption),Vector3(-3,2.38,-10.23),.19,LINEN)
	# Slim enamel tags and era ticks give the long exhibit wall scale.
	for j in 14:
		g.block(Vector3(-10.5+j*1.08,1.27,-10.24),Vector3(.025,.13 if j%3 else .25,.025),LINEN)
	g.block(Vector3(-3.48,1.37,-10.23),Vector3(14.1,.035,.02),LINEN)
	g.label("LEVEL  %d" % n,Vector3(-11,3.25,-10.2),.21,LINEN)
	_case(g,Vector3(-4,0,-7.5),row.display,accent)
	# An angled reading rail and bench leave a 2 m viewing aisle ahead of the case.
	g.block(Vector3(-4,.91,-5.85),Vector3(3.4,.12,.33),SLATE,false,Basis(Vector3.RIGHT,-.22))
	for x: float in [-5.25,-2.75]:
		g.block(Vector3(x,.45,-5.85),Vector3(.10,.90,.10),SLATE)
	g.block(Vector3(-9,.44,-2),Vector3(2.8,.16,.62),TIMBER,true)
	for x: float in [-10,-8]:
		g.block(Vector3(x,.20,-2),Vector3(.14,.4,.44),SLATE)
	_station(g,Vector3(3,0,-8),accent)

func _case(g: Geometry,p: Vector3,kind: String,accent: Color) -> void:
	display_count+=1
	g.block(p+Vector3(0,.26,0),Vector3(4.3,.52,1.7),SLATE,true)
	g.block(p+Vector3(0,2.52,-.72),Vector3(4.18,.085,.10),STEEL)
	g.block(p+Vector3(0,2.47,-.72),Vector3(4.10,.035,.095),Color("#fff1c9"))
	g.block(p+Vector3(0,.54,0),Vector3(4.2,.04,1.62),LINEN)
	g.collider(p+Vector3(0,1.5,0),Vector3(4.2,2,1.62))
	Exhibits.display(g,kind,p+Vector3(0,.57,0),accent)
	for x: float in [-2.08,2.08]:
		for z: float in [-.8,.8]:
			g.beam(p+Vector3(x,.55,z),p+Vector3(x,2.49,z),.035,STEEL)
		g.beam(p+Vector3(x,2.49,-.8),p+Vector3(x,2.49,.8),.035,STEEL)
	for z: float in [-.8,.8]:
		g.beam(p+Vector3(-2.08,2.49,z),p+Vector3(2.08,2.49,z),.035,STEEL)
	g.face(p+Vector3(-2.08,.55,.8),p+Vector3(2.08,.55,.8),p+Vector3(2.08,2.49,.8),p+Vector3(-2.08,2.49,.8),CASE_GLASS,true)

func _station(g: Geometry,p: Vector3,accent: Color) -> void:
	g.block(p+Vector3(0,.56,0),Vector3(.66,1.12,.52),SLATE,true)
	g.block(p+Vector3(0,1.24,0),Vector3(1.14,.48,.27),accent)
	g.block(p+Vector3(0,1.29,.145),Vector3(.79,.25,.02),Color("#25303a"))
	g.label("Listening station",p+Vector3(0,1.30,.17),.081,LINEN)
	# One original pair of headphones, hung on the side of the console.
	for i in 8:
		var a := PI*i/8
		var b := PI*(i+1)/8
		g.beam(p+Vector3(.65+.13*cos(a),1.31+.19*sin(a),.12),p+Vector3(.65+.13*cos(b),1.31+.19*sin(b),.12),.035,STEEL)
	for dx: float in [.52,.78]:
		g.block(p+Vector3(dx,1.27,.12),Vector3(.065,.13,.12),SLATE)

func _floor_features(g: Geometry, level: int) -> void:
	# Installations occupy the west bay; the circulation aisle stays continuous.
	match level:
		0:
			g.block(Vector3(-12.8,1.62,4.2),Vector3(.13,2.8,6),Color("#367777"))
			g.label("Regional sounds",Vector3(-12.70,2.22,4.2),.36,LINEN,PI/2)
			g.label("Local radio and dance halls connected\nMidwestern cities on the touring circuit.",Vector3(-12.69,1.50,4.2),.17,LINEN,PI/2)
		1:
			for x: float in [-11,-8.8]:
				g.block(Vector3(x,1.05,5.7),Vector3(1.9,2.1,.45),TIMBER,true)
				for y: float in [.42,.95,1.48]:
					g.block(Vector3(x,y,6),Vector3(1.85,.065,.52),LINEN)
					for j in 5:
						g.block(Vector3(x-.67+j*.32,y+.21,5.94),Vector3(.23,.36,.06),Color("#5c7f86") if j%2 else Color("#c79667"))
			g.label("Museum store",Vector3(-9.9,2.62,5.97),.27,LINEN)
		2:
			for j in 3:
				var x := -11+j*1.3
				g.block(Vector3(x,.68,4.2),Vector3(1.15,1.36,.7),SLATE,true)
				g.block(Vector3(x,.64,4.56),Vector3(.95,.93,.04),Color("#716a62"))
				for k in 7:
					g.block(Vector3(x,.23+k*.14,4.60),Vector3(.88,.014,.02),LINEN)
			g.label("Amplifier bench",Vector3(-9.7,1.91,4.62),.26,LINEN)
		3:
			for j in 9:
				var angle := (-70.0+j*17.5)*PI/180
				var xf := Basis(Vector3.UP,angle)
				var p := Vector3(-8.7,1.45,5.2)-xf.z*2.4
				g.block(p,Vector3(.67,2.9,.12),Color("#915b71"),true,xf)
				g.label(str(1940+j*10),p+xf.z*.08,.15,LINEN,angle)
		4:
			g.block(Vector3(-9.5,2.15,1),Vector3(5,2.5,.18),SLATE,true)
			g.block(Vector3(-9.5,2.15,1.11),Vector3(4.6,2.15,.05),Color("#b4c2c6"))
			g.label("Studio theater",Vector3(-9.5,2.15,1.15),.32,SLATE)
			for j in 3:
				for k in 4:
					var seat := Vector3(-11.2+k*1.1,.46,3.4+j*1.4)
					g.block(seat,Vector3(.77,.18,.60),Color("#987363"),true)
					g.block(seat+Vector3(0,.32,.28),Vector3(.77,.63,.14),Color("#855e57"))
		5,6:
			for j in 4:
				var x := -11.5+j*1.6
				g.block(Vector3(x,1.78,6),Vector3(1.36,2.2,.18),TIMBER,true)
				g.block(Vector3(x,1.85,6.12),Vector3(1.18,1.92,.035),Color("#57909a") if j%2 else Color("#bb7753"))
				for k in 5:
					g.block(Vector3(x-.40+.20*k,1.65,6.15),Vector3(.12,.44+absf(sin(j+k))*.85,.035),LINEN)

func _main_hall(g: Geometry) -> void:
	# The museum map puts Roots to the left, Cities & Sounds at the far end,
	# Legends centrally and Cleveland & the Midwest to the right.
	g.block(Vector3(-2,.25,2),Vector3(4,.50,2),SLATE,true)
	g.block(Vector3(-2,.72,2),Vector3(3.5,.42,.45),TIMBER)
	g.label("Legends",Vector3(-2,.76,2.24),.23,LINEN)
	g.label("Cities & sounds",Vector3(3.6,3.7,-10.2),.26,LINEN)
	g.label("Cleveland & the Midwest",Vector3(6.8,1.9,-3),.20,LINEN,-PI/2)
	g.block(Vector3(6.95,1.25,-3),Vector3(.16,2.5,4),SLATE,true)

func _atrium(g: Geometry) -> void:
	g.block(Vector3(1,-.14,19.25),Vector3(28,.28,17.5),Color("#c9b69c"),true)
	# Four glazed planes converge at an off-centre apex toward the tower.
	# The ribs, mullions and staggered diagonal bracing stay visible from the paid door.
	var apex := Vector3(.2,10.8,14.3)
	g.block(apex,Vector3(.55,.22,.55),STEEL)
	var eaves: Array[Vector3] = [Vector3(-13,3.4,10.5),Vector3(15,3.4,10.5),
		Vector3(15,3.4,28),Vector3(-13,3.4,28)]
	for i in 4:
		var a := eaves[i]
		var b := eaves[(i+1)%4]
		var roof := Color(.56,.84,.91,.37) if i%2==0 else Color(.34,.65,.78,.44)
		g.face(a,b,apex,apex,roof,true)
		g.beam(a,apex,.24,STEEL)
		g.beam(a,b,.23,STEEL)
		for j in range(1,5):
			var f := j/5.0
			g.beam(a.lerp(b,f),apex,.085,STEEL)
			g.beam(a.lerp(apex,f),b.lerp(apex,f),.085,STEEL)
		if i==0:
			continue
		var foot_a := Vector3(a.x,0,a.z)
		var foot_b := Vector3(b.x,0,b.z)
		g.face(foot_a,foot_b,b,a,GLAZE,true)
		for j in 7:
			var pier := foot_a.lerp(foot_b,j/6.0)
			g.beam(pier,pier+Vector3.UP*3.4,.14,STEEL)
		g.beam(foot_a+Vector3.UP*1.1,foot_b+Vector3.UP*1.1,.09,STEEL)
	for side: float in [-13,15]:
		g.collider(Vector3(side,3,19.25),Vector3(.2,6,17.5))
		g.block(Vector3(side,.25,19.25),Vector3(.22,.5,17.5),Color("#abbac0"))
	# Tower beyond the glazing masks upper floor occupants even when those
	# galleries are outside the interior's two-storey render range.
	g.block(Vector3(1,16.2,10.49),Vector3(28,23,.20),Color("#cad0cf"))
	for n in range(2,7):
		g.block(Vector3(1,STEP*(n-1)+1.6,10.62),Vector3(25,.65,.10),Color("#81979d"))
	# Terrazzo joints lead from the threshold to the gallery and the stage.
	for x in range(-11,15,4):
		g.block(Vector3(x,.007,19.25),Vector3(.027,.009,17.35),Color("#8d867d"))
	for z in range(12,28,4):
		g.block(Vector3(1,.008,z),Vector3(27.85,.01,.026),Color("#8d867d"))
	g.collider(Vector3(1,2,28),Vector3(28,4,.18))
	g.block(Vector3(0,1.35,27.92),Vector3(3.2,2.7,.15),SLATE)
	g.label("Exit to plaza",Vector3(0,2.1,27.80),.24,LINEN,PI)
	g.block(Vector3(-6.7,.3,13.9),Vector3(8,.6,3),SLATE,true)
	g.block(Vector3(-6.7,2.2,12.6),Vector3(8,3.2,.25),TIMBER)
	for j in 12:
		g.block(Vector3(-10.4+j*.20,2.1,12.74),Vector3(.075,2.85,.06),Color("#d9ae79"))
	for x: float in [-10.3,-3.1]:
		g.block(Vector3(x,.86,14.2),Vector3(.63,.56,.52),SLATE)
		g.beam(Vector3(x,1.12,14.2),Vector3(x,2.36,14.2),.06,STEEL)
		g.block(Vector3(x,2.52,14.2),Vector3(.55,.39,.32),Color("#34414c"))
	g.beam(Vector3(-6.7,.61,14.6),Vector3(-6.7,1.85,14.6),.04,STEEL)
	g.beam(Vector3(-6.7,1.78,14.6),Vector3(-6.38,1.95,14.6),.04,STEEL)
	g.label("Atrium stage",Vector3(-6.7,2.65,12.76),.48,LINEN)
	g.label("Rock & Roll Hall of Fame",Vector3(-6.7,1.95,12.76),.21,LINEN)
	g.block(Vector3(4.4,1.6,13.4),Vector3(3.75,3.2,.31),SLATE,true)
	g.label("Explore the museum",Vector3(4.4,2.59,13.57),.25,LINEN)
	g.label("L0    Roots & routes\nL2    Instrument workshop\nL3    Hall of Fame\nL4–6    Upper galleries",Vector3(4.4,1.53,13.57),.17,LINEN)
	g.label("Ramps at both ends of the gallery  →",Vector3(4.4,.48,13.57),.103,LINEN)
	g.block(Vector3(1,5.6,10.70),Vector3(28,1.50,.19),SLATE)
	g.label("GALLERIES",Vector3(1,5.6,10.82),.58,LINEN)
