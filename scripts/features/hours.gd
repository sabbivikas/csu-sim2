extends Node
## Opening hours (step 3a, parity rows "Hours"): every place in res://data/hours.json, on Cleveland time
## (scripts/world/clock.gd, so --time / ?time move it too). Sources and conflicts: research/hours-2026-12-03.md.
##
## API (main.features["hours"]):
##   is_open(key, at_unix := -1.0, card := false) -> bool   walk-in open now (card true: a Viking Card also opens
##                                                         "card access only" times)
##   student_card(key) -> bool                              a CSU page says students' cards open it (data "student_card")
##   state(key, at_unix := -1.0) -> String                  "open", "card", "closed" or "unknown" (not posted)
##   hours_text(key) -> String                              "Berkman Hall: Mon–Fri 7 am–10 pm, Sat 8:30 am–5:30 pm, …"
##   next_change(key) -> String                             "closes at 10 pm", "opens Sat 8:30 am", ""
##   closing(key, at_unix := -1.0) -> float                 0 open … 1 closed, eased over 15 minutes centred on the
##                                                         change (lights dim through closing time, brighten at opening)
##   light(key, at_unix := -1.0) -> float                   the light level a building's interior should have (1 lit,
##                                                         DIM closed); places with no walk-in hours all week (card
##                                                         access only) follow the Innerlink's 6 am–midnight: placed by rule
##   has(key) -> bool, place(key) -> Dictionary (the raw JSON entry), keys() -> Array
## Unknown keys count as open (a missing entry never locks a door) and are reported once.
##
## The closing rule for interiors (every 0.25 s): each loaded interior chunk ("in_*") takes its key from meta
## "hours_key", else from its first entrance's "hours"; its light level goes to every mesh under it as the instance
## uniform "hours_light" (the shaders read it once the kit/realism owner adds it: docs/parts/hours.md, integration
## requests) and to the chunk's meta "hours_light" for other modules. Until the shaders read it, a dim screen overlay
## stands in while the player is inside a dimmed chunk. Doors: interiors.gd _open() asks is_open() (integration request).
##
## Args: --hours=off (no dimming), --hours-debug (prints each chunk's key and level when it changes).

const PATH := "res://data/hours.json"
const RAMP_S := 900.0            # 15 minutes: lights ease through closing and opening
const DIM := 0.28                # interior light level when closed (night lighting and exit signs)
const TICK_S := 0.25
const DAYS := ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
const DAY_NAMES := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const ALIASES := {"berkman_hall": "berkman", "sc": "student_center", "rec": "rec_center"}
# Interior chunks with no meta "hours_key" and no entrance hours: the building each one is (manifest ids,
# tools/build_interiors.gd). Business and Music & Communications are card access only (S1), so their lights follow
# the Innerlink rule in light().
const CHUNK_KEYS := {"in_BH": "berkman", "in_BU": "business", "in_EG": "garage_east", "in_FH": "fenn_hall",
	"in_LAW": "law_building", "in_MU": "music_communication", "in_RC": "rec_center", "in_SC": "student_center",
	"in_SR": "science_research", "in_UR": "urban", "in_WG": "garage_west", "in_LIB": "library", "in_RT": "rhodes_tower"}

var data := {}
var places := {}
var _parsed := {}                # key -> {week: [7 specs], periods: [{from, to, week}], days: {date: spec}, outside}
var _warned := {}
var main: Node
var _t := 0.0
var _off := false
var _debug := false
var _chunks := {}                # id -> {key, level, meshes: Array[GeometryInstance3D]}
var _hook := -1                  # 1 when the interior shaders declare hours_light, 0 not, -1 not checked yet
var _overlay: ColorRect
var _overlay_layer: CanvasLayer


func setup(m: Node) -> void:
	main = m
	load_data()
	var a: Dictionary = main._args if "_args" in main else {}
	_off = String(a.get("hours", "")) == "off"
	_debug = a.has("hours-debug")
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 0          # under the HUD layer, over the 3D picture
	add_child(_overlay_layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_overlay.material = mat
	_overlay.color = Color.WHITE
	_overlay.visible = false
	_overlay_layer.add_child(_overlay)


func load_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("hours: cannot read " + PATH)
		return
	data = JSON.parse_string(f.get_as_text())
	places = data.get("places", {})
	preload("res://scripts/polish/dining_hours.gd").register(places) # polish: storefront room hours.
	_parsed.clear()
	for k in places:
		var p: Dictionary = places[k]
		var out := {"week": _parse_week(p.get("week", {})), "periods": [], "days": {},
			"outside": String(p.get("outside", "closed")), "exists": bool(p.get("exists", true))}
		for per in p.get("periods", []):
			out.periods.append({"from": String(per.from), "to": String(per.to), "name": String(per.get("name", "")),
				"week": _parse_week(per.week), "raw": per.week})
		var days: Dictionary = p.get("days", {})
		for d in days:
			out.days[String(d)] = _parse_spec(String(days[d]))
		out.never_open = _never_open(out)
		_parsed[k] = out


# --- API ------------------------------------------------------------------------------------------------------

func has(key: String) -> bool:
	return _parsed.has(_key(key))


func keys() -> Array:
	return places.keys()


func place(key: String) -> Dictionary:
	return places.get(_key(key), {})


## Whether a CSU page says a student's Viking Card opens this place's doors when its state is "card" (data/hours.json
## "student_card", with the source). Not listed: no card access for the player.
func student_card(key: String) -> bool:
	return data.get("student_card", {}).has(_key(key))


func is_open(key: String, at_unix := -1.0, card := false) -> bool:
	var s := state(key, at_unix)
	return s == "open" or (card and s == "card")


func state(key: String, at_unix := -1.0) -> String:
	key = _key(key)
	if not _parsed.has(key):
		if not _warned.has(key):
			_warned[key] = true
			push_warning("hours: no entry for '%s' (treated as open)" % key)
		return "open"
	var u := Clock.unix() if at_unix < 0.0 else at_unix
	return state_at(_parsed[key], u)


# codex/food: food counters use the same dated exceptions and Cleveland day boundaries as doors.
static func state_at(pp: Dictionary, u: float) -> String:
	if not pp.exists:
		return "closed"
	var loc := _local(u)
	var m: int = loc.hour * 60 + loc.minute
	var spec := _spec_for(pp, loc)
	for r in spec.r:
		if m >= r.x and m < r.y:
			return "open"
	# A range past midnight on the day before (end > 24:00).
	var prev := _local(u - 86400.0)
	var ps := _spec_for(pp, prev)
	for r in ps.r:
		if r.y > 1440 and m + 1440 < r.y:
			return "open"
	if spec.r.is_empty():
		return spec.s
	return pp.outside


func closing(key: String, at_unix := -1.0) -> float:
	var u := Clock.unix() if at_unix < 0.0 else at_unix
	return _ease(func(t): return 0.0 if state(key, t) == "open" else 1.0, u)


func light(key: String, at_unix := -1.0) -> float:
	var u := Clock.unix() if at_unix < 0.0 else at_unix
	key = _key(key)
	var k := key
	if String(places.get(key, {}).get("kind", "")) == "garage":
		return 1.0                     # garages stay lit when closed to cars (placed by rule)
	if _parsed.has(key) and _parsed[key].never_open and _parsed[key].exists:
		k = "innerlink"                # card access only all week: lit while the Innerlink is (placed by rule)
	return lerpf(1.0, DIM, _ease(func(t): return 1.0 if state(k, t) == "closed" else 0.0, u))


func hours_text(key: String) -> String:
	key = _key(key)
	var p: Dictionary = places.get(key, {})
	if p.is_empty():
		return ""
	if not bool(p.get("exists", true)):
		return "%s: no longer open (%s)" % [p.name, p.get("notes", "")]
	var loc := _local(Clock.unix())
	var ds := _date(loc)
	var week: Dictionary = p.get("week", {})
	var label := ""
	for per in _parsed[key].periods:
		if ds >= per.from and ds <= per.to:
			week = per.raw
			label = per.name
			break
	var parts := []
	for dk in week:
		parts.append("%s %s" % [_days_text(String(dk)), _spec_text(String(week[dk]))])
	var txt := "%s: %s" % [p.name, ", ".join(parts)]
	if label != "":
		txt += " (%s)" % label
	var days: Dictionary = p.get("days", {})
	if days.has(ds):
		txt += "; today %s" % _spec_text(String(days[ds]))
	return txt


func next_change(key: String) -> String:
	key = _key(key)
	if not _parsed.has(key):
		return ""
	var now := Clock.unix()
	var s0 := state(key, now)
	var t := _next_boundary(key, now, s0)
	if t < 0.0:
		return ""
	var s1 := state(key, t)
	var loc := _local(t)
	var today := _local(now)
	var when := _clock_text(loc.hour * 60 + loc.minute)
	if loc.hour == 0 and loc.minute == 0 and t - now < 86400.0:
		when = "at midnight"
	elif _date(loc) != _date(today):
		when = "%s %s" % [DAY_NAMES[loc.weekday], when]
	else:
		when = "at " + when
	match s1:
		"open": return ("opens " if s0 != "open" else "") + when
		"card": return ("closes " if s0 == "open" else "card access only from ") + when
		"unknown": return "hours not posted from " + when
		_: return "closes " + when


# --- the closing rule for interiors -------------------------------------------------------------------------

func _process(delta: float) -> void:
	if main == null or _off:
		return
	_t += delta
	if _t < TICK_S:
		return
	_t = 0.0
	var st = main.streamer
	if st == null:
		return
	var now := Clock.unix()
	# codex/food: nearby rooms and corridors often share the same schedule.
	var light_by_key := {}
	var dim_here := 1.0
	var p: Vector3 = main.player.global_position if main.player else Vector3.INF
	var inside: bool = main.interiors.inside if main.interiors else false
	for id in st.loaded:
		if not String(id).begins_with("in_"):
			continue
		var n: Node = st.loaded[id]
		if not is_instance_valid(n):
			continue
		var c: Dictionary = _chunks.get(id, {})
		if c.is_empty() or c.node != n:
			c = {"node": n, "key": _chunk_key(String(id), n), "level": -1.0, "meshes": [], "mkeys": [], "il": _has_link(n) and not n.has_meta("hours_key") and n.get_meta("entrances", []).is_empty()}
			_collect(n, c.meshes)
			c.meshes = c.meshes.filter(func(mi): return not (mi is Label3D))
			for mi in c.meshes:
				c.mkeys.append(_mesh_key(mi, n))
			c["mats"] = {}               # mesh key ("" or "innerlink") -> {shared material: this chunk's copy}
			for i in c.meshes.size():
				_rebind(c.meshes[i], c.mats.get_or_add(c.mkeys[i], {}))
			_chunks[id] = c
			if _hook < 0:
				_hook = 1 if _has_hook(c.meshes) else 0
		if c.key == "":
			continue
		var lv := _tick_light(light_by_key, c.key, now)
		if c.il:                       # an Innerlink corridor chunk with no door of its own: lit while the Innerlink is open
			lv = maxf(lv, _tick_light(light_by_key, "innerlink", now))
		var lil := _tick_light(light_by_key, "innerlink", now)        # Innerlink corridor meshes (meta hours_key "innerlink") stay lit until midnight
		var sig := lv + lil * 0.001
		if absf(sig - c.level) > 0.00001:
			c.level = sig
			n.set_meta("hours_light", lv)
			if _hook == 1:
				for mk in c.mats:
					for dup in c.mats[mk].values():
						dup.set_shader_parameter("hours_light", maxf(lv, lil) if mk == "innerlink" else lv)
			if _debug:
				print("HOURS %s key=%s state=%s light=%.2f" % [id, c.key, state(c.key, now), lv])
		if inside:
			var z := _zone_at(n, p)
			if not z.is_empty():
				var zk: String = String(z.hours) if z.has("hours") else ("innerlink" if String(z.text).contains("Innerlink") else c.key)
				var zl := _tick_light(light_by_key, zk, now)
				dim_here = minf(dim_here, zl)
	for id in _chunks.keys():
		if not st.loaded.has(id):
			_chunks.erase(id)
	# Fallback until the interior shaders read hours_light: dim the picture while inside a dimmed chunk.
	var want := _hook != 1 and dim_here < 0.999
	_overlay.visible = want
	if want:
		var k := lerpf(1.0, 0.45, inverse_lerp(1.0, DIM, dim_here))
		_overlay.color = Color(k, k, k * 1.04, 1.0)


func _tick_light(cache: Dictionary, key: String, now: float) -> float:
	if not cache.has(key):
		cache[key] = light(key, now)
	return cache[key]


func _chunk_key(id: String, n: Node) -> String:
	if n.has_meta("hours_key"):
		return String(n.get_meta("hours_key"))
	for e in n.get_meta("entrances", []):
		if e.has("hours") and String(e.hours) != "":
			return String(e.hours)
	return CHUNK_KEYS.get(id, "")


func _mesh_key(mi: Node, root: Node) -> String:
	var q := mi
	while q and q != root:
		if q.has_meta("hours_key"):
			return String(q.get_meta("hours_key"))
		q = q.get_parent()
	return ""


## Give a mesh this chunk's own copies of its interior materials (those whose shader reads hours_light), so the
## chunk's light level is one material parameter. (It was an instance uniform: each instance reserves a block of the
## renderer's 4096-slot buffer, and a few hundred interior meshes overflowed it, "Too many instances using shader
## instance variables".)
func _rebind(mi: GeometryInstance3D, cache: Dictionary) -> void:
	var dup := func(m: Material) -> Material:
		if not cache.has(m):
			cache[m] = m.duplicate()
		return cache[m]
	if _hooked(mi.material_override):
		mi.material_override = dup.call(mi.material_override)
		return
	if mi is MeshInstance3D and mi.mesh:
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if _hooked(m):
				mi.set_surface_override_material(i, dup.call(m))
	elif mi is MultiMeshInstance3D and mi.multimesh and mi.multimesh.mesh and mi.material_override == null:
		var mm: Mesh = mi.multimesh.mesh
		var first: Material = mm.surface_get_material(0) if mm.get_surface_count() > 0 else null
		var same := true
		for i in mm.get_surface_count():
			same = same and mm.surface_get_material(i) == first
		if same and _hooked(first):      # one material on every surface: override it whole
			mi.material_override = dup.call(first)


func _hooked(m: Material) -> bool:
	return m is ShaderMaterial and m.shader != null and m.shader.code.contains("hours_light")


func _collect(n: Node, out: Array) -> void:
	if n is GeometryInstance3D:
		out.append(n)
	for ch in n.get_children():
		_collect(ch, out)


func _has_hook(meshes: Array) -> bool:
	for mi in meshes:
		var mats := []
		if mi.material_override:
			mats.append(mi.material_override)
		if mi is MeshInstance3D and mi.mesh:
			for i in mi.mesh.get_surface_count():
				var sm: Material = mi.get_active_material(i)
				if sm:
					mats.append(sm)
		for mt in mats:
			if mt is ShaderMaterial and mt.shader and mt.shader.code.contains("hours_light"):
				return true
	return false


func _has_link(n: Node) -> bool:
	for z in n.get_meta("zones", []):
		if String(z.get("text", "")).contains("Innerlink"):
			return true
	return false


## The zone of chunk n the player stands in ({} if none). A zone may carry its own "hours" key (an Innerlink
## corridor inside a building that closes earlier): the overlay then follows the zone, not the chunk.
func _zone_at(n: Node, p: Vector3) -> Dictionary:
	var q := Vector2(p.x, p.z)
	for z in n.get_meta("zones", []):
		if p.y >= float(z.y0) - 0.5 and p.y <= float(z.y1) and Geometry2D.is_point_in_polygon(q, z.poly):
			return z
	return {}


# --- parsing and time -----------------------------------------------------------------------------------------

func _key(k: String) -> String:
	return ALIASES.get(k, k)


## Week dict {"mon-fri": "07:00-22:00", ...} -> 7 parsed specs indexed by Time weekday (0 Sunday).
func _parse_week(w: Dictionary) -> Array:
	var out := []
	out.resize(7)
	for dk in w:
		var spec := _parse_spec(String(w[dk]))
		for wd in _day_range(String(dk)):
			out[wd] = spec
	for i in 7:
		if out[i] == null:
			out[i] = {"r": [], "s": "unknown"}
	return out


func _day_range(dk: String) -> Array:
	if dk == "daily":
		return [0, 1, 2, 3, 4, 5, 6]
	var ends := dk.split("-")
	var a := DAYS.find(ends[0])
	var b := DAYS.find(ends[ends.size() - 1])
	if a < 0 or b < 0:
		push_error("hours: bad day range '%s'" % dk)
		return []
	var out := []
	var i := a
	while true:
		out.append(i)
		if i == b:
			break
		i = (i + 1) % 7
	return out


## "07:00-22:00,23:00-24:00" -> {r: [Vector2i(420, 1320), ...], s}; "closed" / "card" / "24h" / "unknown".
func _parse_spec(s: String) -> Dictionary:
	s = s.strip_edges()
	match s:
		"closed", "card", "unknown":
			return {"r": [], "s": s}
		"24h":
			return {"r": [], "s": "open"}
	var r := []
	for part in s.split(","):
		var ab := part.strip_edges().split("-")
		if ab.size() != 2:
			push_error("hours: bad range '%s'" % s)
			continue
		var a := _min(ab[0])
		var b := _min(ab[1])
		if b <= a:
			b += 1440
		r.append(Vector2i(a, b))
	return {"r": r, "s": "closed"}


func _min(hm: String) -> int:
	var p := hm.strip_edges().split(":")
	return int(p[0]) * 60 + (int(p[1]) if p.size() > 1 else 0)


func _never_open(pp: Dictionary) -> bool:
	for sp in pp.week:
		if not sp.r.is_empty() or sp.s == "open" or sp.s == "unknown":
			return false
	return true


static func _spec_for(pp: Dictionary, loc: Dictionary) -> Dictionary:
	var ds := _date(loc)
	if pp.days.has(ds):
		return pp.days[ds]
	for per in pp.periods:
		if ds >= per.from and ds <= per.to:
			return per.week[loc.weekday]
	return pp.week[loc.weekday]


static func _local(u: float) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(int(floor(u + Clock.utc_offset_h(u) * 3600.0)))


static func _date(loc: Dictionary) -> String:
	return "%04d-%02d-%02d" % [loc.year, loc.month, loc.day]


## Unix time of the next minute the state differs from s0, within 8 days, or -1. Checks only range ends and
## midnights, so it is cheap enough to call from UI code.
func _next_boundary(key: String, now: float, s0: String) -> float:
	var loc := _local(now)
	var off := Clock.utc_offset_h(now) * 3600.0
	var midnight: float = floor(now + off) - (loc.hour * 3600 + loc.minute * 60 + loc.second) - off
	var pp: Dictionary = _parsed[key]
	for day in 9:
		var d0: float = midnight + day * 86400.0
		var dl := _local(d0 + 3600.0)
		var cands := [0]
		for r in _spec_for(pp, dl).r:
			cands.append(r.x)
			cands.append(r.y)
		cands.sort()
		for c in cands:
			var t: float = d0 + c * 60.0
			# Daylight-saving days: re-anchor on the local clock.
			t += (Clock.utc_offset_h(d0) - Clock.utc_offset_h(t)) * 3600.0
			if t > now + 30.0 and state(key, t) != s0:
				return t
	return -1.0


## f(t) is 0 or 1; returns it eased over RAMP_S centred on the nearest change (a bisection finds the edge).
func _ease(f: Callable, u: float) -> float:
	var h := RAMP_S * 0.5
	var a: float = f.call(u - h)
	var b: float = f.call(u + h)
	if a == b:
		return a
	var lo := u - h
	var hi := u + h
	for i in 12:
		var mid := (lo + hi) * 0.5
		if f.call(mid) == a:
			lo = mid
		else:
			hi = mid
	var x := clampf((u - (hi - h)) / RAMP_S, 0.0, 1.0)
	return lerpf(a, b, smoothstep(0.0, 1.0, x))


func _clock_text(m: int) -> String:
	m = m % 1440
	var h: int = m / 60
	var mm: int = m % 60
	if m == 0:
		return "midnight"
	if m == 720:
		return "noon"
	var h12: int = 12 if h % 12 == 0 else h % 12
	return ("%d" % h12 if mm == 0 else "%d:%02d" % [h12, mm]) + (" am" if h < 12 else " pm")


func _spec_text(s: String) -> String:
	match s:
		"closed": return "closed"
		"card": return "card access only"
		"24h": return "open 24 hours"
		"unknown": return "hours not posted"
	var parts := []
	for r in _parse_spec(s).r:
		var e: int = r.y
		parts.append("%s–%s" % [_clock_text(r.x), "midnight" if e % 1440 == 0 else _clock_text(e)])
	return ", ".join(parts)


func _days_text(dk: String) -> String:
	if dk == "daily":
		return "daily"
	var ends := dk.split("-")
	var out := []
	for e in ends:
		out.append(e.capitalize())
	return "–".join(out)
