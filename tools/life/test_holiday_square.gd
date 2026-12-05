extends Node
## Full-world tour. Run at Public Square using the command in docs/life/holiday-review.md.
const Rink := preload("res://tools/downtown/landmarks/se_square_rink.gd")
const HolidayTree := preload("res://tools/downtown/landmarks/se_square_tree.gd")
const Lights := preload("res://tools/downtown/landmarks/se_square_lights.gd")
const People := preload("res://scripts/life/shops/people.gd")
const Streets := preload("res://scripts/life/event_streets.gd")
const BODY := 0.38
var main: Node
var which := ""
var out_dir := ""
var failures := {}
var counts := {}
var fixtures := []

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, label: String, detail = "") -> void:
	counts[label] = counts.get(label,0) + 1
	if not ok and not failures.has(label):
		failures[label] = str(detail)
		printerr("FAIL ", label, " ", detail)

## Body envelopes include the boards, roof overhangs and tunnel rails/posts.
## Walking through the middle of a light tunnel is intentional.
func obstruction(p: Vector2) -> String:
	if p.distance_squared_to(HolidayTree.C) < (HolidayTree.FENCE_R + BODY) ** 2: return "tree enclosure"
	if Rink.inside(p,BODY+0.12): return "ice or boards"
	var q := (p-Rink.KIOSK).rotated(Rink.YAW).abs()
	if q.x < 1.5+BODY and q.y < 1.9+BODY: return "rental kiosk"
	q = (p-Rink.TENT).rotated(Rink.YAW).abs()
	if q.x < 1.85+BODY and q.y < 3.10+BODY: return "heated tent"
	for t in Lights.TUNNELS:
		var dir: Vector2 = (t[2]-t[1]).normalized()
		var offset: Vector2 = p-t[1]
		var along := offset.dot(dir)-float(t[3])
		if along >= -BODY and along <= (int(t[4])-1)*Lights.ARCH_STEP+BODY:
			if absf(absf(offset.cross(dir))-Lights.ARCH_W/2) < BODY+0.2: return t[0]
			if t[5]:
				for k in int((int(t[4])-1)*Lights.ARCH_STEP/4.6):
					var side := 1.12 if k%2 == 0 else -1.12
					if absf(along-2.6-k*4.6) < 0.7+BODY and absf(dir.cross(offset)-side) < BODY+0.035:
						return "tunnel picture frame"
	return ""

func clear_of_fixtures(p: Vector2, label: String) -> void:
	var hit := obstruction(p)
	check(hit.is_empty(),label,[p,hit])

func audit_paths(street: Node) -> void:
	# Exercise the production placement function at the full companion spread
	# and with an outward dodge, along every path through either half of the square.
	for pi in street.paths.size():
		var path: PackedVector2Array = street.paths[pi]
		for j in path.size()-1:
			var first := path[j]
			var last := path[j+1]
			var nearest := Geometry2D.get_closest_point_to_segment(Vector2(-1550,318),first,last)
			if nearest.distance_squared_to(Vector2(-1550,318)) > 88*88: continue
			var length := first.distance_to(last)
			var steps := maxi(1,ceili(length/0.25))
			for k in steps+1:
				var at: float = street.cums[pi][j] + length*k/steps
				for side: float in [-2.1,0.0,2.1]:
					var dodge: Vector2 = first.direction_to(last).orthogonal()*signf(side)*street.DODGE_MAX
					var w := {"path":pi,"at":at,"side":side,"dir":1,"heading":0.0,"dodge":dodge}
					street._place(w,0.1)
					clear_of_fixtures(Vector2(w.x,w.z)+w.dodge,"mapped walker lanes")
	for spot in street.spots:
		for member in spot.members:
			clear_of_fixtures(Vector2(spot.x+member.dx,spot.z+member.dz),"door groups and bench seats")
	for path in Streets.GATE_WALK.values():
		for i in 65:
			clear_of_fixtures(path[0].lerp(path[1],i/64.0),"gate approaches")

func audit_hotspots(shops: Node, life: Node) -> void:
	for venue: Dictionary in life.venues.values():
		var entrance: Array = venue.entrance
		clear_of_fixtures(Vector2(entrance[0],entrance[1]),"public entrances")
		for office: Dictionary in venue.get("box_offices",{}).values():
			clear_of_fixtures(Vector2(office.point[0],office.point[2]),"ticket counters")
	for key in shops.venues:
		var frame: Transform3D = shops.frames[key]
		clear_of_fixtures(Vector2(frame.origin.x,frame.origin.z),"shop activity anchors")
		if shops.venues[key].kind in ["office","shop","bank"]:
			for spot in [Vector3(0,0,-1.65),Vector3(2.1,0,-1.65)]:
				var world: Vector3 = frame*spot
				clear_of_fixtures(Vector2(world.x,world.z),"storefront doorway and ATM approaches")

func audit_spectators(shops: Node) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY
	capsule.height = 1.74
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	query.exclude = [main.player.get_rid()]
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	var frame: Transform3D = shops.frames.square
	for slot in 10:
		for step in 321:
			var pose := People._pose("square","square",slot,0,step*0.0625)
			var p: Vector3 = frame*pose.p
			clear_of_fixtures(Vector2(p.x,p.z),"spectator routes")
			query.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*1.09)
			var hits := space.intersect_shape(query,1)
			check(hits.is_empty(),"spectator capsule vs streamed world",[slot,p,hits.front().collider if not hits.is_empty() else null])

func run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	Clock.set_local("2026-12-06T18:15")
	main.player.global_position = Vector3(-1502,0.2,358)
	main.player.velocity = Vector3.ZERO
	main.player.yaw = atan2(27.0,32.0)
	var dt = main.features.downtown.part
	var shops = dt.get_node("Life/shops")
	var event = dt.get_node("Life/event_streets")
	var street = dt.street_crowd
	for frame in 600:
		await get_tree().physics_frame
		if shops.stats().get("square",{}).get("skaters",0) > 0 and street.rink_out and street.tree_out and street.lights_out: break
	var state: Dictionary = shops.stats()
	var winter: Dictionary = state.get("square",{})
	fixtures.append(winter)
	check(winter.get("tree",false) and winter.get("rink",false) and winter.get("lights",false) and not winter.get("fountain",true),"visible seasonal meshes",winter)
	check(winter.get("game") == "cavaliers-0022601207","scheduled home game in progress",winter)
	check(winter.get("skaters",0)>0 and shops.cast.ids.get("square",[]).size()==10,"active skaters and spectators",winter)
	audit_paths(street)
	audit_hotspots(shops,dt.get_node("Life"))
	audit_spectators(shops)
	for i in 120:
		await get_tree().physics_frame
		for id in shops.cast.ids.get("square",[]):
			var p: Vector3 = shops.cast.batch._people[id].xf.origin
			clear_of_fixtures(Vector2(p.x,p.z),"live plaza spectators")
		for w in street.walkers:
			if w.on:
				var p: Vector3 = street.crowd._people[w.id].xf.origin
				clear_of_fixtures(Vector2(p.x,p.z),"live street walkers")
		for id in event._fans.values():
			var p: Vector3 = event._crowd._people[id].xf.origin
			clear_of_fixtures(Vector2(p.x,p.z),"live game fans")
		for index in street.skaters.n:
			var p: Vector3 = street.crowd._people[street.skaters._id[index]].xf.origin
			check(Rink.inside(Vector2(p.x,p.z),-BODY) and absf(p.y-0.105)<0.08,"live skaters inside boards",p)
	var streets: Dictionary = event.stats()
	check(streets.get("phase")=="in_progress" and streets.get("event_id")==winter.get("game") and streets.get("attendance_inside",0)>0,"event attendance during rink session",streets)
	check(counts.get("live game fans",0)>0 and counts.get("live street walkers",0)>0,"street and game crowd observed")
	# Allow the normal streaming and seasonal update timers to process both clock changes.
	for case in [["2026-12-10T21:01",true],["2026-07-10T13:00",false]]:
		Clock.set_local(case[0])
		for i in 1500:
			await get_tree().physics_frame
			if i>90 and street.rink_out==case[1] and street.skaters.n==0: break
		var s: Dictionary = shops.stats().get("square",{})
		fixtures.append(s)
		check(s.get("rink")==case[1] and s.get("tree")==case[1] and s.get("fountain")!=case[1] and s.get("skaters")==0 and shops.cast.ids.get("square",[]).size()<10,"closed session "+case[0],s)
	print("HOLIDAY SQUARE ",JSON.stringify({"checks":counts,"states":fixtures,"failures":failures}))
	var tree := get_tree()
	reparent(tree.root)
	main.queue_free()
	await tree.process_frame
	await tree.process_frame
	tree.quit(int(not failures.is_empty()))
