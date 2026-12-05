extends RefCounted
## Downtown street lamps. Placed by rule (the map has 31 lamp nodes for the whole of downtown): one every 34 m along
## each curbed street, alternating sides, 1.1 m behind the curb, never inside a building; plus the lamps OSM does
## map. A plain dark pole with an arm and a head that glows at night, and a pool of light on the ground at night.
## "Placed by rule" in docs/downtown/report.md: the real poles differ street by street.
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const Flora := preload("res://tools/downtown/outdoor/dt_flora.gd")

const GAP := 34.0
const CLASSES := ["primary", "secondary", "tertiary", "residential", "unclassified", "living_street"]


func build(o) -> void:
	var k := PropKit.new()
	k.collide = false                  # a 14 cm pole: not worth a collider each
	k.add_cyl(Vector3.ZERO, Vector3(0, 8.2, 0), 0.11, 0.07, 0x2a2f33, 6)
	k.add_cyl(Vector3(0, 8.1, 0), Vector3(1.5, 8.5, 0), 0.05, 0.04, 0x2a2f33, 5)
	k.add_box(Vector3(1.75, 8.47, 0), Vector3(0.34, 0.07, 0.14), 0x2a2f33)
	k.add_box(Vector3(1.75, 8.39, 0), Vector3(0.26, 0.02, 0.10), 0xece8de, Basis(), 1.0, 1.0)
	var lamp := k.mesh(load("res://world/materials/prop_noshadow.tres"))
	var pool := QuadMesh.new()
	pool.size = Vector2(22, 22)
	pool.orientation = PlaneMesh.FACE_Y
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/lamp_pool.gdshader")
	pool.material = pm
	o.shadows("dt_lamp_pools", false)
	o.shadows("dt_lamps", false)
	var clear: Array = Flora.clearings("clear_lamps")
	var r := PropKit.Rng.new(505)
	var n := 0
	for road in o.world.roads:
		if road.k != "road" or not CLASSES.has(road.get("c", "")) or road.w < 6.0 or road.has("br"):
			continue
		var pts := Geo.ring(road.p)
		var d0 := r.next() * GAP
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var len := a.distance_to(b)
			if len < 1e-3:
				continue
			var d := d0
			while d < len:
				var u := d / len
				var side := 1.0 if n % 2 == 1 else -1.0
				var off: float = (road.w / 2.0 + 1.1) * side
				var dir := Vector2(b.x - a.x, b.z - a.z) / len
				var x := a.x + (b.x - a.x) * u - dir.y * off
				var z := a.z + (b.z - a.z) * u + dir.x * off
				if o.building_at(x, z).is_empty() and not Flora._cleared(clear, x, z):
					# the arm reaches over the road: local +x points back toward the centre line
					var yaw := atan2(dir.x * side, -dir.y * side) + PI * 0.5
					o.instance("dt_lamps", lamp, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z)))
					o.instance("dt_lamp_pools", pool, Transform3D(Basis(), Vector3(x - dir.y * -side * 1.7, 0.05, z + dir.x * -side * 1.7)))
					n += 1
				d += GAP
			d0 = d - len
	var mapped := 0
	for i in range(0, o.world.lamps.size(), 2):
		var p := Geo.to_world(o.world.lamps[i], o.world.lamps[i + 1])
		if Flora._cleared(clear, p.x, p.z):          # the landmark here draws its own lamps
			continue
		o.instance("dt_lamps", lamp, Transform3D(Basis(), p))
		o.instance("dt_lamp_pools", pool, Transform3D(Basis(), p + Vector3(0, 0.05, 0)))
		mapped += 1
	print("dt_lamps: %d by rule, %d mapped" % [n, mapped])
