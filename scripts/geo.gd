class_name Geo
## The one coordinate conversion for the whole game.
##
## Source data (data/world.json from the three.js game) is in decimetres, +x east, +z south,
## projected from lat/lon with a flat local projection around ORIGIN (tools/build_world.py):
##     x_m = (lon - LON0) * KX        KX = 111320 * cos(LAT0)  metres per degree of longitude
##     z_m = -(lat - LAT0) * KZ       KZ = 110574              metres per degree of latitude
## Godot world space: metres, +x east, +y up, +z south (so north is -z, Godot's "forward").
##
## Everything that places anything on the map calls to_world(). Nothing else divides by 10
## or multiplies by KX/KZ.

const LAT0 := 41.5025
const LON0 := -81.6752
const KX := 83370.53224677072   # 111320 * cos(41.5025°), world.json "k"[0]; checked in tests
const KZ := 110574.0

enum Unit { DM, M, LATLON }


## The conversion. `a`,`b` are (x, z) in decimetres or metres, or (lat, lon) in degrees.
## Returns a Godot position in metres at height `y` metres.
static func to_world(a: float, b: float, unit: Unit = Unit.DM, y: float = 0.0) -> Vector3:
	match unit:
		Unit.DM:
			return Vector3(a * 0.1, y, b * 0.1)
		Unit.M:
			return Vector3(a, y, b)
		_:  # LATLON: a = lat, b = lon
			return Vector3((b - LON0) * KX, y, -(a - LAT0) * KZ)


## Inverse, for the HUD map, weather lookups and debugging. Returns [lat, lon] as doubles
## (a Vector2 is 32-bit and would lose ~0.4 m at this latitude).
static func to_latlon(p: Vector3) -> PackedFloat64Array:
	return PackedFloat64Array([LAT0 - p.z / KZ, LON0 + p.x / KX])


## A flat [x0, z0, x1, z1, ...] decimetre array (world.json rings and lines) -> world points.
static func ring(flat: Array, y: float = 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(flat.size() / 2)
	for i in out.size():
		out[i] = to_world(flat[2 * i], flat[2 * i + 1], Unit.DM, y)
	return out


## Same ring as 2D (x, z) points, for polygon triangulation.
static func ring2d(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(flat.size() / 2)
	for i in out.size():
		var p := to_world(flat[2 * i], flat[2 * i + 1])
		out[i] = Vector2(p.x, p.z)
	return out
