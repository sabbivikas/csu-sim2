extends RefCounted
## Seasonal (key "square_lights", scripts/downtown/seasons.gd): the WinterLand lights on Public Square, from
## Sat 28 Nov 2026 into February 2027: light strings wrapped on every mapped tree of the Square, and the two arched
## light tunnels on the big north lawn's paths.
## Sources and labels: research/downtown-2026-12-05-holiday.md, section 2; what was built and why:
## research/downtown-2026-12-05-seasons-build-square.md.
## Verified (2026 sources): "half a million additional lights" round the Square; two light tunnels named Rudolph's
##   Run and Prancer's Path; Prancer's Path is the shorter one, runs along the north-east quadrant of the lawn, and
##   its footpath is lined with staggered picture frames.
## Approximate (photos of 2023 to 2025, older seasons): trunks and branches tightly wrapped in light strings, one
##   colour per tree (warm white, cool white, green, blue, purple-pink, red, amber); the tunnels as white arches
##   over a footpath; Rudolph's Run on the lawn's south-west side (an undated aerial photo on the 2026 kickoff page).
## No reference: which tree has which colour (picked here by a hash of the tree's position); the tunnels' lengths
##   (27.6 m and 31.2 m here), arch size (3.5 m wide, 3.0 m high, every 1.2 m) and exact paths; the look of the
##   picture frames (plain lit rectangles on legs here); the name boards at the tunnel ends (plain text).
## Left out: the lights change colour in time with a light show (fixed colours here); lights on trees that the map
##   does not have.
##
## The trees are the game's own (tools/outdoor/flora.gd through tools/downtown/outdoor/dt_flora.gd): bare from
## December to March, and not coloured here. The lights are glowing strips laid on their limbs: a spiral band up
## the trunk, dashes of string along boughs, branches and thicker twigs; on the spruces, points all over the
## needles. To find the limbs this module builds the same eight tree shapes with flora.gd's own functions and
## seeds, and draws the same random numbers per mapped tree (kind, size, spin) as flora.gd's build() does. If
## flora.gd changes its shapes this follows; if it changes the ORDER of its random draws, change _mapped_trees() to
## match (the lights would then hang beside the branches). The strips do not sway with the branches in the wind.
## Strips glow at all hours (a prop face glows in its own colour only with a glow value above 1, which is not
## tied to the night).
## Nothing here is solid: people walk through the tunnels.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Flora := preload("res://tools/outdoor/flora.gd")
const HolidayTree := preload("res://tools/downtown/landmarks/se_square_tree.gd")
const Rink := preload("res://tools/downtown/landmarks/se_square_rink.gd")

const CENTRE := Vector2(-1542.0, 315.0)     # the Square
const REACH := 125.0                        # mapped trees this far from it are lit (95 trees)
const COLOURS := [0xffe0a0, 0xe4f0ff, 0x3ee868, 0x3f7dff, 0xe45cf2, 0xff3b30, 0xffa326]   # warm white, cool white, green, blue, purple-pink, red, amber
const GLOW := 2.0                           # above 1: glows in its own colour (shaders/prop.gdshader)
const DOT := 0.05                           # half the side of one light point (the spruces)
## Light strips by the limb's mean radius: [thinner limbs fall to the next row, strips per metre, half length, half
## width]. The trunk's strips join into a spiral band (one strip per SPIRAL radians, 0.45 m a turn); boughs,
## branches and twigs carry dashes of string. Twigs thinner than 1.7 cm carry none.
const PER_M := [[0.14, 15.5, 0.0, 0.06], [0.06, 2.6, 0.22, 0.045], [0.035, 1.15, 0.18, 0.035], [0.017, 0.6, 0.15, 0.025]]
const SPIRAL := 0.9
const SPRUCE_POINTS := 250
## The tunnels: [name, the mapped footpath's stretch it stands over (from, to: nav path centre line, world x, z),
## metres along it where the first arch stands, number of arches, picture frames].
const TUNNELS := [
	["Prancer's Path", Vector2(-1526.7, 290.6), Vector2(-1522.2, 252.7), 5.0, 24, true],
	["Rudolph's Run", Vector2(-1568.5, 319.7), Vector2(-1622.6, 301.7), 12.0, 27, false]]
const ARCH_STEP := 1.2
const ARCH_W := 3.5
const ARCH_H := 3.0
const ARCH_SEGS := 8
const WHITE := 0xeaf3ff                     # cool white
const GOLD := 0xffd98a


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func build(lm: LM) -> void:
	lm.label = 1
	lm.prop.collide = false
	_tree_lights(lm)
	for t in TUNNELS:
		_tunnel(lm, t[0], t[1], t[2], t[3], t[4], t[5])


## One light: a small square facing along nrm.
func dot(kit, p: Vector3, nrm: Vector3, colour: int, s := DOT) -> void:
	var t := nrm.cross(Vector3.UP)
	t = (Vector3.RIGHT if t.length_squared() < 1e-5 else t.normalized()) * s
	var b := nrm.cross(t).normalized() * s
	kit.add_quad(p - t - b, p + t - b, p + t + b, p - t + b, colour, GLOW, 1.0, nrm)


# --- the trees ------------------------------------------------------------------------------------------------------

## Every mapped downtown tree as the game draws it: [x, z, kind 0..7, Basis (spin and size)]. The same draws, in
## the same order, as tools/outdoor/flora.gd build() makes from rng(3) for each spot (mapped trees come first).
func _mapped_trees() -> Array:
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/downtown/world.json"))
	var shares := [0.2, 0.2, 0.2, 0.26 / 3.0, 0.26 / 3.0, 0.26 / 3.0, 0.08, 0.06]
	var r := LM.PropKit.Rng.new(3)
	var out := []
	for si in world.trees.size() / 2:
		var pick := r.next()
		var kind := 0
		while kind < shares.size() - 1 and pick > shares[kind]:
			pick -= shares[kind]
			kind += 1
		var k := 0.8 + r.next() * 0.65
		var ang := r.next() * 6.28
		var sx := k * (0.9 + r.next() * 0.25)
		var sz := k * (0.9 + r.next() * 0.25)
		r.next(); r.next(); r.next()                  # the tint
		out.append([world.trees[si * 2] / 10.0, world.trees[si * 2 + 1] / 10.0, kind, Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(sx, k, sz))])
	return out


## The eight tree shapes, as flora.gd build() makes them: six leafy ones as lists of limbs [foot, tip, radius at
## the foot, radius at the tip], two spruces as lists of faces [a, b, c].
func _shapes() -> Array:
	var fl = Flora.new()
	var species: Array = fl._species()
	var out := []
	for i in 2:
		for v in 3:
			var sv: Dictionary = fl._vary(species[i], LM.PropKit.Rng.new(140 + i * 7 + v)) if v else species[i]
			out.append(_limbs(fl._leafy_tree(sv, LM.PropKit.Rng.new(40 + i * 10 + v), false)))
	for sp in [fl._spruce(LM.PropKit.Rng.new(50), false), fl._spruce(LM.PropKit.Rng.new(52), false, 0.78)]:
		var faces := []
		for i in range(0, sp.v.size(), 3):
			faces.append([sp.v[i], sp.v[i + 1], sp.v[i + 2]])
		out.append(faces)
	return out


## The limbs in a flora.gd tree builder. A limb is an open tube of `sides` quads, six vertices each (top, foot, next
## top; foot, next foot, next top), with the bark's texture corner (u 0.03); leaf cards have u of 0.1 or more.
func _limbs(b) -> Array:
	var out := []
	var i := 0
	var n: int = b.v.size()
	while i + 5 < n:
		if b.uv[i].x > 0.05:
			i += 6
			continue
		var first: Vector3 = b.v[i]
		var top := Vector3.ZERO
		var foot := Vector3.ZERO
		var sides := 0
		while sides < 12 and i + sides * 6 + 2 < n:
			var j := i + sides * 6
			top += b.v[j]
			foot += b.v[j + 1]
			sides += 1
			if b.v[j + 2].distance_squared_to(first) < 1e-9:
				break
		top /= sides
		foot /= sides
		out.append([foot, top, foot.distance_to(b.v[i + 1]), top.distance_to(first)])
		i += sides * 6
	return out


func _tree_lights(lm: LM) -> void:
	var shapes := _shapes()
	var rng := LM.PropKit.Rng.new(1128)
	for t in _mapped_trees():
		var at := Vector2(t[0], t[1])
		if at.distance_to(CENTRE) > REACH or at.distance_to(HolidayTree.C) < 6.0 or Rink.inside(at):
			continue
		var h := (int(round(at.x * 10.0)) * 73856093) ^ (int(round(at.y * 10.0)) * 19349663)
		var colour: int = COLOURS[((h >> 4) & 0x7fffffff) % COLOURS.size()]
		var xf := Transform3D(t[3], Vector3(at.x, 0, at.y))
		if t[2] < 6:
			_wrap(lm.prop, xf, shapes[t[2]], colour, rng)
		else:
			_drape(lm.prop, xf, shapes[t[2]], colour, rng)


## The light strings of one leafy tree: a spiral band up the trunk, short dashes of string along the boughs and
## branches (each a strip facing out from the limb).
func _wrap(kit, xf: Transform3D, limbs: Array, colour: int, rng) -> void:
	var wide := (xf.basis.x.length() + xf.basis.z.length()) * 0.5
	var turn: float = rng.next() * TAU
	for l in limbs:
		var rm: float = (l[2] + l[3]) * 0.5
		var per_m := 0.0
		var half_l := 0.0
		var half_w := 0.0
		for c in PER_M:
			if rm > c[0]:
				per_m = c[1]
				half_l = c[2]
				half_w = c[3]
				break
		if per_m == 0.0:
			continue
		var a: Vector3 = xf * l[0]
		var b: Vector3 = xf * l[1]
		var axis := b - a
		var len := axis.length()
		if len < 0.01:
			continue
		axis /= len
		var e1 := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
		var e2 := axis.cross(e1)
		var want: float = len * per_m
		var n := int(want) + (1 if rng.next() < want - int(want) else 0)
		if rm > PER_M[0][0]:                              # the trunk: one strip per step of the spiral
			for j in n:
				var o0 := e1 * cos(turn) + e2 * sin(turn)
				turn += SPIRAL
				var o1 := e1 * cos(turn) + e2 * sin(turn)
				var p0 := a.lerp(b, float(j) / n) + o0 * (lerpf(l[2], l[3], float(j) / n) * wide + 0.05)
				var p1 := a.lerp(b, float(j + 1) / n) + o1 * (lerpf(l[2], l[3], float(j + 1) / n) * wide + 0.05)
				var w := axis * half_w
				kit.add_quad(p0 - w, p1 - w, p1 + w, p0 + w, colour, GLOW, 1.0, (o0 + o1).normalized())
			continue
		for j in n:
			var f: float = (j + rng.next()) / n
			turn += 2.4
			var out := e1 * cos(turn) + e2 * sin(turn)
			var at := a.lerp(b, f) + out * (lerpf(l[2], l[3], f) * wide + 0.025)
			var along := axis * minf(half_l, len * 0.5)
			var across := axis.cross(out) * half_w
			kit.add_quad(at - along - across, at + along - across, at + along + across, at - along + across, colour, GLOW, 1.0, out)


## Light points all over one spruce's skirts.
func _drape(kit, xf: Transform3D, faces: Array, colour: int, rng) -> void:
	var total := 0.0
	var areas := PackedFloat32Array()
	for f in faces:
		total += (f[1] - f[0]).cross(f[2] - f[0]).length() * 0.5
		areas.append(total)
	for k in SPRUCE_POINTS:
		var i: int = areas.bsearch(rng.next() * total)
		var f: Array = faces[mini(i, faces.size() - 1)]
		var u: float = rng.next()
		var w: float = rng.next()
		if u + w > 1.0:
			u = 1.0 - u
			w = 1.0 - w
		var p: Vector3 = xf * (f[0] + (f[1] - f[0]) * u + (f[2] - f[0]) * w)
		var a: Vector3 = xf * f[0]
		var nrm: Vector3 = ((xf * f[1]) - a).cross((xf * f[2]) - a).normalized()
		if nrm.dot(p - xf.origin - Vector3.UP * (p.y - xf.origin.y)) < 0.0:
			nrm = -nrm                                    # outwards from the trunk
		nrm = (nrm + Vector3.UP * 0.2).normalized()
		dot(kit, p + nrm * 0.04, nrm, colour)


# --- the light tunnels ----------------------------------------------------------------------------------------------

## A tunnel of white arches over the footpath from `from` towards `to`: the first arch `start` metres along, `count`
## arches ARCH_STEP apart, light strings from arch to arch, the name on a board over each end.
func _tunnel(lm: LM, title: String, from: Vector2, to: Vector2, start: float, count: int, frames: bool) -> void:
	var p := lm.prop
	var d := (to - from).normalized()
	var side := Vector2(-d.y, d.x)
	var prev := PackedVector3Array()
	for i in count:
		var c := from + d * (start + i * ARCH_STEP)
		var ring := PackedVector3Array()
		for s in ARCH_SEGS + 1:
			var th := PI * s / ARCH_SEGS
			ring.append(v3(c + side * (cos(th) * ARCH_W * 0.5), sin(th) * ARCH_H))
		for s in ARCH_SEGS:
			p.add_cyl(ring[s], ring[s + 1], 0.04, 0.04, WHITE, 3, GLOW, 1.0, false)
		if i > 0:
			for s in range(1, ARCH_SEGS):
				p.add_cyl(prev[s], ring[s], 0.018, 0.018, WHITE, 3, GLOW, 1.0, false)
		prev = ring
	# the name over each end, facing out
	for e: float in [-1.0, 1.0]:
		var c := from + d * (start + (0.0 if e < 0.0 else (count - 1) * ARCH_STEP))
		var out := d * e
		var bas := Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(out.x, 0, out.y))
		p.add_box(v3(c + out * 0.06, ARCH_H + 0.3), Vector3(1.35, 0.26, 0.03), 0x1b4630, bas)
		lm.sign(title, v3(c + out * 0.1, ARCH_H + 0.3), atan2(out.x, out.y), 0.3, Color("#f3f7ff"))
	if not frames:
		return
	# picture frames along the path, on one side and then the other: lit rectangles on two legs
	var n := int((count - 1) * ARCH_STEP / 4.6)
	for k in n:
		var e := 1.0 if k % 2 == 0 else -1.0
		var c := from + d * (start + 2.6 + k * 4.6) + side * (1.12 * e)
		var bas := Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(side.x, 0, side.y))
		for q: float in [-1.0, 1.0]:
			p.add_box(v3(c + d * (0.66 * q), 1.0), Vector3(0.035, 1.0, 0.035), GOLD, bas, GLOW, 1.0)
			p.add_box(v3(c, 1.4 + 0.56 * q), Vector3(0.7, 0.035, 0.035), GOLD, bas, GLOW, 1.0)
