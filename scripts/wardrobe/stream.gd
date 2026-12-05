extends Node
const Pieces := preload("res://scripts/wardrobe/pieces.gd")
const Meshes := preload("res://scripts/people/body_mesh.gd")
var game: Node
var request: HTTPRequest
var attempts := 0
var next_try := 0


func _process(_dt: float) -> void:
	if not OS.has_feature("web") or not Pieces.pieces.is_empty():
		queue_free()
		return
	var ui: Node = game.features.get("ui")
	if (ui and ui.on_title()) or request or Time.get_ticks_msec() < next_try:
		return
	request = HTTPRequest.new()
	request.timeout = 15
	add_child(request)
	request.request_completed.connect(_complete)
	var url := str(JavaScriptBridge.eval("new URL('wardrobe/pieces.json', window.CSU_BASE || document.baseURI).href")) # wardrobe2
	if request.request(url) != OK:
		_complete(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _complete(result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray) -> void:
	request.queue_free()
	request = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and Pieces.install(bytes):
		Meshes._cache.clear()
		get_tree().call_group("styles_meshes", "_styles_refresh")
		queue_free()
	else:
		attempts += 1
		next_try = Time.get_ticks_msec() + mini(60, 3 * attempts) * 1000
