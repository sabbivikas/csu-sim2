extends SceneTree
## godot --headless --path . --script res://tests/test_geo.gd
## Checks Geo.to_world against the old project's projection and its world.json.

var failed := 0


func check(name: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  " + detail))
	if not ok:
		failed += 1


func _init() -> void:
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	check("origin matches world.json", is_equal_approx(w.origin[0], Geo.LAT0) and is_equal_approx(w.origin[1], Geo.LON0))
	check("KX matches world.json k[0]", absf(w.k[0] - Geo.KX) < 1e-6, str(w.k[0], " vs ", Geo.KX))
	check("KX = 111320 cos(lat0)", absf(111320.0 * cos(deg_to_rad(Geo.LAT0)) - Geo.KX) < 1e-6)
	check("KZ matches world.json k[1]", absf(w.k[1] - Geo.KZ) < 1e-6)

	# Origin maps to (0,0,0); north is -z, east is +x.
	check("origin -> 0", Geo.to_world(Geo.LAT0, Geo.LON0, Geo.Unit.LATLON).length() < 1e-6)
	check("north is -z", Geo.to_world(Geo.LAT0 + 0.001, Geo.LON0, Geo.Unit.LATLON).z < 0)
	check("east is +x", Geo.to_world(Geo.LAT0, Geo.LON0 + 0.001, Geo.Unit.LATLON).x > 0)

	# Decimetres -> metres.
	check("dm -> m", Geo.to_world(123, -456).is_equal_approx(Vector3(12.3, 0, -45.6)))

	# The bbox corners from world.json, converted both ways, agree to < 1 mm.
	var bb: Array = w.bbox  # [S, W, N, E]
	for c in [[bb[0], bb[1]], [bb[2], bb[3]], [bb[0], bb[3]], [bb[2], bb[1]]]:
		var p := Geo.to_world(c[0], c[1], Geo.Unit.LATLON)
		var back := Geo.to_latlon(p)
		# Vector3 positions are 32-bit: ~0.1 mm at 1 km from the origin, i.e. ~1e-9 deg.
		var err_m := maxf(absf(back[0] - c[0]) * Geo.KZ, absf(back[1] - c[1]) * Geo.KX)
		check("round trip %s (err %.5f m)" % [c, err_m], err_m < 0.001, str(back))

	# A real check against something known: Cleveland State's campus outline must sit inside the bbox
	# and around the origin (the campus centre the old game chose).
	var campus := Geo.ring2d(w.campus)
	var mn := Vector2(INF, INF)
	var mx := -mn
	for p in campus:
		mn = mn.min(p)
		mx = mx.max(p)
	print("campus outline extent (m): ", mn, " .. ", mx)
	check("campus outline brackets the origin", mn.x < 0 and mx.x > 0 and mn.y < 0 and mx.y > 0)
	var sw := Geo.to_world(bb[0], bb[1], Geo.Unit.LATLON)
	var ne := Geo.to_world(bb[2], bb[3], Geo.Unit.LATLON)
	check("campus inside bbox", mn.x > sw.x and mx.x < ne.x and mn.y > ne.z and mx.y < sw.z)
	print("bbox in metres: x %.1f..%.1f, z %.1f..%.1f" % [sw.x, ne.x, ne.z, sw.z])

	# Independent check: raw OSM node lat/lons (old data/osm.json) vs the decimetre points the old
	# pipeline wrote to world.json. They must agree to the 1 dm rounding (+ simplification keeps endpoints).
	var fx: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/osm_nodes_fixture.json"))
	var worst := 0.0
	for f in fx:
		var a := Geo.to_world(f.lat, f.lon, Geo.Unit.LATLON)
		var b := Geo.to_world(f.dm[0], f.dm[1])
		worst = maxf(worst, Vector2(a.x - b.x, a.z - b.z).length())
	check("%d OSM nodes match world.json (worst %.3f m)" % [fx.size(), worst], worst <= 0.071)

	print("RESULT: ", "OK" if failed == 0 else "%d FAILED" % failed)
	quit(failed)
