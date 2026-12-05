extends "res://tools/test/physics_test.gd"
## Screenshots for the furniture check (owner, 4 Dec 2026): The Lumen's leasing desk from three sides, a housing unit
## (bedroom side and kitchen side) and a restaurant, from a free camera, into shots/interiors_check_2026-12-04/.
## Windowed: godot --path . --resolution 1280x720 -- --tour=shots --tour-script=res://tools/test/interiors_check_shots.gd

const OUT := "res://shots/interiors_check_2026-12-04/%s.jpg"
var cam: Camera3D


func _v(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	cam = Camera3D.new()
	cam.fov = 70.0
	main.add_child(cam)
	var shots := []
	var hb: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/housing.json"))
	# The Lumen's lobby frame from the manifest: street = W(0, 0, -1.6), lobby = W(0, 0, 3.0), office = W(-2.4, 0, 2.6).
	var st := Vector3.ZERO
	var lb := Vector3.ZERO
	for d in hb.doors:
		if d.building == "lumen":
			st = _v(d.street); lb = _v(d.lobby)
	var off := Vector3.ZERO
	for o in hb.offices:
		if o.kind == "lumen":
			off = _v(o.at)
	var vd := (lb - st) / 4.6
	var o0 := lb - vd * 3.0
	var ud := (o0 + vd * 2.6 - off) / 2.4
	var W := func(u: float, y: float, v: float) -> Vector3: return o0 + ud * u + vd * v + Vector3(0, y, 0)
	shots.append(["lumen_leasing_a", W.call(2.2, 1.6, 0.9), W.call(-2.6, 0.9, 3.6)])
	shots.append(["lumen_leasing_b", W.call(1.6, 1.6, 6.4), W.call(-2.6, 1.0, 3.4)])
	shots.append(["lumen_leasing_c", W.call(-0.4, 1.7, 6.6), W.call(-3.0, 0.8, 3.0)])
	# A housing unit: The Edge's model unit, from its door and from inside looking back.
	for k in hb.homes:
		var h: Dictionary = hb.homes[k]
		if str(h.building) == "edge":
			var dr := _v(h.door)
			var at := _v(h.at)
			var inn := Vector3(at.x - dr.x, 0, at.z - dr.z).normalized()
			var side := Vector3(-inn.z, 0, inn.x)
			# (bed and kitchen places: from the furniture record, world/furniture/in_HOUSING_*.bin)
			shots.append(["unit_edge_bedroom", Vector3(-338.5, at.y + 1.7, 173.0), Vector3(-336.7, at.y + 0.4, 175.0)])
			shots.append(["unit_edge_kitchen", Vector3(-335.2, at.y + 1.6, 167.0), Vector3(-338.6, at.y + 0.8, 167.6)])
			shots.append(["unit_edge_c", at + inn * 2.5 + Vector3(0, 1.6, 0), dr + Vector3(0, 0.8, 0)])
			break
	var rs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/manifest_parts/restaurants.json"))
	var vw: Array = rs.views.bombay
	shots.append(["restaurant_bombay", Vector3(vw[0], vw[1], vw[2]), Vector3(vw[3], vw[4], vw[5])])
	# Bombay Chaat's columns (round, bronze-gold leaf: research/interiors-photos-2026-12-04.md), nearer
	var bv0 := Vector3(vw[0], vw[1], vw[2])
	var bv1 := Vector3(vw[3], vw[4], vw[5])
	shots.append(["restaurant_bombay_columns", bv0 + (bv1 - bv0) * 0.35 + Vector3(0, -0.2, 0), bv1 + Vector3(0, 0.3, 0)])
	var vw2: Array = rs.views.dunkin
	var d0 := Vector3(vw2[0], vw2[1], vw2[2])
	var d1 := Vector3(vw2[3], vw2[4], vw2[5])
	shots.append(["restaurant_dunkin", d0 + (d1 - d0).normalized() * 1.5, d1])      # past the glass by the door
	var only := OS.get_environment("SHOTS_ONLY")      # e.g. restaurant_bombay
	for s in shots:
		if only != "" and not String(s[0]).begins_with(only):
			continue
		var p: Vector3 = s[1]
		await _go(p, "")
		player.frozen = true
		var back := (p - Vector3(s[2])); back.y = 0.0
		player.global_position = p - Vector3(0, 1.6, 0) + back.normalized() * 0.7      # behind the camera
		main.interiors.set_inside(true)
		cam.global_position = p
		cam.look_at(s[2], Vector3.UP)
		cam.make_current()
		await _frames(30)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		img.save_jpg(ProjectSettings.globalize_path(OUT % s[0]), 0.85)
		print("SHOT %s" % s[0])
	get_tree().quit()
