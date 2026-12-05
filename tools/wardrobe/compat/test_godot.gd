extends SceneTree
## Run on the prior Godot checkout after applying godot.patch.
const Look := preload("res://scripts/people/look.gd")
const Meshes := preload("res://scripts/people/body_mesh.gd")
const Anim := preload("res://scripts/people/anim.gd")


func _initialize() -> void:
	for raw in [{"hat": "facecover"}, {"hat": "hijab", "wardrobe": {"v": 1, "hat": "niqab"}}]:
		var look := Look.clean(raw)
		if look.hat != "facecover":
			quit(1)
			return
		for lod in 2:
			var mesh := Meshes.raw(look, lod)
			var regions: PackedInt32Array = mesh.region if mesh.has("region") else mesh.ba
			var count := 0
			for i in mesh.pos.size():
				if regions[i] == Anim.HEAD:
					count += 1
					if mesh.slot[i] != Meshes.SLOT_HAT:
						quit(1)
						return
			if count < 12:
				quit(1)
				return
	print("PASS legacy Godot opaque mask at both detail levels")
	quit()
