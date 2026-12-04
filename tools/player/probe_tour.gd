extends Node
## Debug walk (player part): start indoors with --inside-at and drive toward --probe-to=x,z, printing contacts.
var main: Node
var which := ""
var out_dir := ""

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var p: CharacterBody3D = main.player
	while main._playable_ms < 0 or not main.streamer.loaded.has("in_BH"):
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var to := String(main._args.get("probe-to", "71.0,-96.0")).split(",")
	var q := Vector2(float(to[0]), float(to[1]))
	for i in 240:
		var pos := p.global_position
		var d := Vector2(q.x - pos.x, q.y - pos.z)
		if d.length() < 0.15:
			break
		var v := d.normalized() * 1.4
		p.drive = Vector3(v.x, 0, v.y)
		await get_tree().physics_frame
		var info := ""
		for c in p.get_slide_collision_count():
			var col := p.get_slide_collision(c)
			info += " [%s n=%s at %s]" % [col.get_collider().name if col.get_collider() else "?", str(col.get_normal()), str(col.get_position())]
		if i % 10 == 0 or info != "":
			print("PROBE %d pos=%s floor=%s wall=%s mask=%d%s" % [i, str(p.global_position), p.is_on_floor(), p.is_on_wall(), p.collision_mask, info])
	p.drive = Vector3.ZERO
	print("PROBE end ", p.global_position)
	get_tree().quit()
