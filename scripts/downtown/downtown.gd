extends Node
## The downtown and lakefront extension at run time. The map itself is baked into streamed tiles
## (tools/downtown/build_downtown.gd); this node only does what a baked tile cannot.
##   - The distant skyline blocks (world/setting.scn "Skyline": 15 downtown towers as plain boxes, drawn when the map
##     ended at the campus edge) are hidden: every one of them is now a real building in the downtown tiles, and its
##     far copy (dt_far_city) is always loaded.
##   - The minimap gets a second image for downtown (minimap_dt.gd).
##   - Lake Erie: the water, its ice in winter and the cut ground plane (lake.gd).
##   - Street life (stage 4): traffic and buses (street_traffic.gd), people on foot (street_crowd.gd) and the rapid
##     transit trains (street_rail.gd), all on scripts/downtown/street.res. --dt-street=off leaves them out.
##   - Walk-in interiors (stage 4: world/chunks/in_DT_*.scn): a downtown building's collision is cut into pieces
##     where an interior stands (tools/downtown/shells.gd: CollisionShape3D "Shell_<n>" with meta "interiors"), and
##     a piece is off while one of its interiors is loaded. scripts/world/interiors.gd does the same for the campus
##     tiles; everything else about walking in (zones, doors, hours) is that script's, unchanged.
##   - Seasons (stage 5): the holiday tree, the rink, the fountain's jets and the other dated things are shown only
##     inside their real dates (seasons.gd).
##   - The street trees' shadows come from lighter models (tree_shadows.gd).

const MinimapDt := preload("res://scripts/downtown/minimap_dt.gd")
const Lake := preload("res://scripts/downtown/lake.gd")
const StreetTraffic := preload("res://scripts/downtown/street_traffic.gd")
const StreetCrowd := preload("res://scripts/life/streets/square_walkers.gd") # downtown-life: winter path clearance
const StreetRail := preload("res://scripts/downtown/street_rail.gd")
const Seasons := preload("res://scripts/downtown/seasons.gd")
const TreeShadows := preload("res://scripts/downtown/tree_shadows.gd")
const STREET := "res://scripts/downtown/street.res"
const LIT_KEYS := ["square_tree", "square_lights", "square_rink", "voinovich_tree"]      # their coloured lights are on in the evening only

var main: Node
var street_traffic: Node
var street_crowd: Node
var street_rail: Node
var _shop_mat: ShaderMaterial
var _shop_t := 0.0
var _shells_dirty := true
var _season_t := 0.0
var _lit_mat: ShaderMaterial


func setup(m: Node) -> void:
	main = m
	for n in main.get_children():
		if n.name == "Setting":
			var sky := n.get_node_or_null("Skyline")
			if sky:
				sky.visible = false
	var mm := MinimapDt.new()
	mm.name = "MinimapDt"
	add_child(mm)
	mm.setup(main)
	var lake := Lake.new()
	lake.name = "Lake"
	add_child(lake)
	lake.setup(main)
	if not (main._is_phone() or main._args.has("phone")) and String(main._args.get("dt-tree-shadows", "")) != "off": # downtown-life       # (off: the trees' own full shadows, to compare)
		var ts := TreeShadows.new()
		ts.name = "TreeShadows"
		add_child(ts)
		ts.setup(main)
	main.streamer.chunk_loaded.connect(func(id):
		_shells_dirty = true
		_season(String(id)))
	main.streamer.chunk_unloaded.connect(func(_id): _shells_dirty = true)
	if String(main._args.get("dt-street", "")) != "off" and ResourceLoader.exists(STREET):
		_street.call_deferred()


## After every feature is set up (crowds comes before downtown, traffic and weather after it).
func _street() -> void:
	var res: Resource = load(STREET)
	var phone: bool = main._is_phone() or main._args.has("phone")
	if String(main._args.get("dt-traffic", "")) != "off":
		street_traffic = StreetTraffic.new()
		street_traffic.name = "StreetTraffic"
		add_child(street_traffic)
		street_traffic.setup(main, res.get_meta("net"), res.get_meta("life", {}))
	if String(main._args.get("dt-rail", "")) != "off":
		street_rail = StreetRail.new()
		street_rail.name = "StreetRail"
		add_child(street_rail)
		street_rail.setup(main, res.get_meta("rail", []), res.get_meta("life", {}))
	var cr = main.features.get("crowds")
	if cr != null and "out_crowd" in cr and cr.out_crowd != null and String(main._args.get("dt-crowd", "")) != "off":
		street_crowd = StreetCrowd.new()
		street_crowd.name = "StreetCrowd"
		add_child(street_crowd)
		street_crowd.setup_dt(main, cr.out_crowd, phone, res.get_meta("nav"), res.get_meta("life", {}), street_traffic)
		if main._args.has("crowds-hour"):
			street_crowd.force_hour = float(main._args["crowds-hour"])


## Shell pieces of the downtown chunks are off while an interior that replaces them is loaded.
func _shells() -> void:
	var loaded: Dictionary = main.streamer.loaded
	for id in loaded:
		if not String(id).begins_with("dt_"):
			continue
		var body: Node = loaded[id].get_node_or_null("Collision")
		if body == null or body.get_child_count() < 2:
			continue
		for cs in body.get_children():
			if not cs.has_meta("interiors"):
				continue
			var off := false
			for w in cs.get_meta("interiors"):
				if loaded.has(w):
					off = true
					break
			if cs.disabled != off:
				cs.disabled = off


## Seasonal things (stage 5; scripts/downtown/seasons.gd has the dates): a chunk "dt_lm_se_<key>" as a whole, and a
## node "Season_<key>" directly under any downtown chunk's root (the holiday trees indoors), are shown, and solid,
## only inside their real dates.
func _season(id: String) -> void:
	if not (id.begins_with("dt_") or id.begins_with("in_DT_")):
		return
	var root: Node3D = main.streamer.loaded.get(id)
	if root == null:
		return
	var now := Clock.unix()
	if id.begins_with(Seasons.PREFIX):
		var key := id.trim_prefix(Seasons.PREFIX)
		_season_set(root, Seasons.on(key, now))
		# The holiday lights are lit in the evening only (season_prop.gdshader): the Square's shows run from 5:30 pm
		# to 11 pm (verified); here from dusk to 11:15 pm.
		if key in LIT_KEYS:
			var props := root.get_node_or_null("Props") as MeshInstance3D
			if props != null and props.material_override == null:
				if _lit_mat == null:
					_lit_mat = ShaderMaterial.new()
					_lit_mat.shader = load("res://scripts/downtown/season_prop.gdshader")
				props.material_override = _lit_mat
				if key == "square_lights":             # 60,000 triangles of light string: no shadows from them
					props.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var proxy := root.get_node_or_null("shadow_proxy") as Node3D      # (the desktop build's shadow copy)
					if proxy != null:
						proxy.visible = false
			if _lit_mat != null:
				var d := Clock.local_dict()
				var h: float = d.hour + d.minute / 60.0
				_lit_mat.set_shader_parameter("lit", 1.0 if h >= 15.0 and h < 23.25 else 0.0)
		return
	for n in root.get_children():
		if n is Node3D and String(n.name).begins_with("Season_"):
			_season_set(n, Seasons.on(String(n.name).trim_prefix("Season_"), now))


func _season_set(n: Node3D, on: bool) -> void:
	if n.visible != on:
		n.visible = on
	for c in n.get_children():
		if c is CollisionObject3D:
			for cs in c.get_children():
				if cs is CollisionShape3D and cs.disabled == on:
					cs.disabled = not on


func _process(dt: float) -> void:
	if _shells_dirty:
		_shells_dirty = false
		_shells()
	_season_t -= dt
	if _season_t <= 0.0:                    # a date can turn while the game runs (the tree is lit at a set minute)
		_season_t = 20.0
		for id in main.streamer.loaded:
			_season(String(id))
	# The shop windows' clock (scripts/downtown/shop_window.gdshader): lights on in each shop's opening hours.
	_shop_t -= dt
	if _shop_t <= 0.0:
		_shop_t = 5.0
		if _shop_mat == null:
			_shop_mat = load("res://scripts/downtown/shop_window.tres")
		var d := Clock.local_dict()
		_shop_mat.set_shader_parameter("hour", d.hour + d.minute / 60.0)
		_shop_mat.set_shader_parameter("weekend", 1.0 if d.weekday == 0 or d.weekday == 6 else 0.0)
	if street_crowd == null or main.player == null or main.player.frozen or main.streamer.starting:
		return
	var t0 := Time.get_ticks_usec()
	street_crowd.tick_dt(dt, main.interiors.outdoor_on, main.interiors.inside and main.interiors.outdoor_on)
	Prof.add("dt_crowd", Time.get_ticks_usec() - t0)
