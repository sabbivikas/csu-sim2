extends SceneTree
## Isolated real-player physics, gate/section interaction and render regressions.
## godot --headless --fixed-fps 60 -s tools/life/test_arenas.gd
## Omit --headless and append -- --shots for local visual fixtures.
const Arenas := preload("res://scripts/life/arenas.gd")
const Player := preload("res://scripts/player.gd")
const Rules := preload("res://scripts/life/commerce/rules.gd")
const Shelf := preload("res://scripts/life/commerce/catalog.gd")
const Calendar := preload("res://scripts/life/calendar.gd")
class Game extends Node3D:
	var player := Player.new()
	var _hud_layer := CanvasLayer.new()
	var _hud_scale := 1.0
	var features := {}

class Service extends Node:
	signal seller_handoff(venue_id, event_id, item, order_id)
	signal gate_presented(venue_id, event_id)
	var calendar := Calendar.new()
	var purchases = self
	var screening := preload("res://scripts/life/sports/gate_screening.gd").new()
	func _ready() -> void: add_child(screening)
	var wallet := {"money":100000,"ledger":[]}
	var venues := Shelf.read_file("venues")
	var windows := []
	func venue(id: String) -> Dictionary: return venues[id]
	func game_at(id: String, now: int) -> Dictionary: return calendar.current(id,now)
	func ticket_section(id: String, eid: String) -> String:
		var receipt: Dictionary = wallet.get("life_tickets",{}).get(eid,{})
		return receipt.get("section","") if receipt.get("venue","")==id else ""
	func has_ticket(id: String, eid: String) -> bool: return ticket_section(id,eid)!=""
	func open_seller(id: String, _context: Dictionary) -> void: windows.append("ticket/"+id)
	func open_gate_wallet(id: String, eid: String, _seller: String) -> void:
		windows.append("scan/"+id)
		screening.begin(id, eid)
		screening.confirm(id, eid)
		gate_presented.emit(id,eid)
	func open_concessions(id: String) -> void: windows.append("food/"+id)

var main := Game.new()
var life := Service.new()
var gates := Arenas.new()
var errors := []
var shots := false

func check(ok: bool, why: String) -> void:
	if not ok:
		errors.append(why)
		printerr("FAIL ",why)

func _init() -> void:
	_run.call_deferred()

func _material_lifetime() -> void:
	var kit := Arenas.Kit.new()
	kit.box(Vector3.ZERO,Vector3.ONE,Color.WHITE)
	var one := kit.mesh()
	var two := kit.mesh()
	var tracked := weakref(one.surface_get_material(0)) as WeakRef
	check(tracked.get_ref()==two.surface_get_material(0),"shared arena material")
	one = null
	check(tracked.get_ref()!=null,"second surface retains the material")
	two = null
	check(tracked.get_ref()==null,"no script owns the material after the last mesh")

func _run() -> void:
	_material_lifetime()
	root.add_child(main)
	main.add_child(main._hud_layer)
	main.add_child(main.player)
	main.add_child(life)
	main.add_child(gates)
	gates.setup(main,life)
	main.player.frozen = false
	shots = OS.get_cmdline_user_args().has("--shots") and DisplayServer.get_name()!="headless"
	if shots: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/life/arenas"))
	Rules.position = func(): return main.player.global_position
	Shelf.load_catalog()
	for team in ["browns","guardians","cavaliers","monsters"]:
		await visit(team)
	Rules.position = Callable()
	print("ARENAS: four sports, ",errors.size()," failures")
	quit(int(not errors.is_empty()))

func visit(team: String) -> void:
	var id := team if team in ["browns","guardians"] else "rocket"
	var door := gates._door(id)
	var now := int(Clock.unix())
	var start := now-121
	var game := {"id":"fixture-"+team,"venue":id,"team":team,"home":true,"on_site":true,"start":start,"date":Shelf.date_at(start),"opponent":"Visiting team"}
	# Only replace the schedule and price rows; the receipt is issued by the production purchase rules.
	Shelf.catalog.events[game.id] = {"team":team,"venue":id,"opens":Calendar.opens(game),"ends":Calendar.ends(game),"date":game.date}
	Shelf.catalog.teams[team] = {"venue":id,"sections":[{"id":"lower_endzone","label":"Lower endzone","price_cents":500},{"id":"upper_sideline","label":"Upper sideline","price_cents":300}],"concessions":[]}
	main.player.position = door+Vector3.UP*0.1
	main.player.velocity = Vector3.ZERO
	life.calendar.load_schedule([])
	gates._activate()
	check(not gates.arena and gates.stats().players==0 and "closed" in gates.message,id+" quiet day")
	life.calendar.load_schedule([game])
	gates._activate()
	check(not gates.arena and "required" in gates.message,id+" gate stopped visitor without this ticket")
	var office: Arenas.Office = gates.offices[id]
	office.data.shifts = [[now-300,now+300,game.id]]
	life.windows.clear()
	main.player.position = office.global_position
	office.update_service(now,true,0.15)
	gates._activate()
	check(office.lined_up and office.ahead==2,id+" joined physical line")
	gates._activate()
	check(("ticket/"+id) not in life.windows,id+" waiting fans served first")
	office.update_service(now,true,1.3)
	office.update_service(now,true,1.3)
	gates._activate()
	check(life.windows.back()=="ticket/"+id,id+" actual ticket window hook")
	var order := {"venue":id,"event_id":game.id,"item":"lower_endzone","catalog":Shelf.version(),"order_id":"visit-"+team,
		"office_id":office.office_id,"channel":office.data.channel}
	check(Rules.purchase(life.wallet,"life.ticket",order,now)=="",id+" wallet purchase")
	life.seller_handoff.emit(id,game.id,"lower_endzone",order.order_id)
	check(gates.handoff.get("order")==order.order_id,id+" wallet handoff")
	for tick in 30:
		office.update_service(now,true,0.15)
	for fan in range(office.FAN_COUNT):
		check(not office.actors.has(2+fan),id+" returning fan leaves the buyer clear")
	gates._scan(id,game.id)
	check(not gates.arena,id+" cannot scan at seller")
	main.player.position = office.to_global(office.SCAN)
	gates._process(0.25)
	check(not office.customer_leaving and not office.lined_up,id+" window serves the next customer after exit")
	main.player.position = door + Vector3.UP*0.1
	gates._scan(id,game.id+"-other")
	check(not gates.arena,id+" mismatch at scanner")
	var mask := main.player.collision_mask
	gates._activate()
	var bowl := gates.arena
	check(bowl!=null,id+" admitted current ticket")
	if not bowl: return
	var material := bowl.contest.home.mesh.surface_get_material(0) as StandardMaterial3D
	check(material!=null and material==bowl.contest.away.mesh.surface_get_material(0) and material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"shared live unlit material")
	await physics_frame
	await physics_frame
	bowl.update(start-600)
	check(bowl.contest.athlete_count()==0 and bowl.crowd_count>0 and "Pregame" in bowl.board.text,team+" pregame")
	bowl.update(now)
	var required := int({"browns":22,"guardians":11,"cavaliers":10,"monsters":12}[team])
	check(bowl.contest.athlete_count()==required and "Simulated score" in bowl.board.text and game.opponent in bowl.board.text,team+" live matchup")
	var old_ball := bowl.contest.ball.position
	bowl.update(now+2)
	check(bowl.contest.ball.position.distance_to(old_ball)>0.01,team+" ball moves")
	bowl.update(start+10.90*int(bowl.contest.INFO[team][2]))
	check(bowl.contest.reacting and bowl.crowd.any(func(group): return group.position.y>0.05),team+" crowd reacts to a play")
	bowl.update(Calendar.ends(game)-10)
	check(bowl.contest.points.x+bowl.contest.points.y>0,team+" deterministic scoring")
	bowl.update(now)
	await walk(bowl.anchors.concessions)
	gates._activate()
	check(life.windows.back()=="food/"+id and Shelf.near(id,false,main.player.global_position),id+" concession checkout in range")
	await walk(Vector3(0,8,bowl.front+21))
	await walk(Vector3(16.5,8,bowl.front+20))
	await walk(bowl.anchors.restroom)
	check(gates.stats().room=="restroom",id+" reachable restroom")
	await walk(Vector3(16.5,8,bowl.front+20))
	await walk(bowl.sections.upper_sideline.gate)
	gates._activate()
	check(not gates.in_section and "Your ticket" in gates.message,id+" wrong section refused")
	await walk(bowl.sections.lower_endzone.gate)
	gates._activate()
	check(gates.in_section,id+" assigned section")
	gates._activate()
	check(main.player.sit_anim=="sit",id+" seated in assigned section")
	if shots:
		await picture(team,bowl,bowl.sections.lower_endzone.seat+bowl.sections.lower_endzone.facing*Vector3(0,2.0,1.4),Vector3(0,3,0))
		if team=="cavaliers":
			await picture("rocket-concourse",bowl,Vector3(6,9.9,bowl.front+14),Vector3(-7,9.9,bowl.front+25))
	gates._activate()
	check(not gates.in_section,id+" return to concourse")
	await walk(bowl.anchors.exit)
	gates._activate()
	check(not gates.arena and main.player.position.distance_to(door)<1 and main.player.collision_mask==mask,id+" normal exit restores street")
	await process_frame
	gates._activate()
	check(gates.arena!=null,id+" valid receipt can re-enter without buying twice")
	life.calendar.load_schedule([])
	gates._process(1.0)
	check(not gates.arena and not gates.in_section and gates.stats().fans==0,id+" closing unloads the game and returns visitor")
	await process_frame

func walk(local: Vector3) -> void:
	var player := main.player
	var target := gates.arena.to_global(local)
	for frame in 600:
		var d := Vector3(target.x-player.position.x,0,target.z-player.position.z)
		if d.length()<0.18: break
		player.drive = d.normalized()*4
		await physics_frame
	player.drive = Vector3.ZERO
	check(player.position.distance_to(target)<0.6,"walk to "+str(local)+" actual "+str(gates.arena.to_local(player.position)))

func picture(label: String,bowl: Node3D,eye: Vector3,target: Vector3) -> void:
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.cull_mask = Arenas.Bowl.LAYER
	cam.fov = 64
	cam.look_at_from_position(bowl.to_global(eye),bowl.to_global(target))
	cam.make_current()
	main._hud_layer.hide()
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_png("res://shots/life/arenas/"+label+".png")==OK,"save "+label)
	main.player.cam.make_current()
	main._hud_layer.show()
	cam.queue_free()
