extends Node
## polish: opt-in loopback QA for the local Godot export. The probe reads the
## real HUD and moves the offline test player between existing benchmark views.
var main: Node
var callback: JavaScriptObject
var target_chunk := ""
var loaded_ticks := 0
var sample_time := 0.0

func _ready() -> void:
	main = get_parent()
	if not OS.has_feature("web") or main._args.get("server") != "off": return
	if not JavaScriptBridge.eval("['localhost','127.0.0.1'].includes(location.hostname)",true): return
	callback = JavaScriptBridge.create_callback(_place)
	JavaScriptBridge.get_interface("window").csuPolishPlace = callback

func _place(args: Array) -> void:
	if args.size() != 5: return
	target_chunk = str(args[4])
	loaded_ticks = 0
	main.player.frozen = true
	main.player.global_position = Vector3(args[0], args[1] + 0.15, args[2])
	main.player.velocity = Vector3.ZERO
	main.player.yaw = args[3]
	main.player.stick = Vector2.ZERO

func _physics_process(_dt: float) -> void:
	if target_chunk.is_empty() or not main.streamer.loaded.has(target_chunk): return
	loaded_ticks += 1
	if loaded_ticks >= 4:
		main.player.frozen = false
		target_chunk = ""

func _process(dt: float) -> void:
	if not callback or not main.features.has("player_extras"): return
	sample_time += dt
	if sample_time < 0.12: return
	sample_time = 0.0
	var player = main.player
	var touch = main.features.player_extras.touch
	var vp := get_viewport().get_visible_rect().size
	var controls := {}
	var layers := [main._hud_layer, main.features.settings._layer, main.features.ui._layer]
	if main.features.has("photobooth"): layers.append(main.features.photobooth.layer)
	for layer in layers:
		if not layer.visible: continue
		for node in layer.find_children("*", "BaseButton", true, false):
			var label_: String = node.text if not node.text.is_empty() else node.accessibility_name
			if not node.is_visible_in_tree() or label_.is_empty(): continue
			var center: Vector2 = node.get_global_rect().get_center() / vp
			controls[label_] = [center.x, center.y]
	var markers := {}
	if touch:
		for key in ["view","run","jump","use"]:
			var center: Vector2 = touch.button_rect(key).get_center() / vp
			markers[key] = [center.x, center.y]
	var state := {"entryHint":main.interiors.entry_hint.is_visible_in_tree(),"xy":[player.position.x,player.position.z],"height":player.position.y,
		"yaw":player.yaw,"indoor":player.indoor,"frozen":player.frozen,"running":player.run_toggle,
		"stick":player.stick.length(),"firstPerson":player.first_person,"shoulder":player.shoulder,"touch":touch != null and touch.is_visible_in_tree(),
		"controls":controls,"buttons":markers,"room":main.interiors.zone_label.text,
		"drawnFrames":Engine.get_frames_drawn(),"engineMs":Time.get_ticks_msec(),
		"chunks":main.streamer.loaded.keys(),"placing":target_chunk,"scale":get_viewport().scaling_3d_scale,"fps":Engine.get_frames_per_second()}
	if main.features.has("photobooth"):
		var booth = main.features.photobooth
		state.booth = [booth.phase, booth.exposures.size()]
	JavaScriptBridge.eval("window.csuPolish = %s" % JSON.stringify(state),true)
