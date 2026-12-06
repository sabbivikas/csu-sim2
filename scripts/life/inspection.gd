extends Node
## Local, offline QA only. Report the rendered HUD and venue state without issuing game actions.
var life: Node
var remaining := 0.0

func _process(delta: float) -> void:
	remaining -= delta
	if remaining > 0:
		return
	remaining = 0.25
	if not JavaScriptBridge.eval("window.csuLifeRequest === true", true):
		return
	var p: Vector3 = life.main.player.global_position
	var viewport := get_viewport().get_visible_rect().size
	var state := {"player": [p.x, p.y, p.z], "frame": Engine.get_frames_drawn(), "ticks_us": Time.get_ticks_usec(),
		"yaw": life.main.player.yaw, "clock": int(Clock.unix()),
		"viewport": [viewport.x, viewport.y], "controls": [], "labels": [], "components": {}}
	var main: Node = life.main
	var quality: Dictionary = main.features.settings.quality_state()
	quality.merge({"phone":main._is_phone(), "camera_far":main.player.cam.far, "stream_radius":main.streamer.load_radius, "msaa":get_viewport().msaa_3d})
	state["quality"] = quality
	for component in life.get_children():
		if component.has_method("stats"):
			state.components[str(component.name)] = component.stats()
	_collect_controls(life.main._hud_layer, Vector2.ZERO, state)
	JavaScriptBridge.eval("window.csuLifeRequest=false; window.csuLife=" + JSON.stringify(state), true)

func _collect_controls(node: Node, origin: Vector2, state: Dictionary) -> void:
	if node is Window:
		if not node.visible:
			return
		origin += Vector2(node.position)
	elif node is CanvasItem and not node.is_visible_in_tree():
		return
	if node is Button and not node.disabled:
		var box: Rect2 = node.get_global_rect()
		state.controls.append({"text": node.text if node.text!="" else node.accessibility_name, "x": origin.x + box.get_center().x, "y": origin.y + box.get_center().y})
	elif node is Label and not node.text.is_empty():
		state.labels.append(node.text)
	for child in node.get_children():
		_collect_controls(child, origin, state)
