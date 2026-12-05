extends SceneTree
## Native client protocol dispatch, sky selection and NPC routing in two simulated rooms.
const Weather := preload("res://scripts/features/weather.gd")
const Population := preload("res://scripts/npc/population.gd")

class Net extends "res://scripts/features/net.gd":
	var configured := true
	func has_relay() -> bool:
		return configured

class Host extends Node:
	var features := {}
	var _args := {}
	var sky := preload("res://scripts/world/sky.gd").new()
	var _playable_ms := -1
	var player: CharacterBody3D
	var interiors: Node
	func _is_phone() -> bool:
		return false

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func client(preset: String) -> Host:
	var host := Host.new()
	root.add_child(host)
	host.add_child(host.sky)
	host.sky.setup(false)
	var net := Net.new()
	var weather := Weather.new()
	var population := Population.new()
	host.features = {"net": net, "weather": weather, "population": population}
	for feature in host.features.values():
		host.add_child(feature)
	host._args = {"weather": preset}
	host.features.net.main = host
	host.features.population.main = host
	host.features.population.add_child(host.features.population._name_tag)
	weather.rain_sound = false
	weather.setup(host)
	return host

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var first := client("live")
	var second := client("storm")
	var now := int(Time.get_unix_time_from_system())
	for host: Host in [first, second]:
		var net: Net = host.features.net
		var weather: Weather = host.features.weather
		check(weather._http == null, "relay clients make zero private provider requests")
		check(host.features.population._weather_band() == "cool", "shared cold-start fallback")
		net._on_message({"t":"weather", "interval":1, "expires":now+7200, "current":{"weather_code":0, "temperature_2m":72}})
		check(host.features.population._weather_band() == "warm", "same warm routing across sky presets")
		net._on_message({"t":"weather", "interval":2, "expires":now+7100, "current":{"weather_code":63, "temperature_2m":50}})
		net._on_message({"t":"weather", "interval":1, "expires":now+7200, "current":{"weather_code":0}})
		check(host.features.population._weather_band() == "wet", "old join response cannot undo new rain")
		check(weather.current.label == ("Rain" if host == first else "Thunderstorm"), "local sky follows selected preset")
		net._on_message({"t":"weather", "interval":3, "expires":now+7000, "current":{}})
		check(host.features.population._weather_band() == "wet", "malformed update ignored")
		host.features.erase("weather")
		check(host.features.population._weather_band() == "wet", "rendering disabled still uses shared rain")
		host.features.weather = weather
		net._weather_expires = now-1
		net._process(0.01)
		check(host.features.population._weather_band() == "cool", "expired observation clears without another packet")
		net._on_message({"t":"weather", "interval":3, "expires":0, "current":null})
		check(net.campus_weather == Weather.FAIR, "explicit shared fallback")
	second.features.net.configured = false
	check(second.features.population._weather_band() == "wet", "standalone NPC follows the local weather")
	first.free()
	second.free()
	print("Native weather clients: ", failures, " failures")
	quit(1 if failures else 0)
