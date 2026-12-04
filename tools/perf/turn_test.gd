extends Node
## First-look stalls: wait for the first streaming to
## settle, then turn the player through 8 headings, 0.6 s each, with --framelog printing any frame over 50 ms.
##   godot --path . --resolution 1280x720 -- --notitle --tour=turn --tour-script=res://tools/perf/turn_test.gd \
##         --time=2026-12-03T14:00 --framelog [--nowarm]

var main: Node
var which := ""
var out_dir := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	while main._playable_ms < 0:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while (not main.streamer._queue.is_empty() or not main.streamer._pending.is_empty()) and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	print("TURN settled at %.2f s, %d chunks" % [Time.get_ticks_msec() / 1000.0, main.streamer.loaded.size()])
	var y0: float = main.player.yaw
	for i in range(1, 9):
		main.player.yaw = y0 + TAU * i / 8.0
		print("TURN %d at %.2f s" % [i, Time.get_ticks_msec() / 1000.0])
		await get_tree().create_timer(0.6).timeout
	print("TURN done")
	get_tree().quit()
