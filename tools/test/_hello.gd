extends Node
var main: Node
var which := ""
var out_dir := ""
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_physics_frames()
	await get_tree().create_timer(3.0).timeout
	print("HELLO playable; 3 s timer took %d ms, %d physics frames; loaded %d" % [Time.get_ticks_msec() - t0, Engine.get_physics_frames() - f0, main.streamer.loaded.size()])
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 16
	t0 = Time.get_ticks_msec(); f0 = Engine.get_physics_frames()
	await get_tree().create_timer(8.0).timeout
	print("HELLO x8: 8 s game timer took %d ms real, %d physics frames" % [Time.get_ticks_msec() - t0, Engine.get_physics_frames() - f0])
	get_tree().quit()
