extends "res://tools/outdoor/prop_kit.gd"
## A PropKit that also tells its Kit (tools/interiors/kit.gd) about the round things drawn into it (cylinders, cones,
## spheres), for the furniture check (tools/test/furniture_check.gd): each is recorded as the box round it.

var on_round: Callable              # (kind, Transform3D, lo, hi) -> void, set by the Kit


func add_cyl(a: Vector3, b: Vector3, r0: float, r1: float, colour, sides := 8, glow := 0.0, nosnow := 0.0, caps := true) -> void:
	super(a, b, r0, r1, colour, sides, glow, nosnow, caps)
	if on_round.is_valid() and a.distance_to(b) > 1e-4:
		var ax := (b - a).normalized()
		var ref := Vector3.FORWARD if absf(ax.dot(Vector3.UP)) > 0.9 else Vector3.UP
		var bx := ref.cross(ax).normalized()
		var bz := bx.cross(ax).normalized()
		var r := maxf(r0, r1)
		on_round.call("c", Transform3D(Basis(bx, ax, bz), a), Vector3(-r, 0.0, -r), Vector3(r, a.distance_to(b), r))


func add_sphere(centre: Vector3, r: float, colour, glow := 0.0, nosnow := 0.0, seg := 8, rings := 6, scale := Vector3.ONE) -> void:
	super(centre, r, colour, glow, nosnow, seg, rings, scale)
	if on_round.is_valid():
		on_round.call("c", Transform3D(Basis(), centre), -scale * r, scale * r)
