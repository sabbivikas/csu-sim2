extends Node3D
## Self-contained interior at the baked landmark's x/z and orientation. Its
## render and collision layers isolate the existing solid legacy shells.
## Reference for the section families and relative layout (reviewed 2026-12-05):
## https://huntingtonbankfield.com/seating-map/
## https://www.mlb.com/guardians/ballpark/information/guide
## https://www.rocketarena.com/tickets/seating-charts
## A playable representative concourse and section per ticket tier; dimensions,
## service counters, row assignments and sightlines are approximate.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const Seating := preload("res://scripts/life/sports/seating.gd")
const Concourse := preload("res://scripts/life/sports/concourse.gd")
const Surface := preload("res://scripts/life/sports/surfaces.gd")
const Match := preload("res://scripts/life/sports/match.gd")
const LAYER := 1 << 17
const CENTERS := {"browns":Vector3(-2032.4,0,-390.2),"guardians":Vector3(-841,0,725),"rocket":Vector3(-1071,0,659)}
const YAW := {"browns":0.5919,"guardians":0.0,"rocket":0.594}
const FRONT := {"browns":32,"guardians":56,"rocket":17}
const LENGTH := {"browns":62,"guardians":66,"rocket":34}
# Representative azimuth (64 radial bays) and row for each researched price
# category. Upper end-zone and sideline tickets lead to different sightlines.
const VIEWS := {
	"upper_endzone":Vector2i(2,17), "upper_sideline":Vector2i(14,17), "lower_endzone":Vector2i(31,5),
	"club":Vector2i(13,11), "lower_bleachers":Vector2i(42,8), "upper_box":Vector2i(19,17),
	"lower_reserved":Vector2i(21,7), "lower_box":Vector2i(13,3), "loudville":Vector2i(9,17),
	"upper_center":Vector2i(47,17), "lower":Vector2i(46,4), "club_adjacent":Vector2i(17,10),
	"mezzanine_ends":Vector2i(1,11), "lower_ends":Vector2i(29,5)}
const STEEL := Color("#52616b")
const SLAB := Color("#b8b5a9")
const NIGHT := Color("#202b39")
const LAMP := Color("#fff2ce")
var venue: String
var front: float
var length_: float
var color: Color
var solid := StaticBody3D.new()
var board: Label3D
var second_board: Label3D
var contest: Match
var sections := {}
var assigned := ""
var anchors := {}
var crowd: Array[MultiMeshInstance3D] = []
var crowd_count := 0
var seating := Seating.new()
var _kit := Kit.new()

func build(id: String, game: Dictionary, _name: String, rows: Array, section: String, phone := false) -> void:
	venue = id
	front = FRONT[id]
	length_ = LENGTH[id]
	assigned = section
	position = CENTERS[id]
	rotation.y = YAW[id]
	color = Color({"browns":"#ca612e","guardians":"#36574f","rocket":"#772f48"}[id])
	solid.collision_layer = LAYER
	solid.collision_mask = 0
	add_child(solid)
	add_child(seating)
	seating.setup(color,phone)
	Surface.draw(_kit,game.team)
	_concourse(rows)
	_stands(game.team)
	_concession_stand(game)
	_arena_lights()
	_sport_fittings()
	_scoreboard()
	Kit.finish(self,_kit.mesh(),LAYER).name = "Architecture"
	_kit = null
	contest = Match.new()
	add_child(contest)
	contest.setup(game,board,LAYER)

func _block(at: Vector3, size: Vector3, c: Color, basis := Basis.IDENTITY) -> void:
	_kit.box(at,size,c,basis)
	var box := BoxShape3D.new()
	box.size = size
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.transform = Transform3D(basis,at)
	solid.add_child(cs)

func _sign(at: Vector3, words: String, h: float, yaw := 0.0) -> Label3D:
	return Kit.sign_at(self,at,words,h,LAYER,yaw)

# Rounded rectangular terraces with radial aisles. Leave out the central
# southern bays occupied by the accessible section platforms and concourse.
func _ring(i: float, spread: float) -> Vector3:
	var angle := TAU*i/64
	var c := cos(angle)
	var s := sin(angle)
	return Vector3(signf(c)*pow(absf(c),0.65)*(length_+spread),0,signf(s)*pow(absf(s),0.65)*(front+spread))

func _stands(team: String) -> void:
	for i in 64:
		var mid := _ring(i+0.5,0)
		# Close the base and outer wall all the way around, including behind
		# portals. The sky should never show through below a stand or a dugout.
		var inner_a := _ring(i,0)
		var inner_b := _ring(i+1,0)
		var outer_a := _ring(i,25)
		var outer_b := _ring(i+1,25)
		_kit.face([Vector3.DOWN*0.5,outer_a+Vector3.DOWN*0.5,outer_b+Vector3.DOWN*0.5],Color("#474e4d"))
		var end_height := 9.0 if venue=="guardians" and mid.z<0 else 16.5
		if mid.z<=0 or absf(mid.x)>23:
			_kit.face([outer_a,outer_b,outer_b+Vector3.UP*end_height,outer_a+Vector3.UP*end_height],STEEL)
		_kit.face([inner_a,inner_b,inner_b+Vector3.UP,inner_a+Vector3.UP],color.darkened(0.3))
		var rows := 15 if venue=="guardians" and mid.z<0 else 21
		for row in rows:
			var cut := false
			for bay in sections.values():
				if absi(wrapi(i-bay.arc,-32,32))<=1 and row>=bay.row-1 and row<=bay.row+5:
					cut = true
					break
			if mid.z>0 and absf(mid.x)<23 and row>=12: continue
			var upper := row>=12
			var spread := row*1.02 + (2.8 if upper else 0.0)
			var height := 1.05+row*0.61+(2.6 if upper else 0.0)
			var a := _ring(i,spread) + Vector3.UP*height
			var b := _ring(i+1,spread) + Vector3.UP*height
			var c := _ring(i+1,spread+1.02) + Vector3.UP*height
			var d := _ring(i,spread+1.02) + Vector3.UP*height
			if cut:
				# A concrete recess beneath the platform closes the seating cut.
				var low := Vector3.DOWN*3.5
				_kit.face([a+low,d+low,c+low,b+low],SLAB.darkened(0.2))
				continue
			var drop := Vector3.DOWN*(3.21 if row==12 else 0.62)
			var seat_color := color.lightened(0.075) if (i/4)%2==1 else color
			_kit.face([a,d,c,b],seat_color)
			_kit.face([a,b,b+drop,a+drop],NIGHT if row==12 else seat_color.darkened(0.24))
			if i%3==0:
				var f := minf(0.45,0.9/a.distance_to(b))
				_kit.face([a+Vector3.UP*0.01,d+Vector3.UP*0.01,d.lerp(c,f)+Vector3.UP*0.01,a.lerp(b,f)+Vector3.UP*0.01],SLAB)
			var left := (a+d)*0.5
			var right := (b+c)*0.5
			if i%3==0: left += left.direction_to(right)*0.96
			seating.row(left,right,mid)
		var edge := _ring(i,25)
		if i%4==0 and (edge.z<=0 or absf(edge.x)>23):
			_kit.box(edge + Vector3.UP*8,Vector3(1,16,1),STEEL)
	if team=="cavaliers":
		_courtside()
	seating.finish(LAYER)
	crowd = seating.fans

# Retractable lower banks cover the extra ice-rink footprint for basketball.
func _courtside() -> void:
	for side in [-1,1]:
		for end in [false,true]:
			var axis := Vector3.RIGHT if end else Vector3.BACK
			var along := Vector3.BACK if end else Vector3.RIGHT
			var n := 17 if end else 33
			var rows := 10 if end else 6
			var facing := Basis(Vector3.UP,atan2(axis.x*side,axis.z*side))
			for r in rows:
				var depth := (18.2 if end else 9.8)+r*0.85
				var at: Vector3 = axis*side*depth + Vector3.UP*(r*0.26+0.17)
				_kit.box(at-Vector3.UP*0.15,Vector3(n*0.82,0.29,0.86),color.darkened(0.18),facing)
				var extent := n*0.82*0.5
				var center := at+Vector3.UP*0.01
				seating.row(center-along*extent,center-along*0.60,axis*side)
				seating.row(center+along*0.60,center+along*extent,axis*side)

func _concourse(rows: Array) -> void:
	var z := front+21
	anchors = {"exit":Vector3(0,8,z+6),"concourse":Vector3(5,8,z-1.8),
		"concessions":Vector3(-8,8,z+2),"restroom":Vector3(16,8,z+3)}
	_block(Vector3(0,7.7,z+0.5),Vector3(45,0.6,17),Concourse.FLOORS[venue])
	_block(Vector3(0,10.5,z+8.8),Vector3(45,5,0.55),Color("#c8c4b9"))
	var end_wall := 1.18 if venue=="guardians" else 4.4
	_block(Vector3(-22.5,8+end_wall*0.5,z),Vector3(0.5,end_wall,17.3),STEEL)
	_block(Vector3(22.5,10.2,z),Vector3(0.5,4.4,17.3),STEEL)
	_kit.box(Vector3(0,13.1,z+3.4),Vector3(45,0.48,11),Concourse.CEILINGS[venue])
	for x in [-19,-12,-3,6,12,20]:
		_kit.box(Vector3(x,12.83,z+3.0),Vector3(2.8,0.08,0.45),LAMP)
	_kit.box(Vector3(0,11.45,z+8.4),Vector3(44.9,0.63,0.30),color)
	_sign(Vector3(0,11.45,z+8.242),"Street exit",0.42,PI)
	# Concession window faces the accessible through aisle. Work surface, tiled
	# backsplash, fry baskets, cups and register sit behind the solid counter.
	_block(Vector3(-8,8.54,z+3.75),Vector3(8.8,1.08,1.05),color)
	_kit.box(Vector3(-8,9.13,z+3.75),Vector3(9.0,0.15,1.16),Color("#dde0d9"))

	_kit.box(Vector3(-5,9.45,z+3.7),Vector3(0.56,0.48,0.22),NIGHT)
	_kit.box(Vector3(-5,9.48,z+3.58),Vector3(0.49,0.28,0.028),Color("#88b3ac"))
	_kit.box(Vector3(-5,9.23,z+3.63),Vector3(0.69,0.08,0.39),STEEL)
	# An open doorway leads into an actual walkable washroom.
	_block(Vector3(12.8,9.55,z+4.3),Vector3(0.22,3.1,7.5),Color("#cbd5d2"))
	_block(Vector3(20.2,9.55,z+0.7),Vector3(4.2,3.1,0.24),Color("#cbd5d2"))
	_block(Vector3(13.7,9.55,z+0.7),Vector3(2,3.1,0.24),Color("#cbd5d2"))
	_kit.box(Vector3(16.6,11.05,z+0.72),Vector3(5.6,0.80,0.31),STEEL)
	_sign(Vector3(16.6,11.05,z+0.54),"Restrooms",0.39,PI)
	for x in [15,18.3,21]:
		_block(Vector3(x,8.47,z+7.6),Vector3(1.45,0.94,0.80),Color("#e1e9e8"))
		_kit.disc(Vector3(x,8.95,z+7.43),0.42,0.24,Color("#7c9396"))
		_kit.box(Vector3(x,9.90,z+8.46),Vector3(1.3,1.2,0.09),Color("#99b8c0"))
		_kit.box(Vector3(x+0.1,9.15,z+7.85),Vector3(0.09,0.4,0.09),STEEL)
	_block(Vector3(21,8.27,z+3.1),Vector3(0.62,0.54,0.82),Color("#e0e9e9"))
	_block(Vector3(19.6,9.0,z+3.2),Vector3(0.10,2.0,2.3),Color("#8d9b9b"))
	# Field-side face under the concourse, visible across the field.
	_kit.box(Vector3(0,3.8,z-7.9),Vector3(45,7.6,0.40),color.darkened(0.26))
	for x in range(-20,22,4):
		_kit.box(Vector3(x,4.1,z-8.2),Vector3(0.36,8.2,0.46),SLAB)

	var offers := rows if not rows.is_empty() else [{"id":assigned,"label":assigned.capitalize()}]
	for i in offers.size():
		var row: Dictionary = offers[i]
		var x := lerpf(-16,16, (i+0.5)/offers.size())
		var width := minf(8,38.0/offers.size())
		var gate := Vector3(x,8,z-5.6)
		var view: Vector2i = VIEWS.get(row.id,Vector2i(12+5*i,5+4*i))
		var seat := _ring(view.x+0.5,view.y*1.02+(2.8 if view.y>=12 else 0.0))
		seat.y = 1.25+view.y*0.61+(2.6 if view.y>=12 else 0.0)
		var facing := Basis(Vector3.UP,atan2(seat.x,seat.z))
		sections[row.id] = {"gate":gate,"seat":seat,"facing":facing,"arc":view.x,"row":view.y,
			"label":str(row.label),"standing":"standing" in str(row.label).to_lower()}
		_block(seat+facing*Vector3(0,-0.24,1.6),Vector3(width,0.48,5.0),SLAB,facing)
		_kit.box(seat+facing*Vector3(0,0.42,-0.9),Vector3(width,0.055,0.09),STEEL,facing)
		_block(seat+facing*Vector3(0,0.95,-0.9),Vector3(width,0.075,0.09),STEEL,facing)
		for side in [-1,1]:
			_block(seat+facing*Vector3(side*width*0.37,0.48,-0.9),Vector3(0.075,0.96,0.10),STEEL,facing)
			_block(seat+facing*Vector3(side*width*0.5,0.5,1.6),Vector3(0.1,1,5),STEEL,facing)
		_block(seat+facing*Vector3(0,0.48,4.1),Vector3(width,0.96,0.12),STEEL,facing)
		for j in range(-4,5):
			if not sections[row.id].standing:
				seating.add_chair(seat+facing*Vector3(j*Seating.PITCH,0,0.10),facing)
		for edge in [-1,1]:
			_block(gate+Vector3(edge*width*0.45,1.38,-0.58),Vector3(0.18,2.76,0.32),STEEL)
		_kit.box(gate+Vector3(0,2.68,-0.45),Vector3(width-0.20,0.78,0.24),color if row.id==assigned else STEEL)
		_sign(gate+Vector3(0,2.70,-0.322),str(row.label),minf(0.45,(width-0.35)/maxf(1,str(row.label).length()*0.62)))
		_block(gate+Vector3(width*0.43,0.58,-0.35),Vector3(0.35,1.16,0.58),NIGHT)
	# Rail at the field-side end keeps visitors on the concourse until they
	# scan their section at the indicated accessible portal.
	_block(Vector3(0,8.62,z-7.92),Vector3(45,1.24,0.15),STEEL)

func _concession_stand(game: Dictionary) -> void:
	var z := front+21
	var tiles := Color("#d5d9cb")
	for i in 18:
		_kit.box(Vector3(-12.2+i*0.47,9.65,z+8.38),Vector3(0.44,1.7,0.04),tiles.darkened(0.04*(i%3)))
	var offers := preload("res://scripts/life/commerce/catalog.gd").rows(venue,game.id,false,int(Clock.unix()))
	for i in mini(offers.size(),3):
		var x := -10.9+i*2.86
		_kit.box(Vector3(x,10.45,z+8.32),Vector3(0.5,0.3,0.42),STEEL)
		_kit.box(Vector3(x,10.45,z+8.11),Vector3(2.75,0.85,0.11),NIGHT)
		_sign(Vector3(x,10.45,z+8.04),offers[i].label,minf(0.25,4.3/maxi(1,str(offers[i].label).length())),PI)
	for i in 12:
		_kit.box(Vector3(-11.7+i*0.66,8.46,z+3.20),Vector3(0.07,0.9,0.035),color.darkened(0.23))
	for i in 4:
		_kit.box(Vector3(-11.35+i*0.23,9.33,z+3.7),Vector3(0.13,0.3,0.13),LAMP)
	# Booth operator and a glass-front warming cabinet on the service side.
	_kit.box(Vector3(-10.5,9.82,z+4.04),Vector3(2.1,0.09,0.72),STEEL)
	for x in [-11.50,-9.50]:
		_kit.box(Vector3(x,9.5,z+4.04),Vector3(0.065,0.68,0.06),STEEL)
	# Main concourse concrete joints, structural bays, directional signs and street doors.
	for x in range(-21,23,3):
		_kit.box(Vector3(x,8.005,z+0.3),Vector3(0.025,0.007,16.7),Concourse.FLOORS[venue].darkened(0.12))
	for x in [-19.9,-2.1,10.4]:
		_block(Vector3(x,10.48,z+6.9),Vector3(0.43,4.95,0.53),Color("#b7b4a9"))
		_kit.box(Vector3(x,12.71,z+2.6),Vector3(0.47,0.28,11.4),STEEL)
	for x in [-0.72,0.72]:
		_kit.box(Vector3(x,9.29,z+8.39),Vector3(1.39,2.58,0.11),STEEL)
		_kit.box(Vector3(x,9.66,z+8.28),Vector3(1.15,1.36,0.10),Color("#96b9c1"))
		_kit.box(Vector3(x,9.04,z+8.16),Vector3(1.12,0.08,0.10),LAMP)

	Concourse.new().dress(self,_kit,venue,z)

func _arena_lights() -> void:
	if venue=="rocket":
		_kit.box(Vector3(0,-0.21,0),Vector3(91,0.3,51),Color("#34404a"))
		for i in 64:
			var a := _ring(i,24)
			var b := _ring(i+1,24)
			_kit.face([a+Vector3.UP*15,b+Vector3.UP*15,b+Vector3.UP*28,a+Vector3.UP*28],Color("#414955"))
			_kit.beam(a+Vector3.UP*20,b+Vector3.UP*20,0.40,0.55,color)
			_kit.beam(a+Vector3.UP*18,b+Vector3.UP*18,0.18,0.22,LAMP)
		_kit.box(Vector3(0,28,0),Vector3(116,0.7,83),Color("#323c48"))
		for x in range(-52,54,8):
			_kit.beam(Vector3(x,25,-36),Vector3(x,25,36),0.30,0.34,STEEL)
			for z in range(-36,36,6):
				_kit.beam(Vector3(x,25,z),Vector3(x,27.8,z+3),0.17,0.15,STEEL)
			_kit.box(Vector3(x,24.8,-15),Vector3(2.6,0.22,0.6),LAMP)
			_kit.box(Vector3(x,24.8,15),Vector3(2.6,0.22,0.6),LAMP)
	else:
		for i in 8:
			var p := _ring(i*8+4,24)
			var top := 32 if venue=="guardians" else 25
			_kit.box(p+Vector3.UP*(top*0.5),Vector3(0.5,top,0.5),STEEL)
			var face := Basis(Vector3.UP,atan2(-p.x,-p.z))
			_kit.box(p+Vector3.UP*top,Vector3(8,1.6,0.6),STEEL,face)
			for j in 7:
				_kit.box(p+Vector3.UP*top+face*Vector3(j-3,0,0.33),Vector3(0.82,1.0,0.1),LAMP,face)

func _sport_fittings() -> void:
	match venue:
		"guardians":
			# Low dugout roofs parallel the first- and third-base lines. The
			# distant green wall drops in height towards the right-field corner.
			for side in [-1,1]:
				var basis := Basis(Vector3.UP,side*PI/4)
				var dugout := Vector3(side*20.5,0.40,39.4)
				_kit.box(dugout+Vector3.UP*2.35,Vector3(14,0.25,2.8),color,basis)
				_kit.box(dugout+basis.z*0.92+Vector3.UP,Vector3(14,2.1,0.12),color.darkened(0.22),basis)
				_kit.box(dugout+Vector3.UP*0.12,Vector3(13,0.26,0.7),SLAB,basis)
			for i in range(32,64):
				var a := _ring(i,-0.2)
				var b := _ring(i+1,-0.2)
				var h := lerpf(4.7,2.2,(i-32)/32.0)
				_kit.face([a,b,b+Vector3.UP*h,a+Vector3.UP*h],color.darkened(0.20))
				_kit.beam(a+Vector3.UP*h,b+Vector3.UP*h,0.14,0.14,Color("#e6c466"))
		"browns":
			for side in [-1,1]:
				# Paired sideline decks with exposed white diagonal rim frames.
				for j in range(-6,7):
					var base := Vector3(j*7.5,14,side*(front+23))
					_kit.beam(base,base+Vector3(0,11,side*3),0.45,0.45,LAMP)
					_kit.beam(base+Vector3(0,11,side*3),base+Vector3(6.8,7,side*2),0.2,0.2,SLAB)
				_kit.box(Vector3(0,24.8,side*(front+26)),Vector3(97,0.7,1.0),LAMP)
				for j in [-2,-1,1,2]:
					_kit.box(Vector3(j*9,0.6,side*27.5),Vector3(5,0.24,0.65),SLAB)
		"rocket":
			for side in [-1,1]:
				_kit.box(Vector3(side*8.4,0.42,-14.5),Vector3(9.5,0.3,0.8),color)
				_kit.box(Vector3(side*8.4,0.85,-14.9),Vector3(9.5,0.8,0.15),NIGHT)

func _scoreboard() -> void:
	var p := Vector3(0,14,-front-11)
	var w := 38.0
	if venue=="rocket":
		p = Vector3(0,12,0)
		w = 16
		for x in [-5,5]:
			_kit.box(p+Vector3(x,8,0),Vector3(0.28,16,0.28),STEEL)
		_kit.box(p,Vector3(w,6,8),NIGHT)
		p.z += 4.05
	elif venue=="browns":
		for side in [-1,1]:
			var bx := Vector3(side*83,21,0)
			var basis := Basis(Vector3.UP,-side*PI/2)
			_kit.box(bx,Vector3(35,7.6,1.0),NIGHT,basis)
			_kit.box(bx+Vector3.DOWN*3.8,Vector3(36,0.46,1.2),color,basis)
			for end in [-1,1]:
				_kit.box(bx+basis*Vector3(end*12,-10,0),Vector3(0.6,20,0.68),STEEL,basis)
			var label := _sign(bx+basis.z*0.56,"",1.4,-side*PI/2)
			if side==1: board=label
			else: second_board=label
		return
	else:
		_kit.box(p+Vector3.DOWN*6,Vector3(1.2,12,1.0),STEEL)
		_kit.box(p,Vector3(w,6.3,0.70),NIGHT)
		p.z += 0.4
	_kit.box(p+Vector3.DOWN*3,Vector3(w,0.34,0.26),color)
	board = _sign(p,"",w/30.0)

func update(now: float) -> void:
	contest.update(now)
	if second_board and second_board.text!=board.text: second_board.text=board.text
	var fullness := clampf(1.0+(now-float(contest.game.start))/7200.0,0.12,1.0)
	var occupancy := roundi(fullness*10)
	var cam := get_viewport().get_camera_3d()
	var eye: Vector3 = to_local(cam.global_position) if cam else anchors.concourse
	seating.update_view(eye,occupancy)
	crowd_count = roundi(seating.capacity*occupancy*0.08)
	for i in crowd.size():
		crowd[i].position.y = 0.24*absf(sin(now*6.0+i)) if contest.reacting else 0.0
