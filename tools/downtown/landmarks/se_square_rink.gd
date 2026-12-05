extends RefCounted
## Seasonal (key "square_rink", scripts/downtown/seasons.gd): the skating rink on Public Square's fountain plaza,
## Fri 27 Nov 2026 to Mon 15 Feb 2027, with its skate-rental kiosk and the heated tent beside it.
## Sources and labels: research/downtown-2026-12-05-holiday.md, section 3; what was built and why:
## research/downtown-2026-12-05-seasons-build-square.md.
## Verified (2026 sources): an oval rink of 66 x 99 ft (20.1 x 30.2 m) on the fountain plaza, between the cafe
##   (west) and the Soldiers' and Sailors' Monument (east), long axis east-west in the square's grid; dasher boards
##   round it; a skate-rental kiosk on the same plaza; a heated tent selling drinks beside the rink (its name,
##   "Cheer Garden", is on its sign here).
## Approximate (photos of Nov and Dec 2025, an older season): the barrier's look (a low white board with a green
##   kick strip, a clear panel and a white rail on top; 1.1 m to the rail here); the ice lit blue at night (a faint
##   fixed blue glow here: the real light moves and changes colour); the kiosk as a small flat-roofed hut with
##   coloured lights along the roof edge, just west of the rink; a white marquee tent.
## No reference: the gate's place (a 2.5 m opening at the west tip here) and width; the kiosk's and the tent's
##   exact places and sizes (here they stand where the mapped footpaths leave room: see the research file), what is
##   inside the tent, the grey apron round the boards (it covers the edge of the dry fountain, which the oval
##   does not quite match).
## The centre is the fountain's centre (public_square.gd WATER_C) moved 1.0 m east in the grid, which keeps the
## boards 2.6 m from the nearest mapped path centre line and 3.5 m from the nearest mapped tree (3.7 m from the big
## spruce to the south, whose lowest branches reach about that far). Boards, clear
## panels, kiosk and tent walls are solid; and the ice is a floor 10 cm up (the player walks in through the gate).
## The real boards carry sponsor panels: here they are plain white.
const LM := preload("res://tools/downtown/landmarks/lm.gd")

const YAW := 0.578                      # the square's street grid
const C := Vector2(-1521.76, 340.45)    # the oval's centre, world x, z
const A := 15.09                        # half the long axis (99 ft), along the grid's east
const B := 10.06                        # half the short axis (66 ft)
const GATE := 2.5
const KIOSK := Vector2(-1539.25, 343.0)
const TENT := Vector2(-1540.0, 351.5)
const WHITE := 0xf2f3f1
const KICK := 0x1f7a48                  # the green kick strip
const ICE := 0xcfe4f1
const ICE_FLAT := 0xb6d6ea               # the same ice on the ground layer (kept under the tone that gets paving joints)

var U := Vector2(cos(YAW), -sin(YAW))   # "east" along the grid
var V := Vector2(sin(YAW), cos(YAW))    # "south" along the grid
var lm: LM


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Is the world point p inside the oval grown by `pad` metres?
static func inside(p: Vector2, pad := 0.0) -> bool:
	var d := p - C
	var u := d.dot(Vector2(cos(YAW), -sin(YAW)))
	var v := d.dot(Vector2(sin(YAW), cos(YAW)))
	return (u / (A + pad)) ** 2 + (v / (B + pad)) ** 2 < 1.0


## A point of the oval grown by `pad`, at angle t (0 = east tip, PI/2 = south).
func oval(t: float, pad := 0.0) -> Vector2:
	return C + U * (cos(t) * (A + pad)) + V * (sin(t) * (B + pad))


## A box lying along a to b: `w` wide, from y0 to y1.
func bar(kit, a: Vector2, b: Vector2, w: float, y0: float, y1: float, colour: int, glow := 0.0, nosnow := 0.0) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.02:
		return
	d /= len
	var m := (a + b) * 0.5
	kit.add_box(Vector3(m.x, (y0 + y1) * 0.5, m.y), Vector3(len * 0.5, (y1 - y0) * 0.5, w * 0.5), colour,
		Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), glow, nosnow)


## A box in the grid's frame: centre, half sizes along the grid's east, up, the grid's south.
func gbox(kit, c: Vector2, y: float, half: Vector3, colour: int, glow := 0.0, nosnow := 0.0) -> void:
	kit.add_box(v3(c, y), half, colour, Basis(Vector3(U.x, 0, U.y), Vector3.UP, Vector3(V.x, 0, V.y)), glow, nosnow)


func build(l: LM) -> void:
	lm = l
	lm.label = 1
	_ice()
	_boards()
	_kiosk()
	_tent()


func _ice() -> void:
	# A pale grey apron round the boards (flat, on the paving), then the ice, drawn twice: flat on the ground, which
	# shows from high up (the ground shader pulls flat layers towards the camera, so they hide low props seen from
	# above about 8 m), and a faintly blue-lit sheet just above it, which is what shows from eye level.
	var n := 64
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		lm.flat.add_quad(v3(oval(t0, 0.1), 0.068), v3(oval(t1, 0.1), 0.068), v3(oval(t1, 1.5), 0.068), v3(oval(t0, 1.5), 0.068), 0xc4c7c9, 0.0, 0.0, Vector3.UP)
		lm.flat.add_tri(v3(C, 0.078), v3(oval(t0, 0.1), 0.078), v3(oval(t1, 0.1), 0.078), ICE_FLAT, 0.0, 0.0, Vector3.UP)
		lm.prop.add_tri(v3(C, 0.105), v3(oval(t0), 0.105), v3(oval(t1), 0.105), ICE, 1.22, 0.5, Vector3.UP)
		# the ice is a floor: the player stands on the sheet, a 10 cm step up at the gate
		lm.collide.append_array([v3(C, 0.105), v3(oval(t0), 0.105), v3(oval(t1), 0.105), v3(C, 0.105), v3(oval(t1), 0.105), v3(oval(t0), 0.105)])


func _boards() -> void:
	# the board's centre line: the oval 6 cm out, from the gate's north post round by north, east and south to its
	# south post, cut into equal panels of about 1.75 m
	var pad := 0.06
	var half_gap := asin(GATE * 0.5 / (B + pad))
	var dense := PackedVector2Array()
	var steps := 720
	for i in steps + 1:
		dense.append(oval(lerpf(PI + half_gap, 3.0 * PI - half_gap, float(i) / steps), pad))
	var total := 0.0
	for i in steps:
		total += dense[i].distance_to(dense[i + 1])
	var panels := int(round(total / 1.75))
	var pts := PackedVector2Array([dense[0]])
	var acc := 0.0
	var want := total / panels
	for i in steps:
		var seg := dense[i].distance_to(dense[i + 1])
		while acc + seg >= want * pts.size() - 1e-4 and pts.size() < panels:
			pts.append(dense[i].lerp(dense[i + 1], (want * pts.size() - acc) / seg))
		acc += seg
	pts.append(dense[steps])
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		bar(lm.prop, a, b, 0.12, 0.0, 0.56, WHITE)
		bar(lm.prop, a, b, 0.16, 0.0, 0.17, KICK)
		bar(lm.prop, a, b, 0.07, 1.04, 1.1, WHITE)
		lm.glass.add_quad(v3(a, 0.56), v3(b, 0.56), v3(b, 1.04), v3(a, 1.04), 0xc4d8e2)
		lm.glass.add_quad(v3(b, 0.56), v3(a, 0.56), v3(a, 1.04), v3(b, 1.04), 0xc4d8e2)
	for i in pts.size():
		var gate := i == 0 or i == pts.size() - 1
		lm.prop.add_cyl(v3(pts[i], 0.56 if not gate else 0.0), v3(pts[i], 1.1 if not gate else 1.3), 0.04 if not gate else 0.08,
			0.04 if not gate else 0.08, WHITE if not gate else KICK, 4 if not gate else 6)


## The skate-rental kiosk: a small flat-roofed hut, 2.2 x 3.0 m, its serving window on the south end (towards the
## gate), its door on the west side.
func _kiosk() -> void:
	var p := lm.prop
	var k := KIOSK
	gbox(p, k, 1.25, Vector3(1.1, 1.25, 1.5), 0x39424a)
	gbox(p, k, 2.58, Vector3(1.45, 0.08, 1.85), 0xe6e8e8)                          # the roof slab, overhanging
	p.collide = false
	gbox(p, k + V * 1.505, 1.62, Vector3(0.85, 0.42, 0.012), 0xf3e3b6, 0.9, 1.0)   # the lit serving window
	gbox(p, k + V * 1.64, 1.12, Vector3(0.95, 0.03, 0.16), WHITE)                  # its counter
	gbox(p, k - U * 1.105, 1.05, Vector3(0.012, 1.0, 0.45), 0x2a3138)              # the door
	# coloured lights along the roof edge
	var pink := 0xff4f9c
	gbox(p, k + U * 1.47, 2.5, Vector3(0.02, 0.035, 1.85), pink, 1.9, 1.0)
	gbox(p, k - U * 1.47, 2.5, Vector3(0.02, 0.035, 1.85), pink, 1.9, 1.0)
	gbox(p, k + V * 1.87, 2.5, Vector3(1.45, 0.035, 0.02), pink, 1.9, 1.0)
	gbox(p, k - V * 1.87, 2.5, Vector3(1.45, 0.035, 0.02), pink, 1.9, 1.0)
	p.collide = true
	lm.sign("Skate Rental", v3(k + V * 1.52, 2.24), atan2(V.x, V.y), 0.24, Color("#f4f1e6"))
	lm.sign("Skate Rental", v3(k + U * 1.12, 1.9), atan2(U.x, U.y), 0.3, Color("#f4f1e6"))


## The heated tent: a white marquee, 3.5 x 6.0 m, its ridge along the grid's north-south, its door towards the gate.
func _tent() -> void:
	var p := lm.prop
	var t := TENT
	var hu := 1.75                         # half its width (grid east-west)
	var hv := 3.0                          # half its length
	var eave := 2.3
	var ridge := 3.45
	var cloth := 0xf5f5f1
	var lit := 0.3                         # the cloth glows a little at night: the tent is lit inside
	lm.flat.add_quad(v3(t - U * hu - V * hv, 0.07), v3(t + U * hu - V * hv, 0.07), v3(t + U * hu + V * hv, 0.07), v3(t - U * hu + V * hv, 0.07), 0x6b6f72, 0.0, 0.0, Vector3.UP)
	# walls: west side and both ends closed; the east side open in the middle (a 1.8 m door)
	gbox(p, t - U * hu, eave * 0.5, Vector3(0.02, eave * 0.5, hv), cloth, lit)
	for e: float in [-1.0, 1.0]:
		gbox(p, t + V * (hv * e), eave * 0.5, Vector3(hu, eave * 0.5, 0.02), cloth, lit)
		gbox(p, t + U * hu + V * ((hv + 0.9) * 0.5 * e), eave * 0.5, Vector3(0.02, eave * 0.5, (hv - 0.9) * 0.5), cloth, lit)
		# the gable above each end wall, seen from both sides
		var g0 := v3(t - U * hu + V * (hv * e), eave)
		var g1 := v3(t + U * hu + V * (hv * e), eave)
		var g2 := v3(t + V * (hv * e), ridge)
		p.add_tri(g0, g1, g2, cloth, lit, 0.0, Vector3(V.x, 0, V.y) * e)
		p.add_tri(g0, g1, g2, 0xdedfda, lit, 1.0, Vector3(V.x, 0, V.y) * -e)
	gbox(p, t + U * hu, eave - 0.14, Vector3(0.02, 0.14, 0.9), cloth, lit)           # the valance over the door
	# the roof: two slopes, seen from above and from inside
	for e: float in [-1.0, 1.0]:
		var a := v3(t + U * (hu * e) - V * hv, eave)
		var b := v3(t + U * (hu * e) + V * hv, eave)
		var c := v3(t + V * hv, ridge)
		var d := v3(t - V * hv, ridge)
		var up := (Vector3(U.x, 0, U.y) * e * (ridge - eave) + Vector3.UP * hu).normalized()
		p.add_quad(a, b, c, d, 0xfbfbf8, lit * 0.6, 0.0, up)
		p.add_quad(a, b, c, d, 0xdedfda, lit, 1.0, -up)
	# posts at the corners, the door and the middle of the back
	for q in [t - U * hu - V * hv, t + U * hu - V * hv, t + U * hu + V * hv, t - U * hu + V * hv, t + U * hu - V * 0.9, t + U * hu + V * 0.9, t - U * hu]:
		p.add_cyl(v3(q, 0.0), v3(q, eave), 0.045, 0.045, 0xd9dbdb, 4)
	# inside: a counter along the back, two standing tables, a heater
	gbox(p, t - U * (hu - 0.55), 0.53, Vector3(0.3, 0.53, 1.8), 0x2d4a3a)
	gbox(p, t - U * (hu - 0.55), 1.08, Vector3(0.36, 0.025, 1.88), 0xd8c7a2)
	for e: float in [-1.0, 1.0]:
		var q := t + U * 0.55 + V * (1.8 * e)
		p.add_cyl(v3(q, 0.0), v3(q, 1.05), 0.035, 0.035, 0x3a3d40, 4, 0.0, 0.0, false)
		p.add_cyl(v3(q, 1.05), v3(q, 1.09), 0.33, 0.33, 0xd8c7a2, 8)
	var h := t - U * 0.2
	p.add_cyl(v3(h, 0.0), v3(h, 1.9), 0.05, 0.05, 0x8d9195, 5)
	p.add_cyl(v3(h, 1.9), v3(h, 2.05), 0.1, 0.36, 0x8d9195, 8)
	p.add_cyl(v3(h, 1.72), v3(h, 1.9), 0.12, 0.12, 0xffb060, 6, 1.7, 1.0, false)
	lm.sign("Cheer Garden", v3(t + U * (hu + 0.03), eave - 0.14), atan2(U.x, U.y), 0.2, Color("#1f5c3c"))
