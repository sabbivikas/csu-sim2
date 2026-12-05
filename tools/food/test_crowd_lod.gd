extends SceneTree
## codex/food: crowd rendering and street-simulation transitions at lunch.
## godot --headless --path . -s tools/food/test_crowd_lod.gd
const Crowd := preload("res://scripts/people/crowd_mm.gd")
const Outdoor := preload("res://scripts/crowds/outdoor.gd")

class TestMain extends Node:
	var player: Node3D


class StreetProbe extends Outdoor:
	var steps: Array[float] = []
	func _walk(dt: float) -> void:
		steps.append(dt)
	func _clock() -> void:
		pass
	func _still() -> void:
		pass
	func _fidget() -> void:
		pass

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _at(z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, z))


func _run() -> void:
	Crowd.Clips.sync_load = true
	Crowd.Clips.request()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var crowd := Crowd.new()
	root.add_child(crowd)
	crowd.set_process(false)
	var look := Crowd.wardrobe_look(42)
	var near_id := crowd.add(look, _at(-4), "walk", 1.3)
	var far_id := crowd.add(look, _at(-40), "walk", 1.3)
	var behind_id := crowd.add(look, _at(40))
	crowd._process(0.01)
	var shape: Dictionary = crowd._shapes[crowd._people[near_id].shape]
	_check(shape.near_ids == [near_id] and shape.far_ids == [far_id], "visible bodies classified once each")
	_check(crowd.count() == 3 and crowd.drawn == 2 and crowd.draw_calls == 2, "offscreen person remains in pool")
	_check(shape.buf_n[11] == -4 and shape.buf_f[11] == -40, "packed transforms match each LOD")
	var prior_pose: float = crowd._people[far_id].last_pose
	crowd.set_xform(far_id, _at(-5))
	crowd._process(0.02)
	_check(crowd._people[far_id].last_pose == prior_pose and shape.buf_f[11] == -40, "background buffer holds between samples")
	_check(crowd._people[far_id].xf.origin.z == -5, "collision readers immediately see the live transform")
	crowd._process(0.09)
	_check(shape.near_ids.size() == 2 and not shape.far.visible and crowd.drawn == 2, "LOD crossing leaves no duplicate")
	crowd.hide()
	crowd._process(2)
	_check(crowd.count() == 3 and crowd.drawn == 0 and crowd.draw_calls == 0, "hidden population stays allocated")
	camera.rotation.y = PI
	crowd.show()
	crowd._process(0.001)
	_check(shape.far_ids == [behind_id] and shape.buf_f[11] == 40, "resuming refreshes even inside the background interval")
	for id in [near_id, far_id, behind_id]:
		crowd.remove(id)
	crowd._process(0.001)
	_check(not shape.near.visible and not shape.far.visible and crowd.draw_calls == 0, "last removal clears both batches")

	var street := StreetProbe.new()
	root.add_child(street)
	var world := TestMain.new()
	world.player = camera
	root.add_child(world)
	street.main = world
	street.crowd = crowd
	street.paths = [PackedVector2Array()]
	street._matched_once = true
	street.tick(0.01, true, true)
	for i in 5:
		street.tick(0.01, true, true)
	_check(street.steps.size() == 1, "window street skips intermediate simulation")
	street.tick(0.06, true, true)
	_check(street.steps.size() == 2 and is_equal_approx(street.steps.back(), 0.11), "window simulation consumes elapsed time")
	street._road.append(Vector2.ONE)
	street.tick(1.0, false)
	street.tick(2.0, false)
	_check(street.steps.size() == 2 and street.road_people().is_empty() and not crowd.visible, "enclosed room suspends street and crossings")
	street.tick(0.016, true)
	_check(street.steps.size() == 3 and is_equal_approx(street.steps.back(), 0.016) and crowd.visible, "return to street resumes immediately without a jump")
	var road := Outdoor.new()
	road.state.busy = 1.0
	road.state.cc = 1.0
	road._frame = 1
	road.walkers = [{"rank": 0.0, "on": true, "x": 100.0, "z": 0.0, "i": 0, "acc": 0.0, "waiting": true, "in_road": true}]
	road._walk(0.02)
	_check(road.road_people() == PackedVector2Array([Vector2(100, 0)]) and road.state.waiting == 1 and road.state.walkers == 1, "skipped distant step retains crossing and population counts")
	road.free()
	world.free()
	camera.free()
	street.free()
	crowd.free()
	Crowd.release()
	Crowd.Clips.release()
	print("CROWD LOD failures: ", failures)
	quit(1 if failures else 0)
