extends SceneTree
## Exercise reused MultiMesh slots without a renderer or a campus scene.
const Crowd := preload("res://scripts/people/crowd_mm.gd")
var failed := false


func _init() -> void:
	run.call_deferred()


func verify(value: bool, label: String) -> void:
	if not value:
		printerr("FAIL crowd transform ", label)
		failed = true


func run() -> void:
	var group := Crowd.new()
	root.add_child(group)
	group.set_process(false)
	var look := Crowd.wardrobe_look(809)
	var first := group.add(look, Transform3D(Basis.IDENTITY, Vector3(1, 0, 3)))
	var second := group.add(look, Transform3D(Basis.IDENTITY, Vector3(2, 0, 3)))
	var batch: Dictionary = group._shapes[group._people[first].shape]
	group._upload_people(batch.near, batch, "buf_n", [first, second])
	verify(is_equal_approx(batch.buf_n[3], 1.0), "first occupant")
	group._upload_people(batch.near, batch, "buf_n", [second])
	verify(is_equal_approx(batch.buf_n[3], 2.0), "replacement occupant")
	var moved := Transform3D(Basis(Vector3.UP, .4), Vector3(5, 2, 4))
	group.set_xform(second, moved)
	group._upload_people(batch.far, batch, "buf_f", [second])
	group._upload_people(batch.near, batch, "buf_n", [second])
	for key in ["buf_f", "buf_n"]:
		verify(is_equal_approx(batch[key][3], 5.0) and is_equal_approx(batch[key][7], 2.0), key + " moved")
		verify(is_equal_approx(batch[key][2], moved.basis.z.x * group._people[second].scale.z), key + " rotation")
	group._upload_people(batch.near, batch, "buf_n", [])
	group._upload_people(batch.near, batch, "buf_n", [first])
	verify(is_equal_approx(batch.buf_n[3], 1.0) and batch.near.visible, "return after culling")
	group.free()
	print("Crowd transform reuse ", "FAILED" if failed else "passed")
	quit(int(failed))
