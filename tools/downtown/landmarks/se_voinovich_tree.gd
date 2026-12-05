extends RefCounted
## Seasonal (key "voinovich_tree", scripts/downtown/seasons.gd: 28 Nov 2026 to early January): the holiday lights
## of Voinovich Bicentennial Park, part of the 2026-27 WinterLand season: the 20 ft tree on the south edge of the
## park's lawn, and lights along the East 9th Street pier.
## Sources and labels: research/downtown-2026-12-05-harbor-seasons.md, section 3; what was built and why:
## research/downtown-2026-12-05-seasons-build-harbor.md.
## Verified (the season's own pages, read 5 Dec 2026): a 20-foot (6.1 m) tree at Voinovich Park and "lights along
##   E. 9th Street Pier", from 28 November.
## Approximate (one photo of 13 Dec 2025, last season: none of this season was found): the tree is an artificial
##   green cone, base about half as wide as it is tall, covered in warm-white mini lights, with a ring of lights
##   on the ground round its foot and no topper or ornaments; it stands on the south edge of the lawn by the
##   promenade, close to the script sign (here 6 m east and 20 m north of the sign, on the lawn's edge just
##   north of the mapped walk). The lights along the pier: no source says what they are. In the 2025 photo the
##   trunk of a small tree beside the holiday tree is wrapped in warm-white lights, so wrapped trunks are the best
##   guess; here the wraps go on posts that stand plumb, the four white lamp columns of the park's promenade
##   (tools/downtown/landmarks/harbor.gd) and the five street lamps of East 9th Street on the pier
##   (tools/downtown/outdoor/dt_lamps.gd places them by rule; their places below are that rule's result on
##   5 Dec 2026), because the game's rule-placed trees lean and differ one from the next.
## No reference: the number of lights (about 1,100 points on the tree), the tiers (9), how high a wrap goes (3.6 m).
## The tree is solid; the lights are not. No per-light nodes: every light is a small glowing square in one mesh.
const LM := preload("res://tools/downtown/landmarks/lm.gd")

## The basin's north wall as harbor.gd has it: the bridge corner, the way along the edge (east), the way inland.
const B0 := Vector2(-1841.3, -790.8)
const E := Vector2(0.8307, -0.5566)
const INL := Vector2(-0.5566, -0.8307)
const TREE_AT := Vector2(40.0, 21.2)   # metres along the edge and inland of it (the script sign: 33.7, 1.0)
const H := 6.1                         # 20 ft
const R := 1.5
const FOOT := 0.3
const TIERS := 9
const STEP := 0.07
const GREEN := 0x1a4a2c
const WARM := 0xffc76a                 # warm white
## harbor.gd's lamp columns along the promenade: metres along the edge from the sign, 0.55 m inland of the edge.
const COLUMNS := [-8.0, 8.0, 36.0, 64.0]
## The street lamps of East 9th Street on the pier, south to north (dt_lamps.gd's rule).
const STREET_LAMPS := [Vector2(-1571.96, -659.81), Vector2(-1599.33, -682.41), Vector2(-1609.74, -716.35), Vector2(-1637.10, -738.95), Vector2(-1647.51, -772.89)]


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## The cone's radius at height y, as the stepped tiers draw it.
func radius(y: float) -> float:
	var f := clampf((y - FOOT) / (H - FOOT), 0.0, 1.0) * TIERS
	var i := mini(TIERS - 1, int(f))
	var r0 := R * (1.0 - float(i) / TIERS)
	var r1 := maxf(0.0, R * (1.0 - float(i + 1) / TIERS) - STEP)
	return lerpf(r0, r1, f - i)


## One light: a small square facing along nrm.
func dot(kit, p: Vector3, nrm: Vector3, s: float, glow: float) -> void:
	var t := nrm.cross(Vector3.UP)
	t = (Vector3.RIGHT if t.length_squared() < 1e-5 else t.normalized()) * s
	var b := nrm.cross(t).normalized() * s
	kit.add_quad(p - t - b, p + t - b, p + t + b, p - t + b, WARM, glow, 1.0, nrm)


## A string of lights wound round a plumb post: from y0 to y1, radius r0 at the bottom and r1 at the top.
func wind(kit, at: Vector2, y0: float, y1: float, r0: float, r1: float, turn := 0.12) -> void:
	var per := maxi(5, int(round(TAU * (r0 + 0.02) / 0.13)))
	var n := int((y1 - y0) / turn * per)
	for k in n:
		var a := TAU * k / per + at.x
		var y := y0 + turn * k / per
		var r := lerpf(r0, r1, (y - y0) / (y1 - y0)) + 0.02
		var out := Vector3(cos(a), 0, sin(a))
		dot(kit, v3(at, y) + out * r, out, 0.032, 1.9)


func build(lm: LM) -> void:
	lm.label = 1
	var p := lm.prop
	var c := B0 + E * TREE_AT.x + INL * TREE_AT.y
	# the stand and the cone, as tiers that each step in a little under the next (solid)
	p.add_cyl(v3(c, 0.0), v3(c, FOOT + 0.3), 0.45, 0.45, 0x1c201e, 8)
	for i in TIERS:
		var y0: float = FOOT + (H - FOOT) * i / TIERS
		var y1: float = FOOT + (H - FOOT) * (i + 1) / TIERS
		p.add_cyl(v3(c, y0), v3(c, y1), R * (1.0 - float(i) / TIERS), maxf(0.0, R * (1.0 - float(i + 1) / TIERS) - STEP), GREEN, 14)
	var was: bool = p.collide
	p.collide = false
	# the lights: rings of warm-white points all over the cone, and a ring on the ground round its foot
	var rng := LM.PropKit.Rng.new(2026)
	var tilt := atan2(R, H - FOOT)
	var y := FOOT + 0.1
	while y < H - 0.12:
		var r := radius(y) + 0.04
		var n := maxi(4, int(round(TAU * r / 0.17)))
		var a0 := rng.next() * TAU
		for k in n:
			var a: float = a0 + TAU * (k + (rng.next() - 0.5) * 0.5) / n
			var out := Vector3(cos(a), 0, sin(a))
			var yy: float = y + (rng.next() - 0.5) * 0.08
			dot(p, v3(c, yy) + out * (radius(yy) + 0.04), (out * cos(tilt) + Vector3.UP * sin(tilt)).normalized(), 0.03, 1.9)
		y += 0.16
	for k in 72:
		var a := TAU * k / 72.0
		dot(p, v3(c, 0.07) + Vector3(cos(a), 0, sin(a)) * (R + 0.12), Vector3.UP, 0.035, 1.9)
	# the lights along the pier: wraps on the promenade's lamp columns and on East 9th Street's lamp posts
	for s in COLUMNS:
		wind(p, B0 + E * (33.7 + s) + INL * 0.55, 0.55, 3.6, 0.2, 0.181)
	for q in STREET_LAMPS:
		wind(p, q, 0.5, 4.0, 0.107, 0.09)
	p.collide = was
