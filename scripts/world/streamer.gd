extends Node3D
## Streams world chunks (200 m tiles and landmark models, listed in world/manifest.json) around a target.
##
## Desktop: chunks are in the project; loaded on a background thread.
## Web: the main download has none of them; each is fetched as chunks/<id>.pck next to index.html
## (tools/pack_chunks.gd), mounted with ProjectSettings.load_resource_pack(), then loaded.

signal chunk_loaded(id: String)
signal chunk_unloaded(id: String)

const ShadowProxy := preload("res://scripts/world/shadow_proxy.gd")

@export var load_radius := 700.0
@export var landmark_bonus := 300.0      # tall models load from further away
@export var interior_radius := 250.0     # interiors (step 3): only near, and hidden until the player goes in
var target: Node3D
var manifest: Dictionary
var loaded := {}       # id -> Node3D
var _pending := {}     # id -> state: "fetch", "load", "threaded"
var _http := {}        # id -> HTTPRequest
var _queue: Array = [] # ids waiting to start, nearest first
var _leafy: Mesh
var _bare: Mesh
var bytes_fetched := 0
var timing := false      # print when each chunk is ready (--timing)
var hide_prefixes: Array = []   # geometry whose name starts with one of these is hidden (--hide=flora_trees: A/B)
var skip_kinds: Array = []   # chunk kinds never loaded (--skip=far,interior: A/B measurements)
var _by_id := {}
var phone := false       # phone detail (look_phone): grass within 20 m instead of 28 m
var _trees: Array = []   # per near/far tree MultiMesh: [mmi, full buffer, lo, hi, tile Rect2, focus at last cull]
var _tree_next := 0
var _grass: Array = []   # [MultiMeshInstance3D, Rect2 of its tile]: drawn only when the tile touches the grass disc
var _base := ""
const MAX_FETCH := 4
const MAX_FETCH_START := 10   # before play starts: what the player waits for comes in all at once
var outdoor_visible := true   # interiors.gd hides the outdoor world in rooms with no view out
## Inside an open zone (atrium, garage deck) the outdoors is drawn only this close (m, chunk edge to the player);
## 0 = no limit. The whole city plus sun shadows behind glass cost 600-1,050 draw calls (docs/perf/interiors-fps-2026-12-04.md).
var mobile_landmark_backdrop := false # polish: simple campus silhouettes through open indoor spaces.
var outdoor_limit := 0.0
var _limit_at := Vector3.ZERO
var starting := true
var load_log: Array = []      # [id, load ms, instance ms, at ms] for the first chunks
## Desktop: each tile's and landmark's static sun-shadow casters merged into one shadow-only mesh
## (scripts/world/shadow_proxy.gd). Off on the web (it reads meshes back from the GPU; Chrome holds 60 fps without
## it) and with --noproxy (A/B).
var shadow_proxies := not OS.has_feature("web")
var proxy_ms := 0.0           # time spent building them (stats)
## Desktop: the baked signs and name plates (Label3D, tools/outdoor/places.gd) drawn with a cut-out (alpha to coverage
## under the 2x MSAA) instead of the opaque prepass. Measured: with the prepass, the first frame that showed a
## sign not seen before stopped for 0.2-0.8 s (all eight headings round the spawn stalled, 3.4 s in all); with the
## cut-out, none did. Off on the web (not measured there) and with --nolabelfix (A/B).
var label_fix := not OS.has_feature("web")
var must: Array = []           # main.gd: the chunks play waits for (interiors not listed wait until play starts)          # main.gd clears this when play starts


func _ready() -> void:
	manifest = preload("res://scripts/world/manifest.gd").load_all()
	for c in manifest.chunks:
		_by_id[c.id] = c
	_bare = load("res://world/meshes/tree_bare.res")
	_leafy = load("res://world/meshes/tree_leaf.res")
	if OS.has_feature("web"):
		DirAccess.make_dir_recursive_absolute("/tmp/csu_chunks")
		# HTTPRequest needs an absolute URL: chunks/ sits next to index.html, or in the version folder the page names
		# (csusimulator.com/play: window.CSU_BASE = /play/v/<stamp>/, tools/publish_play.sh).
		_base = str(JavaScriptBridge.eval("window.CSU_BASE || location.href.split('?')[0].replace(/[^/]*$/, '')", true))


## Chunks that must be in place before play starts (everything within `radius` of p).
func ids_near(p: Vector3, radius: float) -> Array:
	var out := []
	for c in manifest.chunks:
		if c.kind != "far" and c.kind != "interior" and Vector2(c.cx - p.x, c.cz - p.z).length() - c.r < radius:
			out.append(c.id)
	return out


func is_ready(ids: Array) -> bool:
	for id in ids:
		if not loaded.has(id):
			return false
	return true


func _process(_delta: float) -> void:
	if target == null:
		return
	var p := target.global_position
	# In an open zone only the near tiles are drawn (outdoor_limit), so the far city takes over sooner: its buildings
	# fill in from there and the view out stays whole. 60 m short of the limit covers a building's own radius.
	var sw := load_radius - 50.0
	var sw_lm := load_radius + landmark_bonus - 50.0
	if outdoor_limit > 0.0:
		sw = minf(sw, outdoor_limit - 60.0)
		sw_lm = -10000.0 if mobile_landmark_backdrop else minf(sw_lm, outdoor_limit - 60.0) # polish: the far mesh supplies landmark silhouettes through windows.
	RenderingServer.global_shader_parameter_set("look_far_switch", sw)
	RenderingServer.global_shader_parameter_set("look_far_switch_lm", sw_lm)
	var t := Time.get_ticks_usec()
	if Engine.get_process_frames() % 15 == 0:
		if phone: # downtown-life: baked far city takes over from detailed stadium shells.
			preload("res://scripts/life/mobile_quality.gd").update_shells(self, p, sw_lm)
		_plan(p)
	Prof.add("plan", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	_advance()
	Prof.add("advance", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	_cull_grass()
	Prof.add("grass", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	_cull_trees()
	Prof.add("trees", Time.get_ticks_usec() - t)


## Trees (tools/outdoor/flora.gd): each tile has a near mesh (about 2,000 triangles a tree) and a far one per
## species, and the tree shader keeps each tree in one of them by its distance from the camera (near within 150 m,
## far 150 to 320 m; 80 m on phones). The MultiMeshes' visibility ranges are tile-based, so every tree in a tile up to
## 303 m away went through the near mesh's vertex shader, and again in each shadow cascade, only to be dropped.
## Here each MultiMesh's instances are reordered so the trees its shader can keep come first, and only those are
## drawn (visible_instance_count). A few MultiMeshes per frame, each when the camera has moved 2 m since its last
## pass; the 6 m margin covers that.
const TREE_MARGIN := 6.0
const TREES_PER_FRAME := 48


func _cull_trees() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _trees.is_empty():
		return
	var f := Vector2(cam.global_position.x, cam.global_position.z)
	var n := mini(TREES_PER_FRAME, _trees.size())
	for _k in n:
		_tree_next = (_tree_next + 1) % _trees.size()
		var e: Array = _trees[_tree_next]
		if not is_instance_valid(e[0]):
			_trees.remove_at(_tree_next)
			if _trees.is_empty():
				return
			continue
		if not e[0].is_visible_in_tree(): continue # polish: a hidden window-view tree needs no buffer upload.
		if e[5].distance_squared_to(f) < 4.0:
			continue
		e[5] = f
		var mm: MultiMesh = e[0].multimesh
		if mm == null:
			continue
		var lo: float = maxf(0.0, e[2] - TREE_MARGIN)
		var hi: float = e[3] + TREE_MARGIN
		var rect: Rect2 = e[4]
		var near_pt := Vector2(clampf(f.x, rect.position.x, rect.end.x), clampf(f.y, rect.position.y, rect.end.y))
		var dmin := near_pt.distance_to(f)
		var dmax := Vector2(maxf(absf(f.x - rect.position.x), absf(f.x - rect.end.x)), maxf(absf(f.y - rect.position.y), absf(f.y - rect.end.y))).length()
		if dmin > hi or dmax < lo:
			mm.visible_instance_count = 0
			continue
		if dmin >= lo and dmax <= hi:
			if mm.visible_instance_count != -1:
				mm.buffer = e[1]
				mm.visible_instance_count = -1
			continue
		var full: PackedFloat32Array = e[1]
		var o: Vector3 = e[0].global_position      # instance positions are relative to the MultiMesh node
		var fx := f.x - o.x
		var fz := f.y - o.z
		var count := full.size() / 12
		var out := PackedFloat32Array()
		out.resize(full.size())
		var a := 0
		var b := count - 1
		for i in count:
			var dx := full[i * 12 + 3] - fx
			var dz := full[i * 12 + 11] - fz
			var d2 := dx * dx + dz * dz
			var dst := a if (d2 >= lo * lo and d2 < hi * hi) else b
			for j in 12:
				out[dst * 12 + j] = full[i * 12 + j]
			if dst == a:
				a += 1
			else:
				b -= 1
		mm.buffer = out
		mm.visible_instance_count = a


## Grass (tools/outdoor/flora.gd): one MultiMesh per lawn tile; each instance is a patch of 8 x 8 tufts, one per grass
## cell (0.4 m; 0.62 m on phones), and the shader keeps only tufts within 28 m of the camera (20 m on phones), inside
## the tile, on lawn. The instances used to be a fixed grid of 18 x 18 patches round the camera in every tile within
## its visibility range, lawn or not. Now each tile draws only the patches that touch the disc, lie in the tile and
## hold lawn (lawn blocks baked by flora.gd). Which tufts show is unchanged: a tuft's place depends on its cell alone.
const GRASS_CAP := 420


func _cull_grass() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _grass.is_empty():
		return
	var f := Vector2(cam.global_position.x, cam.global_position.z)
	var R := 20.0 if phone else 28.0
	var STEP := 0.62 if phone else 0.4
	var bs := STEP * 8.0
	for i in range(_grass.size() - 1, -1, -1):
		var e: Array = _grass[i]
		if not is_instance_valid(e[0]):      # its chunk was unloaded
			_grass.remove_at(i)
			continue
		var mmi: MultiMeshInstance3D = e[0]
		var rect: Rect2 = e[1]
		var c := Vector2(clampf(f.x, rect.position.x, rect.end.x), clampf(f.y, rect.position.y, rect.end.y))
		var on := c.distance_squared_to(f) < (R + 1.0) * (R + 1.0)
		mmi.visible = on
		if not on or e[3].distance_squared_to(f) < 0.09:
			continue
		e[3] = f
		var mm: MultiMesh = mmi.multimesh
		if mm == null:
			continue
		if mm.instance_count != GRASS_CAP:
			mm.instance_count = GRASS_CAP
		var lawn: Dictionary = e[2]
		var o: Vector3 = mmi.global_position
		var buf: PackedFloat32Array = e[4]
		var k := 0
		var rr := (R + 0.5) * (R + 0.5)
		for bz in range(floori((f.y - R - bs) / bs), floori((f.y + R + 0.5 * STEP) / bs) + 1):
			var z0 := (bz * 8 - 0.5) * STEP
			if z0 + bs < rect.position.y or z0 >= rect.end.y:
				continue
			var dz := clampf(f.y, z0, z0 + bs) - f.y
			for bx in range(floori((f.x - R - bs) / bs), floori((f.x + R + 0.5 * STEP) / bs) + 1):
				var x0 := (bx * 8 - 0.5) * STEP
				if x0 + bs < rect.position.x or x0 >= rect.end.x:
					continue
				var dx := clampf(f.x, x0, x0 + bs) - f.x
				if dx * dx + dz * dz > rr or not lawn.has(Vector2i(bx, bz)) or k >= GRASS_CAP:
					continue
				buf[k * 12 + 3] = bx - o.x
				buf[k * 12 + 11] = bz - o.z
				k += 1
		mm.buffer = buf
		mm.visible_instance_count = k


## The lawn blocks of one tile's grass, at the phone's or the desktop's cell size: a set of global block indices.
func _lawn_set(g: Node) -> Dictionary:
	var out := {}
	if not g.has_meta("lawn"):
		return out
	var flags: PackedByteArray = g.get_meta("lawn")
	var b0: Vector2i = g.get_meta("lawn_b0")
	var n: Vector2i = g.get_meta("lawn_n")
	for j in n.y:
		for i in n.x:
			if flags[j * n.x + i] == 0:
				continue
			var b := b0 + Vector2i(i, j)
			if not phone:
				out[b] = true
				continue
			# A desktop block covers [3.2 b - 0.2, 3.2 b + 3.0] m; mark every phone block (4.96 m) it overlaps.
			var lo := Vector2(b) * 3.2 - Vector2(0.2, 0.2)
			var hi := lo + Vector2(3.2, 3.2)
			for pz in range(ceili((lo.y - 4.65) / 4.96), floori((hi.y + 0.31) / 4.96) + 1):
				for px in range(ceili((lo.x - 4.65) / 4.96), floori((hi.x + 0.31) / 4.96) + 1):
					out[Vector2i(px, pz)] = true
	return out


static func _identity_buffer(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n * 12)
	for i in n:
		b[i * 12] = 1.0
		b[i * 12 + 5] = 1.0
		b[i * 12 + 10] = 1.0
	return b


func _plan(p: Vector3) -> void:
	var want := []
	var mobile_room := phone and not starting and (not outdoor_visible or outdoor_limit > 0)
	for c in manifest.chunks:
		if c.kind in skip_kinds:
			continue
		if starting and c.kind == "interior" and not (c.id in must):     # step 3b: not in the first load
			continue
		var r: float = load_radius + (landmark_bonus if c.kind == "landmark" else 0.0)
		if c.kind == "interior":
			r = interior_radius
		var d := Vector2(c.cx - p.x, c.cz - p.z).length() - float(c.r)
		if c.kind == "far":            # the far city (whole map, buildings only): always wanted, after what is near
			d = load_radius - 1.0
		# polish: while inside, prefetch the streets around the exit, then resume the
		# full radius outside. Keep already loaded tiles until their normal unload radius.
		var request_radius := minf(r, 110.0) if mobile_room and c.kind in ["tile","landmark"] else r
		if d < request_radius:
			want.append([d, c])
		elif mobile_room and OS.has_feature("web") and _pending.get(c.id) == "load":
			# A mounted pack has no request in flight. It can be instantiated on demand later.
			_pending.erase(c.id)
		elif d > r + 100.0 and loaded.has(c.id):
			loaded[c.id].queue_free()
			loaded.erase(c.id)
			chunk_unloaded.emit(c.id)
	want.sort_custom(func(a, b): return a[0] < b[0])
	_queue = []
	for w in want:
		var id: String = w[1].id
		if not loaded.has(id) and not _pending.has(id):
			_queue.append(w[1])


func _advance() -> void:
	# Start new work, nearest first.
	while not _queue.is_empty() and _http.size() < (MAX_FETCH_START if starting else MAX_FETCH):
		var c: Dictionary = _queue.pop_front()
		if ResourceLoader.exists(c.path):
			# Headless (tests, tools): no loader threads. The dummy renderer's mesh store is not thread-safe, and threaded
			# loads there crashed the physics tests (3 Dec 2026).
			if OS.has_feature("web") or DisplayServer.get_name() == "headless":
				_pending[c.id] = "load"
			else:
				ResourceLoader.load_threaded_request(c.path, "PackedScene")
				_pending[c.id] = "threaded"
		elif OS.has_feature("web"):
			_fetch(c)
		else:
			push_warning("chunk missing: " + c.path)
	# Finish at most one load per frame, to keep frames smooth.
	for id in _pending.keys():
		var c := _chunk(id)
		var st: String = _pending[id]
		if st == "threaded":
			var s := ResourceLoader.load_threaded_get_status(c.path)
			if s == ResourceLoader.THREAD_LOAD_LOADED:
				_instance(c, ResourceLoader.load_threaded_get(c.path))
				return
			elif s == ResourceLoader.THREAD_LOAD_FAILED or s == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_warning("chunk failed: " + c.path)
				_pending.erase(id)
		elif st == "load":
			var t0 := Time.get_ticks_usec()
			var ps: PackedScene = load(c.path)
			var t1 := Time.get_ticks_usec()
			_instance(c, ps)
			if load_log.size() < 40:          # stats: where load time goes (step 3b stall investigation)
				load_log.append([c.id, (t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000, Time.get_ticks_msec()])
			return


func _fetch(c: Dictionary) -> void:
	var req := HTTPRequest.new()
	add_child(req)
	# The browser's fetch() already undoes Content-Encoding; Godot decoding it again would corrupt the pack.
	req.accept_gzip = false
	# Godot copies a web response into the engine one piece per frame. The largest chunk is about 0.7 MB brotli
	# (1.3 MB raw): take it in one piece, so a slow frame (a first-visit shader compile) does not hold it back.
	req.download_chunk_size = 4194304
	req.timeout = 30.0           # a request that hangs is dropped and asked for again (_plan re-queues it)
	_http[c.id] = req
	_pending[c.id] = "fetch"
	req.request_completed.connect(func(result, code, _h, body: PackedByteArray):
		_http.erase(c.id)
		req.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			push_warning("chunk fetch failed: %s (%d, %d)" % [c.id, result, code])
			_pending.erase(c.id)
			return
		bytes_fetched += body.size()
		# Write to the in-memory file system (not user://, which syncs to IndexedDB), then mount it.
		var file := "/tmp/csu_chunks/%s.pck" % c.id
		var f := FileAccess.open(file, FileAccess.WRITE)
		if f == null:
			push_warning("cannot write %s (%d)" % [file, FileAccess.get_open_error()])
			_pending.erase(c.id)
			return
		f.store_buffer(body)
		f.close()
		if ProjectSettings.load_resource_pack(file, false):
			_pending[c.id] = "load"
		else:
			push_warning("chunk pack not mounted: %s (%d bytes)" % [c.id, body.size()])
			_pending.erase(c.id))
	var err := req.request(_base + "chunks/%s.pck" % c.id)
	if err != OK:
		push_warning("chunk request not started: %s (%d)" % [c.id, err])
		_http.erase(c.id)
		_pending.erase(c.id)
		req.queue_free()


func _instance(c: Dictionary, ps: PackedScene) -> void:
	_pending.erase(c.id)
	if timing:
		print("chunk %s ready at %d ms" % [c.id, Time.get_ticks_msec()])
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	var trees := n.get_node_or_null("Trees") as MultiMeshInstance3D
	if trees:
		trees.multimesh.mesh = _leafy if Clock.in_leaf() else _bare
	if phone: # downtown-life: use the authored lightweight meshes before populating the draw buffers.
		preload("res://scripts/life/mobile_quality.gd").simplify_chunk(n)
	add_child(n)
	loaded[c.id] = n
	if not String(c.id).begins_with("in_"):
		n.visible = _outdoor_vis(c)
	if label_fix:
		for l in n.find_children("*", "Label3D", true, false):
			if l.alpha_cut == Label3D.ALPHA_CUT_OPAQUE_PREPASS:
				l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
				l.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	for pfx in hide_prefixes:
		for g in n.find_children(pfx + "*", "GeometryInstance3D", true, false):
			g.visible = false
	for t in n.find_children("flora_trees_*", "MultiMeshInstance3D", true, false):
		var nm := String(t.name)
		var near := nm.ends_with("_near")
		if not near and not nm.ends_with("_far"):
			continue
		var split := 80.0 if phone else 150.0
		var tb: AABB = t.custom_aabb if t.custom_aabb.size != Vector3.ZERO else t.get_aabb()
		var to: Vector3 = t.global_position + tb.position
		_trees.append([t, t.multimesh.buffer, 0.0 if near else split, split if near else 320.0,
			Rect2(to.x, to.z, tb.size.x, tb.size.z), Vector2(INF, INF)])
	for g in n.find_children("flora_grass*", "MultiMeshInstance3D", true, false):
		var bb: AABB = g.custom_aabb
		var o: Vector3 = g.global_position + bb.position
		_grass.append([g, Rect2(o.x, o.z, bb.size.x, bb.size.z), _lawn_set(g), Vector2(INF, INF), _identity_buffer(GRASS_CAP)])
	if shadow_proxies and (c.kind == "tile" or c.kind == "landmark"):
		var t0 := Time.get_ticks_usec()
		if c.kind == "tile":
			ShadowProxy.build(n, func(g): return String(g.name) in ShadowProxy.TILE_PARTS, true)
		else:      # landmark models: every caster is a plain MeshInstance3D in shaders/landmark.gdshader
			ShadowProxy.build(n, func(g): return g is MeshInstance3D, false)
		proxy_ms += (Time.get_ticks_usec() - t0) / 1000.0
	chunk_loaded.emit(c.id)


## Show or hide every outdoor chunk (all but the interiors). With limit > 0, only chunks within limit m of at.
func set_outdoor(on: bool, limit := 0.0, at := Vector3.ZERO) -> void:
	outdoor_visible = on
	outdoor_limit = limit
	_limit_at = at
	for id in loaded:
		if not String(id).begins_with("in_"):
			loaded[id].visible = _outdoor_vis(_chunk(id))


func _outdoor_vis(c: Dictionary) -> bool:
	if not outdoor_visible:
		return false
	if outdoor_limit <= 0.0 or c.is_empty():
		return true
	if c.kind == "far":
		return true
	if mobile_landmark_backdrop and c.kind == "landmark": # polish: use the far mesh while inside a windowed room.
		return false
	return Vector2(float(c.cx) - _limit_at.x, float(c.cz) - _limit_at.z).length() - float(c.r) < outdoor_limit


func _chunk(id: String) -> Dictionary:
	return _by_id.get(id, {})
