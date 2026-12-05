extends SceneTree
const Clothing := preload("res://scripts/wardrobe2/library.gd")
const Head := preload("res://scripts/wardrobe2_heads/head.gd")
const Body := preload("res://scripts/people/body_mesh.gd")
const Regions := preload("res://scripts/people/body_weights.gd")
const Look := preload("res://scripts/people/look.gd")
const Pieces := preload("res://scripts/wardrobe/pieces.gd")
const Protocol := preload("res://scripts/net/protocol.gd")
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failures += 1


func _initialize() -> void:
	var kit := FileAccess.get_file_as_bytes(Pieces.FILE)
	check(not Pieces.install('{"hat/niqab":[]}'.to_utf8_buffer()), "reject incomplete kit")
	for hat in ["niqab", "facecover"]:
		var look := Look.defaults()
		look.merge(
			{"hat": hat, "hair": "afro", "facialHair": "fullbeard", "glasses": "frames", "nose": "nosering"}, true
		)
		check(Look.clean({"hat": "facecover"}).hat == "facecover", "legacy projection decodes closed")
		check(Protocol.wire_look(look).hat == "facecover", "wire cannot fall back to an open face")
		for installed in [false, true]:
			Pieces.pieces.clear()
			if installed:
				check(Pieces.install(kit), "verified kit loads")
			for lod in 2:
				var builder := Body.Builder.new()
				builder.lod = lod
				Clothing.meshes.erase("hat-niqab") # Simulate an uncached first draw.
				Body._body(builder, look)
				check(not builder.detail.has(Head.HEAD_SKIN) and not builder.detail.has(Head.LIP),
					"protected first draw built an identifying facial mesh")
				if installed and hat == "niqab":
					continue  # full veil and its eye aperture are checked in test_fit
				var count := 0
				for i in builder.pos.size():
					if builder.region[i] != Regions.HEAD:
						continue
					count += 1
					check(builder.slot[i] == Body.SLOT_HAT, "underlying facial geometry in opaque mask")
				check(count >= 12, "opaque head missing")
	print("Full-face placeholder failures=", failures)
	quit(int(failures > 0))
