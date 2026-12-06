extends Node
## Minimap and full map (port of the three.js game's src/hud.js, part "ui", 3 Dec 2026).
##
## The map is painted once, after play starts, from the baked map data (assets/ui/map_shapes.res: OSM areas,
## streets, footpaths and building footprints from data/world.json) into a 2048 px image (1024 on phones) covering
## 2.4 km round the origin, in the old game's colours. The minimap updates its shader and overlay when their inputs change.
##   - Minimap: round, 170 m from the player to the rim, top right; forward is up unless Settings > "Minimap
##     north-up" (then the arrow turns). Settings > "Minimap" hides it. Click it for the full map.
##   - Full map: the whole campus framed (620 m half-span round (30, 120)), campus buildings named, a yellow dot
##     for you. Open map key (M) or click the minimap; click or M again to close. The player stands still meanwhile.
## API: open_full(on), is_full_open(), texture (ImageTexture once painted).

const C := preload("res://scripts/ui/common.gd")
const MapData := preload("res://scripts/ui/map_data.gd")
const HALF := 1200.0                 # metres from the origin to the image edge
const VIEW := 170.0                  # metres from the player to the minimap rim
const COL := {"bg": "#55574f", "road": "#2f3134", "walk": "#a09e95", "grass": "#5a7a3a", "wood": "#4a6a30",
	"water": "#2c4f63", "pitch": "#5f8540", "parking": "#3f4043", "sand": "#b8a981", "campus": "#e2ddd0", "city": "#8b8e92"}
const NAME_TRIM := "^Cleveland State University |^CSU |, CSU$"

var main: Node
var texture: Texture2D
var size_px := 2048
var _state := 0                      # 0 waiting for play, 1 painting, 2 ready
var _mini: Control
var _mini_mat: ShaderMaterial
var _overlay: Control
var _full_layer: CanvasLayer
var _full: Control
var _labels: Array = []              # [text, Vector2 world]
var _yaw := 0.0
var _pos := Vector2.ZERO
var _north_up := false
var _downtown_map: Texture2D
var _downtown_center := Vector2.ZERO
var _downtown_half := HALF
var _bound_map: Texture2D
var _map_uv := Vector2.INF
var _map_angle := INF
var _markers: Array = []
var _overlay_size := Vector2.ZERO
var _overlay_scale := 0.0

const SHADER := """
shader_type canvas_item;
uniform sampler2D map : filter_linear, repeat_disable;
uniform vec2 center = vec2(0.5);     // player, in map uv
uniform float angle = 0.0;           // map turned by this (forward up)
uniform float span = 0.07;           // uv from the centre to the rim
uniform vec4 bg : source_color = vec4(0.333, 0.341, 0.31, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;                         // -1..1, y down
	float r = length(p);
	if (r > 1.0) discard;
	float c = cos(angle), s = sin(angle);
	vec2 q = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);    // undo the map's turn
	vec2 uv = center + q * span;
	vec4 m = (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) ? bg : texture(map, uv);
	float rim = smoothstep(0.955, 0.975, r);
	COLOR = vec4(mix(m.rgb, vec3(1.0), rim * 0.35), 1.0 - smoothstep(0.985, 1.0, r) * 1.0);
}
"""


func setup(m: Node) -> void:
	main = m
	size_px = 1024 if C.is_phone(main) else 2048
	var s: float = main._hud_scale
	var d := (96.0 if C.is_phone(main) else 132.0) * s # polish
	_mini = ColorRect.new()
	_mini.name = "Minimap"
	_mini.custom_minimum_size = Vector2(d, d)
	_mini.size_flags_horizontal = Control.SIZE_SHRINK_END
	_mini.tooltip_text = "Open the map"
	_mini.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mini_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mini_mat.shader = sh
	_mini_mat.set_shader_parameter("span", VIEW / (2.0 * HALF))
	_mini.material = _mini_mat
	_mini.visible = false
	_mini.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			open_full(true)
			_mini.accept_event())
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	_mini.add_child(_overlay)
	C.add_to_column(main, _mini, 0)

	_full_layer = CanvasLayer.new()
	_full_layer.layer = 15
	_full_layer.visible = false
	add_child(_full_layer)
	_full = Control.new()
	_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_full.draw.connect(_draw_full)
	_full.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			open_full(false)
			_full.accept_event())
	_full_layer.add_child(_full)
	var hint := C.label("Click or press the map key to close", 13 * s, C.DIM)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -60 * s
	hint.offset_left = -300 * s
	hint.offset_right = 300 * s
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hint.add_theme_constant_override("outline_size", 4)
	_full.add_child(hint)
	if main._args.has("fullmap"):       # screenshots: open the full map once painted
		set_meta("open_when_ready", true)


func is_full_open() -> bool:
	return _full_layer.visible


func open_full(on: bool) -> void:
	if on and texture == null:
		return
	_full_layer.visible = on
	C.hold(main, "fullmap", on)
	if on:
		_full.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if main == null or _state != 2:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var hit := e.is_action_pressed(&"csu_map") if InputMap.has_action(&"csu_map") else (e as InputEventKey).physical_keycode == KEY_M
		if hit:
			open_full(not is_full_open())
			get_viewport().set_input_as_handled()
		elif is_full_open() and (e as InputEventKey).keycode == KEY_ESCAPE:
			open_full(false)
			get_viewport().set_input_as_handled()


func _process(_dt: float) -> void:
	if main == null:
		return
	if _state == 0:
		# Desktop: paint behind the loading screen (the paint is a 0.6-0.7 s stop: ~19.5k canvas draws, a 2048 px
		# read-back and its mipmaps). Web: after play starts, as before (a stopped page reads no downloads).
		if main._playable_ms >= 0 or not OS.has_feature("web"):
			_state = 1
			_paint()
		return
	if _state != 2:
		return
	var st = main.features.get("settings")
	var show: bool = st == null or st.value("minimap")
	var north_up: bool = st != null and st.value("northUp")
	var ui = main.features.get("ui")
	if ui and ui.has_method("on_title") and ui.on_title():
		show = false
	var revealed := show and not _mini.visible
	_mini.visible = show
	if not show and not is_full_open():
		return
	var p: Vector3 = main.player.global_position
	var pos := Vector2(p.x, p.z)
	var yaw: float = main.player.yaw
	var moved := pos != _pos or yaw != _yaw or north_up != _north_up
	_pos = pos
	_yaw = yaw
	_north_up = north_up
	if not show:
		return
	_update_map()
	var run = main.features.get("vikingrun")
	var markers: Array = run.markers() if run and run.has_method("markers") else []
	var markers_changed := markers != _markers
	if markers_changed:
		_markers = markers.duplicate()
	if moved or revealed or markers_changed or _overlay_size != _mini.size or _overlay_scale != main._hud_scale:
		_overlay_size = _mini.size
		_overlay_scale = main._hud_scale
		_overlay.queue_redraw()


func set_downtown_map(map: Texture2D, center: Vector2, half: float) -> void:
	_downtown_map = map
	_downtown_center = center
	_downtown_half = half


func _update_map() -> void:
	var map := texture
	var uv := (_pos / HALF + Vector2.ONE) * 0.5
	var rel := _pos - _downtown_center
	if _downtown_map and (_pos.x < -1030.0 or _pos.y < -1030.0) and absf(rel.x) < _downtown_half - VIEW and absf(rel.y) < _downtown_half - VIEW:
		map = _downtown_map
		uv = (rel / _downtown_half + Vector2.ONE) * 0.5
	if map != _bound_map:
		_bound_map = map
		_mini_mat.set_shader_parameter("map", map)
	if uv != _map_uv:
		_map_uv = uv
		_mini_mat.set_shader_parameter("center", uv)
	var angle := 0.0 if _north_up else _yaw
	if angle != _map_angle:
		_map_angle = angle
		_mini_mat.set_shader_parameter("angle", angle)


## Paint the map once into an image (a SubViewport drawn one time, read back, then freed).
func _paint() -> void:
	var md = MapData.get_shared()
	var sv := SubViewport.new()
	sv.size = Vector2i(size_px, size_px)
	sv.transparent_bg = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	sv.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(COL.bg)
	bg.size = Vector2(size_px, size_px)
	sv.add_child(bg)
	var painter := Node2D.new()
	painter.draw.connect(_draw_map.bind(painter, md))
	sv.add_child(painter)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	if img and not img.is_empty():
		img.generate_mipmaps()
		texture = ImageTexture.create_from_image(img)
		sv.queue_free()
	else:                                 # headless: no pixels to read; keep the viewport's texture
		texture = sv.get_texture()
	var trim := RegEx.create_from_string(NAME_TRIM)
	for b in md.buildings:
		if not b[0] or b[1] == "":
			continue
		var name := trim.sub(b[1], "", true)
		if _labels.any(func(x): return x[0] == name):
			continue
		_labels.append([name, b[3].get_center()])
	_state = 2
	print("ui minimap: painted %d px map" % size_px)
	if has_meta("open_when_ready"):
		open_full(true)


func _draw_map(n: Node2D, md) -> void:
	var k := size_px / (2.0 * HALF)
	var off := Vector2(HALF, HALF)
	for a in md.areas:
		var pts: PackedVector2Array = a[1]
		var q := PackedVector2Array()
		q.resize(pts.size())
		for i in pts.size():
			q[i] = (pts[i] + off) * k
		if q.size() >= 3 and not Geometry2D.triangulate_polygon(q).is_empty():
			n.draw_colored_polygon(q, Color(COL.get(a[0], COL.bg)))
	for walk in [false, true]:
		var col := Color(COL.walk if walk else COL.road)
		for r in md.roads:
			if r[0] != walk:
				continue
			var pts: PackedVector2Array = r[3]
			var w := maxf(1.0, r[1] * k)
			var q := PackedVector2Array()
			q.resize(pts.size())
			for i in pts.size():
				q[i] = (pts[i] + off) * k
			n.draw_polyline(q, col, w, true)
			if w > 2.5:                                  # round joins and caps
				for c in q:
					n.draw_circle(c, w * 0.5, col)
	for b in md.buildings:
		var pts: PackedVector2Array = b[2]
		var q := PackedVector2Array()
		q.resize(pts.size())
		for i in pts.size():
			q[i] = (pts[i] + off) * k
		if q.size() >= 3 and not Geometry2D.triangulate_polygon(q).is_empty():
			n.draw_colored_polygon(q, Color(COL.campus if b[0] else COL.city))


func _draw_overlay() -> void:
	var R := _mini.size.x * 0.5
	var ctr := Vector2(R, R)
	var a := 0.0 if _north_up else _yaw
	var ca := cos(a)
	var sa := sin(a)
	var story = main.features.get("story")
	if story and not story.current.is_empty() and (not story.mobile or (main.features.has("smartphone") and not main.features.smartphone.pin.is_empty())):
		var direction: Vector2 = ((main.features.smartphone.pin.get("pin",story.current.pin) if main.features.has("smartphone") else story.current.pin) - _pos).rotated(a) * R / VIEW
		_overlay.draw_circle(ctr + direction.limit_length(R-8), 5, Color.CYAN)
	var housing = main.features.get("housing") # polish
	if housing and housing.map_home.is_finite():
		var home: Vector3 = housing.map_home
		var offset := (Vector2(home.x, home.z) - _pos).rotated(a) * R / VIEW
		var center := ctr + offset.limit_length(R - 12.0 * main._hud_scale)
		var unit: float = main._hud_scale
		var house := PackedVector2Array()
		for corner in [Vector2(-7,0),Vector2(0,-7),Vector2(7,0),Vector2(5,0),Vector2(5,6),Vector2(-5,6),Vector2(-5,0)]:
			house.append(center + corner * unit)
		_overlay.draw_circle(center, 9 * unit, Color("#293632"))
		_overlay.draw_colored_polygon(house, Color("#ffe69b"))
	var booths = main.features.get("photobooth")
	if booths:
		for world: Vector2 in booths.markers.values():
			var offset := (world-_pos).rotated(a)*R/VIEW
			if offset.length()<R-8: _booth_marker(_overlay,ctr+offset)
	for m in _markers:
		var dx: float = (m.x - _pos.x) * R / VIEW
		var dz: float = (m.y - _pos.y) * R / VIEW
		var p := Vector2(dx * ca - dz * sa, dx * sa + dz * ca)
		var d := p.length()
		var edge: float = R - 9.0 * main._hud_scale
		if d > edge:
			p *= edge / d
		var rad: float = (5.0 if d > edge else 7.0) * main._hud_scale
		_overlay.draw_circle(ctr + p, rad + 2.0, Color(0, 0, 0, 0.55))
		_overlay.draw_circle(ctr + p, rad, C.ACCENT)
	var t := Transform2D(0.0 if not _north_up else -_yaw, ctr)
	var s: float = main._hud_scale
	var arrow := PackedVector2Array([Vector2(0, -9), Vector2(6, 7), Vector2(0, 3), Vector2(-6, 7)])
	for i in arrow.size():
		arrow[i] = t * (arrow[i] * s * 1.1)
	_overlay.draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(arrow[0])
	_overlay.draw_polyline(arrow, Color(0, 0, 0, 0.6), 1.5)


func _booth_marker(canvas: Control, center: Vector2) -> void:
	canvas.draw_rect(Rect2(center-Vector2(6,4),Vector2(12,9)),Color("#ff8dc9"))
	canvas.draw_circle(center,2.8,Color("#362639"))

func _draw_full() -> void:
	var sz := _full.size
	_full.draw_rect(Rect2(Vector2.ZERO, sz), Color(COL.bg))
	if texture == null:
		return
	var downtown := _downtown_map!=null and _pos.x < -1030.0
	var center := _pos if downtown else Vector2(30,120)
	var span := 820.0 if downtown else 620.0
	var story = main.features.get("story")
	if story and not story.current.is_empty():
		var pin: Vector2 = main.features.smartphone.pin.get("pin",story.current.pin) if main.features.has("smartphone") else story.current.pin
		var delta := (pin-center).abs()
		span = maxf(span,maxf(delta.x,delta.y)+90)
	var k := minf(sz.x,sz.y)/(2.0*span)
	var to := func(w: Vector2) -> Vector2: return sz*.5+(w-center)*k
	var tl: Vector2 = to.call(Vector2(-HALF,-HALF))
	_full.draw_texture_rect(texture,Rect2(tl,Vector2.ONE*2*HALF*k),false)
	if _downtown_map and (downtown or span>1200):
		var corner: Vector2 = to.call(_downtown_center-Vector2.ONE*_downtown_half)
		_full.draw_texture_rect(_downtown_map,Rect2(corner,Vector2.ONE*2*_downtown_half*k),false)
	var font := ThemeDB.fallback_font
	var fs := int(11.0 * main._hud_scale * maxf(1.0, sz.y / 720.0))
	for l in _labels:
		var p: Vector2 = to.call(l[1])
		var w := font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_full.draw_string_outline(font, p - Vector2(w * 0.5, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.67))
		_full.draw_string(font, p - Vector2(w * 0.5, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var run = main.features.get("vikingrun")
	if run and run.has_method("markers"):
		for m in run.markers():
			_full.draw_circle(to.call(m), 7.0 * main._hud_scale, C.ACCENT)
	if story and not story.current.is_empty():
		var target: Vector2 = to.call(main.features.smartphone.pin.get("pin",story.current.pin) if main.features.has("smartphone") else story.current.pin)
		_full.draw_circle(target,7,Color.CYAN)
		_full.draw_string_outline(font,target+Vector2(10,-8),"Goal",HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color.BLACK)
		_full.draw_string(font,target+Vector2(10,-8),"Goal",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	var booths = main.features.get("photobooth")
	if booths:
		for world: Vector2 in booths.markers.values(): _booth_marker(_full,to.call(world))
	var me: Vector2 = to.call(_pos)
	_full.draw_circle(me, 7.0 * main._hud_scale, Color(0, 0, 0, 0.6))
	_full.draw_circle(me, 6.0 * main._hud_scale, Color("#ffd24a"))
