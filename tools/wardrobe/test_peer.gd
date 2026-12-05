extends SceneTree
## Feed the actual join and profile broadcast captured by the local relay to
## the game's peer factory, then exercise a near-to-far appearance refresh.
const Net := preload("res://scripts/features/net.gd")
const Avatar := preload("res://scripts/features/avatar.gd")
const Look := preload("res://scripts/people/look.gd")
const Meshes := preload("res://scripts/people/body_mesh.gd")
var failures := 0


class Game:
	extends Node
	var features := {}


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func _initialize() -> void:
	test.call_deferred()


func test() -> void:
	var fixture = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var game := Game.new()
	var net := Net.new()
	var avatar := Avatar.new()
	game.features.avatar = avatar
	net.main = game
	net._root = Node3D.new()
	root.add_child(net._root)
	net._on_message(fixture.join)
	net._build_one()
	var id := int(fixture.join.id)
	var peer = net.peers[id].node
	var expected := Look.defaults()
	expected.merge(fixture.join.look, true)
	for key in fixture.join.look.wardrobe:
		if key != "v":
			expected[key] = fixture.join.look.wardrobe[key]
	expected.erase("wardrobe")
	expected = Look.clean(expected)
	check(peer.look == expected, "join restored the player's selections")
	check(peer._mesh.mesh.get_surface_count() == 1, "near mesh installed")
	check(peer.triangles() == Meshes.triangles(Look.outer_layer(expected)), "near geometry matches selected outfit")
	peer._set_far(true)
	var crowd = peer._far_crowd()
	var entry: int = peer._far_id
	net._on_message(fixture.changed)
	expected.audio = "headphones"
	expected.name = fixture.changed.look.name
	check(peer.look == expected, "live profile change reached remote player")
	var far_shape: Dictionary = crowd._shapes[crowd._people[entry].shape] # wardrobe2: custom dyes share geometry but own a material.
	check(Look.shape_key(far_shape.look) == Look.shape_key(Look.outer_layer(expected)), "far geometry refreshed")
	check(far_shape.look.get("dyes2",{}) == expected.get("dyes2",{}), "far dyes refreshed")
	check(
		crowd._shapes[crowd._people[entry].shape].far.multimesh.mesh.get_surface_count() == 1, "far mesh installed"
	)
	peer.indoor = true
	check(not crowd._people.has(entry), "previous outdoor batch released")
	check(peer._mesh.visible and peer.look == expected, "indoor near mesh restored")
	net._root.free()
	crowd.free()
	net.free()
	avatar.free()
	game.free()
	print("Peer render checks, failures=", failures)
	quit(int(failures > 0))
