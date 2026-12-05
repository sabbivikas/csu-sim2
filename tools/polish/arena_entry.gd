extends RefCounted
## polish: fictional event concourse for the generated arena. Aligned with the existing event exit side.
const Kit := preload("res://tools/interiors/kit.gd")
const AISLE := 13.7 # clearance between the ceremony stage and the lower seats in this model
const HALF := 1.25
const HEIGHT := 2.75

static func build(arena, footprint: PackedVector2Array) -> Dictionary:
	var bowl_a: float = arena.poly[6].x
	var at_bowl: Vector2 = arena.W(bowl_a, AISLE)
	var verge: Vector2 = arena.W(-150.0, AISLE)
	var edge := verge
	for i in footprint.size():
		var hit = Geometry2D.segment_intersects_segment(at_bowl, verge, footprint[i], footprint[(i + 1) % footprint.size()])
		if hit != null and at_bowl.distance_squared_to(hit) < at_bowl.distance_squared_to(edge):
			edge = hit
	var street_a: float = (edge - arena.O).dot(arena.U)
	var floor_poly: PackedVector2Array = arena.WP(arena.R(street_a - 0.25, AISLE - HALF, bowl_a + 0.2, AISLE + HALF))
	var k: Kit = arena.K
	k.flooring(floor_poly, 0.009, "terrazzo", arena.C_CONC)
	k.ceiling(floor_poly, HEIGHT + 0.02, "plain", 0xdddccf)
	for side in [-1.0, 1.0]:
		var b: float = AISLE + side * HALF
		k.wall(arena.W(street_a, b), arena.W(bowl_a, b), 0.0, HEIGHT, 0xd9d7cb)
	var frontage: Transform3D = arena.F(street_a, 0, AISLE, -1, 0)
	k.door(frontage, {"w": HALF * 2.0, "h": HEIGHT, "double": true, "glass_door": true, "open": 90, "swing_in": true, "frame": 0x94a39a})
	k.box(frontage, Vector3(-1.58, HEIGHT + 0.04, -0.1), Vector3(1.58, HEIGHT + 0.43, 0.16), 0xe8e2d3)
	k.text(frontage, Vector3(0, HEIGHT + 0.2, 0.18), "WOLSTEIN CENTER", 0.20, Color("#174731"))
	k.box(frontage, Vector3(-1.62, HEIGHT + 0.44, -0.09), Vector3(1.62, HEIGHT + 0.55, 1.04), 0xc4c8b9)
	k.text(arena.F(bowl_a, 0.0, AISLE + HALF, 0, -1), Vector3(0, 1.7, 0.12), "Arena floor   →", 0.10)
	var n: Vector2 = -arena.U
	var near: PackedVector2Array = arena.WP(arena.R(street_a - 0.1, AISLE - HALF, street_a + 2, AISLE + HALF))
	var far_band: PackedVector2Array = arena.WP(arena.R(street_a - 3.2, AISLE - HALF - 0.5, street_a - 1.2, AISLE + HALF + 0.5))
	return {"zone": {"poly": floor_poly, "y0": -0.4, "y1": HEIGHT + 0.1, "text": "Wolstein Center event concourse", "open": true},
		"entrance": {"name": "Wolstein Center", "at": arena.W3(street_a - 1.6, 0.05, AISLE),
		"near": near, "far": far_band, "hours": "", "portal": Vector4(edge.x, edge.y, n.x * 1.6, n.y * 1.6),
		"portal_y": Vector3(0, HEIGHT, HALF)}}
