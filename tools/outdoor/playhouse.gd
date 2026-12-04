extends RefCounted
## Playhouse Square, the static part of the three.js game's src/playhouse.js (createPlayhouse): the GE Chandelier
## over Euclid Avenue and East 14th Street, the gateway arches, the theatres' LED marquees, the rooftop
## "PLAYHOUSE SQUARE" sign, and the East 14th streetscape. The evening crowd and showtime cars are gameplay for a
## later step and are left out.
##
## What each piece is based on is written up in research/playhouse-square.md (the old code's comments, kept here):
## - From sources and photos: the chandelier (20 ft tall, 17 ft across, 4,200 crystals, four tiers narrowing
##   downward, gold bands, hung from three gold arms that rise from the corners: Guinness 2014, playhousesquare.org,
##   Sculpture Center; Commons photos 1-3), the sign (two lines of white bulb letters on a lit steel lattice above the
##   low buildings by East 13th, facing the plaza, 44 ft high, 9 ft letters: playhousesquare.org; Commons photo 4),
##   bronze-and-gold blade-and-canopy marquees with LED screens (Cleveland Scene, BroadwayWorld; no photo seen),
##   gold/copper gateway arches (AP 2013, Newstalk Cleveland; no photo seen). East 14th at Prospect is confirmed;
##   Euclid at East 13th and East 17th were planned (Fox 8), one seen far off in Commons photo 2.
## - Guessed: which three corners the arms stand on, every dimension not listed above, the arches' exact shape (a
##   double curve with web bars), the paving pattern and material (brick pavers with light strips come from the
##   brief, not a source), what the marquee screens show (generic graphics only: no show titles, no artwork), the
##   marquee sizes (all four theatres use one design), planters and benches.
## Differences from the old game: the sign and blade lettering are drawn as grids of bulbs (5 x 7 dot letters) instead
## of a canvas font broken into bulbs; the LED faces show the gradient and chasing lights but not the old generic words;
## the crystal count is 4,200 on every device (the old game used 1,500 on phones; tiles are baked once).
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const Places := preload("res://tools/outdoor/places.gd")

const GOLD := 0xc2a05f
const BRONZE := 0x5a4630
const COPPER := 0xb9794a
const FT := 0.3048
const REACH := 760.0                 # src/streets.js: metres from the campus centre that get street detail
const SNOW := 0.7                    # solid parts keep 0.3 of the snow (UV.y = 1 - keep)

const GLYPHS := {                    # 5 x 7 dot letters, top row first
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
}

var _seed := 1414
var _tk := {}                        # name -> {Vector2i: [origin, PropKit]}: meshes with this module's own shaders
var _bulbs := {"sign": [], "blade": []}
var stats := {}


func _rnd() -> float:
	_seed = (_seed * 1664525 + 1013904223) & 0xffffffff
	return _seed / 4294967296.0


func _k(name: String, p: Vector3) -> PropKit:
	if not _tk.has(name):
		_tk[name] = {}
	var key := Vector2i(floori(p.x / 200.0), floori(p.z / 200.0))
	if not _tk[name].has(key):
		_tk[name][key] = [Vector3(key.x * 200.0 + 100.0, 0.0, key.y * 200.0 + 100.0), PropKit.new()]
	return _tk[name][key][1]


static func _mat(name: String) -> ShaderMaterial:
	var path := "res://world/materials/%s.tres" % name
	if ResourceLoader.exists(path):
		return load(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


static func yaw_of(dx: float, dz: float) -> float:   # a box's local +z turned to point along (dx, dz)
	return atan2(dx, dz)


## A box w (along its own x) by h by d centred at (x, y, z), turned by yaw and tipped by roll about its depth.
func box(x: float, y: float, z: float, w: float, h: float, d: float, hex, yaw := 0.0, lit := 0.0, roll := 0.0, at = null) -> void:
	var p := Vector3(x, y, z)
	_k("playhouse_solid", at if at != null else p).add_box(p, Vector3(w, h, d) * 0.5, hex,
		Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll), lit, SNOW)


## A beam between two points, w wide and t thick (three.js setFromUnitVectors from +z: the shortest turn).
func beam(a: Vector3, b: Vector3, w: float, t: float, hex, lit := 0.0, at = null) -> void:
	var d := b - a
	var len := d.length()
	if len < 1e-5:
		return
	var q := Quaternion(Vector3.BACK, d / len)
	var mid := (a + b) * 0.5
	_k("playhouse_solid", at if at != null else mid).add_box(mid, Vector3(w, t, len) * 0.5, hex, Basis(q), lit, SNOW)


## Roads and junctions as src/streets.js kept them: k == "road", some point within REACH of the origin; junctions
## with at least two such arms, within REACH.
func _junctions(o) -> Array:
	var roads := {}
	for idx in o.world.roads.size():
		var r: Dictionary = o.world.roads[idx]
		if r.k != "road":
			continue
		var p := PackedVector2Array()
		var near := false
		for i in range(0, r.p.size() - 1, 2):
			var q := Vector2(r.p[i] / 10.0, r.p[i + 1] / 10.0)
			p.append(q)
			if q.length() < REACH:
				near = true
		if near:
			roads[idx] = {"p": p, "w": float(r.w), "name": r.get("n", "")}
	var out := []
	for j in o.streets.get("junctions", []):
		var arms := []
		for a in j.r:
			if roads.has(int(a[0])):
				arms.append(roads[int(a[0])])
		if arms.size() < 2 or Vector2(j.x, j.z).length() > REACH:
			continue
		out.append({"x": float(j.x), "z": float(j.z), "arms": arms})
	return out


## The mean position of every junction that has an arm matching each word (src/playhouse.js junction()), or null.
static func _junction(J: Array, words: Array):
	var s := Vector2.ZERO
	var n := 0
	for j in J:
		var ok := true
		for wd in words:
			var hit := false
			for a in j.arms:
				if a.name.findn(wd) >= 0:
					hit = true
					break
			if not hit:
				ok = false
				break
		if ok:
			s += Vector2(j.x, j.z)
			n += 1
	return s / n if n > 0 else null


func build(o) -> void:
	var J := _junctions(o)
	var C14 = _junction(J, ["euclid", "14th"])
	var C13 = _junction(J, ["euclid", "13th"])
	var C17 = _junction(J, ["euclid", "17th"])
	var P14 = _junction(J, ["prospect", "14th"])
	if C14 == null:
		push_warning("playhouse: no Euclid / East 14th junction")
		return
	# Euclid's direction through the district (east), and the direction across it (south).
	var e := Vector2(0.99, -0.14)
	if C17 != null and C13 != null:
		e = (C17 - C13) / (C17 - C13).length()
	var s := Vector2(-e.y, e.x)
	var free := func(x: float, z: float) -> bool: return o.building_at(x, z).is_empty()
	var cx: float = C14.x
	var cz: float = C14.y
	var C := Vector3(cx, 0, cz)

	# --- the GE Chandelier: 20 ft tall and 17 ft across, its top about 44 ft up; three gold arms meet above it ---
	var TOP := 44 * FT
	var TALL := 20 * FT
	var RAD := 17 * FT / 2
	var hub := Vector3(cx, TOP + 1.3, cz)
	for ab in [[-1, -1], [1, -1], [1, 1]]:                       # three of the four corners (which three is a guess)
		var r := 18.0
		var corner := func(rr: float) -> Vector2: return C14 + e * ab[0] * rr * 0.92 + s * ab[1] * rr
		while r > 10 and not free.call(corner.call(r).x, corner.call(r).y):   # on the sidewalk, clear of the corner building
			r -= 0.5
		var l: Vector2 = corner.call(r)
		var yaw := yaw_of(cx - l.x, cz - l.y)
		box(l.x, 4.2, l.y, 0.75, 8.4, 0.55, GOLD, yaw, 0.35, 0.0, C)   # a tall gold leg on a bronze foot
		box(l.x, 0.25, l.y, 1.2, 0.5, 1.0, BRONZE, yaw, 0.0, 0.0, C)
		var a := Vector3(l.x, 8.4, l.y)                          # then a flat ribbon of an arm, arching over to the hub
		var ctrl := Vector3(l.x + (cx - l.x) * 0.45, TOP + 6.5, l.y + (cz - l.y) * 0.45)
		var prev := a
		for i in range(1, 15):
			var t := i / 14.0
			var u := 1.0 - t
			var p := a * u * u + ctrl * 2 * u * t + hub * t * t
			beam(prev, p, 0.95 - 0.35 * t, 0.2, GOLD, 0.35, C)
			prev = p
	box(cx, TOP + 0.75, cz, 0.16, 1.5, 0.16, BRONZE, 0.0, 0.0, 0.0, C)   # the stem it hangs from
	var TIERS := [[RAD, TOP - 0.2], [RAD * 0.7, TOP - 2.0], [RAD * 0.44, TOP - 3.5], [RAD * 0.22, TOP - 4.7]]
	for tr in TIERS:                                              # four tiers, each a gold band
		for i in 28:
			var a0 := i / 28.0 * TAU
			var a1 := (i + 1) / 28.0 * TAU
			beam(Vector3(cx + cos(a0) * tr[0], tr[1], cz + sin(a0) * tr[0]), Vector3(cx + cos(a1) * tr[0], tr[1], cz + sin(a1) * tr[0]), 0.1, 0.34, GOLD, 0.8, C)
	var crystals := []                                            # [x, y, z, size]
	var NC := 4200
	var share := [0.34, 0.27, 0.19, 0.12]
	for k in 4:
		var r: float = TIERS[k][0]
		var y: float = TIERS[k][1]
		var r2: float = TIERS[k + 1][0] if k < 3 else 0.12
		var y2: float = TIERS[k + 1][1] if k < 3 else TOP - TALL + 0.5
		var n := floori(NC * share[k])
		var strands := maxi(12, roundi(r * 13))
		var per := maxi(3, floori(n * 0.72 / strands))
		for st in strands:                                        # strings swagged from this band to the next one down
			var a := st / float(strands) * TAU
			for j in per:
				var t := (j + 0.5) / per
				var rr := r + (r2 - r) * t
				crystals.append([cx + cos(a) * rr, y + (y2 - y) * t - sin(t * PI) * 0.35, cz + sin(a) * rr, 0.085])
		var fringe := n - strands * per                           # and a fringe of drops hanging from the band
		for j in fringe:
			var a := j / float(fringe) * TAU
			crystals.append([cx + cos(a) * r, y - 0.25 - (j % 3) * 0.16, cz + sin(a) * r, 0.075])
	while crystals.size() < NC:                                   # the ball at the bottom
		var a := _rnd() * TAU
		var b := acos(2 * _rnd() - 1)
		crystals.append([cx + sin(b) * cos(a) * 0.42, TOP - TALL + 0.5 + cos(b) * 0.42, cz + sin(b) * sin(a) * 0.42, 0.07])
	var ok := PropKit.new()                                       # a unit octahedron, flat faces
	for sx in [1.0, -1.0]:
		for sy in [1.0, -1.0]:
			for sz in [1.0, -1.0]:
				ok.add_tri(Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz), 0xf2f6fa, 0, 1, Vector3(sx, sy, sz).normalized())
	var cmesh := ok.mesh(_mat("playhouse_crystal"))
	o.shadows("playhouse_crystals", false)
	for cr in crystals:
		o.instance("playhouse_crystals", cmesh, Transform3D(Basis.from_scale(Vector3(cr[3], cr[3] * 1.7, cr[3])), Vector3(cr[0], cr[1], cr[2])))
	var halo := QuadMesh.new()                                    # a soft halo round it at night
	halo.size = Vector2(17, 17)
	halo.material = _mat("playhouse_halo")
	o.shadows("playhouse_halo", false)
	o.instance("playhouse_halo", halo, Transform3D(Basis(), Vector3(cx, TOP - TALL * 0.45, cz)))

	# --- gateway arches: gold/copper spans over the streets into the district -----------------------------------
	var arches := []
	var arch := func(x: float, z: float, ax2: float, az2: float, span: float) -> void:   # (ax2, az2): across the street
		var at := Vector3(x, 0, z)
		var yaw := yaw_of(ax2, az2) + PI / 2
		var a := Vector2(x - ax2 * span / 2, z - az2 * span / 2)
		var b := Vector2(x + ax2 * span / 2, z + az2 * span / 2)
		for q in [a, b]:
			box(q.x, 3.1, q.y, 0.5, 6.2, 0.5, COPPER, yaw, 0.3, 0.0, at)
			box(q.x, 0.3, q.y, 0.9, 0.6, 0.9, BRONZE, yaw, 0.0, 0.0, at)
			box(q.x, 6.4, q.y, 0.8, 0.25, 0.8, GOLD, yaw, 0.5, 0.0, at)
		var p0 = null
		var q0 = null
		for i in 17:
			var t := i / 16.0
			var px := a.x + (b.x - a.x) * t
			var pz := a.y + (b.y - a.y) * t
			var rise := sin(t * PI)
			var p := Vector3(px, 6.2 + rise * 2.6, pz)
			var q := Vector3(px, 5.4 + rise * 1.5, pz)
			if p0 != null:
				beam(p0, p, 0.5, 0.45, COPPER, 0.45, at)
				beam(q0, q, 0.3, 0.3, GOLD, 0.45, at)
			if i % 2 == 0 and i > 0 and i < 16:
				beam(q, p, 0.1, 0.1, GOLD, 0.45, at)                  # the ornamental web between the two curves
			p0 = p
			q0 = q
		arches.append(Vector2i(roundi(x), roundi(z)))
	if C17 != null:
		arch.call(C17.x - e.x * 17, C17.y - e.y * 17, s.x, s.y, 36.0)   # Euclid, coming in from East 17th (planned)
	if C13 != null:
		arch.call(C13.x + e.x * 17, C13.y + e.y * 17, s.x, s.y, 36.0)   # Euclid, coming in from East 13th (planned)
	if P14 != null:                                                     # East 14th at Prospect (installed)
		var d: Vector2 = P14 - C14
		var l := d.length() if d.length() > 0 else 1.0
		arch.call(P14.x - d.x / l * 16, P14.y - d.y / l * 16, -d.y / l, d.x / l, 19.0)

	# --- the theatres' marquees: bronze and gold, a canopy over the doors and a vertical blade, with LED faces -----
	var theatres := []
	for T in Places.new().layout(o):
		if T.k == "theatre" and T.has("door"):
			theatres.append(T)
	for ti in theatres.size():
		var T: Dictionary = theatres[ti]
		var door: Vector2 = T.door
		var nx: float = (T.x - door.x) / 0.8
		var nz: float = (T.z - door.y) / 0.8
		var tx := -nz
		var tz := nx
		var wx := door.x - nx * 1.2
		var wz := door.y - nz * 1.2
		var here := Vector3(wx, 0, wz)
		var yaw := yaw_of(nx, nz)
		var W := 6.6
		var D := 3.4
		var y0 := 4.35
		var y1 := 5.45
		var at := func(a: float, off: float, y: float) -> Vector3: return Vector3(wx + tx * a + nx * off, y, wz + tz * a + nz * off)
		box(wx + nx * D / 2, (y0 + y1) / 2, wz + nz * D / 2, W, y1 - y0, D, BRONZE, yaw, 0.0, 0.0, here)   # the canopy
		box(wx + nx * D / 2, y1 + 0.08, wz + nz * D / 2, W + 0.2, 0.16, D + 0.2, GOLD, yaw, 0.7, 0.0, here)
		box(wx + nx * D / 2, y0 - 0.06, wz + nz * D / 2, W + 0.2, 0.12, D + 0.2, GOLD, yaw, 0.7, 0.0, here)
		for i in 9:                                                    # bulbs under the canopy
			var a := -W / 2 + 0.5 + i * (W - 1) / 8
			for off in [0.7, 1.7, 2.7]:
				var p: Vector3 = at.call(a, off, y0 - 0.14)
				box(p.x, p.y, p.z, 0.12, 0.06, 0.12, 0xfff0c8, yaw, 2.2, 0.0, here)
		var ph := ti * 0.23                                            # each marquee starts its loop at a different point
		var sk := _k("playhouse_led", here)
		_quad(sk, at.call(-W / 2 + 0.15, D + 0.02, y0 + 0.1), at.call(W / 2 - 0.15, D + 0.02, y0 + 0.1), at.call(W / 2 - 0.15, D + 0.02, y1 - 0.1), at.call(-W / 2 + 0.15, D + 0.02, y1 - 0.1), ph + 0.5, ph)
		_quad(sk, at.call(-W / 2 - 0.02, D - 0.15, y0 + 0.1), at.call(-W / 2 - 0.02, 0.3, y0 + 0.1), at.call(-W / 2 - 0.02, 0.3, y1 - 0.1), at.call(-W / 2 - 0.02, D - 0.15, y1 - 0.1), ph + 0.5, ph + 0.75)
		_quad(sk, at.call(W / 2 + 0.02, 0.3, y0 + 0.1), at.call(W / 2 + 0.02, D - 0.15, y0 + 0.1), at.call(W / 2 + 0.02, D - 0.15, y1 - 0.1), at.call(W / 2 + 0.02, 0.3, y1 - 0.1), ph + 0.75, ph + 1.0)
		# The blade: a tall fin standing out from the wall above the canopy, the theatre's short name down both faces.
		var bh := 8.5
		var by := y1 + 2.2 + bh / 2
		var bo := 1.25
		box(wx + nx * bo, by, wz + nz * bo, 0.5, bh, 2.1, BRONZE, yaw, 0.0, 0.0, here)
		box(wx + nx * bo, by + bh / 2 + 0.2, wz + nz * bo, 0.7, 0.4, 2.4, GOLD, yaw, 0.7, 0.0, here)
		box(wx + nx * bo, by - bh / 2 - 0.15, wz + nz * bo, 0.7, 0.3, 2.4, GOLD, yaw, 0.7, 0.0, here)
		var re := RegEx.create_from_string("KeyBank |Mimi |Connor | Theatre")
		var name: String = re.sub(T.n, "", true).to_upper()
		var n := name.length()
		var step := minf(58.0, 500.0 / n)
		var base := by - bh / 2 + 0.3
		var lh := bh - 0.6
		for side in [1.0, -1.0]:                                       # left to right as read from that side
			var a: Vector3 = at.call(side * 0.27, bo - side * 0.85, base)
			var b: Vector3 = at.call(side * 0.27, bo + side * 0.85, base)
			var right := (b - a).normalized()
			var face: Vector3 = Vector3(tx, 0, tz) * side
			for j in n:                                                # letters stacked down the blade (canvas rows)
				var yc := 256.0 - (n - 1) * step / 2 + j * step
				var centre := (a + b) * 0.5 + Vector3.UP * lh * (1.0 - yc / 512.0)
				_letter(_bulbs.blade, name[j], centre, right, face, 0.15, 0.092, 0.07)

	# --- the retro sign: two lines of bulb letters on a lit steel lattice, on the low roofs by East 13th -----------
	var bs: Array = Places.new().buildings(o)
	var cowell = null
	for b in bs:
		if b.name.findn("cowell") >= 0:
			cowell = b
			break
	var has_sign := false
	if cowell != null:
		var mate = null
		var md := INF
		for b in bs:
			if b == cowell or absf(b.h - cowell.h) >= 3:
				continue
			var dd := Vector2(b.cx - cowell.cx, b.cz - cowell.cz).length()
			if dd < 45 and dd < md:
				md = dd
				mate = b
		var mx: float = (cowell.cx + mate.cx) / 2 if mate != null else cowell.cx
		var mz: float = (cowell.cz + mate.cz) / 2 if mate != null else cowell.cz
		var off := 0                                                   # forward to the roof's Euclid edge, then back a little
		while off < 60 and not free.call(mx + s.x * (off + 1), mz + s.y * (off + 1)):
			off += 1
		var bx := mx + s.x * (off - 5)
		var bz := mz + s.y * (off - 5)
		var base: float = cowell.h
		var Hs := 44 * FT
		var Ws := 27.0
		var cols := 9
		var rows := 5
		var deep := 2.4
		var here := Vector3(bx, 0, bz)
		var P := func(a: float, y: float, d: float) -> Vector3: return Vector3(bx + e.x * a + s.x * d, base + y, bz + e.y * a + s.y * d)
		const GREY := 0x8a8f96
		for i in cols + 1:
			for d in [0.0, -deep]:
				beam(P.call(-Ws / 2 + i * Ws / cols, 0, d), P.call(-Ws / 2 + i * Ws / cols, Hs, d), 0.12, 0.12, GREY, 1.0, here)
		for j in rows + 1:
			for d in [0.0, -deep]:
				beam(P.call(-Ws / 2, j * Hs / rows, d), P.call(Ws / 2, j * Hs / rows, d), 0.12, 0.12, GREY, 1.0, here)
		for i in cols:
			for j in rows:
				beam(P.call(-Ws / 2 + i * Ws / cols, j * Hs / rows, 0), P.call(-Ws / 2 + (i + 1) * Ws / cols, (j + 1) * Hs / rows, 0), 0.07, 0.07, GREY, 1.0, here)
		for i in range(0, cols + 1, 3):
			for j in rows + 1:
				beam(P.call(-Ws / 2 + i * Ws / cols, j * Hs / rows, 0), P.call(-Ws / 2 + i * Ws / cols, j * Hs / rows, -deep), 0.07, 0.07, GREY, 1.0, here)
		# Two lines, each climbing 1.3 m to the right, as on the real sign: 9 ft letters (playhousesquare.org).
		var lh := 9 * FT
		var dot := lh / 6
		var right := Vector3(e.x, 0, e.y)
		var face := Vector3(s.x, 0, s.y)
		for line in [["PLAYHOUSE", Hs * 0.52], ["SQUARE", Hs * 0.2]]:
			var text: String = line[0]
			var width := (text.length() * 6 - 2) * dot
			for i in text.length():
				var a := -width / 2 + (i * 6 + 2) * dot                # the letter's middle column
				var rise := 1.3 * (a + Ws * 0.46) / (Ws * 0.92)
				_letter(_bulbs.sign, text[i], P.call(a, line[1] + rise + lh / 2, 0.25), right, face, dot, dot, 0.2, 1.3 / (Ws * 0.92))
		has_sign = true

	# --- East 14th Street, Euclid to Prospect: brick pavers, light strips in the pavement, planters, benches -------
	var n_pavers := 0
	if P14 != null:
		var BR := [0xa35a43, 0x96503b, 0xb0654b, 0x8c4a37]
		var seen := {}
		var lo: float = minf(cz, P14.y) + 16
		var hi: float = maxf(cz, P14.y) - 12
		var run := 0
		o.shadows("playhouse_pavers", false)
		for j in J:
			for R in j.arms:
				if R.name.findn("14th") < 0 or seen.has(R):
					continue
				seen[R] = true
				var pts: PackedVector2Array = R.p
				for k in pts.size() - 1:
					var A := pts[k]
					var B := pts[k + 1]
					var l := A.distance_to(B)
					if l == 0.0:
						l = 1.0
					var uu := (B - A) / l
					var vv := Vector2(-uu.y, uu.x)
					var at := func(d: float, t: float, y: float) -> Vector3:
						var q := A + uu * d + vv * t
						return Vector3(q.x, y, q.y)
					var d := 0.0
					while d < l:
						var e2 := minf(l, d + 2.2)
						var mid: Vector3 = at.call((d + e2) / 2, 0, 0)
						if not (mid.z < lo or mid.z > hi or absf(mid.x - (cx + (P14.x - cx) * (mid.z - cz) / (P14.y - cz))) > 14):
							for side in [-1.0, 1.0]:
								var t0: float = side * (R.w / 2 + 0.5)
								var t1: float = side * (R.w / 2 + 4.7)
								var c: Vector3 = at.call((d + e2) / 2, (t0 + t1) / 2, 0)
								if not free.call(c.x, c.z):
									continue
								var pk: PropKit = o.geo(c, "playhouse_pavers")
								for q in 2:
									var ta := t0 + (t1 - t0) * q / 2
									var tb := t0 + (t1 - t0) * (q + 1) / 2
									pk.add_quad(at.call(d, ta, 0.07), at.call(e2, ta, 0.07), at.call(e2, tb, 0.07), at.call(d, tb, 0.07),
										BR[(run + q + (1 if side > 0 else 0)) % 4], 0.0, 0.4, Vector3.UP)
									n_pavers += 1
								_strip(at.call(d, side * (R.w / 2 + 0.75), 0.085), at.call(e2, side * (R.w / 2 + 0.75), 0.085))
								if run % 9 == 4:                                # a planter with a shrub, and a bench facing the street
									var p: Vector3 = at.call(d + 1.1, side * (R.w / 2 + 3.8), 0)
									var yaw := yaw_of(uu.x, uu.y)
									if free.call(p.x, p.z):
										box(p.x, 0.35, p.z, 1.6, 0.7, 1.6, 0x77736c, yaw)
										box(p.x, 1.05, p.z, 1.2, 0.9, 1.2, 0x3f7a45, yaw)
										box(p.x, 1.7, p.z, 0.8, 0.6, 0.8, 0x4a8a50, yaw)
									var bb: Vector3 = at.call(d + 5.5, side * (R.w / 2 + 4.0), 0)
									if free.call(bb.x, bb.z):
										box(bb.x, 0.45, bb.z, 1.7, 0.08, 0.45, 0x8a6a45, yaw + PI / 2)
										box(bb.x, 0.22, bb.z, 1.5, 0.44, 0.08, 0x2b2f33, yaw + PI / 2)
						d += 2.2
						run += 1

	# --- bulbs: one small box mesh per colour, instanced -----------------------------------------------------------
	for kind in _bulbs:
		var bk := PropKit.new()
		bk.add_box(Vector3.ZERO, Vector3(0.5, 0.5, 0.5), 0xfffbe8 if kind == "sign" else 0xfff3d0)
		var bm := bk.mesh(_mat("playhouse_bulb"))
		var name: String = "playhouse_bulbs_" + kind
		o.shadows(name, false)
		for xf in _bulbs[kind]:
			o.instance(name, bm, xf)

	# --- flush this module's own-shader meshes, one per kind per tile ------------------------------------------------
	var tris := {}
	for name in _tk:
		var shader: String = {"playhouse_solid": "playhouse_solid", "playhouse_led": "playhouse_led", "playhouse_strip": "playhouse_strip"}[name]
		for key in _tk[name]:
			var origin: Vector3 = _tk[name][key][0]
			var k: PropKit = _tk[name][key][1]
			for i in k.v.size():
				k.v[i] -= origin
			tris[name] = tris.get(name, 0) + k.v.size() / 3
			var nm := "%s_%d_%d" % [name, key.x, key.y]
			if name != "playhouse_solid":
				o.shadows(nm, false)
			o.instance(nm, k.mesh(_mat(shader)), Transform3D(Basis(), origin))
	stats = {"centre": C14, "crystals": crystals.size(), "crystal_tris": crystals.size() * 8, "arches": arches,
		"theatres": theatres.map(func(t): return t.n), "sign": has_sign, "sign_bulbs": _bulbs.sign.size(),
		"blade_bulbs": _bulbs.blade.size(), "paver_quads": n_pavers, "tris": tris}
	print("playhouse: ", stats)


## An LED face quad a-b-c-d with the old canvas u range (u0 at a and d, u1 at b and c), v 0 at the bottom.
func _quad(k: PropKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: float, u1: float) -> void:
	var n := (b - a).cross(c - a).normalized()
	var w := Color(1, 1, 1)
	for vt in [[a, Vector2(u0, 0)], [b, Vector2(u1, 0)], [c, Vector2(u1, 1)], [a, Vector2(u0, 0)], [c, Vector2(u1, 1)], [d, Vector2(u0, 1)]]:
		k.v.append(vt[0]); k.n.append(n); k.c.append(w); k.uv.append(vt[1])


## A light strip in the pavement, 0.12 m wide.
func _strip(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	if l < 1e-4:
		return
	var side := Vector3(-d.z, 0, d.x) / l * 0.06
	_k("playhouse_strip", a).add_quad(a - side, b - side, b + side, a + side, 0xffffff, 0.0, 1.0, Vector3.UP)


## One 5 x 7 bulb letter centred at `centre`, columns along `right` (cs apart), rows down (rs apart), bulbs facing
## `face`; `slope` lifts each column by that much per metre to the right (the sign's climbing lines).
func _letter(out: Array, ch: String, centre: Vector3, right: Vector3, face: Vector3, cs: float, rs: float, size: float, slope := 0.0) -> void:
	if not GLYPHS.has(ch):
		return
	var g: Array = GLYPHS[ch]
	var basis := Basis(Vector3.UP.cross(face).normalized(), Vector3.UP, face.normalized()).scaled(Vector3(size, size, size))
	for r in 7:
		for c in 5:
			if g[r][c] != "1":
				continue
			var dx := (c - 2) * cs
			out.append(Transform3D(basis, centre + right * dx + Vector3.UP * ((3 - r) * rs + dx * slope)))
