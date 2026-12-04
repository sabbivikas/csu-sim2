extends RefCounted
## Trees and grass, ported from the three.js game: src/flora.js (the tree and tuft shapes, species mix, wind, leaf
## season, grass around the player) and the tree placement in src/world.js buildWorld (mapped trees, scatter in
## lawns and woods, street trees). Same seeds and the same order of rng calls, so every tree stands in the same spot
## with the same species, size, spin and tint as in the old game.
##
## Placement (world.js):
##   - the trees mapped in OSM (world.json `trees`, decimetres, flat x, z pairs; positions only: the species OSM
##     has for 10 of them is taken from PEARS below)
##   - scatter: rng(3), in each grass / wood area, one tree per 320 m² of lawn or 70 m² of wood (at most 60 per area),
##     never inside a building, up to 3500 trees in all (desktop cap; 1500 on phones)
##   - street trees: rng(77), every 11-16 m on both kerbs of roads 8 m+ wide within 520 m of the origin, 2.2 m beyond
##     the kerb, never inside a building or within 1.4 m of any road, up to 900 more
## Species (flora.js, rng(3) per spot): a broad shade tree (60 %) and a narrow street tree (26 %), each in three
## shapes, a spruce (8 %) and a slim spruce (6 %). Exception (owner rule): the 10 mapped trees OSM tags as Callery pear
## are always a broad shade tree (see PEARS). Deciduous trees are bare from December to March (`look_leaf`).
## All of it is "placed by rule": the species are generic, not a survey of the real trees.
##
## Drawing: one MultiMesh per kind per level of detail per tile (near / far / distant, as flora.js switched at 150 m
## and 320 m from the camera). The tile node is culled by visibility range; the exact per-tree switch happens in
## shaders/flora_tree.gdshader. A tree's tint rides in the instance transform's unused shear slots (see _xf).
## Grass: per tile, a grid of tuft patches that follows the camera in shaders/flora_grass.gdshader (the same
## per-0.4 m-cell hash as flora.js pickGrass), drawn only where that tile's lawn mask says lawn.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const INSTANCES := preload("res://scripts/world/instances.gd")

const TILE := 200.0
const NEAR := 150.0           # flora.js: full detail within 150 m of the camera (80 m on phones)
const DISTANT := 320.0        # beyond this, leafy trees are a trunk and three crossed cards
const HALF_DIAG := 141.43     # tile centre to corner
const REACH := 12.0           # a tree's crown beyond its trunk, scaled up (for culling margins)
const GRASS_R := 28.0         # flora.js desktop: tufts within 28 m of the player, one per 0.4 m cell
const GRASS_STEP := 0.4
const PATCH := 8              # tufts per patch side (one instance = 8 x 8 cells)
const MASK_N := 2048          # lawn mask: 2048 px over 2400 m, as flora.js (1024 on phones)
const MASK_HALF := 1200.0
## Phones (look_phone, shaders): world.js capped trees at 1500 for the mapped trees and the scatter, then let street
## trees run to 1500 + 900. Scatter stops at 1497 anyway, so on a phone the old game had the first 2400 spots: the
## last 145 street trees were never placed. Those spots carry a flag; the tree shader drops them on phones.
const PHONE_CAP := 2400
## The mapped trees whose species OSM records (owner rule: use it rather than a random species). From the old game's
## data/osm.json: 10 natural=tree nodes, species:wikipedia "en:Pyrus calleryana" (Callery pear), species:wikidata
## Q3079266, a row along a walk west of campus. world.json keeps positions only, so they are matched by position.
## Drawn as the broad shade tree (the closest small round-headed deciduous shape we have): approximate.
const PEARS := [   # [OSM node id, lat, lon]
	[8500812799, 41.5019137, -81.6793265], [8500812800, 41.5018534, -81.6793323], [8500812801, 41.5018044, -81.6793334],
	[8500812802, 41.5017518, -81.6793357], [8500812803, 41.5016975, -81.6793415], [8500812804, 41.5016467, -81.6793472],
	[8500812805, 41.501552, -81.6793564], [8500812806, 41.5015072, -81.679361], [8500812807, 41.5014572, -81.6793633],
	[8500812808, 41.5014099, -81.6793679]]

var BARK: Color
var BARK_DARK: Color


static func lin(hex: int) -> Color:
	return PropKit.col(hex).srgb_to_linear()


# ---- geometry, as three.js builds it ------------------------------------------------------------------------------

## TreeBuilder: every part carries colour, uv (leaf texture) and uv2 (sway phase, sway amount), merged into one mesh.
class Builder:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	static func mul(c: Color, k: float) -> Color:
		return Color(c.r * k, c.g * k, c.b * k)


	## three.js CylinderGeometry(rTop, rBottom, h, segs, 1, openEnded = true): [positions, normals, index].
	static func _cyl(rt: float, rb: float, h: float, segs: int) -> Array:
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		var slope := (rb - rt) / h
		for y in 2:
			var rad := float(y) * (rb - rt) + rt
			for x in segs + 1:
				var th := float(x) / segs * TAU
				pos.append(Vector3(rad * sin(th), -float(y) * h + h / 2.0, rad * cos(th)))
				nrm.append(Vector3(sin(th), slope, cos(th)).normalized())
		var idx := PackedInt32Array()
		for x in segs:
			var a := x
			var b := segs + 1 + x
			var c := segs + 2 + x
			var d := x + 1
			if rt > 0.0:
				idx.append_array([a, b, d])
			if rb > 0.0:
				idx.append_array([b, c, d])
		return [pos, nrm, idx]


	static func _xform(g: Array, xf: Transform3D) -> void:
		var p: PackedVector3Array = g[0]
		var n: PackedVector3Array = g[1]
		for i in p.size():
			p[i] = xf * p[i]
			n[i] = (xf.basis * n[i]).normalized()
		g[0] = p
		g[1] = n

	## g: [positions, normals, index]. color: Color, or Callable(px, py, pz) -> Color called per unrolled vertex in
	## order (it may draw from an rng). uvs: null (bark corner) or an Array of Vector2 per unrolled vertex.
	func add(g: Array, color, uvs, sway: Vector2, normal_over = null) -> void:
		var p: PackedVector3Array = g[0]
		var nn: PackedVector3Array = g[1]
		var idx: PackedInt32Array = g[2]
		for k in idx.size():
			var q := p[idx[k]]
			v.append(q)
			n.append(normal_over if normal_over != null else nn[idx[k]])
			c.append(color.call(q.x, q.y, q.z) if color is Callable else color)
			var t: Vector2 = Vector2(0.03, 0.5) if uvs == null else uvs[k]
			uv.append(Vector2(t.x, 1.0 - t.y))     # three.js flips canvas textures: v up
			uv2.append(sway)

	func limb(a: Vector3, b: Vector3, r1: float, r2: float, color, sway: Vector2, sides := 5) -> void:
		var len := a.distance_to(b)
		var g := _cyl(r2, r1, len, sides)
		var d := (b - a).normalized()
		var q := Quaternion(Vector3.UP, d) if d.dot(Vector3.UP) > -0.999999 else Quaternion(Vector3.RIGHT, PI)
		_xform(g, Transform3D(Basis(q), (a + b) / 2.0))
		add(g, color, null, sway)

	## A flat cluster of leaves; its normal points out of the crown, so the crown shades like one soft mass.
	func card(at: Vector3, size: float, yaw: float, tilt: float, color, sway: Vector2, heart: Vector3) -> void:
		var h := size / 2.0
		var g := [PackedVector3Array([Vector3(-h, h, 0), Vector3(h, h, 0), Vector3(-h, -h, 0), Vector3(h, -h, 0)]),
			PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]), PackedInt32Array([0, 2, 1, 2, 3, 1])]
		_xform(g, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), at))
		var out := (at - heart).normalized().lerp(Vector3.UP, 0.35).normalized()
		var corner := [Vector2(0.1, 1), Vector2(1, 1), Vector2(0.1, 0), Vector2(1, 0)]
		var uvs := []
		for k in [0, 2, 1, 2, 3, 1]:
			uvs.append(corner[k])
		add(g, color, uvs, sway, out)

	func tris() -> int:
		return v.size() / 3

	func aabb() -> AABB:
		var b := AABB(v[0], Vector3.ZERO)
		for p in v:
			b = b.expand(p)
		return b

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


# ---- species ------------------------------------------------------------------------------------------------------

func _species() -> Array:
	return [
		{"share": 0.6, "trunkH": 3.0, "top": 7.4, "card": 2.0, "girth": 0.3, "tones": [lin(0x5c9a44), lin(0x74b04e), lin(0x96c860)],
			"tiers": [{"y": 2.6, "r": 2.6, "n": 5, "rise": 2.0}, {"y": 3.9, "r": 1.8, "n": 4, "rise": 2.3}]},           # broad shade tree
		{"share": 0.26, "trunkH": 3.3, "top": 9.6, "card": 1.55, "girth": 0.22, "tones": [lin(0x639e48), lin(0x80b854), lin(0xa2d064)],
			"tiers": [{"y": 3.2, "r": 1.05, "n": 4, "rise": 1.3}, {"y": 4.9, "r": 1.15, "n": 4, "rise": 1.4}, {"y": 6.6, "r": 0.9, "n": 3, "rise": 1.4}]},   # narrow street tree
	]


## A species with its proportions nudged, so trees of one kind are not copies of each other.
func _vary(sp: Dictionary, r) -> Dictionary:
	var k: float = 0.88 + r.next() * 0.3
	var o := sp.duplicate()
	o.top = sp.top * (0.92 + r.next() * 0.2)
	o.girth = sp.girth * (0.9 + r.next() * 0.25)
	var tiers := []
	for t in sp.tiers:
		var nt: Dictionary = t.duplicate()
		nt.y = t.y + (r.next() - 0.5) * 0.5
		nt.r = t.r * k * (0.9 + r.next() * 0.25)
		nt.rise = t.rise * (0.85 + r.next() * 0.35)
		nt.n = maxi(3, t.n + floori(r.next() * 3) - 1)
		tiers.append(nt)
	o.tiers = tiers
	return o


## A crown only a few pixels across needs a silhouette, trunk and leaf colour.
func _distant_tree(sp: Dictionary) -> Builder:
	var b := Builder.new()
	var base := Vector3.ZERO
	var heart := Vector3(0, (sp.top + sp.trunkH) / 2.0, 0)
	b.limb(base, heart, sp.girth, sp.girth * 0.35, BARK, Vector2(0, 0), 4)
	for i in 3:
		b.card(heart, minf(sp.top - sp.trunkH, sp.tiers[0].r * 2.2), i * PI / 3.0, 0.0, sp.tones[1], Vector2(0, 0.4), base)
	return b


func _leafy_tree(sp: Dictionary, r, far: bool) -> Builder:
	var b := Builder.new()
	var heart := Vector3(0, (sp.trunkH + sp.top) / 2.0, 0)
	var sides := 3 if far else 6
	var trunk_h: float = sp.trunkH
	var top: float = sp.top
	var tones: Array = sp.tones
	var card_size: float = sp.card
	var leaf_color := func(at: Vector3) -> Color:      # darker low and deep in the crown, lighter high and outside
		var hgt := clampf((at.y - trunk_h) / (top - trunk_h), 0.0, 1.0)
		var out := minf(1.0, Vector2(at.x, at.z).length() / 2.6)
		var tone: Color = tones[0 if hgt < 0.33 else (1 if hgt < 0.7 else 2)]
		return Builder.mul(tone, 0.74 + 0.2 * hgt + 0.16 * out + (r.next() - 0.5) * 0.1)
	var leaves := func(at: Vector3, phase: float, count: int, size: float) -> void:
		for k in count:
			var px: float = (r.next() - 0.5) * 0.9
			var py: float = (r.next() - 0.5) * 0.7
			var pz: float = (r.next() - 0.5) * 0.9
			var p := at + Vector3(px, py, pz)
			var sz: float = size * (0.8 + r.next() * 0.45)
			var yaw: float = r.next() * 6.28
			var tilt: float = 1.2 + r.next() * 0.3 if k % 3 == 2 else (r.next() - 0.5) * 1.1
			b.card(p, sz, yaw, tilt, leaf_color.call(p), Vector2(phase + k, 1), heart)
	# The trunk: a flare at the root, then a stem and leader that lean and wander a little instead of standing plumb.
	var lx: float = (r.next() - 0.5) * 0.5
	var lz: float = (r.next() - 0.5) * 0.5
	var lean := Vector3(lx, 0, lz)
	var g: float = sp.girth
	var spine := [Vector3(0, 0, 0), Vector3(0, 0.4, 0)]
	var s2x: float = lean.x * 0.45 + (r.next() - 0.5) * 0.12
	var s2z: float = lean.z * 0.45 + (r.next() - 0.5) * 0.12
	spine.append(Vector3(s2x, trunk_h * 0.55, s2z))
	spine.append(Vector3(lean.x, trunk_h, lean.z))
	var s4x: float = lean.x * 1.3 + (r.next() - 0.5) * 0.4
	var s4z: float = lean.z * 1.3 + (r.next() - 0.5) * 0.4
	spine.append(Vector3(s4x, (trunk_h + top) / 2.0, s4z))
	var s5x: float = lean.x * 1.2 + (r.next() - 0.5) * 0.5
	var s5z: float = lean.z * 1.2 + (r.next() - 0.5) * 0.5
	spine.append(Vector3(s5x, top - 0.9, s5z))
	var girths := [g * 1.5, g, g * 0.84, g * 0.64, g * 0.36, 0.04]
	var sways := [0.0, 0.0, 0.0, 0.06, 0.15, 0.2]
	for i in 5:
		b.limb(spine[i], spine[i + 1], girths[i], girths[i + 1], BARK, Vector2(0, sways[i + 1]), sides)
	var on_spine := func(y: float) -> Vector3:
		for i in 5:
			if y <= spine[i + 1].y or i == 4:
				return spine[i].lerp(spine[i + 1], clampf((y - spine[i].y) / (spine[i + 1].y - spine[i].y), 0.0, 1.0))
		return spine[5]
	## A limb in pieces that turns a little at every joint and curves upward, as wood does: [joints, last heading].
	var bent := func(from: Vector3, dir: Vector3, len: float, r0: float, r1: float, segs: int, wander: float, lift: float,
			color: Color, phase: float, sway: float, sd: int) -> Array:
		var pts := [from]
		var d := dir.normalized()
		var p := from
		for i in segs:
			var wx: float = (r.next() - 0.5) * wander
			var wy: float = lift * (0.5 + r.next())
			var wz: float = (r.next() - 0.5) * wander
			d = (d + Vector3(wx, wy, wz)).normalized()
			var q: Vector3 = p + d * (len / segs * (0.85 + r.next() * 0.3))
			b.limb(p, q, r0 + (r1 - r0) * i / segs, r0 + (r1 - r0) * (i + 1) / segs, color, Vector2(phase, sway * (0.45 + 0.55 * (i + 1) / segs)), sd)
			p = q
			pts.append(q)
		return [pts, d]
	var twigs := func(at: Vector3, d: Vector3, count: int, phase: float, size: float, cards: int) -> void:   # forked ends, each with leaves
		for t in count:
			var o1: Vector3 = d * (0.5 + r.next() * 0.5)
			var ox: float = (r.next() - 0.5) * 1.5
			var oy: float = 0.25 + r.next() * 0.8
			var oz: float = (r.next() - 0.5) * 1.5
			var tip: Vector3 = at + o1 + Vector3(ox, oy, oz)
			var mid: Vector3 = at.lerp(tip, 0.5 + r.next() * 0.2)
			b.limb(at, mid, 0.05, 0.026, BARK_DARK, Vector2(phase + t, 0.6), 3)
			b.limb(mid, tip, 0.026, 0.01, BARK_DARK, Vector2(phase + t, 0.8), 3)
			var fx: float = (r.next() - 0.5) * 0.9
			var fy: float = 0.2 + r.next() * 0.5
			var fz: float = (r.next() - 0.5) * 0.9
			b.limb(mid, mid + Vector3(fx, fy, fz), 0.022, 0.008, BARK_DARK, Vector2(phase + t + 0.5, 0.85), 3)
			leaves.call(tip, phase + t * 0.9, cards, size)
	leaves.call(spine[5] + Vector3(0, 0.4, 0), 9.0, 1 if far else 4, card_size * (1.9 if far else 1.0))
	if not far:
		twigs.call(spine[5], Vector3(0, 1, 0), 2, 9.0, card_size, 1)
	var phase := 1.0
	for tier in sp.tiers:
		for i in int(tier.n):
			var a: float = float(i) / tier.n * 6.28 + r.next() * 0.9 + tier.y
			var reach: float = tier.r * (0.75 + r.next() * 0.5)
			var rise: float = tier.rise * (0.75 + r.next() * 0.5)
			var from: Vector3 = on_spine.call(tier.y + r.next() * 0.7)
			var dir := Vector3(cos(a) * reach, rise * 0.75, sin(a) * reach)
			var len := sqrt(reach * reach + rise * rise)
			if far:                     # far off: one limb with a fork, two big clusters
				var d := dir.normalized()
				var end := from + d * len
				var mid := from.lerp(end, 0.5)
				var sgn := -1.0 if r.next() < 0.5 else 1.0
				var tip := mid + d.rotated(Vector3.UP, sgn * (0.7 + r.next() * 0.4)) * (len * 0.5) + Vector3(0, len * 0.18, 0)
				b.limb(from, end, g * 0.36, 0.05, BARK_DARK, Vector2(phase, 0.35), 3)
				b.limb(mid, tip, 0.08, 0.03, BARK_DARK, Vector2(phase + 0.4, 0.5), 2)
				leaves.call(end, phase, 1, card_size * 1.9)
				leaves.call(tip, phase + 0.4, 1, card_size * 1.5)
				phase += 1.7
				continue
			var m: Array = bent.call(from, dir, len, g * 0.4, 0.055, 3, 0.4, 0.13, BARK_DARK, phase, 0.35, 4)
			leaves.call(m[0][2], phase, 1, card_size)
			for j in [1, 2]:            # a side branch off each joint, to alternate sides
				var s1 := 1.0 if j == 1 else -1.0
				var s2 := 1.0 if r.next() < 0.8 else -1.0
				var turn: float = s1 * s2 * (0.65 + r.next() * 0.5)
				var sdir: Vector3 = m[1].rotated(Vector3.UP, turn)
				var slen: float = len * (0.5 - 0.12 * j) * (0.8 + r.next() * 0.4)
				var sb: Array = bent.call(m[0][j], sdir, slen, g * 0.2, 0.04, 2, 0.45, 0.16, BARK_DARK, phase + j * 0.6, 0.5, 3)
				twigs.call(sb[0][2], sb[1], 2, phase + j, card_size, 2)
			twigs.call(m[0][3], m[1], 3, phase, card_size, 3)
			phase += 1.7
	return b


## Drooping skirts of needles on a straight trunk; no two skirts alike.
func _spruce(r, far: bool, slim := 1.0) -> Builder:
	var b := Builder.new()
	var tones := [lin(0x356f44), lin(0x43834e), lin(0x5c9a60)]
	var tiers := 4 if far else 8
	var H := 9.2 * (1.12 if slim < 1.0 else 1.0)
	b.limb(Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.34, 0.24, BARK, Vector2(0, 0), 5)
	var tx: float = (r.next() - 0.5) * 0.25
	var tz: float = (r.next() - 0.5) * 0.25
	b.limb(Vector3(0, 0.5, 0), Vector3(tx, H, tz), 0.24, 0.03, BARK, Vector2(0, 0.1), 5)
	for i in tiers:
		var u := float(i) / (tiers - 1)
		var y := 1.3 + u * (H - 2.6)
		var rad: float = (2.6 - u * 2.15) * slim * (0.88 + r.next() * 0.24)
		var hgt: float = (3.2 if far else 1.9) * (0.9 + r.next() * 0.25)
		var g := Builder._cyl(0.0, rad, hgt, 6 if far else 9)
		var rot: float = i * 0.7 + r.next()
		var ox: float = (r.next() - 0.5) * 0.16
		var oz: float = (r.next() - 0.5) * 0.16
		Builder._xform(g, Transform3D(Basis(Vector3.UP, rot), Vector3.ZERO))
		Builder._xform(g, Transform3D(Basis(), Vector3(ox, y + hgt / 2.0 - 0.4, oz)))
		var p: PackedVector3Array = g[0]
		for k in p.size():              # ragged hem: the skirt's edge hangs lower and further out, point by point
			if p[k].y < y:
				var j: float = 0.85 + r.next() * 0.32
				p[k] = Vector3(p[k].x * j, p[k].y - r.next() * 0.35, p[k].z * j)
		g[0] = p
		var tone: Color = tones[0 if u < 0.34 else (1 if u < 0.7 else 2)]
		var yy := y
		b.add(g, func(_px, py, _pz) -> Color: return Builder.mul(tone, 0.7 if py < yy + 0.25 else 1.0 + (r.next() - 0.5) * 0.08),
			null, Vector2(i * 1.3, 0.5))
	return b


# ---- leaf texture -------------------------------------------------------------------------------------------------

## A clump of leaves with gaps between them (flora.js leafTexture, rng(31)): white bark strip, 95 grey leaves.
static func _leaf_image() -> Image:
	var N := 256
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(0, 0, 20, N), Color(1, 1, 1, 1))
	var r := PropKit.Rng.new(31)
	const SS := 4
	for i in 95:
		var a := r.next() * 6.28
		var d := sqrt(r.next()) * 96.0
		var x := 140.0 + cos(a) * d
		var y := 128.0 + sin(a) * d * 0.95
		var len := 13.0 + r.next() * 12.0
		var v := (150.0 + floorf(r.next() * 105.0)) / 255.0
		var rot := r.next() * 6.28
		var cr := cos(rot)
		var sr := sin(rot)
		for py in range(maxi(0, floori(y - len - 1)), mini(N, ceili(y + len + 1))):
			for px in range(maxi(0, floori(x - len - 1)), mini(N, ceili(x + len + 1))):
				var cov := 0
				var rib := 0
				for sy in SS:
					for sx in SS:
						var dx := px + (sx + 0.5) / SS - x
						var dy := py + (sy + 0.5) / SS - y
						var lu := dx * cr + dy * sr
						var lw := -dx * sr + dy * cr
						if (lu / len) ** 2 + (lw / (len * 0.42)) ** 2 <= 1.0:
							cov += 1
						if absf(lw) <= 0.5 and absf(lu) <= len:
							rib += 1
				if cov == 0 and rib == 0:
					continue
				var dst := img.get_pixel(px, py)
				var al := float(cov) / (SS * SS)
				var oa := al + dst.a * (1.0 - al)
				var rgb := (v * al + dst.r * dst.a * (1.0 - al)) / maxf(oa, 1e-6)
				var ra := float(rib) / (SS * SS) * 0.18      # the midrib: a faint dark line
				var oa2 := ra + oa * (1.0 - ra)
				rgb = (rgb * oa * (1.0 - ra)) / maxf(oa2, 1e-6)
				img.set_pixel(px, py, Color(rgb, rgb, rgb, oa2))
	img.generate_mipmaps()
	return img


# ---- placement (world.js buildWorld) ------------------------------------------------------------------------------

static func _in_poly(xs: PackedFloat64Array, zs: PackedFloat64Array, x: float, z: float) -> bool:
	var c := false
	var j := xs.size() - 1
	for i in xs.size():
		if (zs[i] > z) != (zs[j] > z) and x < (xs[j] - xs[i]) * (z - zs[i]) / (zs[j] - zs[i]) + xs[i]:
			c = not c
		j = i
	return c


var _bx := []      # per building: PackedFloat64Array xs, zs, and box
var _bz := []
var _bbox := []
var _bgrid := {}


func _index_buildings(world: Dictionary) -> void:
	for b in world.buildings:
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		for i in range(0, b.r.size(), 2):
			xs.append(b.r[i] / 10.0)
			zs.append(b.r[i + 1] / 10.0)
		var box := [INF, INF, -INF, -INF]
		for i in xs.size():
			box = [minf(box[0], xs[i]), minf(box[1], zs[i]), maxf(box[2], xs[i]), maxf(box[3], zs[i])]
		var bi := _bx.size()
		_bx.append(xs); _bz.append(zs); _bbox.append(box)
		for ix in range(floori(box[0] / 40.0), floori(box[2] / 40.0) + 1):
			for iz in range(floori(box[1] / 40.0), floori(box[3] / 40.0) + 1):
				var k := Vector2i(ix, iz)
				if not _bgrid.has(k):
					_bgrid[k] = []
				_bgrid[k].append(bi)


func _building_at(x: float, z: float) -> bool:
	var list = _bgrid.get(Vector2i(floori(x / 40.0), floori(z / 40.0)))
	if list:
		for i in list:
			var b: Array = _bbox[i]
			if x >= b[0] and x <= b[2] and z >= b[1] and z <= b[3] and _in_poly(_bx[i], _bz[i], x, z):
				return true
	return false


func _spots(world: Dictionary) -> Array:
	var spots := []
	var tr := PropKit.Rng.new(3)
	var cap := 3500                    # desktop (phones: 1500)
	for i in range(0, world.trees.size(), 2):
		spots.append([world.trees[i] / 10.0, world.trees[i + 1] / 10.0])
	var mapped := spots.size()
	for a in world.areas:
		if a.k != "grass" and a.k != "wood":
			continue
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		for i in range(0, a.r.size(), 2):
			xs.append(a.r[i] / 10.0)
			zs.append(a.r[i + 1] / 10.0)
		var min_x := INF; var min_z := INF; var max_x := -INF; var max_z := -INF; var area := 0.0
		for i in xs.size():
			var j := (i + 1) % xs.size()
			area += xs[i] * zs[j] - xs[j] * zs[i]
			min_x = minf(min_x, xs[i]); max_x = maxf(max_x, xs[i]); min_z = minf(min_z, zs[i]); max_z = maxf(max_z, zs[i])
		var want := mini(60, int(floor(absf(area) / 2.0 / (70.0 if a.k == "wood" else 320.0) + 0.5)))
		var n := 0
		var tries := 0
		while n < want and tries < want * 6 and spots.size() < cap:
			var x := min_x + tr.next() * (max_x - min_x)
			var z := min_z + tr.next() * (max_z - min_z)
			if _in_poly(xs, zs, x, z) and not _building_at(x, z):
				spots.append([x, z])
				n += 1
			tries += 1
	var scattered := spots.size() - mapped
	# Street trees along the city streets around campus, every ~13 m on both kerbs, kept off roads and buildings.
	const RC := 4.0
	var occ := {}
	for rd in world.roads:              # where the roads are, sampled into a coarse grid
		if rd.k != "road":              # trees may stand in sidewalk pits
			continue
		var p: Array = rd.p
		for i in range(0, p.size() - 2, 2):
			var ax: float = p[i] / 10.0
			var az: float = p[i + 1] / 10.0
			var bx: float = p[i + 2] / 10.0
			var bz: float = p[i + 3] / 10.0
			var l := sqrt((bx - ax) ** 2 + (bz - az) ** 2)
			var ll := l if l != 0.0 else 1.0
			var s := 0.0
			while s <= l:
				var x := ax + (bx - ax) * s / ll
				var z := az + (bz - az) * s / ll
				var k := Vector2i(floori(x / RC), floori(z / RC))
				if not occ.has(k):
					occ[k] = PackedFloat64Array()
				occ[k].append_array([x, z, rd.w / 2.0])
				s += 2.0
	var on_road := func(x: float, z: float, pad: float) -> bool:
		var cx := floori(x / RC)
		var cz := floori(z / RC)
		for ix in range(-2, 3):
			for iz in range(-2, 3):
				var L = occ.get(Vector2i(cx + ix, cz + iz))
				if L:
					for i in range(0, L.size(), 3):
						if sqrt((L[i] - x) ** 2 + (L[i + 1] - z) ** 2) < L[i + 2] + pad:
							return true
		return false
	var st := PropKit.Rng.new(77)
	for rd in world.roads:
		if rd.k != "road" or rd.w < 8:
			continue
		var p: Array = rd.p
		for i in range(0, p.size() - 2, 2):
			var ax: float = p[i] / 10.0
			var az: float = p[i + 1] / 10.0
			var bx: float = p[i + 2] / 10.0
			var bz: float = p[i + 3] / 10.0
			var l := sqrt((bx - ax) ** 2 + (bz - az) ** 2)
			if sqrt(((ax + bx) / 2.0) ** 2 + ((az + bz) / 2.0) ** 2) > 520.0:
				continue
			var s := 6.0 + st.next() * 6.0       # drawn even when the segment is too short for a tree
			if l == 0.0:
				continue
			var dx := (bx - ax) / l
			var dz := (bz - az) / l
			while s < l - 4.0:
				for side in [-1.0, 1.0]:
					var off: float = rd.w / 2.0 + 2.2
					var x: float = ax + dx * s - dz * off * side
					var z: float = az + dz * s + dx * off * side
					if spots.size() < cap + 900 and not _building_at(x, z) and not on_road.call(x, z, 1.4):
						spots.append([x, z])
				s += 11.0 + st.next() * 5.0
	# Trees placed by rule never stand where their crown would cut through an Innerlink bridge (mapped trees stay).
	var bridges := []
	var il: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/innerlink_route.json"))
	for l in il.links:
		if l.kind != "direct":
			bridges.append([Vector2(l.p[0], l.p[1]), Vector2(l.q[0], l.q[1])])
	var kept := spots.slice(0, mapped)
	var dropped := 0
	for i in range(mapped, spots.size()):
		var q := Vector2(spots[i][0], spots[i][1])
		var hit := false
		for br in bridges:
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, br[0], br[1])) < float(il.width) / 2.0 + 3.5:
				hit = true
		if hit:
			dropped += 1
		else:
			kept.append(spots[i])
	spots = kept
	print("flora: %d trees (%d mapped, %d scattered, %d street; %d kept clear of the Innerlink bridges)" % [spots.size(), mapped, scattered, spots.size() - mapped - scattered, dropped])
	return spots


# ---- lawn mask (flora.js: white where grass may grow: lawns and woods, minus roads, paths and buildings) -----------

var _mask := PackedByteArray()
var _keep_clear := []    # PackedVector2Array polygons (world x, z) other modules keep bare: o.get_meta("keep_clear")


## Inside (or within `pad` metres of) a keep-clear polygon (e.g. tools/outdoor/csu_letters.gd's plinth and walk).
func _clear_at(x: float, z: float, pad: float) -> bool:
	var q := Vector2(x, z)
	for poly in _keep_clear:
		if Geometry2D.is_point_in_polygon(q, poly):
			return true
		for i in poly.size():
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])) < pad:
				return true
	return false


func _span_fill(row: int, x0: float, x1: float, val: int) -> void:
	# pixel centres px + 0.5 within [x0, x1]
	var a := maxi(0, ceili(x0 - 0.5))
	var b := mini(MASK_N - 1, floori(x1 - 0.5))
	if b < a:
		return
	var base := row * MASK_N
	for i in range(a, b + 1):
		_mask[base + i] = val


func _fill_poly(flat: Array, val: int) -> void:
	var S := MASK_N / (2.0 * MASK_HALF)
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	for i in range(0, flat.size(), 2):
		xs.append((flat[i] / 10.0 + MASK_HALF) * S)
		ys.append((flat[i + 1] / 10.0 + MASK_HALF) * S)
	var y0 := INF; var y1 := -INF
	for y in ys:
		y0 = minf(y0, y); y1 = maxf(y1, y)
	for row in range(maxi(0, floori(y0)), mini(MASK_N, ceili(y1) + 1)):
		var yc := row + 0.5
		var cross := []
		var j := xs.size() - 1
		for i in xs.size():
			if (ys[i] > yc) != (ys[j] > yc):
				cross.append(xs[i] + (yc - ys[i]) * (xs[j] - xs[i]) / (ys[j] - ys[i]))
			j = i
		cross.sort()
		for k in range(0, cross.size() - 1, 2):
			_span_fill(row, cross[k], cross[k + 1], val)


func _stroke(flat: Array, width_px: float) -> void:   # round caps and joins: every capsule along the line
	var S := MASK_N / (2.0 * MASK_HALF)
	var rad := width_px / 2.0
	for i in range(0, flat.size() - 2, 2):
		var a := Vector2((flat[i] / 10.0 + MASK_HALF) * S, (flat[i + 1] / 10.0 + MASK_HALF) * S)
		var b := Vector2((flat[i + 2] / 10.0 + MASK_HALF) * S, (flat[i + 3] / 10.0 + MASK_HALF) * S)
		var d := b - a
		var len2 := d.length_squared()
		for row in range(maxi(0, floori(minf(a.y, b.y) - rad)), mini(MASK_N, ceili(maxf(a.y, b.y) + rad) + 1)):
			var yc := row + 0.5
			var lo := INF
			var hi := -INF
			for e in [a, b]:              # the end discs
				var dy: float = yc - e.y
				if absf(dy) <= rad:
					var w := sqrt(rad * rad - dy * dy)
					lo = minf(lo, e.x - w); hi = maxf(hi, e.x + w)
			if len2 > 1e-12:              # the band between them: the rectangle a..b, rad either side
				var nrm := Vector2(-d.y, d.x).normalized() * rad
				var poly := [a + nrm, b + nrm, b - nrm, a - nrm]
				for k in 4:
					var p: Vector2 = poly[k]
					var q: Vector2 = poly[(k + 1) % 4]
					if (p.y > yc) != (q.y > yc):
						var x: float = p.x + (yc - p.y) * (q.x - p.x) / (q.y - p.y)
						lo = minf(lo, x); hi = maxf(hi, x)
			if lo <= hi:
				_span_fill(row, lo, hi, 0)


func _build_mask(world: Dictionary) -> void:
	_mask.resize(MASK_N * MASK_N)
	_mask.fill(0)
	var S := MASK_N / (2.0 * MASK_HALF)
	for a in world.areas:
		if a.k == "grass" or a.k == "wood":
			_fill_poly(a.r, 255)
	for rd in world.roads:
		_stroke(rd.p, maxf(1.5, (rd.w + 0.8) * S))
	for b in world.buildings:
		_fill_poly(b.r, 0)
	for poly in _keep_clear:
		var flat := []
		for p in poly:
			flat.append_array([p.x * 10.0, p.y * 10.0])
		_fill_poly(flat, 0)


# ---- output -------------------------------------------------------------------------------------------------------

## A tree's transform: spin and scale, with its tint (linear rgb) in three shear slots the shader zeroes again.
## The kind rides in z.y, for the combined distant mesh, plus 8 if phones leave the tree out (see PHONE_CAP).
static func _xf(x: float, z: float, ang: float, s: Vector3, tint: Color, kind: int, origin: Vector3) -> Transform3D:
	var bas := Basis(Vector3.UP, ang) * Basis.from_scale(s)
	bas.x.y = tint.r * 0.01
	bas.y.x = tint.g * 0.01
	bas.y.z = tint.b * 0.01
	bas.z.y = kind * 0.01
	return Transform3D(bas, Vector3(x, 0, z) - origin)


static func _hsl(h: float, s: float, l: float) -> Color:    # three.js Color.setHSL (sRGB), then linear
	h = fposmod(h, 1.0); s = clampf(s, 0, 1); l = clampf(l, 0, 1)
	if s == 0.0:
		return Color(l, l, l).srgb_to_linear()
	var p := l * (1.0 + s) if l <= 0.5 else l + s - l * s
	var q := 2.0 * l - p
	var hue := func(t: float) -> float:
		if t < 0.0: t += 1.0
		if t > 1.0: t -= 1.0
		if t < 1.0 / 6.0: return q + (p - q) * 6.0 * t
		if t < 0.5: return p
		if t < 2.0 / 3.0: return q + (p - q) * 6.0 * (2.0 / 3.0 - t)
		return q
	return Color(hue.call(h + 1.0 / 3.0), hue.call(h), hue.call(h - 1.0 / 3.0)).srgb_to_linear()


func _save(res: Resource, path: String) -> Resource:
	ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS)
	res.take_over_path(path)
	return res


func _tree_mat(tex: Texture2D, lo: float, hi: float, name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flora_tree.gdshader")
	m.set_shader_parameter("leaf_tex", tex)
	m.set_shader_parameter("lod_range", Vector2(lo, hi))
	return _save(m, "res://world/materials/flora_tree_%s.res" % name)


func _mmi(o, name: String, mesh: Mesh, mat: Material, mesh_box: AABB, xfs: Array, centre: Vector3, vis_begin: float,
		vis_end: float, shadow: bool) -> MultiMeshInstance3D:
	var buf := PackedFloat32Array()
	var box := AABB()
	for i in xfs.size():
		var x: Transform3D = xfs[i]
		buf.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y,
			x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
		box = x * mesh_box if i == 0 else box.merge(x * mesh_box)
	var mmi := MultiMeshInstance3D.new()
	mmi.set_script(INSTANCES)
	mmi.name = name
	mmi.mesh = mesh
	mmi.buffer = buf
	mmi.custom_aabb = box.grow(1.0)
	mmi.material_override = mat
	mmi.visibility_range_begin = vis_begin
	mmi.visibility_range_end = vis_end
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.node(centre, mmi)
	return mmi


func build(o) -> void:
	var t0 := Time.get_ticks_msec()
	BARK = lin(0x6a5442)
	BARK_DARK = lin(0x4a3a2e)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/materials"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://world/meshes"))
	_index_buildings(o.world)
	_keep_clear = o.get_meta("keep_clear", [])

	# Kinds: three shapes of each leafy species and two spruces, so a row of trees is not a row of copies.
	var kinds := []
	var species := _species()
	for i in 2:
		var sp: Dictionary = species[i]
		for v in 3:
			var sv: Dictionary = _vary(sp, PropKit.Rng.new(140 + i * 7 + v)) if v else sp
			kinds.append({"share": sp.share / 3.0, "distant": _distant_tree(sv), "near": _leafy_tree(sv, PropKit.Rng.new(40 + i * 10 + v), false),
				"far": _leafy_tree(sv, PropKit.Rng.new(60 + i * 10 + v), true)})
	kinds.append({"share": 0.08, "near": _spruce(PropKit.Rng.new(50), false), "far": _spruce(PropKit.Rng.new(51), true)})
	kinds.append({"share": 0.06, "near": _spruce(PropKit.Rng.new(52), false, 0.78), "far": _spruce(PropKit.Rng.new(53), true, 0.78)})
	print("flora: kinds built in %d ms" % (Time.get_ticks_msec() - t0))

	var tex := ImageTexture.create_from_image(_leaf_image())
	_save(tex, "res://world/materials/flora_leaf.res")
	var mat_near := _tree_mat(tex, 0.0, NEAR, "near")
	var mat_far := _tree_mat(tex, NEAR, DISTANT, "far")
	var mat_distant := _tree_mat(tex, DISTANT, 1e9, "distant")
	var tri_report := []
	for ki in kinds.size():
		var e: Dictionary = kinds[ki]
		for lod in ["near", "far", "distant"]:
			if not e.has(lod):
				continue
			var b: Builder = e[lod]
			e[lod + "_box"] = b.aabb()
			e[lod + "_mesh"] = _save(b.mesh(), "res://world/meshes/flora_tree_%d_%s.res" % [ki, lod])
			tri_report.append("%d/%s %d" % [ki, lod, b.tris()])
		e.list = []
	# Far off, every kind in one mesh: each kind's distant shape (the spruces' far one), its vertices tagged with the
	# kind in COLOR.a (kind / 16); the shader drops the shapes that are not the instance's kind. One draw per tile.
	var all := Builder.new()
	for ki in kinds.size():
		var b: Builder = kinds[ki].get("distant", kinds[ki].far)
		all.v.append_array(b.v); all.n.append_array(b.n); all.uv.append_array(b.uv); all.uv2.append_array(b.uv2)
		for c in b.c:
			all.c.append(Color(c.r, c.g, c.b, ki / 16.0))
	var all_box := all.aabb()
	var all_mesh := _save(all.mesh(), "res://world/meshes/flora_tree_distant_all.res")
	tri_report.append("all/distant %d" % all.tris())
	print("flora: triangles per tree (kind/lod): ", ", ".join(tri_report))

	# Each spot gets a species and a fixed size, tint and spin (flora.js createFlora, rng(3)).
	var spots := _spots(o.world)
	var pear := {}                       # spot index -> OSM node id
	for pr in PEARS:
		var at := Geo.to_world(pr[1], pr[2], Geo.Unit.LATLON)
		for si in o.world.trees.size() / 2:
			if Vector2(spots[si][0] - at.x, spots[si][1] - at.z).length() < 0.5:
				pear[si] = pr[0]
	print("flora: %d of %d OSM Callery pears matched to mapped trees" % [pear.size(), PEARS.size()])
	var r := PropKit.Rng.new(3)
	for si in spots.size():
		var sp: Array = spots[si]
		var pick := r.next()             # drawn for every tree, so every later tree keeps the old game's values
		var i := 0
		while i < kinds.size() - 1 and pick > kinds[i].share:
			pick -= kinds[i].share
			i += 1
		if pear.has(si):                 # Callery pear: one of the three broad shade tree shapes, picked by the same draw
			i = i % 3 if i < 6 else i - 6
		var k := 0.8 + r.next() * 0.65
		var ang := r.next() * 6.28
		var sx := k * (0.9 + r.next() * 0.25)
		var sz := k * (0.9 + r.next() * 0.25)
		var h := 0.24 + r.next() * 0.09
		var s := 0.32 * r.next()
		var l := 0.84 + r.next() * 0.16
		if si >= o.world.trees.size() / 2 and _clear_at(sp[0], sp[1], 2.5):   # rule-placed only; after the draws, so
			continue                                                              # every other tree keeps its values
		kinds[i].list.append([sp[0], sp[1], ang, Vector3(sx, k, sz), _hsl(h, s, l), si >= PHONE_CAP])

	# One MultiMesh per kind per level of detail per tile, each culled as a whole by distance from the tile centre.
	var per_tile := {}
	var counts := []
	for ki in kinds.size():
		counts.append(kinds[ki].list.size())
		for t in kinds[ki].list:
			var key := Vector2i(floori(t[0] / TILE), floori(t[1] / TILE))
			if not per_tile.has(key):
				per_tile[key] = {}
			if not per_tile[key].has(ki):
				per_tile[key][ki] = []
			per_tile[key][ki].append(t)
	var n_nodes := 0
	for key in per_tile:
		var centre := Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE)
		var every := []
		for ki in per_tile[key]:
			var e: Dictionary = kinds[ki]
			var xfs := []
			for t in per_tile[key][ki]:
				xfs.append(_xf(t[0], t[1], t[2], t[3], t[4], ki + (8 if t[5] else 0), centre))
			every.append_array(xfs)
			_mmi(o, "flora_trees_%d_near" % ki, e.near_mesh, mat_near, e.near_box, xfs, centre, 0.0, NEAR + HALF_DIAG + REACH, true)
			_mmi(o, "flora_trees_%d_far" % ki, e.far_mesh, mat_far, e.far_box, xfs, centre, 0.0, DISTANT + HALF_DIAG + REACH, true)
			n_nodes += 2
		_mmi(o, "flora_trees_distant", all_mesh, mat_distant, all_box, every, centre, maxf(0.0, DISTANT - HALF_DIAG - REACH), 0.0, false)
		n_nodes += 1
	print("flora: trees per kind ", counts, "; ", per_tile.size(), " tiles, ", n_nodes, " tree MultiMeshes")
	print("flora: trees placed in %d ms" % (Time.get_ticks_msec() - t0))

	_build_grass(o)
	print("flora: built in %d ms" % (Time.get_ticks_msec() - t0))


# ---- grass --------------------------------------------------------------------------------------------------------

## flora.js tuftGeometry (rng(21)): seven curved, tapering blades: root, two bends, tip.
static func _tuft() -> Array:
	var r := PropKit.Rng.new(21)
	var root := lin(0x55803a)
	var mid := lin(0x76a546)
	var tip := lin(0xa8d064)
	var dry := lin(0xc2c478)
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	for bl in 7:
		var bx := (r.next() - 0.5) * 0.5
		var bz := (r.next() - 0.5) * 0.5
		var h := 0.2 + r.next() * 0.28
		var w := 0.022 + r.next() * 0.014
		var a := r.next() * 6.28
		var cx := cos(a) * w
		var cz := sin(a) * w
		var lx := (r.next() - 0.5) * h * 0.9
		var lz := (r.next() - 0.5) * h * 0.9
		var tip_col: Color = dry if r.next() < 0.18 else tip
		var at := func(u: float, width: float) -> Array:       # a point up the blade: it leans further the higher it goes
			var lean := u * u
			var x := bx + lx * lean
			var z := bz + lz * lean
			var y := h * u * (1.0 - 0.12 * lean)
			return [Vector3(x - cx * width, y, z - cz * width), Vector3(x + cx * width, y, z + cz * width)]
		var p0: Array = at.call(0.0, 1.0)
		var p1: Array = at.call(0.4, 0.82)
		var p2: Array = at.call(0.75, 0.5)
		var p3: Array = at.call(1.0, 0.0)
		var c1 := root.lerp(mid, 0.8)
		var c2 := mid.lerp(tip_col, 0.6)
		for e in [[p0[0], root], [p0[1], root], [p1[1], c1], [p0[0], root], [p1[1], c1], [p1[0], c1],
				[p1[0], c1], [p1[1], c1], [p2[1], c2], [p1[0], c1], [p2[1], c2], [p2[0], c2], [p2[0], c2], [p2[1], c2], [p3[0], tip_col]]:
			pos.append(e[0])
			col.append(e[1])
	return [pos, col]


## Which 3.2 m blocks of grass cells (8 x 8 cells of 0.4 m, block b holding cells 8b to 8b + 7) have any lawn in
## this tile, for scripts/world/streamer.gd, which draws only those blocks near the camera. Meta on the tile's grass
## node: lawn (one byte per block, row by row), lawn_b0 (first block, global), lawn_n (blocks across and down).
func _lawn_blocks(mmi: Node, t0x: float, t0z: float) -> void:
	var bs := GRASS_STEP * PATCH
	var b0 := Vector2i(ceili((t0x - (PATCH - 0.5) * GRASS_STEP) / bs), ceili((t0z - (PATCH - 0.5) * GRASS_STEP) / bs))
	var b1 := Vector2i(floori((t0x + TILE + 0.5 * GRASS_STEP) / bs), floori((t0z + TILE + 0.5 * GRASS_STEP) / bs))
	var n := b1 - b0 + Vector2i.ONE
	var S := MASK_N / (2.0 * MASK_HALF)
	var flags := PackedByteArray()
	flags.resize(n.x * n.y)
	var any := 0
	for j in n.y:
		var z0 := ((b0.y + j) * PATCH - 0.5) * GRASS_STEP
		var pz0 := clampi(floori((z0 + MASK_HALF) * S) - 1, 0, MASK_N - 1)
		var pz1 := clampi(floori((z0 + bs + MASK_HALF) * S) + 1, 0, MASK_N - 1)
		for i in n.x:
			var x0 := ((b0.x + i) * PATCH - 0.5) * GRASS_STEP
			var px0 := clampi(floori((x0 + MASK_HALF) * S) - 1, 0, MASK_N - 1)
			var px1 := clampi(floori((x0 + bs + MASK_HALF) * S) + 1, 0, MASK_N - 1)
			var lawn := 0
			for pz in range(pz0, pz1 + 1):
				for px in range(px0, px1 + 1):
					if _mask[pz * MASK_N + px] > 128:
						lawn = 1
						break
				if lawn:
					break
			flags[j * n.x + i] = lawn
			any += lawn
	mmi.set_meta("lawn", flags)
	mmi.set_meta("lawn_b0", b0)
	mmi.set_meta("lawn_n", n)


func _build_grass(o) -> void:
	var t0 := Time.get_ticks_msec()
	_build_mask(o.world)
	# One patch = 8 x 8 tufts, each vertex tagged with its cell in the patch (UV2); the shader puts the patch on the
	# 0.4 m grid around the camera.
	var tuft := _tuft()
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	var nrm := PackedVector3Array()
	var cell := PackedVector2Array()
	for cz in PATCH:
		for cx in PATCH:
			pos.append_array(tuft[0])
			col.append_array(tuft[1])
			for i in tuft[0].size():
				nrm.append(Vector3.UP)
				cell.append(Vector2(cx, cz))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_TEX_UV2] = cell
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_save(patch, "res://world/meshes/flora_grass_patch.res")
	var shader: Shader = load("res://shaders/flora_grass.gdshader")
	var side := ceili((2.0 * GRASS_R / GRASS_STEP + 2.0) / PATCH)     # patches per side of the grid round the camera
	var S := MASK_N / (2.0 * MASK_HALF)
	var n_tiles := 0
	var lawn_px := 0
	for kx in range(floori(-MASK_HALF / TILE), ceili(MASK_HALF / TILE)):
		for kz in range(floori(-MASK_HALF / TILE), ceili(MASK_HALF / TILE)):
			var x0 := clampi(floori((kx * TILE + MASK_HALF) * S), 0, MASK_N - 1)
			var x1 := clampi(floori(((kx + 1) * TILE + MASK_HALF) * S), 0, MASK_N - 1)
			var z0 := clampi(floori((kz * TILE + MASK_HALF) * S), 0, MASK_N - 1)
			var z1 := clampi(floori(((kz + 1) * TILE + MASK_HALF) * S), 0, MASK_N - 1)
			var w := x1 - x0 + 1
			var hgt := z1 - z0 + 1
			var data := PackedByteArray()
			data.resize(w * hgt)
			var any := 0
			for j in hgt:
				var row := _mask.slice((z0 + j) * MASK_N + x0, (z0 + j) * MASK_N + x0 + w)
				for i in w:
					if row[i] > 128:
						any += 1
				for i in w:
					data[j * w + i] = row[i]
			if any == 0:
				continue
			lawn_px += any
			var img := Image.create_from_data(w, hgt, false, Image.FORMAT_R8, data)
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("mask", ImageTexture.create_from_image(img))
			m.set_shader_parameter("mask_origin", Vector2i(x0, z0))
			m.set_shader_parameter("mask_size", Vector2i(w, hgt))
			m.set_shader_parameter("tile_min", Vector2(kx * TILE, kz * TILE))
			m.set_shader_parameter("tile_max", Vector2((kx + 1) * TILE, (kz + 1) * TILE))
			m.set_shader_parameter("grid", side)
			var centre := Vector3((kx + 0.5) * TILE, 0, (kz + 0.5) * TILE)
			var xfs := []
			for i in side * side:
				xfs.append(Transform3D())
			var mmi := _mmi(o, "flora_grass", patch, m, AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 0.6, 0.8)), xfs, centre, 0.0,
				HALF_DIAG + GRASS_R + 4.0, false)
			mmi.custom_aabb = AABB(Vector3(-TILE / 2.0, -0.5, -TILE / 2.0), Vector3(TILE, 1.5, TILE))
			_lawn_blocks(mmi, kx * TILE, kz * TILE)
			n_tiles += 1
	print("flora: grass in %d tiles, %d instances of %d tufts each, %d lawn px; %d ms" % [n_tiles, side * side, PATCH * PATCH,
		lawn_px, Time.get_ticks_msec() - t0])
