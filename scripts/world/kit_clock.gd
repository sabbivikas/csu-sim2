extends Node3D
## A wall clock baked by tools/interiors/kit.gd clock(live = true): turns its two hand meshes (children "H" hour,
## "M" minute; they turn about local z, the face normal) to the game time (scripts/world/clock.gd: Cleveland time,
## or --time / ?time). Checks every 15 s and only while visible, so a hidden interior costs nothing but the timer.

var _t := 15.0


func _process(delta: float) -> void:
	_t += delta
	if _t < 15.0 or not is_visible_in_tree():
		return
	_t = 0.0
	var d: Dictionary = Clock.local_dict()
	var m := float(d.minute) + float(d.second) / 60.0
	var h := fmod(float(d.hour), 12.0) + m / 60.0
	var hh := get_node_or_null("H") as Node3D
	var mm := get_node_or_null("M") as Node3D
	if hh:
		hh.rotation.z = -TAU * h / 12.0
	if mm:
		mm.rotation.z = -TAU * m / 60.0
