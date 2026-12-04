extends RefCounted
## Vehicle models for traffic (scripts/features/traffic.gd): boxes merged into one ArrayMesh per model, as the
## three.js game built them (src/traffic.js GEO), nose toward +z, wheels on the ground. Generic shapes and colours:
## no brand, no logo, no lettering anywhere.
##   sedan, suv, pickup, van, truck, citybus: the old game's shapes and colours (no reference: generic vehicles).
##   healthline: re-made from photos viewed 3 Dec 2026 (research/traffic-2026-12-03.md): RTA's current HealthLine
##     vehicle is a 60 ft (about 18.3 m) articulated bus, navy front, roof and upper body, a brighter blue band
##     along the roof line, silver-grey lower body with a thin white line, a dark window band, grey bellows, a
##     roof fairing (CNG tanks) over the front section; doors on both sides (two in the front section, one in the
##     rear). Approximate: proportions are by eye from side photos; no lettering, no sponsor or RTA marks.
## Part colours travel in UV2 (r, g) and UV.y (b), linear, not in COLOR: in a MultiMesh the Compatibility
## renderer multiplies COLOR by instance data (probe: tools/traffic/probe_colors.gd).
## Part kinds (UV.x) are explained in scripts/traffic/vehicle.gdshader.

const FIXED := 0
const PAINT := 1
const HEAD := 2
const TAIL := 3
const SIG_L := 4
const SIG_R := 5
const DOOR := 6

const GLASS := 0x2a3440
const TYRE := 0x141416

## length, half width, engine pull (m/s²): src/traffic.js SPEC (the HealthLine at its real 18.3 m)
const SPEC := {
	"sedan": [4.5, 0.95, 1.9], "suv": [4.8, 1.0, 1.8], "pickup": [5.5, 1.0, 1.7], "van": [5.3, 1.03, 1.5],
	"truck": [7.6, 1.2, 1.1], "citybus": [12.0, 1.3, 0.95], "healthline": [18.3, 1.3, 0.9],
}
## Where the HealthLine's platform-side doors are (z of each door's centre, nose +z).
const HL_DOORS := [7.9, 2.4, -5.2]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var xf := Transform3D()          # applied to every part added (garage mouths are built turned and placed)


static func lin(hex: int) -> Color:
	return Color.hex((hex << 8) | 0xff).srgb_to_linear()


## A box w wide (x), h tall (y), d long (z), centred at (x, y, z).
func part(w: float, h: float, d: float, x: float, y: float, z: float, hex: int, kind := FIXED) -> void:
	var c := Vector3(x, y, z)
	var e := Vector3(w, h, d) * 0.5
	var col := lin(hex)
	# six faces, clockwise seen from outside (Godot front faces)
	var faces := [
		[Vector3(1, 0, 0), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)],
		[Vector3(-1, 0, 0), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)],
		[Vector3(0, 1, 0), Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)],
		[Vector3(0, -1, 0), Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)],
		[Vector3(0, 0, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, -1, 1)],
		[Vector3(0, 0, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1)],
	]
	for f in faces:
		var q := [c + e * f[1], c + e * f[2], c + e * f[3], c + e * f[4]]
		for k in [0, 2, 1, 0, 3, 2]:      # counter-clockwise above, reversed: Godot front faces are clockwise
			_v.append(xf * q[k])
			_n.append((xf.basis * f[0]).normalized())
			_uv.append(Vector2(kind, col.b))
			_uv2.append(Vector2(col.r, col.g))


## Head, tail and signal lamps for a body w wide whose nose is at +z = f and tail at -z = b, lamps at height y.
func lamps(w: float, f: float, b: float, y: float) -> void:
	part(0.34, 0.16, 0.08, -w / 2 + 0.3, y, f, 0xf4f1e0, HEAD); part(0.34, 0.16, 0.08, w / 2 - 0.3, y, f, 0xf4f1e0, HEAD)
	part(0.3, 0.16, 0.08, -w / 2 + 0.28, y, -b, 0x7a1512, TAIL); part(0.3, 0.16, 0.08, w / 2 - 0.28, y, -b, 0x7a1512, TAIL)
	part(0.14, 0.14, 0.09, w / 2 - 0.08, y, f - 0.02, 0xb9801e, SIG_L); part(0.14, 0.14, 0.09, w / 2 - 0.08, y, -b + 0.02, 0xb9801e, SIG_L)
	part(0.14, 0.14, 0.09, -w / 2 + 0.08, y, f - 0.02, 0xb9801e, SIG_R); part(0.14, 0.14, 0.09, -w / 2 + 0.08, y, -b + 0.02, 0xb9801e, SIG_R)


func wheels(x: float, zs: Array, r := 0.62) -> void:
	for z in zs:
		part(0.24, r, r, -x, r / 2, z, TYRE); part(0.24, r, r, x, r / 2, z, TYRE)


func mesh(mat: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	return m


static func build(kind: String, mat: Material) -> ArrayMesh:
	var k = load("res://scripts/traffic/vehicles.gd").new()
	match kind:
		"sedan":
			k.part(1.8, 0.62, 4.5, 0, 0.55, 0, 0xffffff, PAINT); k.part(1.62, 0.52, 2.3, 0, 1.12, -0.25, GLASS); k.part(1.66, 0.08, 2.1, 0, 1.40, -0.25, 0xffffff, PAINT)
			k.part(1.82, 0.2, 0.1, 0, 0.36, 2.22, 0x1c1d20); k.lamps(1.8, 2.26, 2.26, 0.66); k.wheels(0.86, [1.45, -1.45])
		"suv":
			k.part(1.92, 0.8, 4.8, 0, 0.72, 0, 0xffffff, PAINT); k.part(1.76, 0.62, 3.0, 0, 1.43, -0.45, GLASS); k.part(1.8, 0.08, 2.9, 0, 1.76, -0.45, 0xffffff, PAINT)
			k.part(1.94, 0.22, 0.1, 0, 0.42, 2.38, 0x1c1d20); k.lamps(1.92, 2.41, 2.41, 0.88); k.wheels(0.92, [1.5, -1.5], 0.74)
		"pickup":
			k.part(1.95, 0.75, 5.5, 0, 0.74, 0, 0xffffff, PAINT); k.part(1.78, 0.62, 1.9, 0, 1.42, 0.55, GLASS); k.part(1.82, 0.08, 1.8, 0, 1.75, 0.55, 0xffffff, PAINT)
			k.part(1.7, 0.06, 1.9, 0, 1.13, -1.6, 0x1b1c1e); k.part(1.97, 0.22, 0.1, 0, 0.44, 2.73, 0x1c1d20); k.lamps(1.95, 2.76, 2.76, 0.9); k.wheels(0.94, [1.75, -1.7], 0.78)
		"van":
			k.part(1.98, 1.5, 5.3, 0, 1.08, 0, 0xffffff, PAINT); k.part(1.84, 0.6, 1.2, 0, 1.5, 2.08, GLASS); k.part(2.0, 0.5, 1.0, 0, 1.5, 1.4, GLASS)
			k.part(2.0, 0.22, 0.1, 0, 0.42, 2.63, 0x1c1d20); k.lamps(1.98, 2.66, 2.66, 0.8); k.wheels(0.95, [1.7, -1.6], 0.7)
		"truck":
			k.part(2.3, 2.3, 5.2, 0, 1.85, -1.1, 0xf1f0ea); k.part(2.1, 1.3, 1.9, 0, 1.2, 2.75, 0xffffff, PAINT); k.part(1.96, 0.6, 0.1, 0, 1.5, 3.7, GLASS)
			k.part(2.12, 0.5, 1.2, 0, 1.45, 2.9, GLASS); k.part(2.1, 0.3, 7.0, 0, 0.55, 0, 0x26282b); k.lamps(2.1, 3.73, 3.73, 0.75); k.wheels(1.02, [2.7, -2.3], 0.9)
		"citybus":
			k.part(2.55, 2.3, 12, 0, 1.55, 0, 0xffffff, PAINT); k.part(2.58, 0.95, 11.2, 0, 2.0, 0, 0x1f2a33); k.part(2.4, 1.2, 0.1, 0, 2.0, 6.0, 0x1f2a33)
			k.part(2.57, 0.2, 11.8, 0, 0.68, 0, 0x2f6f9a); k.lamps(2.55, 6.03, 6.03, 0.72); k.wheels(1.15, [3.9, -3.4], 0.95)
		"healthline":
			_healthline(k)
	return k.mesh(mat)


## The HealthLine: rear section z -9.15..-2.05, bellows -2.05..-1.45, front section -1.45..9.15.
static func _healthline(k) -> void:
	const NAVY := 0x1d2442
	const BLUE := 0x34479a
	const SILVER := 0x9a9ea4
	const WIN := 0x161b24
	const W := 2.55
	for s in [[-5.6, 7.1], [3.85, 10.6]]:                      # [centre z, length] of each section
		var z: float = s[0]
		var l: float = s[1]
		k.part(W, 2.6, l, 0, 1.65, z, NAVY)                     # body shell, navy
		k.part(W + 0.02, 0.9, l - 0.1, 0, 0.8, z, SILVER)        # silver-grey lower body
		k.part(W + 0.03, 0.05, l - 0.1, 0, 1.27, z, 0xe9ebee)   # the thin white line
		k.part(W + 0.02, 1.05, l - 0.3, 0, 1.85, z, WIN)         # dark window band
		k.part(W - 0.1, 0.22, l - 0.2, 0, 3.02, z, BLUE)          # the blue band along the roof line
	k.part(2.4, 2.45, 0.6, 0, 1.6, -1.75, 0x6f7378)              # bellows
	k.part(2.2, 0.36, 6.5, 0, 3.25, 4.6, NAVY)                   # roof fairing over the front section
	# Front: navy face, big dark windscreen, a plain unlit destination strip (no text), black bumper.
	k.part(2.4, 1.35, 0.08, 0, 1.95, 9.16, WIN)
	k.part(1.9, 0.22, 0.08, 0, 2.78, 9.17, 0x3b4a3a)
	k.part(2.56, 0.32, 0.18, 0, 0.42, 9.1, 0x15171b)
	k.part(2.4, 1.2, 0.08, 0, 1.95, -9.16, WIN)                   # rear window
	# Doors: dark glass panels on the kerb side (fixed), and on the platform side the openings shown while open.
	for z in HL_DOORS:
		k.part(0.04, 2.0, 1.25, -W / 2 - 0.02, 1.35, z, 0x30363e)
		k.part(0.04, 2.0, 1.25, W / 2 + 0.02, 1.35, z, 0x30363e)
		k.part(0.06, 2.0, 1.25, W / 2 + 0.04, 1.35, z, 0x0c0d10, DOOR)
	k.lamps(W, 9.17, 9.17, 0.72)
	k.wheels(1.15, [6.8, 0.2, -6.4], 0.95)
