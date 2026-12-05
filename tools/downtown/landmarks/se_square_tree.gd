extends RefCounted
## Seasonal (key "square_tree", scripts/downtown/seasons.gd): Public Square's holiday tree of the 2026-27 WinterLand
## season, lit from Sat 28 Nov 2026, 5:30 pm, to early January 2027.
## Sources and labels: research/downtown-2026-12-05-holiday.md, section 1; what was built and why:
## research/downtown-2026-12-05-seasons-build-square.md.
## Verified (2026 sources): a 50 ft (15.24 m) tree; it stands at the centre of the south edge of the big north lawn,
##   on the line of Ontario Street, a few metres north of Superior Avenue (the 2026 site map).
## Approximate (photos of 30 Nov 2024 and 15 Dec 2025, an older season): an artificial tree, a regular dense cone
##   with straight sides, base diameter about half the height (7.6 m here); no ornaments, all lights; green lights
##   with thin red bands (the look of Dec 2025: the 2026 lights change colour in time with a light show, which is
##   not modelled); a cool-white lit snowflake-shaped star on top (here it stands above the 15.24 m, to 16.4 m); a
##   low ring of dark green fence panels round the base, edged with small lights. The real panels carry sponsor
##   logos: here they are plain.
## No reference: the number of branch tiers (12 here), the light count (about 2,000 points here), the fence's
##   radius (4.5 m) and panel count (16).
## The cone and the fence ring are solid; the lights, the star and the fence's light points are not.
const LM := preload("res://tools/downtown/landmarks/lm.gd")

const C := Vector2(-1551.5, 297.2)      # the trunk's axis, world x, z
const YAW := 0.578                      # the square's street grid
const H := 15.24                        # the tip of the cone: 50 ft
const R := 3.8                          # the cone's radius at its foot
const FOOT := 0.7                       # the cone's foot above the ground (the stand is behind the fence)
const TIERS := 12
const STEP := 0.2                       # how far each tier's top steps in under the next
const FENCE_R := 4.5
const FENCE_N := 16
const GREEN := 0x16402a                 # the tree's dark green
const FENCE := 0x1b4630
const PANEL := 0x24583c                 # the plain panel on each fence section
const LIGHT_G := 0x38e860
const LIGHT_R := 0xff3324
const LIGHT_W := 0xfff0cc               # warm white, along the fence
const STAR := 0xe2f0ff                  # cool white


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
func dot(kit, p: Vector3, nrm: Vector3, s: float, colour: int, glow: float) -> void:
	var t := nrm.cross(Vector3.UP)
	t = (Vector3.RIGHT if t.length_squared() < 1e-5 else t.normalized()) * s
	var b := nrm.cross(t).normalized() * s
	kit.add_quad(p - t - b, p + t - b, p + t + b, p - t + b, colour, glow, 1.0, nrm)


func build(lm: LM) -> void:
	lm.label = 1
	var p := lm.prop
	# the stand, and the cone as tiers that each step in a little under the next (solid)
	p.add_cyl(v3(C, 0.0), v3(C, FOOT + 0.4), 1.3, 1.3, 0x1c201e, 8)
	for i in TIERS:
		var y0: float = FOOT + (H - FOOT) * i / TIERS
		var y1: float = FOOT + (H - FOOT) * (i + 1) / TIERS
		p.add_cyl(v3(C, y0), v3(C, y1), R * (1.0 - float(i) / TIERS), maxf(0.0, R * (1.0 - float(i + 1) / TIERS) - STEP), GREEN, 16)

	# the lights: rings of points all over the cone, green with a thin red band every seventh ring (not solid)
	p.collide = false
	var rng := LM.PropKit.Rng.new(2026)
	var tilt := atan2(R, H - FOOT)                       # the cone's side leans in by this much
	var ring := 0
	var y := FOOT + 0.14
	while y < H - 0.25:
		var r := radius(y) + 0.05
		var n := maxi(5, int(round(TAU * r / 0.3)))
		var a0 := rng.next() * TAU
		var red := ring % 7 == 5
		for k in n:
			var a: float = a0 + TAU * (k + (rng.next() - 0.5) * 0.5) / n
			var out := Vector3(cos(a), 0, sin(a))
			var yy: float = y + (rng.next() - 0.5) * 0.12
			var at := v3(C, yy) + out * (radius(yy) + 0.05)
			dot(p, at, (out * cos(tilt) + Vector3.UP * sin(tilt)).normalized(), 0.055, LIGHT_R if red else LIGHT_G, 1.9)
		ring += 1
		y += 0.28

	# the topper: a six-armed snowflake star in two upright planes, on a short stem
	var top := v3(C, H + 0.62)
	p.add_cyl(v3(C, H - 0.4), top, 0.035, 0.035, STAR, 4, 1.6, 1.0, false)
	for plane in 2:
		var ax := Vector2(cos(YAW), -sin(YAW)).rotated(-plane * PI * 0.5)
		var along := Vector3(ax.x, 0, ax.y)
		for arm in 3:
			if arm == 1 and plane == 1:
				continue                                  # the upright bar is shared
			var ang := deg_to_rad(30.0 + 60.0 * arm)
			var d := along * cos(ang) + Vector3.UP * sin(ang)
			var side := d.cross(along.cross(Vector3.UP)).normalized()
			p.add_box(top, Vector3(0.56, 0.04, 0.04), STAR, Basis(d, side, d.cross(side)), 2.0, 1.0)
			for e: float in [-1.0, 1.0]:                         # the little barbs near each tip
				p.add_box(top + d * (0.36 * e), Vector3(0.04, 0.15, 0.04), STAR, Basis(d, side, d.cross(side)), 2.0, 1.0)
	p.add_sphere(top, 0.13, STAR, 2.0, 1.0, 6, 4)
	p.collide = true

	# the fence: a closed ring of plain dark green panels on posts (solid), small warm lights along the top
	var pts := PackedVector2Array()
	for i in FENCE_N:
		var a := YAW + TAU * (i + 0.5) / FENCE_N
		pts.append(C + Vector2(cos(a), sin(a)) * FENCE_R)
	for i in FENCE_N:
		var a := pts[i]
		var b := pts[(i + 1) % FENCE_N]
		var d := (b - a).normalized()
		var out := ((a + b) * 0.5 - C).normalized()
		var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(out.x, 0, out.y))
		var m := (a + b) * 0.5
		var half := a.distance_to(b) * 0.5
		p.add_box(v3(m, 0.58), Vector3(half, 0.52, 0.025), FENCE, bas)
		p.collide = false
		p.add_box(v3(m + out * 0.03, 0.6), Vector3(half - 0.22, 0.3, 0.012), PANEL, bas)
		for k in 6:
			var q := a.lerp(b, (k + 0.5) / 6.0)
			dot(p, v3(q, 1.125), Vector3.UP, 0.04, LIGHT_W, 1.8)
			dot(p, v3(q + out * 0.035, 1.07), Vector3(out.x, 0, out.y), 0.04, LIGHT_W, 1.8)
		p.collide = true
		p.add_cyl(v3(a, 0.0), v3(a, 1.16), 0.045, 0.045, 0x14301f, 5)
