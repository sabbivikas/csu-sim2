extends RefCounted
## polish: details visible in the local counter photos. All built geometry is original.
const Kit := preload("res://tools/interiors/kit.gd")

static func add(p: RefCounted, venue: String, half: float, counter_z: float, kitchen_wall_z: float) -> void:
	var wall := Kit.on_wall(Vector2(-half, kitchen_wall_z), Vector2(half, kitchen_wall_z), half, 0, Vector2(0, 0))
	match venue:
		"rascal":
			# Long yellow fascia over the menu wall with a short light nameplate at its centre.
			p.K.panel(wall, -half + 0.12, 2.64, half - 0.12, 3.23, 0.013, 0xe1ba40)
			p.K.box(wall, Vector3(-1.50, 2.77, 0.014), Vector3(1.50, 3.10, 0.038), 0xf1e7c7)
			p.K.text(wall, Vector3(0, 2.94, 0.043), "RASCAL HOUSE", 0.23, Color("#262829"))
		"pizzahut":
			# A high, broad red banner frames the open kitchen pass. Keep the work area visible below it.
			var pass_frame := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, counter_z + 0.64))
			p.K.box(pass_frame, Vector3(-half + 0.07, 2.23, 0), Vector3(half - 0.07, 3.30, 0.08), 0x9d322c)
			p.K.box(pass_frame, Vector3(-half + 0.07, 2.23, 0.08), Vector3(half - 0.07, 2.28, 0.11), 0xa6a098)
			p.K.text(pass_frame, Vector3(0, 2.74, 0.084), "CLEVELAND STATE", 0.25, Color("#f1daba"))
		"ahroma":
			# The right-hand pickup section has a small pale sign in the Ohio cafe photo.
			# Five light menu panels sit between the arched ribs, facing the ordering line.
			var width := (half * 2 - 0.8) / 5.0
			var lines := ["Coffee", "Espresso", "Bagels", "Sandwiches", "Bakery"]
			for i in 5:
				var x := (i - 2) * width
				var w := width * 0.47
				p.K.box(wall, Vector3(x - w, 2.07, 0.038), Vector3(x + w, 2.59, 0.048), 0xe7dfc7)
				p.K.box(wall, Vector3(x - w, 2.49, 0.049), Vector3(x + w, 2.58, 0.057), 0x5e7547)
				p.K.text(wall, Vector3(x, 2.35, 0.055), lines[i], 0.093, Color("#374332"))
			p.K.box(wall, Vector3(-half + 0.18, 1.64, 0.01), Vector3(-half + 1.03, 1.92, 0.035), 0xeee5c8)
			p.K.text(wall, Vector3(-half + 0.61, 1.78, 0.041), "FOOD PICK UP", 0.066, Color("#32342e"))
		"dunkin":
			# Countertop batch brewers, cup stacks and dispensing levers visible in the local staff photo.
			var edge := half - 2.26
			for i in 2:
				var cx := edge - i * 0.33
				p.box(Vector3(cx - 0.14, 1.05, counter_z + 0.02), Vector3(cx + 0.14, 1.09, counter_z + 0.36), 0x525658)
				p.box(Vector3(cx - 0.13, 1.09, counter_z + 0.25), Vector3(cx + 0.13, 1.58, counter_z + 0.35), 0xb8bcba)
				p.box(Vector3(cx - 0.13, 1.42, counter_z + 0.03), Vector3(cx + 0.13, 1.58, counter_z + 0.25), 0x676a67)
				p.box(Vector3(cx - 0.025, 1.34, counter_z + 0.09), Vector3(cx + 0.025, 1.42, counter_z + 0.13), 0x353836)
