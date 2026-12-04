extends SceneTree
func _init() -> void:
	for id in ["t_-1_0", "t_0_0", "t_-1_1", "t_0_1"]:
		var n: Node3D = (load("res://world/chunks/%s.scn" % id) as PackedScene).instantiate()
		for l in n.find_children("*", "Label3D", true, false):
			var t: Transform3D = n.transform * l.transform
			var p: Node = l.get_parent()
			while p != n:
				t = n.transform * (p as Node3D).transform * l.transform
				p = p.get_parent()
			print(id, " ", l.text.substr(0, 20), " pos=", t.origin, " fwd=", t.basis.z, " size=", l.font_size)
	quit()
