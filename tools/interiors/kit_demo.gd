extends SceneTree
## A sample classroom and corridor dressed with the furnishing kit (tools/interiors/kit.gd), for screenshots and as a
## worked example. NOT a real CSU room and not in the manifest: world/chunks/in_kitdemo.scn is only for looking at.
##   godot --headless --path . --script res://tools/interiors/kit_demo.gd             # bake + print counts
##   godot --path . --resolution 1280x720 --script res://tools/interiors/kit_demo.gd -- --shots   # + shots/kit/*.png
## The room sits at the world origin (x 0..9, z 0..7, the corridor z -3..0), far from anything streamed.
const Kit := preload("res://tools/interiors/kit.gd")

const SHOTS := [   # name, camera, target
	["room", Vector3(8.6, 1.6, 6.6), Vector3(1.0, 1.1, 0.3)],
	["windows", Vector3(1.0, 1.6, 0.8), Vector3(8.0, 1.2, 7.0)],
	["corridor", Vector3(8.7, 1.6, -1.5), Vector3(0.0, 1.3, -1.6)],
	["door", Vector3(5.6, 1.5, -2.6), Vector3(7.9, 1.2, 0.0)],
]

var _root: Node3D
var _cam: Camera3D
var _frame := 0
var _shot := 0
var _shots := false


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var K := Kit.new()
	_build(K)
	_root = Node3D.new()
	_root.name = "in_kitdemo"
	K.attach(_root)
	_root.set_meta("zones", [{"poly": PackedVector2Array([Vector2(0, -3), Vector2(9, -3), Vector2(9, 7), Vector2(0, 7)]),
		"y0": 0.0, "y1": 3.0, "text": "Kit demo room (not a real place)", "open": false}])
	_root.set_meta("rooms", [{"num": "DEMO 101", "building": "DEMO", "poly": PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(9, 7), Vector2(0, 7)]),
		"y0": 0.0, "y1": 3.0, "seats": 16, "kind": "classroom"}])
	var ps := PackedScene.new()
	ps.pack(_root)
	var err := ResourceSaver.save(ps, "res://world/chunks/in_kitdemo.scn", ResourceSaver.FLAG_COMPRESS)
	print("KITDEMO saved=%d tris=%d (opaque %d, glass %d) collision=%d labels=%d props=%s in %d ms" % [err, K.tris(),
		K.k.v.size() / 3, K.g.v.size() / 3, K.faces.size() / 3, K.labels.size(),
		str(K.multi.keys().map(func(n): return "%s x%d" % [n, K.multi[n][1].size()])), Time.get_ticks_msec() - t0])
	_shots = "--shots" in OS.get_cmdline_user_args()
	if not _shots:
		_root.free()
		quit()
		return
	root.add_child(_root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	root.add_child(env)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	root.add_child(_cam)
	_place(0)


func _place(i: int) -> void:
	var s: Array = SHOTS[i]
	_cam.look_at_from_position(s[1], s[2])
	_cam.current = true


func _process(_d: float) -> bool:
	if not _shots:
		return false
	_frame += 1
	if _frame < 8:
		return false
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots/kit"))
	var path := "res://shots/kit/%s.png" % SHOTS[_shot][0]
	img.save_png(ProjectSettings.globalize_path(path))
	print("KITDEMO shot ", path)
	_shot += 1
	if _shot >= SHOTS.size():
		quit()
		return true
	_frame = 0
	_place(_shot)
	return false


func _build(K) -> void:
	var y := 0.0
	var H := 3.0
	# --- classroom: x 0..9, z 0..7 ---
	var room := PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(9, 7), Vector2(0, 7)])
	K.flooring(room, y, "carpet", Kit.CARPET_CHARCOAL)
	K.ceiling(room, H, "lay_in_led")
	var a := Vector2(0, 0); var b := Vector2(9, 0)              # corridor wall (room on its +z side)
	K.wall(a, b, y, H, Kit.WALL_WHITE, [Kit.opening(7.5, 0.91, y, 2.13)])
	K.door(Kit.on_wall(a, b, 7.5, y, -1), {"number": "DEMO 101", "swing_in": true, "open": 0})
	K.wall_finish(a, b, y, 1, {"skip": [[6.95, 8.05]]})
	K.wall_finish(a, b, y, -1, {"skip": [[6.95, 8.05]], "rail": 0.9})
	var wa := Vector2(0, 7); var wb := Vector2(9, 7)             # outside wall with windows (room on -1 side)
	var ops := []
	for t in [1.8, 4.5, 7.2]:
		ops.append(Kit.opening(t, 2.0, y + 0.9, 1.5))
	K.wall(wa, wb, y, H, Kit.WALL_BLOCK, ops, true, Kit.FINISH.block)
	for t in [1.8, 4.5, 7.2]:
		K.window(Kit.on_wall(wa, wb, t, y, -1), 2.0, {"mullions": 1, "blinds": 0.25, "reveal": Kit.WALL_BLOCK})
	K.wall_finish(wa, wb, y, -1)
	K.wall(Vector2(0, 7), Vector2(0, 0), y, H, Kit.ACCENT_OLIVE)          # back accent wall (P7)
	K.wall_finish(Vector2(0, 7), Vector2(0, 0), y, 1)
	K.wall(Vector2(9, 0), Vector2(9, 7), y, H, Kit.WALL_WHITE)            # front wall: whiteboard, clock
	var front := Kit.on_wall(Vector2(9, 0), Vector2(9, 7), 3.5, y, 1)
	K.box(front, Vector3(-1.8, 0.85, 0), Vector3(1.8, 2.05, 0.02), 0x8c8e90)
	K.panel(front, -1.75, 0.9, 1.75, 2.0, 0.021, 0xf4f4f0)
	K.box(front, Vector3(-1.8, 0.83, 0), Vector3(1.8, 0.86, 0.08), 0x8c8e90)       # marker tray
	K.clock(front, {"y": 2.45, "live": true})
	K.wall_finish(Vector2(9, 0), Vector2(9, 7), y, 1)
	K.exit_sign(Kit.on_wall(a, b, 7.5, y, 1), {"y": 2.3})
	K.place("desk_instructor", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(7.6, y, 5.2)))
	for i in 2:
		for j in 2:
			var c := Vector3(2.3 + i * 3.0, y, 2.2 + j * 2.8)
			K.place("table_team", Transform3D(Basis(), c))
			for s in [-1, 1]:
				for d in [-0.5, 0.5]:
					K.place("chair_class", Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), c + Vector3(d, 0, s * 0.85)))
	K.place("shelf", Kit.on_wall(Vector2(0, 7), Vector2(0, 0), 0.8, y, 1))
	K.place("bin", Transform3D(Basis(), Vector3(8.6, y, 0.5)))
	K.place("bin_recycle", Transform3D(Basis(), Vector3(8.6, y, 1.0)))
	# --- corridor: x 0..9, z -3..0 ---
	var cor := PackedVector2Array([Vector2(0, -3), Vector2(9, -3), Vector2(9, 0), Vector2(0, 0)])
	K.flooring(cor, y, "terrazzo", Kit.TERRAZZO)
	K.ceiling(cor, 2.8, "lay_in_led")
	var CC := Vector2(4.5, -1.5)                                # corridor centre: wall things face it
	var na := Vector2(9, -3); var nb := Vector2(0, -3)          # north wall, facing the corridor (+z side = south)
	K.wall(na, nb, y, 2.8, Kit.WALL_PAINT)
	K.wall_finish(na, nb, y, CC, {"rail": 0.9, "wainscot": 0xc9c2ae})
	K.water_fountain(Kit.on_wall(na, nb, 2.0, y, CC))
	K.notice_board(Kit.on_wall(na, nb, 4.2, y, CC), {"seed": 3})
	K.place("bench", Kit.on_wall(na, nb, 6.6, y, CC) * Transform3D(Basis(), Vector3(0, 0, 0.3)))
	K.place("bin", Kit.on_wall(na, nb, 7.8, y, CC) * Transform3D(Basis(), Vector3(0, 0, 0.25)))
	K.clock(Kit.on_wall(na, nb, 5.6, y, CC), {"y": 2.25, "hour": 2, "minute": 0})
	K.notice_board(Kit.on_wall(a, b, 3.0, y, -1), {"seed": 8, "w": 1.5})
	# hanging wayfinding sign across the corridor, reading both ways
	K.wall_sign(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(5.0, 0, -1.5)), ["DEMO 101-110", "Elevator"], {"y": 2.2, "hang": true, "w": 1.2, "arrow": "right"})
	K.wall(Vector2(9, -3), Vector2(9, 0), y, 2.8, Kit.WALL_PAINT)
	K.wall_sign(Kit.on_wall(Vector2(9, -3), Vector2(9, 0), 1.5, y, 1), ["Stairs", "Restrooms"], {"y": 1.5, "arrow": "left"})
	# west end: glass double doors, one leaf open
	var ea := Vector2(0, 0); var eb := Vector2(0, -3)
	K.wall(ea, eb, y, 2.8, Kit.WALL_PAINT, [Kit.opening(1.5, 1.82, y, 2.13)])
	K.door(Kit.on_wall(ea, eb, 1.5, y, 1), {"double": true, "w": 1.82, "glass_door": true, "leaf": 0x6a6c6e, "frame": 0x6a6c6e, "open": 70})
	K.exit_sign(Kit.on_wall(ea, eb, 1.5, y, 1), {"y": 2.3})
