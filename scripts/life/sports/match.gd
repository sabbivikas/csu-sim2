extends Node3D
## Deterministic fictional plays sampled from elapsed game time, independent of
## when a visitor enters. No roster, broadcast, real result or recorded audio.
const Kit := preload("res://scripts/life/sports/mesh.gd")
const Calendar := preload("res://scripts/life/calendar.gd")
const INFO := { # home kit, players on each side, play seconds, plays per scoring event
	"browns": ["#c35c2e",11,16,87], "guardians": ["#243852",9,13,83],
	"cavaliers": ["#8f324a",5,12,6], "monsters": ["#265660",6,12,113]}
var sport: String
var game: Dictionary
var home: MultiMesh
var away: MultiMesh
var bat: MeshInstance3D
var ball: MeshInstance3D
var board: Label3D
var cheer: AudioStreamPlayer3D
var points := Vector2i.ZERO
var playing := false
var reacting := false
var last_play := -1
var period := ""
var activity := ""
var sound_gain := 0.6

func setup(event: Dictionary, display: Label3D, layer: int) -> void:
	game = event
	sport = event.team
	board = display
	for side in 2:
		var c := Color(INFO[sport][0]) if side == 0 else Color("#ede3c8")
		var poses := []
		# At bat: batter and a base runner. The defending side fields nine.
		var count: int = INFO[sport][1]
		poses.resize(count)
		poses.fill(Transform3D.IDENTITY)
		var mm := Kit.instances(self,"Home" if side==0 else "Visitors",figure(c, sport),poses,layer).multimesh
		if side == 0: home = mm
		else: away = mm
	var model := SphereMesh.new()
	model.radial_segments = 8
	model.rings = 4
	model.radius = 0.18 if sport != "monsters" else 0.15
	model.height = 0.08 if sport == "monsters" else model.radius*2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color({"browns":"#ae713d","guardians":"#fffbee","monsters":"#152029","cavaliers":"#dc843c"}[sport])
	model.material = mat
	ball = Kit.finish(self,model,layer)
	if sport == "browns": ball.scale.x = 1.45
	if sport=="guardians":
		var timber := Kit.new()
		timber.beam(Vector3.ZERO,Vector3(0,0.38,0),0.045,0.045,Color("#c49968"))
		timber.beam(Vector3(0,0.38,0),Vector3(0,0.87,0),0.08,0.08,Color("#ddb789"))
		bat = Kit.finish(self,timber.mesh(),layer)
	cheer = AudioStreamPlayer3D.new()
	cheer.position = Vector3(0,8,18)
	cheer.max_distance = 200
	cheer.unit_size = 35
	add_child(cheer)

static func figure(jersey: Color, kind: String, seated := false) -> Mesh:
	var k := Kit.new()
	var skin := Color("#be8e69")
	var dark := Color("#35404c")
	var hip := 0.70 if seated else 0.91
	k.disc(Vector3(0,0.01,0),0.40,0.23,Color("#536051"),12)
	k.box(Vector3(0,hip+0.28,0), Vector3(0.55,0.58,0.29),jersey)
	k.box(Vector3(0,hip+0.76,-0.045),Vector3(0.28,0.32,0.27),skin)
	k.box(Vector3(0,hip+0.90,0),Vector3(0.32,0.12,0.31),jersey.darkened(0.28))
	for s in [-1,1]:
		var knee := Vector3(s*0.15,0.49,-0.34 if seated else s*0.16)
		var foot := Vector3(s*0.18,0.09,knee.z+0.04)
		k.beam(Vector3(s*0.13,hip,0),knee,0.20,0.19,dark)
		k.beam(knee,foot,0.13,0.14,dark)
		k.box(foot+Vector3.FORWARD*0.07,Vector3(0.16,0.12,0.32),Color("#232732"))
		var elbow := Vector3(s*0.36,hip+0.18,0.04)
		k.beam(Vector3(s*0.24,hip+0.50,0),elbow,0.17,0.16,jersey)
		k.beam(elbow,Vector3(s*0.28,hip+0.12,-0.22),0.13,0.13,skin)
	if kind=="guardians":
		k.box(Vector3(0,hip+0.88,-0.22),Vector3(0.32,0.045,0.17),jersey)
	if kind=="browns":
		k.box(Vector3(0,hip+0.79,-0.03),Vector3(0.36,0.27,0.33),jersey)
		k.box(Vector3(0,hip+0.68,-0.205),Vector3(0.28,0.04,0.07),dark)
	if kind=="monsters":
		k.beam(Vector3(-0.28,1.1,-0.22),Vector3(-0.48,0.09,-0.72),0.045,0.05,dark)
		k.beam(Vector3(-0.48,0.09,-0.72),Vector3(-0.48,0.07,-1.03),0.06,0.07,dark)
	return k.mesh()

func update(now: float) -> void:
	var elapsed := now - float(game.start)
	playing = elapsed >= 0
	var play := maxi(0,floori(elapsed / INFO[sport][2]))
	var t := fposmod(elapsed,float(INFO[sport][2])) / float(INFO[sport][2])
	var cadence := int(INFO[sport][3])
	var offset := posmod(hash(game.id), maxi(1,cadence/2))
	var completed := play + int(t>=0.83)
	var scores := (completed+offset)/cadence if playing else 0
	var value := 7 if sport=="browns" else (2 if sport=="cavaliers" else 1)
	var first_home := posmod(hash(game.id),2)
	points = Vector2i((scores+first_home)/2,(scores+1-first_home)/2)*value
	var scoring := (play+1+offset)%cadence == 0
	var home_attacks := ((scores-int(scoring and t>=0.83))%2 == 1-first_home) if scoring else play%2 == 0
	var dir := 1.0 if home_attacks else -1.0
	var reaction := playing and t>0.83 and (scoring or play%5==0)
	if reaction and not reacting and last_play >= 0 and sound_gain > 0.001:
		if not cheer.stream: cheer.stream = _crowd_sound()
		cheer.volume_db = linear_to_db(sound_gain*0.25)
		cheer.play()
	reacting = reaction
	last_play = play
	var nperiods := 9 if sport=="guardians" else (3 if sport=="monsters" else 4)
	var fraction := clampf(elapsed / float(Calendar.ends(game)-int(game.start)),0,0.99999)
	var n := 1 + floori(fraction*nperiods)
	period = ("Inning %d" if sport=="guardians" else ("Period %d" if sport=="monsters" else "Quarter %d")) % n if playing else "Gates open · Pregame"
	var text := "%s   %d     •     %d   %s\n%s   |   Simulated score" % [sport.capitalize(), points.x,points.y,game.opponent,period]
	if board.text != text: board.text = text
	visible = playing
	if not playing:
		activity = "pregame"
		return
	var trajectory := _ball_path(t,dir,scoring,play)
	ball.position = trajectory
	for side in 2:
		var mm := home if side==0 else away
		var attack := home_attacks == (side==0)
		var count := 2 if sport=="guardians" and attack else mm.instance_count
		if mm.visible_instance_count != count: mm.visible_instance_count = count
		for i in count:
			var pos := _athlete(i,t,dir,attack,play,trajectory)
			var look := Vector3(trajectory.x-pos.x,0,trajectory.z-pos.z)
			var facing := atan2(-look.x,-look.z) if look.length_squared()>0.01 else -dir*PI/2
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,facing),pos))
			if bat and attack and i==0:
				bat.position = pos+Vector3(-0.29,1.15,-0.08)
				bat.rotation = Vector3(-0.85,lerpf(-1.8,1.4,smoothstep(0.34,0.47,t)),0.62)

func _ball_path(t: float, d: float, scoring: bool, play: int) -> Vector3:
	var arc := sin(PI*clampf((t-0.42)/0.40,0,1))
	var f := smoothstep(0.42,0.83,t)
	match sport:
		"guardians":
			activity = "pitch" if t<0.42 else "ball in play"
			if t < 0.42: return Vector3(0,1.35,lerpf(29.6,48,smoothstep(0.15,0.42,t)))
			return Vector3(lerpf(0,21*d,f),1+arc*(12 if scoring else 5),lerpf(48,-38,f))
		"browns":
			activity = "snap and pass"
			var line: float = 24.0 if scoring else -27+posmod(play*13,50)
			return Vector3(d*(line+lerpf(-3,23,f)),1.2+6*arc,lerpf(0,8,f))
		"monsters":
			activity = "pass and shot"
			return Vector3(d*lerpf(-13,26.8,smoothstep(0.05,0.83,t)),0.12,sin(t*TAU)*3*(1-f))
		_:
			activity = "drive and shot"
			var x := lerpf(-7,9,smoothstep(0.0,0.48,t))
			return Vector3(d*lerpf(x,12.67,f),lerpf(0.4+absf(sin(t*TAU*6))*1.0,3.05,f)+arc*2.7,lerpf(2,0,f))

func _athlete(i: int,t: float,d: float,attack: bool,play: int,target: Vector3) -> Vector3:
	var p := Vector3.ZERO
	match sport:
		"guardians":
			if attack:
				p = Vector3(0.8,0,48) if i==0 else Vector3(19.4,0,28.6)
				p += Vector3(19.4 if i==0 else -19.4,0,-19.4)*smoothstep(0.47,0.97,t)
			else:
				const FIELDERS := [Vector2(0,29.6),Vector2(0,50),Vector2(17,26),Vector2(10,8),Vector2(-16,23),Vector2(-10,8),Vector2(-26,-21),Vector2(0,-33),Vector2(26,-21)]
				var xy: Vector2 = FIELDERS[i]
				p = Vector3(xy.x,0,xy.y)
				p += p.direction_to(Vector3(target.x,0,target.z))*smoothstep(0.42,0.8,t)*2
		"browns":
			var line := (target.x*d - lerpf(-3,23,smoothstep(0.42,0.83,t)))
			var lane := (i-5)*2.0
			var offset := (-3.0 if attack else 2.0) + (0.0 if i<6 else (-3.0 if attack else 4.0))
			p = Vector3(d*(line+offset+smoothstep(0.19,0.90,t)*(3 if i<6 else 17)),0,lane)
			if i==10 and attack: p = Vector3(d*(line+lerpf(0,23,smoothstep(0.20,0.83,t))),0,8)
		_:
			var hockey := sport=="monsters"
			if hockey and i==5: return Vector3((-25 if attack else 25)*d,0,0)
			var limit := 25.0 if hockey else 12.8
			var lane := (i-2)* (2.20 if hockey else 1.55)
			var advance := lerpf(-limit*0.68,limit*0.65,smoothstep(0.0,0.82,t))
			p = Vector3(d*(advance+(i%3-1)*2.0+(2 if not attack else -1)),0,lane+sin(t*TAU+i)*0.65)
	p.y += 0.12 + (0.0 if sport=="monsters" else absf(sin(t*TAU*7+i))*0.08)
	return p

static func _crowd_sound() -> AudioStreamWAV:
	# Filtered noise with a swelling envelope; no recordings or voices.
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 11025
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var rng := RandomNumberGenerator.new()
	rng.seed = 7543
	var samples := PackedByteArray()
	samples.resize(30000)
	var smoothed := 0.0
	for i in 15000:
		var phase := float(i)/15000
		smoothed = lerpf(smoothed,rng.randf_range(-1,1),0.18)
		samples.encode_s16(2*i,roundi(25000*smoothed*sin(PI*phase)))
	wave.data = samples
	return wave

func athlete_count() -> int:
	return home.visible_instance_count + away.visible_instance_count if playing else 0
