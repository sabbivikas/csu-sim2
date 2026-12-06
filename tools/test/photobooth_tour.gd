extends Node
## Rendered game tour. For group capture start the host, the touch guest, then the two relay test guests.
var main: Node
var which := ""
var out_dir := ""
var booth: Node
var failed := false

func _ready() -> void:
	run.call_deferred()

func check(test: bool, label_: String) -> void:
	print("PHOTO ", "PASS " if test else "FAIL ",label_)
	if not test: failed = true

func snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir+"/"+tag+".png")

func tap(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.index = 0
		event.pressed = down
		get_viewport().push_input(event,true)
		await get_tree().process_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	booth = main.features.photobooth
	main._spawn_ids.erase("in_BH")
	main.streamer.must = main._spawn_ids
	while main._playable_ms<0: await get_tree().process_frame
	var net = main.features.net
	if which!="solo":
		while not net.online(): await get_tree().process_frame
	var phone = main.features.smartphone
	while phone.account=="": await get_tree().process_frame
	var cab: Node3D = booth.cabinets.square
	check(booth.markers.size()==6,"six map destinations")
	check(booth.console==null and booth.find_children("*","SubViewport",true,false).is_empty(),"idle booth has no camera viewport")
	main.player.global_position = cab.to_global(Vector3(0,.12,1.23))
	main.player.velocity = Vector3.ZERO
	await get_tree().create_timer(.6).timeout
	if which=="host":
		var previous := get_viewport().get_camera_3d()
		var cam := Camera3D.new()
		cab.add_child(cam)
		cam.position = Vector3(-2.65,1.85,4.25)
		cam.look_at(cab.to_global(Vector3(0,1.34,0)))
		cam.current = true
		main._hud_layer.hide()
		await get_tree().create_timer(.6).timeout
		await snap("cabinet")
		main._hud_layer.show()
		cam.free()
		previous.current = true
	var wallet: int = main.features.economy.money()
	var before := DirAccess.get_files_at(phone._folder()) if DirAccess.dir_exists_absolute(phone._folder()) else PackedStringArray()
	if which=="guest" or which=="solo":
		await tap(booth.prompt)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.keycode = KEY_E
		key.pressed = true
		get_viewport().push_input(key,true)
	while booth.phase!="lobby": await get_tree().process_frame
	check(true,"entered via touch" if which!="host" else "entered with E")
	if which!="solo":
		while booth.people.size()!=4: await get_tree().process_frame
	if which!="guest":
		booth.console.caption.text = "Meet me by the tree"
		booth.console.layout_picker.select(1 if which=="solo" else 0)
		if which=="solo": await tap(booth.console.shutter)
		else: booth.console.shutter.pressed.emit()
	while booth.phase!="shooting": await get_tree().process_frame
	booth.choose_pose("wave" if which!="guest" else "dance2")
	if which=="host":
		await get_tree().create_timer(.5).timeout
		await snap("friends")
	while booth.exposures.size()<2: await get_tree().process_frame
	booth.choose_pose("jump" if which!="guest" else "heart")
	while booth.print_camera==null: await get_tree().process_frame
	var frames: Array = booth.exposures.duplicate()
	var settings: Dictionary = booth.options.duplicate()
	if which=="host":
		for i in 10:
			await snap("feed-%02d" % i)
			await get_tree().create_timer(.14).timeout
	while booth.phase!="": await get_tree().process_frame
	var after := DirAccess.get_files_at(phone._folder())
	var added := ""
	for f in after:
		if f.ends_with(".png") and f not in before: added = f
	check(added!="","PNG delivered to participant yearbook")
	if added!="":
		var img := Image.load_from_file(phone._folder()+"/"+added)
		check(img.get_size()==(Vector2i(1240,1240) if which=="solo" else Vector2i(640,2100)),"full print resolution")
		print("PHOTO print digest ",FileAccess.get_sha256(phone._folder()+"/"+added))
		if which=="solo":
			phone.open_app("Photos")
			check(phone.choices.find_children("*","Button",true,false).any(func(b): return b.text=="Download PNG"),"Photos exposes PNG download")
	check(wallet==main.features.economy.money(),"free session")
	check(booth.find_children("*","SubViewport",true,false).is_empty(),"camera released after printing")
	if which=="host":
		for i in 6:
			settings.style = i
			settings.layout = "square" if i%2 else "strip"
			var img: Image = await booth.Print.compose(self,frames,settings,"Public Square")
			img.save_png(out_dir+"/style-%d.png" % i)
	print("PHOTO TOUR DONE ",which)
	get_tree().quit(1 if failed else 0)
