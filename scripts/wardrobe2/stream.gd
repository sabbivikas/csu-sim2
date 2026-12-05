extends Node
const Library := preload("res://scripts/wardrobe2/library.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Body := preload("res://scripts/people/body_mesh.gd")
var game: Node
var base := ""
var inflight := {}
var retry := {}
var changed := false
var textiles_ready := false
var thumbs_ready := false


func _ready() -> void:
	if not OS.has_feature("web"):
		set_process(false)
		return
	base = str(
		JavaScriptBridge.eval("new URL('wardrobe/',window.CSU_BASE || document.baseURI).href", true)
	)


func _process(_delta: float) -> void:
	var ui: Node = game.features.get("ui")
	if ui and ui.on_title() and not Library.editor_open:
		return
	if Clips.motion_path.is_empty():
		Library.needed["motion.res"] = true
	if not textiles_ready:
		Library.needed["textiles.png"] = true
	if Library.editor_open and not thumbs_ready and Library.thumbs != null:
		Library.needed["thumbnails.png"] = true
	for file in Library.needed.keys():
		if inflight.size() >= 4:
			break
		if inflight.has(file) or Time.get_ticks_msec() < retry.get(file, 0):
			continue
		var req := HTTPRequest.new()
		req.timeout = 15
		add_child(req)
		inflight[file] = req
		req.request_completed.connect(_done.bind(file, req))
		if req.request(base + file) != OK:
			_done(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray(), file, req)
	if changed and inflight.is_empty():
		changed = false
		Body._cache.clear()
		get_tree().call_group("styles_meshes", "_styles_refresh")
		JavaScriptBridge.eval("window.wardrobe2Loaded = %d" % Library.meshes.size())


func _done(
	result: int,
	code: int,
	_headers: PackedStringArray,
	data: PackedByteArray,
	file: String,
	req: HTTPRequest
) -> void:
	inflight.erase(file)
	req.queue_free()
	var installed := false
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		if file.ends_with(".wface"): # wardrobe2
			installed = preload("res://scripts/wardrobe2_heads/kit.gd").install(file, data)
		elif file == "motion.res":
			var path := "user://wardrobe2-motion.res"
			var saved := FileAccess.open(path, FileAccess.WRITE)
			if saved and saved.store_buffer(data):
				saved.close()
				Clips.motion_path = path
				Clips.request()
				installed = true
		else:
			installed = Library.install(file, data)
	if not installed:
		retry[file] = Time.get_ticks_msec() + 15000
		return
	Library.needed.erase(file)
	if file == "thumbnails.png":
		thumbs_ready = true
	elif file == "textiles.png":
		textiles_ready = true
	else:
		changed = true
