extends SceneTree
## godot --headless --path . --script res://tools/life/test_hud_map_cache.gd
const Main := preload("res://scripts/main.gd")
const Map := preload("res://scripts/features/minimap.gd")
const Downtown := preload("res://scripts/downtown/minimap_dt.gd")

class Player extends CharacterBody3D:
	var yaw := 0.0

class Settings extends RefCounted:
	var show := true
	var north := false
	func value(key: String) -> bool:
		return show if key == "minimap" else north

class Run extends RefCounted:
	var stops := [Vector2(3, 4)]
	func markers() -> Array:
		return stops

var failures := 0
var draws := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func _init() -> void:
	test.call_deferred()

func test() -> void:
	# Use the production nearest-name lookup without booting the whole world.
	var game := Main.new()
	game.player = Player.new()
	root.add_child(game.player)
	var building := {"n":"A", "x":0.0, "z":0.0, "ring":[[-1,-1],[1,-1],[1,1],[-1,1]]}
	game._prepare_names([building])
	check(game._nearest_name() == "A", "inside footprint")
	game.player.position.y = 20
	check(game._nearest_name() == "A", "floor change with same X/Z")
	game._fixed_cam = Camera3D.new()
	check(game._nearest_name() == "", "fixed camera overrides stationary result")
	game._fixed_cam.free()
	check(game._nearest_name() == "A", "player camera resumes")
	game.player.position.x = 12.99
	check(game._nearest_name() == "A", "just inside wall range")
	game.player.position.x = 13
	check(game._nearest_name() == "", "strict 12 m wall boundary")
	game.player.position.x = 0
	check(game._nearest_name() == "A", "return from cached empty result")
	building.n = "B"
	game._prepare_names([building])
	check(game._nearest_name() == "B", "index reload invalidates stationary cache")

	var map := Map.new()
	map.main = game
	map._state = 2
	map._mini = Control.new()
	map._mini.size = Vector2(130,130)
	map._overlay = Control.new()
	map._mini.add_child(map._overlay)
	map._overlay.draw.connect(func(): draws += 1)
	root.add_child(map._mini)
	map._full_layer = CanvasLayer.new()
	map._full_layer.visible = false
	map._mini_mat = ShaderMaterial.new()
	map._mini_mat.shader = Shader.new()
	map._mini_mat.shader.code = Map.SHADER
	map.texture = GradientTexture1D.new()
	var run := Run.new()
	var settings := Settings.new()
	game.features = {"minimap":map,"settings":settings,"vikingrun":run}
	map._process(0.0)
	await process_frame
	await process_frame
	var initial := draws
	check(map._bound_map == map.texture and map._markers == run.stops, "campus and first marker")
	map._mini_mat.set_shader_parameter("center", Vector2(0.25,0.25))
	map._process(0.0)
	await process_frame
	await process_frame
	check(draws == initial and map._mini_mat.get_shader_parameter("center") == Vector2(0.25,0.25), "stationary map skips redraw and uniform write")
	run.stops[0] = Vector2(7,8)
	map._process(0.0)
	await process_frame
	await process_frame
	check(draws > initial and map._markers == run.stops, "moving marker redraws at rest")
	run.stops.clear()
	map._process(0.0)
	check(map._markers.is_empty(), "completed markers removed")

	game.player.position = Vector3(-1400,0,-400)
	game.player.yaw = 0.37
	map._process(0.0)
	check(map._bound_map == map.texture and is_equal_approx(map._map_angle,0.37), "campus fallback before stream")
	game.streamer = Node3D.new()
	var loader := Downtown.new()
	loader.setup(game)
	loader._process(0.0)
	var chunk := Node.new()
	chunk.name = "dt_minimap"
	game.streamer.add_child(chunk)
	var picture := Image.create_empty(4,4,false,Image.FORMAT_RGB8)
	chunk.set_meta("webp",picture.save_webp_to_buffer())
	loader._process(0.0)
	map._process(0.0)
	check(map._bound_map != map.texture and map._map_uv == Vector2(0.5,0.5), "late downtown map at rest")
	settings.north = true
	map._process(0.0)
	check(map._map_angle == 0.0 and map._north_up, "north up")
	settings.show = false
	game.player.position.x = 0
	map._process(0.0)
	settings.show = true
	map._process(0.0)
	check(map._bound_map == map.texture and map._map_uv.x == 0.5, "campus restored on reveal")
	map._mini.size.x += 12
	game._hud_scale += 0.5
	map._process(0.0)
	check(map._overlay_size == map._mini.size and map._overlay_scale == game._hud_scale, "HUD size and scale")
	loader.free()
	game.streamer.free()
	map._mini.free()
	map._full_layer.free()
	map.free()
	game.player.free()
	game.free()
	print("HUD MAP CACHE: ",failures," failures")
	quit(int(failures > 0))
