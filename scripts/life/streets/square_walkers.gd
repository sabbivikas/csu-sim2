extends "res://scripts/downtown/street_crowd.gd"
## The winter installations leave mapped path centre lines clear. Keep the
## full walking capsule on that corridor as the walker drifts or sidesteps.
const RINK_AREA := Rect2(-1550, 325, 47, 34)
const TREE_AREA := Rect2(-1561, 288, 19, 19)
const EAST_TUNNEL := Rect2(-1532, 254, 15, 37)
const WEST_TUNNEL := Rect2(-1619, 298, 46, 24)
const WALK_OFFSET := 0.55

var rink_out := false
var tree_out := false
var lights_out := false

func tick_dt(dt: float, outdoors: bool, windowed: bool) -> void:
	# Chunk visibility also handles unloading, indoor views and civil clock jumps.
	rink_out = _installed("dt_lm_se_square_rink")
	tree_out = _installed("dt_lm_se_square_tree")
	lights_out = _installed("dt_lm_se_square_lights")
	super.tick_dt(dt, outdoors, windowed)
	# A camera overlooking the whole rink can keep every skater in view.
	# Return borrowed walkers even in that view once their session ends.
	if skaters and skaters.n > 0 and skaters.forced < 0 and (not rink_out or skaters.want == 0):
		skaters.put_away()

func _installed(id: String) -> bool:
	var chunk: Node3D = main.streamer.loaded.get(id)
	return chunk != null and chunk.is_visible_in_tree()

func _place(w: Dictionary, dt: float) -> void:
	super._place(w, dt)
	var dodge: Vector2 = w.get("dodge", Vector2.ZERO)
	var next := Vector2(w.x, w.z) + dodge
	if not ((rink_out and RINK_AREA.has_point(next)) or (tree_out and TREE_AREA.has_point(next)) or (
		lights_out and (EAST_TUNNEL.has_point(next) or WEST_TUNNEL.has_point(next)))):
		return
	var center := _point(w.path, w.at)
	var bounded := center + (next - center).limit_length(WALK_OFFSET)
	# The base walking loop adds dodge after _place, including for companions.
	w.x = bounded.x
	w.z = bounded.y
	w.dodge = Vector2.ZERO
