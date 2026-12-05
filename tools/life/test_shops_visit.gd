extends Node
## Run the normal world with --tour=shops --tour-script=res://tools/life/test_shops_visit.gd --econ-offline.
const FLOOR := preload("res://scripts/life/shops/lobby.gd").FLOOR
var main: Node
var which: String
var out_dir: String
var fails := 0

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		printerr("SHOP VISIT FAIL ",msg)
		fails+=1

func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func press_use() -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_U
	press.physical_keycode = KEY_U
	press.pressed = true
	get_viewport().push_input(press,true)
	await wait_frames(2)
	press.pressed = false
	get_viewport().push_input(press)

func run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	var shops = main.features.downtown.part.get_node("Life/shops")
	for key in ["key","citizens","huntington","hq","office","clothing"]:
		Clock.set_local("2026-12-08T12:30")
		var f: Transform3D = shops.frames[key]
		main.player.frozen=true
		main.player.global_position=f*Vector3(0,0.2,-1.65)
		await wait_frames(90)
		main.player.frozen=false
		await wait_frames(12)
		check(shops.action_at(main.player.global_position).get("action")=="enter",key+" sidewalk")
		print("Shop input ",key," ",shops.prompt.text," visible ",shops.prompt.is_visible_in_tree()," disabled ",shops.prompt.disabled)
		await press_use()
		await wait_frames(35)
		var inside: Vector3 = f.affine_inverse()*main.player.global_position
		check(absf(inside.y-FLOOR)<0.3 and inside.z>3.4 and inside.z<6.0 and main.player.is_on_floor(),key+" lobby floor and entry")
		# Walk the normal player capsule into the middle of the lobby.
		main.player.drive=f.basis*Vector3(0,0,2.2)
		await wait_frames(52)
		main.player.drive=Vector3.ZERO
		var walked: Vector3 = f.affine_inverse()*main.player.global_position
		check(walked.z>inside.z+0.8,key+" walk into lobby")
		if key=="key" or key=="huntington":
			var p := Vector3(3.65,FLOOR+0.2,6.35) if key=="key" else Vector3(2.1,0.2,-1.65)
			main.player.global_position=f*p
			await wait_frames(15)
			var money: int = main.features.economy.money()
			check(shops.action_at(main.player.global_position).get("action")=="atm",key+" ATM reach")
			await press_use()
			check(shops.balance_label.visible and shops.balance_label.text.contains("$") and main.features.economy.money()==money,key+" read-only wallet")
		Clock.set_local("2026-12-25T23:00")
		main.player.global_position=f*Vector3(0,FLOOR+0.2,4.65)
		await wait_frames(40)
		check(shops.action_at(main.player.global_position).get("action")=="exit",key+" exit after close")
		await press_use()
		await wait_frames(12)
		check(shops.action_at(main.player.global_position).get("action")=="closed",key+" refused after close")
		if key=="huntington":
			main.player.global_position=f*Vector3(2.1,0.2,-1.65)
			await wait_frames(10)
			check(shops.action_at(main.player.global_position).get("action")=="atm","24h walk-up")
	print("Downtown shop visits: ",fails," failures")
	var tree := get_tree()
	var result := int(fails>0)
	reparent(tree.root)
	main.queue_free()
	await tree.process_frame
	await tree.process_frame
	tree.quit(result)
