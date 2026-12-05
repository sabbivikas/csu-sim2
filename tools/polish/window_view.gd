extends RefCounted
## polish: a common distant view of the game's downtown skyline for the painted
## windows in the model units. Tower positions and heights come from the world bake.
static var towers: Array
static func paint(kit, frame: Transform3D, width: float, bottom: float, top: float) -> void:
	if towers.is_empty():
		towers = JSON.parse_string(FileAccess.get_file_as_string("res://data/setting.json")).skyline
		towers.sort_custom(func(a,b): return a.x < b.x)
	var horizon := lerpf(bottom, top, 0.26)
	var lo := -width * 0.5
	var hi := width * 0.5
	kit.panel(frame, lo, bottom, hi, horizon, 0.010, 0x799095, 1.0, 0.35)
	for tower in towers:
		var center := (float(tower.z) - 140.0) * width / 1400
		var half := float(tower.w) * width / 2800
		var left := maxf(lo,center - half)
		var right := minf(hi,center + half)
		if left >= right: continue
		var roof := horizon + (top-bottom) * float(tower.h) / 1000
		var shade := 0x94a8b2 if tower.x < -1450 else 0x8498a4
		kit.panel(frame,left,horizon,right,roof,0.012 + float(tower.x + 2500) * 0.000002,shade,1.0,0.4)
