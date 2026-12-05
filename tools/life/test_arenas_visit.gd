extends SceneTree
## Native normal-game visit with a disposable offline profile. Start at a venue
## entrance during a scheduled home game (--at=x,z and --time=...). This buys a
## ticket via the real menu, walks from the concourse to the assigned portal,
## takes the seat, then returns to the street. --arena-shots saves local PNGs.
const Arenas := preload("res://scripts/life/arenas.gd")
var main: Node
var gates: Arenas
var shop: Node
var id: String
var shots := false

func _init() -> void:
	run.call_deferred()

func until(predicate: Callable, what: String, seconds := 15) -> bool:
	var end := Time.get_ticks_msec()+seconds*1000
	while not predicate.call():
		if Time.get_ticks_msec()>end:
			printerr("ARENA VISIT FAIL ",what," ", gates.stats() if gates else {})
			quit(1)
			return false
		await process_frame
	return true

func walk(local: Vector3) -> bool:
	var target := gates.arena.to_global(local)
	for frame in 600:
		var d: Vector3 = target-main.player.global_position
		d.y = 0
		if d.length()<0.2:
			main.player.drive = Vector3.ZERO
			for i in 12: await physics_frame
			return true
		main.player.drive = d.normalized()*4
		await physics_frame
	printerr("ARENA VISIT FAIL walk ",local," at ",gates.arena.to_local(main.player.global_position))
	quit(1)
	return false

func picture(label: String) -> void:
	if not shots: return
	await process_frame
	RenderingServer.force_draw(false)
	var dir := "res://shots/life/arena-visits"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if root.get_texture().get_image().save_png(dir+"/"+id+"-"+label+".png")!=OK:
		push_error("Unable to save arena visit screenshot")
		quit(1)

func run() -> void:
	var profile := OS.get_environment("CSU_LIFE_TEST_PROFILE")
	var args := OS.get_cmdline_user_args()
	if profile=="" or not OS.get_user_data_dir().begins_with(profile+"/") or not "--server=off" in args or not "--econ-offline" in args:
		printerr("Use a disposable offline test profile")
		quit(2)
		return
	shots = "--arena-shots" in args and DisplayServer.get_name()!="headless"
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	main = current_scene
	if not await until(func(): return main._playable_ms>=0 and not main.player.frozen,"world ready",90): return
	var life = main.features.downtown.part.get_node("Life")
	gates = life.get_node("arenas")
	shop = life.purchases
	if "--arena-all" in args:
		# Only move between exterior starting points. Every interior visit must
		# go through the normal gate and purchase its own event receipt.
		for pair in [["browns","2026-12-06T13:02"],["guardians","2026-10-18T17:10"],["rocket","2026-12-06T18:02"],["rocket","2026-12-02T19:02"]]:
			Clock.set_local(pair[1])
			main.player.global_position = gates._door(pair[0])+Vector3.UP*0.10
			main.player.velocity = Vector3.ZERO
			if not await until(func(): return gates.nearby==pair[0],"arrived at street kiosk"): return
			if not await visit(life): return
	else:
		if not await visit(life): return
	quit()

func visit(life: Node) -> bool:
	if not await until(func(): return gates.tickets.is_visible_in_tree(),"street controls"): return false
	var venue := gates.nearby
	var game: Dictionary = life.game_at(venue,int(Clock.unix()))
	if game.is_empty() or life.has_ticket(venue,game.id):
		printerr("Supply a fresh profile at an active game's gate")
		quit(1)
		return false
	id = game.team
	gates.use.pressed.emit()
	if not await until(func(): return not gates.arena and "ticket" in gates.message,"unpaid refusal"): return false
	await picture("gate")
	gates.tickets.pressed.emit()
	if not await until(func(): return shop.panel.visible,"ticket window"): return false
	var order: Button
	for i in shop.games.item_count:
		if shop.games.get_item_metadata(i)==game.id:
			shop.games.select(i)
			shop.games.item_selected.emit(i)
			break
	for child in shop.choices.get_children():
		if child is Button and not child.disabled:
			order=child
			break
	if not order:
		printerr("No affordable section for ",game.id," ",shop.stats())
		quit(1)
		return false
	var before: int = main.features.economy.money()
	order.pressed.emit()
	if not await until(func(): return life.has_ticket(venue,game.id) and main.features.economy.money()<before,"paid receipt"): return false
	shop.panel.hide()
	if not await until(func(): return not main.player.frozen,"back to street"): return false
	gates.use.pressed.emit()
	if not await until(func(): return gates.admitted==venue,"gate admitted"): return false
	for i in 20: await physics_frame
	await picture("concourse")
	var bowl := gates.arena
	if not await walk(bowl.anchors.concessions): return false
	gates.use.pressed.emit()
	if not await until(func(): return shop.panel.visible and not shop.ticket,"concessions"): return false
	shop.panel.hide()
	if not await walk(bowl.sections[gates.section].gate): return false
	gates.use.pressed.emit()
	if not await until(func(): return gates.in_section and gates.stats().players>0,"live sport"): return false
	for i in 20: await physics_frame
	await picture("bowl")
	gates.use.pressed.emit()
	if shots:
		# Seat-level view through the ordinary first-person player camera.
		var previous: bool = main.player.first_person
		main.player.first_person = true
		for i in 10: await physics_frame
		await picture("seat")
		main.player.first_person = previous
	print("ARENA VISIT ",game.id," ",gates.stats())
	if bowl.sections[gates.section].standing:
		if not await walk(bowl.sections[gates.section].seat+Vector3.BACK*3.8): return false
	gates.use.pressed.emit()
	if not await until(func(): return not gates.in_section,"leave section"): return false
	if not await walk(bowl.anchors.exit): return false
	gates.use.pressed.emit()
	if not await until(func(): return not gates.arena and gates.nearby==venue,"street return"): return false
	print("ARENA VISIT PASS ",id)
	return true
