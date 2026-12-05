extends RefCounted
## The shared interior furnishing kit: doors, windows, wall finishes, floors, ceilings, notice boards, clocks, bins,
## water fountains, signs, benches, tables, chairs, shelves. Bake tools (extends SceneTree) use it to dress rooms;
## nothing here runs in the game except the baked result (and scripts/world/kit_clock.gd for live clocks).
## Full API and examples: tools/interiors/README.md. The look it follows: research/interior-style-2026-12-03.md
## (each constant below says whether it is from a photo, P*, or house style).
##
##   const Kit := preload("res://tools/interiors/kit.gd")
##   var K := Kit.new()                                     # its own PropKit (K.k), glass kit (K.g), faces, labels
##   K.wall(a, b, y, y + 3.0, Kit.WALL_PAINT, [Kit.opening(4.0, 0.91, y, 2.13)])
##   K.door(Kit.on_wall(a, b, 4.0, y, 1), {"number": "BH 405"})
##   K.flooring(poly, y, "carpet", Kit.CARPET_CHARCOAL)
##   K.place("chair_class", Transform3D(Basis(Vector3.UP, PI), Vector3(x, y, z)))
##   K.attach(root)                                         # meshes, MultiMeshes, labels, clocks, collision (layer 4)
##
## Frames. Things on a wall take a Transform3D `at` from on_wall(): origin on the wall line at floor height, local +x
## along the wall (to your right as you face the wall), +y up, +z out of the wall into the room the thing faces.
## Free-standing props (place()) are built with their front towards local +z, origin on the floor at their centre
## (a chair: the sitter faces +z; shelves: back at z = 0, the shelves open towards +z).
const PropKit := preload("res://tools/outdoor/prop_kit.gd")
const RecKit := preload("res://tools/interiors/rec_kit.gd")
const INSTANCES := preload("res://scripts/world/instances.gd")
const CLOCK := preload("res://scripts/world/kit_clock.gd")
const LAYER := 4                 # interior collision layer (scripts/world/interiors.gd)

# --- the house style (research/interior-style-2026-12-03.md; P* = photo there, H = house style, approximate) ----
const WALL_PAINT := 0xe6e1d3     # P2/P8 cream painted wall (eyeballed under warm light)
const WALL_WHITE := 0xe1e1de     # P7 renovated classroom wall (sampled)
const WALL_BLOCK := 0xddd8c6     # P8 painted concrete block (sampled #999782 in shade, lifted to lit)
const ACCENT_OLIVE := 0x8a8a2a   # P7 classroom accent wall
const ACCENT_CHERRY := 0x9a5530  # P3/P6 cherry wood wall panels
const BASE_RUBBER := 0x3a3836    # H rubber cove base
const RAIL := 0x9a948a           # H chair rail
const DOOR_WOOD := 0x7a4a2c      # P2 wood doors (medium oak/cherry)
const DOOR_FRAME := 0x55524c     # H painted hollow-metal frame
const WINDOW_FRAME := 0x3a3632   # P8 dark window frames
const MULLION_LIGHT := 0xd0d2d8  # P1/S2 light mullions (Innerlink bridge, Student Center)
const GLASS := 0x9fb4c0          # H glass tint
const CEILING := 0xf0efea        # P7 white lay-in ceiling
const CARPET_CHARCOAL := 0x4a4b4a  # P7 charcoal/grey carpet tile (sampled #2c2d2c..#575756)
const CARPET_BROWN := 0x554d4a   # P8 dark brown carpet, pre-renovation rooms
const CARPET_LOBBY := 0x8a8270   # P2 grey-beige patterned lobby carpet
const CARPET_SC := 0x5a554c      # S3 Student Center lounge carpet (eyeballed)
const TERRAZZO := 0xc9c2b4       # H corridor terrazzo
const VCT := 0xd9d4c8            # H vinyl tile
const CONCRETE := 0xb8b2a6       # E1/E2 polished concrete (Washkewicz engineering)
const WOOD_FLOOR := 0xc08a52     # S1/S4 Student Center atrium floor (warm wood tone, eyeballed)
const RUBBER_FLOOR := 0x2e3136   # P1 Innerlink bridge stud rubber
const SIGN_GREEN := 0x00674b     # R9 University Green PMS 342 (hex is a conversion, approximate)
const SIGN_TEXT := Color(1, 1, 1)
const CORK := 0xb08a5a           # H cork
const METAL := 0xa8aaac          # H brushed aluminium / stainless
const TABLE_WHITE := 0xcbcaca    # P7 team tables (sampled)
const SEAT_MAROON := 0x6a1e2a    # P7 classroom chair seats
const CHAIR_GREY := 0x8a8c8e     # P7 chair backs and frames
const TABLET_BEIGE := 0xcfc79a   # P8 tablet-arm chairs
const LOUNGE_GREEN := 0xa8b84a   # S1/S3 Student Center lime lounge seats (eyeballed)
const LOUNGE_BROWN := 0x5a3a30   # S3 brown lounge chairs
const WOOD_LIGHT := 0xc9a978     # E1 light wood tables (engineering)

# Floor / ceiling / wall finishes: shaders/interior_kit.gdshader pattern ids (UV.y = id + contrast).
const FINISH := {"plain": 1.0, "carpet": 2.35, "vct": 3.12, "terrazzo": 4.25, "lay_in_led": 5.12, "lay_in": 6.12,
	"rubber": 7.25, "wood": 8.22, "block": 9.18, "cork": 10.3, "troffer": 11.12, "wood_panel": 12.25}

var k: PropKit                    # opaque geometry (material(): shaders/interior_kit.gdshader)
var g: PropKit                    # glass (glass_material(): shaders/interior_glass.gdshader)
var faces := PackedVector3Array() # collision triangles (world), for a ConcavePolygonShape3D on layer 4
## Stairs (owner, 4 Dec 2026): the player walks a smooth invisible ramp under every drawn flight (layer RAMP_LAYER,
## in the player's mask), never the step edges; the drawn treads get their own collision on TREAD_LAYER, which the
## player does not collide with: the animation's foot rays (mask 1|4|16|128) land the feet on them.
const RAMP_LAYER := 64
const TREAD_LAYER := 128
var ramp_faces := PackedVector3Array()   # stair ramps (world triangles): attach() makes the "StairRamps" body
var tread_faces := PackedVector3Array()  # drawn treads' boxes while `tread` is set: the "StairTreads" body
var tread := false                # set while drawing a flight's steps: box() also adds them to tread_faces
var labels: Array = []            # Label3D nodes made (room numbers, signs): attach() parents them
var nodes: Array = []             # other nodes made (live clocks): attach() parents them
var multi := {}                   # place(): name -> [ArrayMesh, [Transform3D]]
## What was built, for the furniture check (tools/test/furniture_check.gd): attach() stores it as the meta "kit_rec"
## on its root; tools/bake_collision.gd moves it to world/furniture/<chunk>.json and strips it from the chunk.
## items [kind "b"|"p", tag, Transform3D, lo, hi]; walls [a, b, y0, y1, openings]; floors/ceils [poly, y].
var rec_items: Array = []
var rec_walls: Array = []
var rec_floors: Array = []
var rec_ceils: Array = []
static var recording := true
var note := ""                    # appended to what is recorded while set, e.g. " [vault]": the check allows by it
const WRAPPERS := ["B", "BL", "bx", "box", "_box", "R", "BX"]

static var _mat: ShaderMaterial
static var _glass_mat: ShaderMaterial
static var _meshes := {}


## kit: an existing PropKit to append opaque geometry to (else a new one). Mesh it with Kit.material().
func _init(kit: PropKit = null) -> void:
	k = kit if kit else RecKit.new()
	g = PropKit.new()
	if k.get("on_round") != null:
		k.on_round = func(kind: String, xf: Transform3D, lo: Vector3, hi: Vector3) -> void:
			if recording:
				rec_items.append([kind, _src() + note, xf, lo, hi])


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = _shared("res://world/materials/interior_kit.tres", "res://shaders/interior_kit.gdshader")
	return _mat


static func glass_material() -> ShaderMaterial:
	if _glass_mat == null:
		_glass_mat = _shared("res://world/materials/interior_glass.tres", "res://shaders/interior_glass.gdshader")
	return _glass_mat


static func _shared(path: String, shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m


# --- frames and openings ----------------------------------------------------------------------------------------

## The frame for a thing on wall a->b (2D, x/z), t metres from a, floor height y. side: a Vector2 point in the room
## the thing should face (simplest: the room's centre), or +1 / -1: +1 faces normal (-dir.y, dir.x) of a->b, -1 the
## other way. The origin sits 4 mm off the wall plane so flat things never z-fight with the (zero-thickness) wall.
static func on_wall(a: Vector2, b: Vector2, t: float, y: float, side = 1) -> Transform3D:
	var u := (b - a).normalized()
	var p := a + u * t
	var s := 1.0
	if side is Vector2:
		s = 1.0 if Vector2(-u.y, u.x).dot(side - p) >= 0.0 else -1.0
	else:
		s = 1.0 if float(side) >= 0.0 else -1.0
	var x := Vector3(u.x, 0, u.y) * s
	var z := Vector3(-u.y, 0, u.x) * s
	return Transform3D(Basis(x, Vector3.UP, z), Vector3(p.x, y, p.y) + z * 0.004)


## An opening for wall(): centred t metres along it, w wide, from y0 up h. Doors: Kit.opening(t, 0.91, y, 2.13)
## (add frame: door() draws a 5 cm frame outside the opening, so cut the opening at the leaf size).
static func opening(t: float, w: float, y0: float, h: float) -> Array:
	return [t - w / 2.0, t + w / 2.0, y0, y0 + h]


# --- low-level helpers --------------------------------------------------------------------------------------------

## A box given in at's local space (p0..p1), into the opaque kit; finish: a FINISH value; collide: add faces.
func box(at: Transform3D, p0: Vector3, p1: Vector3, colour, finish := 1.0, glow := 0.0, collide := false) -> void:
	if recording:
		rec_items.append(["b", _src() + note, at, p0, p1])
	var c := (p0 + p1) * 0.5
	# A drawn step is never solid to the player (the PropKit "solid" list would bake it in): its collision is the
	# tread box below (TREAD_LAYER), for the feet; the player walks the ramp (RAMP_LAYER).
	var kc: bool = k.collide
	if tread:
		k.collide = false
	k.add_box(at * c, (p1 - p0).abs() * 0.5, colour, at.basis, glow, finish)
	k.collide = kc
	if collide and not tread:
		_box_faces(at, p0, p1)
	if tread:
		var keep := faces.size()
		_box_faces(at, p0, p1)
		tread_faces.append_array(faces.slice(keep))
		faces.resize(keep)


## Where a recorded thing was made: "<generator>.gd:<line> <function>", with the kit helper that made it if any
## ("kit.door < housing_buildings.gd:468 _lobby"). The furniture check prints it and allows by it.
static func _src() -> String:
	var st := get_stack()
	var helper := ""
	for f in st:
		var src := String(f.source).get_file()
		if src in ["rec_kit.gd", "prop_kit.gd"]:
			continue
		if src == "kit.gd":
			if f.function not in ["box", "_src", "place", "rows", "<anonymous lambda>", "_init"]:
				helper = "kit." + String(f.function)
			continue
		if f.function in WRAPPERS:
			continue           # a one-line box helper in a generator (B, BL, bx): name its caller instead
		return ("%s < " % helper if helper != "" else "") + "%s:%d %s" % [src, f.line, f.function]
	return helper


func _box_faces(at: Transform3D, p0: Vector3, p1: Vector3) -> void:
	var lo := Vector3(minf(p0.x, p1.x), minf(p0.y, p1.y), minf(p0.z, p1.z))
	var hi := Vector3(maxf(p0.x, p1.x), maxf(p0.y, p1.y), maxf(p0.z, p1.z))
	var C := func(i: int) -> Vector3:
		return at * Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)
	for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		var a: Vector3 = C.call(q[0]); var b: Vector3 = C.call(q[1]); var cc: Vector3 = C.call(q[2]); var d: Vector3 = C.call(q[3])
		faces.append_array([a, b, cc, a, cc, d])


## A flat quad in at's local space on the plane z = z, from (x0, y0) to (x1, y1), facing +z (or -z if back).
func panel(at: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float, colour, finish := 1.0, glow := 0.0, back := false) -> void:
	var nrm := at.basis.z.normalized() * (-1.0 if back else 1.0)
	k.add_quad(at * Vector3(x0, y0, z), at * Vector3(x1, y0, z), at * Vector3(x1, y1, z), at * Vector3(x0, y1, z), colour, glow, finish, nrm)


func _glass(at: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float) -> void:
	g.add_quad(at * Vector3(x0, y0, z), at * Vector3(x1, y0, z), at * Vector3(x1, y1, z), at * Vector3(x0, y1, z), GLASS, 0.0, 0.0, at.basis.z)


## A text label (Label3D) at local p on `at`, facing +z. Kept in labels; returned for the caller to adjust.
func text(at: Transform3D, p: Vector3, s: String, height := 0.06, colour := SIGN_TEXT) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 64
	l.pixel_size = height / 64.0 * 1.4      # cap height ~ height
	l.modulate = colour
	l.outline_size = 0
	l.double_sided = false
	l.shaded = false
	l.transform = Transform3D(at.basis.orthonormalized(), at * p)
	labels.append(l)
	return l


# --- walls, floors, ceilings ----------------------------------------------------------------------------------------

## A wall a->b (2D), y0..y1, both faces, with openings [[t0, t1, ya, yb], ...] (see opening()). finish: FINISH value.
## Same rules as tools/build_interiors.gd _wall(). Collision unless collide is false.
func wall(a: Vector2, b: Vector2, y0: float, y1: float, colour, openings := [], collide := true, finish := 1.0) -> void:
	var L := a.distance_to(b)
	if L < 0.01:
		return
	if recording:
		rec_walls.append([a, b, y0, y1, openings.duplicate(true)])
	var u := (b - a) / L
	var n := Vector3(-u.y, 0, u.x)
	var P := func(t: float, y: float) -> Vector3:
		return Vector3(a.x + u.x * t, y, a.y + u.y * t)
	var cuts := [0.0, L]
	for o in openings:
		cuts.append(clampf(o[0], 0.0, L)); cuts.append(clampf(o[1], 0.0, L))
	cuts.sort()
	for i in cuts.size() - 1:
		var t0: float = cuts[i]
		var t1: float = cuts[i + 1]
		if t1 - t0 < 0.005:
			continue
		var mid := (t0 + t1) / 2.0
		var holes := []
		for o in openings:
			if mid > o[0] and mid < o[1]:
				holes.append(o)
		holes.sort_custom(func(p, q): return p[2] < q[2])
		var y := y0
		var spans := []
		for h in holes:
			if h[2] > y:
				spans.append([y, minf(h[2], y1)])
			y = maxf(y, h[3])
		if y < y1:
			spans.append([y, y1])
		for s in spans:
			var q := [P.call(t0, s[0]), P.call(t1, s[0]), P.call(t1, s[1]), P.call(t0, s[1])]
			k.add_quad(q[0], q[1], q[2], q[3], colour, 0.0, finish, n)
			k.add_quad(q[0], q[1], q[2], q[3], colour, 0.0, finish, -n)
			if collide:
				faces.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])


## Base, chair rail and wainscot along one face of wall a->b (the side side faces, as on_wall()), floor height y.
## opts: base (height, 0.10; 0 none), base_colour, rail (height of a chair rail, 0 none; default 0), rail_colour,
## wainscot (colour below the rail, null none), wainscot_finish, skip [[t0, t1], ...] spans to leave (doorways).
func wall_finish(a: Vector2, b: Vector2, y: float, side = 1, opts := {}) -> void:
	var L := a.distance_to(b)
	var base: float = opts.get("base", 0.10)
	var rail: float = opts.get("rail", 0.0)
	var spans := [[0.0, L]]
	for s in opts.get("skip", []):
		var out := []
		for sp in spans:
			if s[1] <= sp[0] or s[0] >= sp[1]:
				out.append(sp)
			else:
				if s[0] > sp[0]: out.append([sp[0], s[0]])
				if s[1] < sp[1]: out.append([s[1], sp[1]])
		spans = out
	for sp in spans:
		var w: float = sp[1] - sp[0]
		if w < 0.02:
			continue
		var at := on_wall(a, b, (sp[0] + sp[1]) / 2.0, y, side)
		if base > 0.0:
			box(at, Vector3(-w / 2, 0, 0), Vector3(w / 2, base, 0.012), opts.get("base_colour", BASE_RUBBER))
		if rail > 0.0:
			if opts.get("wainscot") != null:
				panel(at, -w / 2, base, w / 2, rail, 0.006, opts.wainscot, opts.get("wainscot_finish", 1.0))
			box(at, Vector3(-w / 2, rail - 0.03, 0), Vector3(w / 2, rail + 0.03, 0.02), opts.get("rail_colour", RAIL))


## A floor polygon (2D, x/z) at height y with a finish (FINISH key: carpet, vct, terrazzo, rubber, wood, plain, ...).
## contrast overrides the finish's default (0..0.95). Collision on by default.
func flooring(poly: PackedVector2Array, y: float, finish := "carpet", colour = CARPET_CHARCOAL, collide := true, contrast := -1.0) -> void:
	_flat(poly, y, colour, _fin(finish, contrast), true, collide)


## A ceiling polygon at height y facing down: lay_in_led (2x2 grid with LED panels, P7), lay_in, troffer (P8), plain.
func ceiling(poly: PackedVector2Array, y: float, finish := "lay_in_led", colour = CEILING) -> void:
	_flat(poly, y, colour, _fin(finish, -1.0), false, false)


static func _fin(finish: String, contrast: float) -> float:
	var f: float = FINISH.get(finish, 1.0)
	if contrast >= 0.0 and f >= 2.0:
		f = floorf(f) + clampf(contrast, 0.0, 0.95)
	return f


func _flat(poly: PackedVector2Array, y: float, colour, finish: float, up: bool, collide: bool) -> void:
	if recording:
		(rec_floors if up else rec_ceils).append([poly, y])
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a := Vector3(poly[idx[i]].x, y, poly[idx[i]].y)
		var b := Vector3(poly[idx[i + 1]].x, y, poly[idx[i + 1]].y)
		var c := Vector3(poly[idx[i + 2]].x, y, poly[idx[i + 2]].y)
		k.add_tri(a, b, c, colour, 0.0, finish, Vector3.UP if up else Vector3.DOWN)
		if collide:
			faces.append_array([a, b, c])


# --- doors and windows ----------------------------------------------------------------------------------------------

## A door in a wall opening (cut it with opening(t, w, y, h)). at: on_wall() frame on the side the number plate and
## swing face (the corridor usually; the leaf swings into +z... set "swing_in" to swing to -z instead).
## opts: w 0.91, h 2.13 (36 x 84 in), double false, open 0 (degrees, 0 shut), vision true (narrow vertical panel, P2),
## leaf DOOR_WOOD, frame DOOR_FRAME, number "" (plate text, e.g. "BH 405"), hinge "left"|"right", swing_in false,
## glass_door false (full glass leaf in a metal frame). A shut leaf collides; an open one does not.
## Returns the number plate's Label3D (also in labels), or null.
func door(at: Transform3D, opts := {}) -> Label3D:
	var w: float = opts.get("w", 0.91)
	var h: float = opts.get("h", 2.13)
	var dbl: bool = opts.get("double", false)
	var fr = opts.get("frame", DOOR_FRAME)
	var f := 0.05
	var d := 0.075                      # frame half depth (wall thickness reads ~15 cm)
	# frame_solid false: the frame is drawn but not baked solid; the wall's own opening edges stop the player. Kit
	# walls have no thickness, so a solid 15 cm deep frame stands 7.5 cm proud of the wall either side and makes a
	# pocket beside the door that wedged the player walking in off-centre (housing walk tour flake, 4 Dec 2026).
	var kc: bool = k.collide
	if not opts.get("frame_solid", true):
		k.collide = false
	box(at, Vector3(-w / 2 - f, 0, -d), Vector3(-w / 2, h, d), fr)
	box(at, Vector3(w / 2, 0, -d), Vector3(w / 2 + f, h, d), fr)
	box(at, Vector3(-w / 2 - f, h, -d), Vector3(w / 2 + f, h + f, d), fr)
	k.collide = kc
	# jamb returns (the wall's thickness inside the opening) read through the frame faces above
	var leaves := [[-w / 2, w / 2 if not dbl else 0.0, opts.get("hinge", "left") == "left"]]
	if dbl:
		leaves = [[-w / 2, 0.0, true], [0.0, w / 2, false]]
	var open_deg := float(opts.get("open", 0.0))
	if opts.get("glass_door", false) and open_deg > 0.0:
		open_deg = maxf(open_deg, 90.0)   # solid when open (_leaf): flat out, no acute wedge with the wall to get caught in
	var ang := deg_to_rad(open_deg) * (-1.0 if opts.get("swing_in", false) else 1.0)
	for lv in leaves:
		var x0: float = lv[0]
		var x1: float = lv[1]
		var left: bool = lv[2]
		var hx := x0 if left else x1
		var lw := x1 - x0
		var turn := Basis(Vector3.UP, -ang if left else ang)
		var lat := at * Transform3D(turn, Vector3(hx, 0, 0))      # hinge frame: leaf runs along +x (left) or -x
		var s := 1.0 if left else -1.0
		_leaf(lat, s, lw, h - 0.01, opts, ang == 0.0)
	var num: String = opts.get("number", "")
	if num == "":
		return null
	var pw := maxf(0.2, num.length() * 0.03 + 0.06)       # plate grows with the text
	var px := w / 2 + f + 0.08 + pw / 2
	if opts.get("hinge", "left") != "left" and not dbl:
		px = -px
	box(at, Vector3(px - pw / 2, 1.42, 0), Vector3(px + pw / 2, 1.62, 0.012), 0x3c3f42)
	box(at, Vector3(px - pw / 2, 1.42, 0.012), Vector3(px + pw / 2, 1.435, 0.016), SIGN_GREEN)
	return text(at, Vector3(px, 1.53, 0.0135), num, 0.045)


func _leaf(lat: Transform3D, s: float, lw: float, h: float, opts: Dictionary, shut: bool) -> void:
	# A leaf drawn open is not solid (see door()): the collision bake takes the kits' solid boxes and panes, so turn
	# them off while it is drawn. Before this, the Lofts stair door, drawn open at 100 degrees, blocked the stair.
	# Glass leaves stay solid when open: they look solid, and the glass test walked through The Edge's open street
	# doors (4 Dec 2026).
	var kc: bool = k.collide
	var gc: bool = g.collide
	if not shut and not opts.get("glass_door", false):
		k.collide = false
		g.collide = false
	_leaf_draw(lat, s, lw, h, opts, shut)
	k.collide = kc
	g.collide = gc


func _leaf_draw(lat: Transform3D, s: float, lw: float, h: float, opts: Dictionary, shut: bool) -> void:
	var t := 0.022
	var col = opts.get("leaf", DOOR_WOOD)
	var X := func(a: float) -> float: return a * s
	var lo := func(x0: float, y0: float, x1: float, y1: float, c) -> void:
		box(lat, Vector3(minf(X.call(x0), X.call(x1)), y0, -t), Vector3(maxf(X.call(x0), X.call(x1)), y1, t), c)
	if opts.get("glass_door", false):
		var m := 0.09
		lo.call(0.0, 0.0, m, h, col); lo.call(lw - m, 0.0, lw, h, col)
		lo.call(m, 0.0, lw - m, 0.25, col); lo.call(m, h - m, lw - m, h, col)
		_glass(lat, minf(X.call(m), X.call(lw - m)), 0.25, maxf(X.call(m), X.call(lw - m)), h - m, 0.0)
	elif opts.get("vision", true):
		# narrow vertical vision panel near the latch edge (P2), 10 x 75 cm, from 1.0 to 1.75 m
		var v0 := lw - 0.40
		var v1 := lw - 0.30
		lo.call(0.0, 0.0, v0, h, col); lo.call(v1, 0.0, lw, h, col)
		lo.call(v0, 0.0, v1, 1.0, col); lo.call(v0, 1.75, v1, h, col)
		_glass(lat, minf(X.call(v0), X.call(v1)), 1.0, maxf(X.call(v0), X.call(v1)), 1.75, 0.0)
	else:
		lo.call(0.0, 0.0, lw, h, col)
	# lever handles both sides, brushed metal
	for zs in [1.0, -1.0]:
		box(lat, Vector3(minf(X.call(lw - 0.19), X.call(lw - 0.06)), 1.0, zs * t), Vector3(maxf(X.call(lw - 0.19), X.call(lw - 0.06)), 1.03, zs * (t + 0.05)), METAL)
	if shut:
		_box_faces(lat, Vector3(minf(0.0, X.call(lw)), 0, -t), Vector3(maxf(0.0, X.call(lw)), h, t))


## A window in a wall opening (cut it with opening(t, w, y + sill, h)). at: on_wall() frame, +z the room side.
## opts: sill 0.9 (height of the opening's bottom above the floor), h 1.5, mullions 1 (vertical bars), transom 0
## (height above the opening bottom of a horizontal bar, 0 none), frame WINDOW_FRAME, ledge true (interior sill),
## blinds 0.0 (0..1 of the height covered by mini-blinds, P8), depth 0.15 (wall depth shown by the reveal).
func window(at: Transform3D, w: float, opts := {}) -> void:
	var sill: float = opts.get("sill", 0.9)
	var h: float = opts.get("h", 1.5)
	var fr = opts.get("frame", WINDOW_FRAME)
	var dep: float = opts.get("depth", 0.15)
	var f := 0.045
	var y0 := sill
	var y1 := sill + h
	# reveal (the wall's thickness), light painted
	var rev = opts.get("reveal", WALL_PAINT)
	box(at, Vector3(-w / 2 - 0.01, y0, -dep / 2), Vector3(-w / 2, y1, dep / 2), rev)
	box(at, Vector3(w / 2, y0, -dep / 2), Vector3(w / 2 + 0.01, y1, dep / 2), rev)
	box(at, Vector3(-w / 2, y1, -dep / 2), Vector3(w / 2, y1 + 0.01, dep / 2), rev)
	# frame
	box(at, Vector3(-w / 2, y0, -0.03), Vector3(-w / 2 + f, y1, 0.03), fr)
	box(at, Vector3(w / 2 - f, y0, -0.03), Vector3(w / 2, y1, 0.03), fr)
	box(at, Vector3(-w / 2, y0, -0.03), Vector3(w / 2, y0 + f, 0.03), fr)
	box(at, Vector3(-w / 2, y1 - f, -0.03), Vector3(w / 2, y1, 0.03), fr)
	var n: int = opts.get("mullions", 1)
	for i in n:
		var x := -w / 2 + w * float(i + 1) / float(n + 1)
		box(at, Vector3(x - f / 2, y0, -0.03), Vector3(x + f / 2, y1, 0.03), fr)
	var tr: float = opts.get("transom", 0.0)
	if tr > 0.0:
		box(at, Vector3(-w / 2, y0 + tr - f / 2, -0.03), Vector3(w / 2, y0 + tr + f / 2, 0.03), fr)
	_glass(at, -w / 2 + f, y0 + f, w / 2 - f, y1 - f, 0.0)
	if opts.get("ledge", true) and sill > 0.2:
		box(at, Vector3(-w / 2 - 0.05, y0 - 0.03, 0), Vector3(w / 2 + 0.05, y0, dep / 2 + 0.05), opts.get("ledge_colour", 0xd8d2c4))
	var bl: float = opts.get("blinds", 0.0)
	if bl > 0.0:
		panel(at, -w / 2 + f, y1 - f - (h - 2 * f) * bl, w / 2 - f, y1 - f, 0.05, 0xd9d9d4)
		for i in int((h - 2 * f) * bl / 0.08):        # slat lines
			var ly := y1 - f - 0.08 * (i + 1)
			panel(at, -w / 2 + f, ly, w / 2 - f, ly + 0.006, 0.051, 0xa9a9a4)


# --- things on walls ----------------------------------------------------------------------------------------------

## A cork notice board with an aluminium frame and a few pinned papers. at: on_wall() frame; centred on x = 0.
## opts: w 1.2, h 0.9, y 0.95 (bottom), papers 6, seed 1.
func notice_board(at: Transform3D, opts := {}) -> void:
	var w: float = opts.get("w", 1.2)
	var h: float = opts.get("h", 0.9)
	var y: float = opts.get("y", 0.95)
	box(at, Vector3(-w / 2, y, 0), Vector3(w / 2, y + h, 0.02), METAL)
	panel(at, -w / 2 + 0.025, y + 0.025, w / 2 - 0.025, y + h - 0.025, 0.021, CORK, FINISH.cork)
	var r := PropKit.Rng.new(int(opts.get("seed", 1)))
	var cols := [0xf4f2ea, 0xf4f2ea, 0xf6e98a, 0xbfe0f0, 0xf2c4c4, 0xd2ecc0]
	for i in int(opts.get("papers", 6)):
		var pw := 0.18 + r.next() * 0.1
		var ph := pw * (1.29 if r.next() < 0.7 else 0.77)
		var cx := -w / 2 + 0.06 + pw / 2 + r.next() * (w - 0.12 - pw)
		var cy := y + 0.06 + ph / 2 + r.next() * (h - 0.12 - ph)
		panel(at, cx - pw / 2, cy - ph / 2, cx + pw / 2, cy + ph / 2, 0.023 + 0.0005 * i, cols[int(r.next() * cols.size())])
		# a few grey "lines of text" (no real text)
		for j in 3:
			var ly := cy + ph / 2 - 0.04 - j * 0.03
			panel(at, cx - pw / 2 + 0.02, ly - 0.006, cx + pw / 2 - 0.02 - r.next() * 0.05, ly, 0.0235 + 0.0005 * i, 0x8a8a8a)


## A round wall clock, centred on x = 0 at height y. opts: y 2.3, r 0.16, live false (turn the hands to game time
## with scripts/world/kit_clock.gd; else hands fixed at hour:minute), hour 10, minute 9.
func clock(at: Transform3D, opts := {}) -> void:
	var y: float = opts.get("y", 2.3)
	var r: float = opts.get("r", 0.16)
	var c := at * Vector3(0, y, 0)
	var zf := at.basis.z.normalized()
	k.add_cyl(c, c + zf * 0.04, r + 0.012, r + 0.012, 0x1e1e20, 16)       # rim
	k.add_cyl(c + zf * 0.002, c + zf * 0.041, r, r, 0xf6f6f2, 16, 0.0, 1.0, true)
	var face := Transform3D(at.basis, c + zf * 0.042)
	if recording:            # the round body (cylinders are not recorded) as one thing: the ticks sit on it
		rec_items.append(["b", "kit.clock < " + _src(), at, Vector3(-r - 0.012, y - r - 0.012, 0.0), Vector3(r + 0.012, y + r + 0.012, 0.042)])
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		var p := Vector3(sin(a), cos(a), 0) * r * 0.85
		var bt := Transform3D(Basis(Vector3.BACK, -a), p)
		box(face * bt, Vector3(-0.004 if not big else -0.007, -0.012 if not big else -0.022, 0), Vector3(0.004 if not big else 0.007, 0.012 if not big else 0.022, 0.002), 0x1e1e20)
	var hk := PropKit.new()
	hk.add_aabb(Vector3(-0.008, -0.015, 0.003), Vector3(0.008, r * 0.55, 0.006), 0x1e1e20)
	var mk := PropKit.new()
	mk.add_aabb(Vector3(-0.005, -0.02, 0.006), Vector3(0.005, r * 0.85, 0.009), 0x1e1e20)
	if opts.get("live", false):
		var root := Node3D.new()
		root.name = "Clock"
		root.set_script(CLOCK)
		root.transform = face
		for pair in [["H", hk], ["M", mk]]:
			var mi := MeshInstance3D.new()
			mi.name = pair[0]
			mi.mesh = pair[1].mesh(material())
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		nodes.append(root)
	else:
		var m: float = opts.get("minute", 9)
		var hh: float = fmod(float(opts.get("hour", 10)), 12.0) + m / 60.0
		k.add_kit(hk, face * Transform3D(Basis(Vector3.BACK, -TAU * hh / 12.0), Vector3.ZERO))
		k.add_kit(mk, face * Transform3D(Basis(Vector3.BACK, -TAU * m / 60.0), Vector3.ZERO))


## A wayfinding sign: green panel (R9 University Green) with white text, no logo. at: on_wall() frame, centred on
## x = 0. opts: y 1.9 (bottom), w 0.9, h 0.25 (grown to fit lines), hang false (hung from the ceiling at y, both
## faces, at: any frame whose +z is one reading direction), arrow "" ("left", "right", "up": a white arrow).
## lines: text, one line each. Returns the Label3Ds.
func wall_sign(at: Transform3D, lines: Array, opts := {}) -> Array:
	var y: float = opts.get("y", 1.9)
	var w: float = opts.get("w", 0.9)
	var lh := 0.085
	var h: float = maxf(opts.get("h", 0.25), lines.size() * lh + 0.07)
	var hang: bool = opts.get("hang", false)
	var z0 := -0.015 if hang else 0.0
	box(at, Vector3(-w / 2, y, z0), Vector3(w / 2, y + h, 0.015), SIGN_GREEN)
	if hang:
		# Rods up to "to" (the ceiling or beam over it, in at's local y) if given, else 0.4 m.
		var rt: float = maxf(float(opts.get("to", y + h + 0.4)), y + h + 0.01)
		box(at, Vector3(-w / 2 + 0.08, y + h, -0.004), Vector3(-w / 2 + 0.09, rt, 0.004), METAL)
		box(at, Vector3(w / 2 - 0.09, y + h, -0.004), Vector3(w / 2 - 0.08, rt, 0.004), METAL)
	var out := []
	var faces_to := [at]
	if hang:
		faces_to.append(at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	var arrow: String = opts.get("arrow", "")
	for fa in faces_to:
		var tx := 0.0
		if arrow != "":
			tx = 0.06
			var ax := -w / 2 + 0.09
			var ay := y + h / 2
			var rot := 0.0 if arrow == "right" else (PI if arrow == "left" else PI / 2)
			var af: Transform3D = fa * Transform3D(Basis(Vector3.BACK, rot), Vector3(ax, ay, 0.0165))
			box(af, Vector3(-0.045, -0.008, 0), Vector3(0.025, 0.008, 0.002), 0xffffff)
			k.add_tri(af * Vector3(0.025, 0.035, 0.002), af * Vector3(0.06, 0.0, 0.002), af * Vector3(0.025, -0.035, 0.002), 0xffffff, 0.0, 1.0, fa.basis.z)
		for i in lines.size():
			var l := text(fa, Vector3(tx, y + h - 0.06 - i * lh, 0.0165), str(lines[i]), 0.05)
			out.append(l)
	return out


## An exit sign (red letters on white, lit; Ohio practice, house style). at: on_wall() frame, centred on x = 0.
## opts: y 2.25 (bottom), hang false (both faces, from the ceiling: set y to just under it), to (hung: rods up to
## this local y, the ceiling or a beam).
func exit_sign(at: Transform3D, opts := {}) -> void:
	var y: float = opts.get("y", 2.25)
	var hang: bool = opts.get("hang", false)
	box(at, Vector3(-0.18, y - 0.01, -0.028 if hang else 0.0), Vector3(0.18, y + 0.21, 0.028 if hang else 0.058), 0x707274)
	box(at, Vector3(-0.17, y, -0.03 if hang else 0.0), Vector3(0.17, y + 0.2, 0.03 if hang else 0.06), 0xf2f2ee, 1.0, 1.9)
	if hang and opts.has("to") and float(opts.to) > y + 0.22:
		for rx in [-0.12, 0.12]:
			box(at, Vector3(rx - 0.004, y + 0.21, -0.004), Vector3(rx + 0.004, float(opts.to), 0.004), METAL)
	var fs := [at]
	if hang:
		fs.append(at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	for fa in fs:
		var zf := 0.031 if hang else 0.061
		text(fa, Vector3(0, y + 0.1, zf), "EXIT", 0.11, Color(1.0, 0.12, 0.1))


## A water fountain: wall-hung bi-level stainless bowls with a bottle filler above (house style). at: on_wall().
func water_fountain(at: Transform3D) -> void:
	box(at, Vector3(-0.42, 0.2, 0), Vector3(0.42, 0.25, 0.06), METAL)          # back rail
	box(at, Vector3(-0.42, 0.68, 0), Vector3(-0.02, 0.92, 0.46), METAL, 1.0, 0.0, true)   # low bowl (accessible)
	box(at, Vector3(0.02, 0.85, 0), Vector3(0.42, 1.05, 0.46), METAL, 1.0, 0.0, true)     # high bowl
	box(at, Vector3(-0.38, 0.9, 0.04), Vector3(-0.06, 0.921, 0.42), 0x6f7376)
	box(at, Vector3(0.06, 1.03, 0.04), Vector3(0.38, 1.051, 0.42), 0x6f7376)
	box(at, Vector3(-0.2, 1.15, 0), Vector3(0.2, 1.75, 0.16), 0x4a4e52)      # bottle filler body
	box(at, Vector3(-0.15, 1.2, 0.16), Vector3(0.15, 1.65, 0.161), 0x2a2c2e)  # its recess
	box(at, Vector3(-0.08, 1.52, 0.161), Vector3(0.08, 1.56, 0.162), 0x30c060, 1.0, 1.6)  # small lit panel (no text)


# --- free-standing props: MultiMesh copies ----------------------------------------------------------------------

## Names for place() / prop_mesh(): front towards local +z, origin on the floor at the centre (shelf: back at z 0).
const PROPS := ["chair_class", "chair_tablet", "chair_lounge", "sofa", "table", "table_team", "table_round",
	"desk_instructor", "bench", "bin", "bin_recycle", "shelf"]
const COLLIDES := {"table": true, "table_team": true, "table_round": true, "desk_instructor": true, "bench": true,
	"bin": true, "bin_recycle": true, "shelf": true, "sofa": true}


## A copy of prop `name` at xf (world). collide: null = the default for that prop (COLLIDES), else true/false.
func place(name: String, xf: Transform3D, collide = null) -> void:
	var m := prop_mesh(name)
	if not multi.has(name):
		multi[name] = [m, []]
	multi[name][1].append(xf)
	if recording:
		var bb0 := m.get_aabb()
		rec_items.append(["p", name + " < " + _src(), xf, bb0.position, bb0.end])
	var c: bool = COLLIDES.get(name, false) if collide == null else collide
	if c:
		var bb := m.get_aabb()
		_box_faces(xf, bb.position, bb.end)


## The mesh for prop `name` (cached; material(): shaders/interior_kit.gdshader).
static func prop_mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var p := PropKit.new()
	match name:
		"chair_class":     # P7 nesting chair: grey frame and back, maroon seat
			for x in [-0.2, 0.2]:
				for z in [-0.19, 0.19]:
					p.add_aabb(Vector3(x - 0.012, 0, z - 0.012), Vector3(x + 0.012, 0.44, z + 0.012), CHAIR_GREY)
			p.add_aabb(Vector3(-0.23, 0.44, -0.22), Vector3(0.23, 0.48, 0.22), SEAT_MAROON)
			p.add_aabb(Vector3(-0.22, 0.58, -0.25), Vector3(0.22, 0.88, -0.22), CHAIR_GREY)
			p.add_aabb(Vector3(-0.2, 0.44, -0.24), Vector3(-0.18, 0.6, -0.22), CHAIR_GREY)
			p.add_aabb(Vector3(0.18, 0.44, -0.24), Vector3(0.2, 0.6, -0.22), CHAIR_GREY)
		"chair_tablet":    # P8 tablet-arm chair: beige shell, chrome legs, writing tablet on the right
			for x in [-0.2, 0.2]:
				for z in [-0.18, 0.18]:
					p.add_aabb(Vector3(x - 0.01, 0, z - 0.01), Vector3(x + 0.01, 0.43, z + 0.01), METAL)
			p.add_aabb(Vector3(-0.22, 0.43, -0.21), Vector3(0.22, 0.47, 0.21), TABLET_BEIGE)
			p.add_aabb(Vector3(-0.21, 0.55, -0.25), Vector3(0.21, 0.85, -0.22), TABLET_BEIGE)
			p.add_aabb(Vector3(0.22, 0.47, 0.0), Vector3(0.24, 0.7, 0.03), METAL)
			p.add_aabb(Vector3(0.0, 0.7, -0.05), Vector3(0.34, 0.72, 0.32), TABLET_BEIGE)
		"chair_lounge":    # S3 lounge chair: upholstered block, lime
			p.add_aabb(Vector3(-0.42, 0.05, -0.4), Vector3(0.42, 0.42, 0.4), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.42, 0.42, -0.4), Vector3(0.42, 0.8, -0.24), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.42, 0.42, -0.24), Vector3(-0.3, 0.6, 0.4), LOUNGE_GREEN)
			p.add_aabb(Vector3(0.3, 0.42, -0.24), Vector3(0.42, 0.6, 0.4), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.4, 0, -0.38), Vector3(0.4, 0.05, 0.38), 0x2a2a2a)
		"sofa":            # S3 two-seat sofa, lime
			p.add_aabb(Vector3(-0.85, 0.05, -0.42), Vector3(0.85, 0.42, 0.42), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.85, 0.42, -0.42), Vector3(0.85, 0.82, -0.26), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.85, 0.42, -0.26), Vector3(-0.72, 0.6, 0.42), LOUNGE_GREEN)
			p.add_aabb(Vector3(0.72, 0.42, -0.26), Vector3(0.85, 0.6, 0.42), LOUNGE_GREEN)
			p.add_aabb(Vector3(-0.83, 0, -0.4), Vector3(0.83, 0.05, 0.4), 0x2a2a2a)
		"table":           # 1.5 x 0.75 classroom table, white top (P7 colour), grey legs
			_table(p, 0.75, 0.375, 0.74, TABLE_WHITE)
		"table_team":      # P7 team table 1.8 x 1.2 with a power box
			_table(p, 0.9, 0.6, 0.74, TABLE_WHITE)
			p.add_aabb(Vector3(-0.08, 0.74, -0.05), Vector3(0.08, 0.78, 0.05), 0x2a2a2a)
		"table_round":     # S1 cafe table 0.8 round, white top, pedestal
			p.add_cyl(Vector3(0, 0.72, 0), Vector3(0, 0.75, 0), 0.4, 0.4, TABLE_WHITE, 12)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.72, 0), 0.04, 0.04, 0x2a2a2a, 6, 0.0, 1.0, false)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.03, 0), 0.25, 0.25, 0x2a2a2a, 8)
		"desk_instructor": # H lectern-desk: laminate top on a closed base
			p.add_aabb(Vector3(-0.9, 0, -0.35), Vector3(0.9, 0.72, 0.35), 0x6e6a64)
			p.add_aabb(Vector3(-0.92, 0.72, -0.37), Vector3(0.92, 0.76, 0.37), WOOD_LIGHT)
		"bench":           # H corridor bench: wood slats on dark steel, 1.5 m
			for x in [-0.6, 0.6]:
				p.add_aabb(Vector3(x - 0.03, 0, -0.2), Vector3(x + 0.03, 0.42, 0.2), 0x2e2e30)
			for i in 4:
				var z := -0.18 + i * 0.12
				p.add_aabb(Vector3(-0.75, 0.42, z - 0.045), Vector3(0.75, 0.46, z + 0.045), WOOD_LIGHT)
		"bin", "bin_recycle":   # H round bin 0.38 m, grey (recycle: blue lid)
			p.add_cyl(Vector3(0, 0, 0), Vector3(0, 0.62, 0), 0.18, 0.2, 0x5a5c5e, 10)
			p.add_cyl(Vector3(0, 0.62, 0), Vector3(0, 0.66, 0), 0.205, 0.205, 0x2a62a8 if name == "bin_recycle" else 0x2a2a2a, 10)
		"shelf":           # H library shelving unit 0.9 x 2.1 x 0.3, back at z 0, with books
			var sc := 0x8c8e90
			p.add_aabb(Vector3(-0.45, 0, 0), Vector3(-0.43, 2.1, 0.3), sc)
			p.add_aabb(Vector3(0.43, 0, 0), Vector3(0.45, 2.1, 0.3), sc)
			p.add_aabb(Vector3(-0.43, 0, 0), Vector3(0.43, 2.1, 0.015), sc)
			var bc := [0x6a2a24, 0x2a3a5a, 0x3a5a3a, 0x8a7a5a, 0x5a4a6a, 0x9a8a6a, 0x2a2a2a]
			var r := PropKit.Rng.new(7)
			for i in 6:
				var y := 0.08 + i * 0.36
				p.add_aabb(Vector3(-0.43, y - 0.02, 0.015), Vector3(0.43, y, 0.3), sc)
				var x := -0.42
				while x < 0.4:
					var bw := 0.12 + r.next() * 0.16
					var bh := 0.2 + r.next() * 0.08
					if r.next() > 0.12:
						p.add_aabb(Vector3(x, y, 0.04), Vector3(minf(x + bw, 0.42), y + bh, 0.26), bc[int(r.next() * bc.size())])
					x += bw + 0.005
		_:
			push_error("kit: no prop " + name)
	var m := p.mesh(material())
	m.set_meta("kit_prop", name)       # tools/bake_collision.gd: place() already decided its collision (COLLIDES)
	_meshes[name] = m
	return m


static func _table(p: PropKit, hx: float, hz: float, h: float, top) -> void:
	p.add_aabb(Vector3(-hx, h - 0.03, -hz), Vector3(hx, h, hz), top)
	for x in [-hx + 0.05, hx - 0.05]:
		for z in [-hz + 0.05, hz - 0.05]:
			p.add_aabb(Vector3(x - 0.02, 0, z - 0.02), Vector3(x + 0.02, h - 0.03, z + 0.02), 0x6a6c6e)


## Rows of a prop: n_x by n_z copies starting at origin `at` (world frame), spaced dx along at's x, dz along its z.
func rows(name: String, at: Transform3D, nx: int, nz: int, dx: float, dz: float) -> void:
	for i in nx:
		for j in nz:
			place(name, at * Transform3D(Basis(), Vector3(i * dx, 0, j * dz)))


# --- output -------------------------------------------------------------------------------------------------------

## The opaque mesh (shaders/interior_kit.gdshader) and the glass mesh (or null if there is no glass).
func meshes() -> Array:
	return [k.mesh(material()), null if g.is_empty() else g.mesh(glass_material())]


## Put everything under root: "KitMesh" (opaque, unless own_mesh is false: the caller meshes k itself with
## Kit.material()), "KitGlass", one "Kit_<prop>" MultiMesh per prop (scripts/world/instances.gd), the labels, live
## clocks and a "KitCollision" StaticBody3D on layer 4 (unless collide is false: then merge `faces` yourself).
## Call before packing; owners are set so PackedScene keeps them.
func attach(root: Node, own_mesh := true, collide := true) -> void:
	var add := func(n: Node) -> void:
		root.add_child(n)
		_own(n, root)
	if own_mesh and not k.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "KitMesh"
		mi.mesh = k.mesh(material())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add.call(mi)
	if not g.is_empty():
		var gi := MeshInstance3D.new()
		gi.name = "KitGlass"
		gi.mesh = g.mesh(glass_material())
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add.call(gi)
	for name in multi:
		var m: ArrayMesh = multi[name][0]
		var xfs: Array = multi[name][1]
		var buf := PackedFloat32Array()
		var box := AABB()
		for i in xfs.size():
			var x: Transform3D = xfs[i]
			buf.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y,
				x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
			box = x * m.get_aabb() if i == 0 else box.merge(x * m.get_aabb())
		var mmi := MultiMeshInstance3D.new()
		mmi.set_script(INSTANCES)
		mmi.name = "Kit_" + name
		mmi.mesh = m
		mmi.buffer = buf
		mmi.custom_aabb = box.grow(0.5)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add.call(mmi)
	for l in labels:
		add.call(l)
	for n in nodes:
		add.call(n)
	if recording:
		# Copies a generator put straight into `multi` (library tables and stack ranges, Student Center props):
		# place() recorded its own.
		for name in multi:
			if name in PROPS:
				continue
			var mb: AABB = (multi[name][0] as ArrayMesh).get_aabb()
			for x in multi[name][1]:
				rec_items.append(["p", "%s < (multi)" % name, x, mb.position, mb.end])
		var labs := []
		for l in labels:
			labs.append([l.transform, l.text])
		var prev: Dictionary = root.get_meta("kit_rec", {})
		var r := {"items": rec_items, "walls": rec_walls, "floors": rec_floors, "ceils": rec_ceils, "labels": labs, "faces": faces}
		for key in prev:
			r[key] = prev[key] + r[key]
		root.set_meta("kit_rec", r)
	for st in [["StairRamps", RAMP_LAYER, ramp_faces], ["StairTreads", TREAD_LAYER, tread_faces]]:
		if collide and not (st[2] as PackedVector3Array).is_empty():
			add.call(stair_body(st[0], st[1], st[2]))
	if collide and not faces.is_empty():
		var body := StaticBody3D.new()
		body.name = "KitCollision"
		body.collision_layer = LAYER
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape
		body.add_child(cs)
		add.call(body)


## A stair collision body (ramps or treads): its own layer, no mask; tools/bake_collision.gd leaves "Stair*" bodies be.
static func stair_body(name: String, layer: int, f: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(f)
	cs.shape = shape
	body.add_child(cs)
	return body


## A stair ramp quad (collision only, on RAMP_LAYER): corners in order round the quad.
func ramp(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	ramp_faces.append_array(PackedVector3Array([a, b, c, a, c, d]))


static func _own(n: Node, root: Node) -> void:
	if n != root:
		n.owner = root
	for c in n.get_children():
		_own(c, root)


## Triangle count so far (opaque + glass + every MultiMesh copy), for budgets.
func tris() -> int:
	var t := (k.v.size() + g.v.size()) / 3
	for name in multi:
		var m: ArrayMesh = multi[name][0]
		var n := 0
		for s in m.get_surface_count():
			n += m.surface_get_array_len(s) / 3
		t += n * multi[name][1].size()
	return t
