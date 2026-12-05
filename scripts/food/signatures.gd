extends RefCounted
## Menu metadata is cheap. The web build fetches the actual meshes per venue.
const GROUPS := {
	"a": ["Bombay Chaat", "Rascal House Pizza", "Sittoo's Lebanese Grill", "YumVillage", "Café Ah-Roma", "Yours Truly"],
	"b": ["market_0", "market_1", "market_2", "market_3", "chick_fil_a", "starbucks", "viking_express", "Barrio"],
	"c": ["Subway", "Dunkin'", "Pizza Hut", "Hofbräuhaus Cleveland", "Moe's Tavern & Brewing", "Corbo's Bakery"],
	"d": ["Viking Public House", "Bin 216", "Sushi En", "Republic Food and Drink", "Gochujang", "Brel's"]
}
static var _menus := {}
static var _models := {}
static var _loaded_groups := {}
static var _pending := {}
static var _mounted := {}

static func items(venue: String) -> Array:
	if not _menus.has(venue):
		for group in GROUPS:
			if venue in GROUPS[group]:
				_load_menus(group)
				break
	return _menus.get(venue, [])

static func _load_menus(group: String) -> void:
	if _loaded_groups.has(group): return
	_loaded_groups[group] = true
	var path := "res://data/food/group_%s.gd" % group
	if not ResourceLoader.exists(path): return
	var data: Script = load(path)
	for venue in data.ITEMS:
		_menus[venue] = data.ITEMS[venue]
		for row in data.ITEMS[venue]:
			_models[row[2]] = {"venue":venue, "category":row[4]}

static func signature(id: String) -> bool:
	return id.length() > 2 and id[1] == "_" and GROUPS.has(id[0])

static func info(id: String) -> Dictionary:
	if not signature(id): return {}
	_load_menus(id[0])
	return _models.get(id, {})

static func category(id: String) -> String:
	return info(id).get("category", id)

static func pack_name(venue: String) -> String:
	return "menu_" + venue.sha256_text().left(16)

static func mesh_path(id: String) -> String:
	return "res://assets/food/baked/%s.res" % id

static func ready_for(venue: String, main: Node) -> bool:
	if not OS.has_feature("web") or items(venue).is_empty(): return true
	if _mounted.has(venue): return true
	if Time.get_ticks_msec() < int(_pending.get(venue, -1)): return false
	var req := HTTPRequest.new()
	main.add_child(req)
	req.timeout = 20
	req.accept_gzip = false
	req.download_chunk_size = 1048576
	var filename := pack_name(venue) + ".pck"
	_pending[venue] = Time.get_ticks_msec() + 25000
	req.request_completed.connect(func(result, code, _headers, body):
		req.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var local_path := "/tmp/csu_chunks/" + filename
			var file := FileAccess.open(local_path, FileAccess.WRITE)
			if file:
				file.store_buffer(body)
				file.close()
				if ProjectSettings.load_resource_pack(local_path, false):
					_mounted[venue] = true
		_pending[venue] = Time.get_ticks_msec() + 4000)
	if req.request(main.streamer._base + "chunks/" + filename) != OK:
		req.queue_free()
		_pending[venue] = Time.get_ticks_msec() + 4000
	return false
