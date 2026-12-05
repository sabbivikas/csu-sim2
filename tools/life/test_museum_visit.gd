extends Node
## Integrated native tour. The launcher selects an isolated save. Only the
## entrance action places the player inside; all seven floors are walked.
const Lobby := preload("res://scripts/life/museum/admissions.gd")
const Rooms := preload("res://scripts/life/museum/rooms.gd")
var main: Node
var out_dir: String
var museum: Node
var purchases: Node
var origin: Vector3
var failed := false

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> bool:
	print("MUSEUM ", "PASS " if ok else "FAIL ", what)
	if not ok:
		failed=true
		get_tree().quit(1)
	return ok

func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame

func _walk(target: Vector2) -> bool:
	for i in 700:
		var p: Vector3 = main.player.global_position-origin
		var delta := target-Vector2(p.x,p.z)
		if delta.length()<.14:
			main.player.drive=Vector3.ZERO
			await _wait(4)
			return true
		var dir := delta.normalized()
		main.player.drive=Vector3(dir.x,0,dir.y)*4
		await get_tree().physics_frame
	return _check(false,"walk to %s stopped at %s" % [target,main.player.global_position-origin])

func _action(label: String) -> bool:
	await _wait(16)
	if not _check(museum.stats().prompt==label, "visible control: "+label):
		return false
	museum._button.pressed.emit()
	return true

func _view(id: String, eye: Vector3, target: Vector3) -> void:
	if not main._args.has("museum-shots"):
		return
	var camera := Camera3D.new()
	add_child(camera)
	camera.global_position=origin+eye
	camera.look_at(origin+target)
	camera.fov=62
	camera.make_current()
	var hud: bool=main._hud_layer.visible
	main._hud_layer.hide()
	await _wait(3)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://"+out_dir)
	DirAccess.make_dir_recursive_absolute(path)
	var result := get_viewport().get_texture().get_image().save_png(path+"/"+id+".png")
	print("MUSEUM CAMERA ",id," eye=",origin+eye," target=",origin+target)
	_check(result==OK,id+" PNG")
	main.player.cam.make_current()
	main._hud_layer.visible=hud
	camera.queue_free()

func _player_view(id: String) -> void:
	if not main._args.has("museum-shots"):
		return
	await _wait(8)
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://"+out_dir)
	DirAccess.make_dir_recursive_absolute(path)
	_check(get_viewport().get_texture().get_image().save_png(path+"/"+id+".png")==OK,id+" PNG")

func _run() -> void:
	for i in 3600:
		if main._playable_ms>=0:
			break
		await get_tree().process_frame
	if not _check(main._playable_ms>=0,"world streamed"):
		return
	museum=main.features.downtown.part.get_node("Life/museum")
	purchases=main.features.downtown.part.get_node("Life/purchases")
	origin=museum.entrance+museum.INTERIOR_OFFSET
	var feet: Vector3=main.player.global_position
	# Use the same world-space walking helper to approach the real plaza kiosk.
	if not await _walk(Vector2(museum.entrance.x+1.2-origin.x,museum.entrance.z-origin.z)):
		return
	if not _check(not museum.stats().inside and not museum.stats().has_ticket,"unpaid player outside"):
		return
	if not await _action("Enter Rock Hall lobby"):
		return
	await _wait(16)
	if not _check(museum.stats().inside and not museum.stats().has_ticket,"public lobby entry without ticket"):
		return
	await _player_view("entry-player")
	if not await _walk(Vector2(0,Lobby.SCANNER.z)):
		return
	await _wait(16)
	if not _check(museum._button.disabled and "Ticket required" in museum.stats().prompt,"unpaid scanner refusal"):
		return
	main.player.drive = Vector3.FORWARD*4
	await _wait(54)
	main.player.drive = Vector3.ZERO
	if not _check(main.player.global_position.z-origin.z > 10.5,"closed barrier blocks gallery"):
		return
	for q in [Vector2(0,Lobby.DESK.z),Vector2(Lobby.DESK.x,Lobby.DESK.z)]:
		if not await _walk(q):
			return
	await _view("admissions-desk",Vector3(-2.7,Rooms.STEP+1.63,22.6),Vector3(-3.5,Rooms.STEP+1.05,18.5))
	if not await _action("Talk to Mara · Admissions"):
		return
	if not _check(purchases.panel.visible and purchases.heading.text==Lobby.SELLER,"named seller conversation"):
		return
	var before: int=main.features.economy.money()
	var buy: Button=null
	for child in purchases.choices.get_children():
		if child is Button and not child.disabled:
			buy=child
	if not _check(buy!=null and buy.text.contains("40.00"),"automatic CSU student offer"):
		return
	buy.pressed.emit()
	await _wait(30)
	if not _check(before-main.features.economy.money()==4000 and museum.stats().has_ticket and museum.stats().last_action=="ticket handed over","wallet charged and dated ticket handed over"):
		return
	if not _check(museum._lobby.pass_card.visible,"physical ticket on seller side of counter"):
		return
	await _player_view("admissions-receipt")
	purchases.panel.hide()
	await _wait(28)
	await _view("admissions-handoff",Vector3(-1.55,Rooms.STEP+1.56,20.7),Vector3(-3.48,Rooms.STEP+1.22,18.60))
	for q in [Vector2(0,Lobby.DESK.z),Vector2(0,Lobby.SCANNER.z)]:
		if not await _walk(q):
			return
	if not _check(not museum.stats().scanned,"purchase alone keeps gate closed"):
		return
	if not await _action("Scan gallery ticket"):
		return
	if not _check(museum.stats().scanned,"scan opens gallery"):
		return
	await _view("atrium",Vector3(-10.7,Rooms.STEP+1.85,25.4),Vector3(.1,Rooms.STEP+5.4,15.4))
	for q in [Vector2(0,9),Vector2(5.9,8.7),Vector2(5.9,-8.8),Vector2(9.75,-8.8),Vector2(9.75,8.8)]:
		if not await _walk(q):
			return
	if not _check(absf(main.player.global_position.y-origin.y)<.15,"walked down to L0"):
		return
	for q in [Vector2(4.5,8.8),Vector2(4.5,0),Vector2(-4,0)]:
		if not await _walk(q):
			return
	main.player.yaw=0
	main.player.pitch=-.08
	await _player_view("gallery-player")
	await _view("gallery",Vector3(-7.0,1.86,-2.3),Vector3(-3.3,1.85,-8.3))
	await _view("gallery-detail",Vector3(-5.35,1.55,-5.20),Vector3(-4,1.5,-7.58))
	if not _check(museum.stats().cases==7 and museum.stats().visitors==21 and museum.stats().reading>0 and museum.stats().walking>0,"Saturday visitors walk and browse"):
		return
	for q in [Vector2(4.5,0),Vector2(4.5,8.8)]:
		if not await _walk(q):
			return
	for floor_id in 6:
		if not await _flight(floor_id,true):
			return
	for floor_id in range(5,0,-1):
		if not await _flight(floor_id,false):
			return
	for q in [Vector2(5.9,-8.8),Vector2(5.9,8.8),Vector2(0,9),Vector2(0,26.1)]:
		if not await _walk(q):
			return
	if not await _action("Exit to plaza"):
		return
	if not _check(not museum.stats().inside and museum.stats().visitors==0 and main.player.global_position.distance_to(feet)<9,"plaza return and interior unload"):
		return
	if not await _action("Enter Rock Hall lobby"):
		return
	if not _check(not museum.stats().scanned and museum.stats().has_ticket,"same-day re-entry requires fresh scan"):
		return
	Clock.set_local("2026-12-05T17:00")
	await _wait(25)
	if not _check(not museum.stats().inside and museum.stats().prompt=="Museum closed","closing returns visitor and locks gate"):
		return
	if not _check(main.player.falls.is_empty(),"no safety-net rescues"):
		return
	get_tree().quit(0)

func _flight(n: int, up: bool) -> bool:
	var x := 9.75 if n%2==0 else 13.25
	var z := 8.8 if n%2==0 else -8.8
	if not up:
		z=-z
	if not await _walk(Vector2(x,z)) or not await _walk(Vector2(x,-z)):
		return false
	var expected := n+1 if up else n
	return _check(absf(main.player.global_position.y-origin.y-Rooms.STEP*expected)<.16,"walked to level "+str(expected))
