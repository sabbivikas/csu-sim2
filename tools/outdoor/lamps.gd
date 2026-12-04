extends RefCounted
## Lamps along campus paths, as the three.js game placed them (src/world.js): every 26 m along each footpath,
## alternating sides 0.9 m beyond its edge, inside the campus, never inside a building, at most 380. A dark post, a
## globe that glows at night, and a warm pool of light on the ground at night.
## Placed by rule, not from a survey of the real lamps: reference-index.md lists them as "placed by rule".
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

const GAP := 26.0
const MAX_LAMPS := 380


func build(o) -> void:
	var k := PropKit.new()
	k.add_cyl(Vector3.ZERO, Vector3(0, 3.5, 0), 0.09, 0.06, 0x2a2f33, 6)
	k.add_sphere(Vector3(0, 3.65, 0), 0.24, 0xece8de, 1.0, 1.0)
	# The prop look, but lamp posts receive no shadows, as in the three.js game (world.js: lamps.castShadow only).
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/prop.gdshader")
	mat.set_shader_parameter("receive_shadows", false)
	ResourceSaver.save(mat, "res://world/materials/prop_noshadow.tres")
	mat.take_over_path("res://world/materials/prop_noshadow.tres")
	var lamp := k.mesh(mat)
	var pool := QuadMesh.new()
	pool.size = Vector2(15, 15)
	pool.orientation = PlaneMesh.FACE_Y
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/lamp_pool.gdshader")
	pool.material = pm
	o.shadows("LampPools", false)
	var r := PropKit.Rng.new(5)
	var n := 0
	for road in o.world.roads:
		if road.k != "walk":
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
				var off: float = (road.w / 2.0 + 0.9) * side      # world.json road widths are metres
				var x := a.x + (b.x - a.x) * u - (b.z - a.z) / len * off
				var z := a.z + (b.z - a.z) * u + (b.x - a.x) / len * off
				if n < MAX_LAMPS and o.in_campus(x, z) and o.building_at(x, z).is_empty():
					o.instance("Lamps", lamp, Transform3D(Basis(), Vector3(x, 0, z)))
					o.instance("LampPools", pool, Transform3D(Basis(), Vector3(x, 0.05, z)))
					n += 1
				d += GAP
			d0 = d - len
	print("lamps: ", n)
