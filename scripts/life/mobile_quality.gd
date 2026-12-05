extends RefCounted
## Downtown-life mobile presentation. Distances are measured from the streaming chunk's
## perimeter. The downtown map already has a low-poly skyline shell for every landmark.
const STREAM_METRES := 130.0
const LANDMARK_BONUS := 35.0
const INTERIOR_METRES := 65.0
const CAMERA_METRES := 450.0
const RENDER_PIXELS := 315000.0
const WALKERS := 32
const STADIUM_SHELLS := ["dt_lm_progressive_field", "dt_lm_rocket_arena", "dt_lm_stadium"]
const PRESET := {"scale": 0.68, "shadows": 0, "dist": 0.0, "grass": false, "far_trees": false, "lod": 6.0}

static func touch_browser() -> bool:
	# iPad Safari's desktop user agent identifies itself as a Mac. Trackpad and
	# mouse support on an actual Mac do not set maxTouchPoints to a multitouch panel.
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"navigator.maxTouchPoints > 1 && (/iPad|iPhone|iPod|Android/.test(navigator.userAgent) || navigator.platform === 'MacIntel')", true))

## The far-city shader draws the OSM outline once the eye passes the landmark switch.
## Unloading keeps 100 m of hysteresis, so release the detail draw calls during that interval.
static func update_shells(streamer: Node, eye: Vector3, switch_distance: float) -> void:
	preload("res://scripts/life/mobile_exterior.gd").update(streamer, eye)
	if not streamer.loaded.has("dt_far_city"):
		return
	for id: String in STADIUM_SHELLS:
		if not streamer.loaded.has(id):
			continue
		var chunk: Dictionary = streamer._chunk(id)
		var distance := Vector2(eye.x - float(chunk.cx), eye.z - float(chunk.cz)).length() - float(chunk.r)
		streamer.loaded[id].visible = distance < switch_distance and streamer._outdoor_vis(chunk)

## Preserve HUD sampling on Retina tablets while keeping a similar 3D pixel cost across
## landscape, portrait and split view. CSS viewport dimensions underestimate tablet DPR.
static func render_scale(pixel_size: Vector2i) -> float:
	var pixels := maxf(1.0, float(pixel_size.x) * pixel_size.y)
	return minf(PRESET.scale, sqrt(RENDER_PIXELS / pixels))

static func simplify_chunk(root: Node) -> void:
	for near: MultiMeshInstance3D in root.find_children("flora_trees_*_near", "MultiMeshInstance3D", true, false):
		var far := near.get_parent().get_node_or_null(str(near.name).trim_suffix("_near") + "_far") as MultiMeshInstance3D
		if far and far.multimesh and near.multimesh:
			# Both models use the same season, per-tree transforms, tint and wind attributes.
			near.multimesh.mesh = far.multimesh.mesh
	for sign: Label3D in root.find_children("*", "Label3D", true, false):
		if sign.visibility_range_end == 0.0 or sign.visibility_range_end > 30.0:
			sign.visibility_range_end = 30.0
