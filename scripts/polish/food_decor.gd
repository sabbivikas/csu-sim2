extends RefCounted
## polish: customer-facing finishes for the seven Student Center food displays.
## Coordinates use the existing serving top as Y=0 and point +Z towards the guest.
## Photos and inferred finishes are listed in research/polish-campus-food-2026-12-05.md.

const Props := preload("res://scripts/food/props.gd")
const CREAM := 0xf1eee4
const STEEL := 0xb7bcb9
const CHARCOAL := 0x303334
const OAK := 0xb78d5e
const MARKET_TITLES := {
	"market_0": "Home  /  Grill",
	"market_1": "Pizza  /  Pasta",
	"market_2": "Choolaah  /  Soup",
	"market_3": "Deli  /  Salad  /  Fruit",
}

static func attach(root: Node3D, venue: String) -> void:
	if venue not in ["starbucks", "chick_fil_a", "viking_express"] and not MARKET_TITLES.has(venue):
		return
	var instance := MeshInstance3D.new()
	instance.name = "PolishCounterFinish"
	root.add_child(instance)
	var fixture := Fixture.new()
	fixture.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match venue:
		"starbucks":
			fixture.coffee_bar()
			_sign(instance, "MOBILE ORDER PICK UP", Vector3(1.70, 1.20, -1.138), 0.087, Color.WHITE)
		"chick_fil_a":
			fixture.cafe_portal()
			_sign(instance, "Chick-fil-A", Vector3(0, 1.86, -1.108), 0.20, Color("#bd2033"))
		"viking_express":
			fixture.express_portal()
		_:
			fixture.market_counter(venue)
			if venue == "market_0":
				# One copy for the shared hall. This side panel follows the existing doorway wall.
				fixture.block(Vector3(-10.57, -0.60, -4.39), Vector3(0.04, 1.03, 2.22), 0x21564a)
				fixture.block(Vector3(-10.593, 0.39, -4.39), Vector3(0.014, 0.035, 2.22), 0xaac365)
				var entry := _sign(instance, "VIKING MARKETPLACE", Vector3(-10.595, -0.04, -4.39), 0.18, Color("#f2eecd"))
				entry.rotation.y = -PI * 0.5
			_sign(instance, MARKET_TITLES[venue], Vector3(0, 1.75, -0.909), 0.10, Color.WHITE)
	fixture.surface.index()
	fixture.surface.set_material(Props.MATERIAL)
	instance.mesh = fixture.surface.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 25.0

static func _sign(root: Node3D, title: String, position: Vector3, height: float, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.name = "PolishCounterSign"
	label.text = title
	label.font_size = 52
	label.pixel_size = height / label.font_size
	label.modulate = tint
	label.outline_size = 0
	label.position = position
	label.visibility_range_end = 20.0
	root.add_child(label)
	return label

class Fixture extends Props.Builder:
	func block(base: Vector3, size: Vector3, tint: int) -> void:
		strip(base, Vector2(size.x, size.z) * 0.5, size.y, 0, tint)

	func coffee_bar() -> void:
		# The 2023 photo shows vertical pale timber below the white top, black tile behind pickup,
		# and a vertical timber return. Keep the register and the daily service board legible.
		block(Vector3(0, -1.04, 0.377), Vector3(5.99, 0.99, 0.028), OAK)
		for i in 52:
			block(Vector3(-2.94 + i * 0.114, -1.04, 0.393), Vector3(0.009, 0.99, 0.006), 0x856545)
		block(Vector3(0, -1.075, 0.37), Vector3(5.99, 0.055, 0.034), CHARCOAL)
		block(Vector3(0, -0.1, -1.220), Vector3(5.91, 0.94, 0.035), CHARCOAL)
		for row in 5:
			block(Vector3(0, 0.03 + row * 0.16, -1.195), Vector3(5.90, 0.007, 0.009), 0x44484a)
		block(Vector3(0, 1.69, -1.188), Vector3(6.01, 0.22, 0.068), OAK)
		for x in [-2.86, 2.86]:
			block(Vector3(x, -0.1, -1.187), Vector3(0.28, 1.80, 0.068), OAK)
		block(Vector3(1.70, 1.11, -1.16), Vector3(1.45, 0.18, 0.035), CHARCOAL)

	func cafe_portal() -> void:
		# The Student Center photo shows a pale portal, with a red sign over the bay.
		for x in [-2.82, 2.82]:
			block(Vector3(x, -1.075, -1.168), Vector3(0.37, 2.81, 0.10), CREAM)
		block(Vector3(0, 1.66, -1.168), Vector3(6.0, 0.40, 0.10), CREAM)

	func express_portal() -> void:
		# The shop fronts the interior concourse. Follow the edges of the existing glazed bay.
		for x in [-6.74, 1.24]:
			block(Vector3(x, -0.99, 3.12), Vector3(0.18, 2.61, 0.17), 0x75a72d)
		block(Vector3(-2.75, 1.59, 3.12), Vector3(8.16, 0.25, 0.17), 0x75a72d)

	func market_counter(venue: String) -> void:
		# Serving fronts vary by station in the Honors photos. Reuse the baked rails, pans
		# and food displays. A small sign replaces the generic station number above each board.
		var face := 0x175a46
		if venue == "market_1" or venue == "market_2":
			face = 0xc4ae8f
		block(Vector3(0, -0.92, 0.412), Vector3(4.18, 0.83, 0.020), face)
		block(Vector3(0, -0.975, 0.414), Vector3(4.18, 0.065, 0.020), STEEL)
		block(Vector3(0, 1.63, -0.93), Vector3(2.76, 0.26, 0.034), 0x244d3f)
		if venue in ["market_0", "market_3"]:
			# Opal pendants on the two sides of the screen, clear of the baked heat lamp.
			for x in [-1.62, 1.62]:
				var at := Vector3(x, 1.41, -0.39)
				shell(at, circle(10, 0.11), [[0.55, 0, 0xeac88c], [1, 0.1, 0xffdf9a],
					[0.86, 0.23, 0xffe8b6], [0.40, 0.30, 0xdfbd81]], 0xdebf8c)
				block(at + Vector3.UP * 0.30, Vector3(0.016, 0.56, 0.016), CHARCOAL)
