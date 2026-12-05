extends SceneTree
## Furniture check (owner, 4 Dec 2026: The Lumen's leasing desk looked tipped, a red-framed panel floated, a chair
## hovered, an EXIT sign poked through a wall). Headless, over what every interior generator built, as recorded by
## tools/interiors/kit.gd and saved by tools/bake_collision.gd in world/furniture/<chunk>.bin:
##   godot --headless --path . --script res://tools/test/furniture_check.gd [-- --only=in_HOUSING]
## Every box and prop the kit made is checked:
##   floor    a prop (chair, table, sofa, bench, bin, shelf) stands on a floor or on something: its base within 2 cm
##            of a floor or of the top of another thing under it (a ray down from its base)
##   sunk     no floor passes through a thing's lower part by more than 2 cm
##   hover    a group of touching things whose lowest point is 2-15 cm over a floor (a chair or desk off the floor)
##   float    a group of touching things that touches no floor, wall, ceiling or anything that does (a sign, a
##            screen or a lamp in mid-air)
##   upright  a prop stands upright; a box is not tilted unless its maker is in ALLOW.tilt
##   wall     nothing passes through a wall (more than 2 cm on both sides, where the wall is solid, not an opening,
##            and not just at the wall's end, where walls and caps meet); wall-mounted things sit flush on one side
##   room     every thing's centre is inside one of the interior's rooms (zones), or on its walls
##   text     every text label sits on something (within 3 cm of a thing or a wall)
## Each failure prints: interior, check, maker (generator file:line function, "kit.<helper>" if a kit helper made
## it), position. Exit 1 on any failure.

const T := 0.02              # 2 cm
const CELL := 2.0

## Allowed by maker (a substring of the tag), per check, with the reason.
const ALLOW := {
	"tilt": [
		"kit.clock",          # clock hands turn about the wall's normal
		"[vault]",            # Cafe Ah-Roma's barrel vault: boxes along an arc
		"kit._leaf",          # door leaves drawn open turn about their hinge (a vertical axis: never tilted)
	],
	"wall": [
		"kit.door",           # door frames wrap the wall's edge round an opening (the frame is the wall's thickness)
		"kit.window",         # window frames and sills the same
		"kit._leaf",          # open leaves stand in the opening
		"[door frame]",       # hand-built door frames (Lofts 301) wrap the opening the same way
		"timed_door",         # the hours-locked doors' frames (lg_parts.gd timed_door) wrap the opening the same way
		"_structure",         # the library's ceiling beams run on over the study rooms' partitions (structure)
		"_duct",              # an exposed duct runs on through the partitions under the ceiling, as real ones do
	],
	"room": [
		"[roof lamp]",        # the garages' roof lamp poles stand in the open air over the roof
	],
	"float": [],
}

var only := ""
var fails := 0
var by_kind := {}
var lines: Array = []
var all_walls: Array = []
var all_wgrid := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var t0 := Time.get_ticks_msec()
	var files := Array(DirAccess.get_files_at("res://world/furniture")).filter(func(f): return f.ends_with(".bin"))
	files.sort()
	var n_items := 0
	var n_chunks := 0
	# Every interior's walls, for what hangs on a wall built by another chunk (a lift's floor display on the
	# Innerlink corridor's wall): they hold things up; crossing is judged per chunk.
	for f in files:
		var fa0 := FileAccess.open_compressed("res://world/furniture/" + f, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var d0: Dictionary = fa0.get_var()
		fa0.close()
		for r in d0.recs:
			var X: Transform3D = r.get("xf", Transform3D())
			for w in r.walls:
				var A := X * Vector3(w[0].x, 0, w[0].y)
				var B := X * Vector3(w[1].x, 0, w[1].y)
				var ww := [Vector2(A.x, A.z), Vector2(B.x, B.z), float(w[2]) + X.origin.y, float(w[3]) + X.origin.y, w[4]]
				all_walls.append(ww)
				_put(all_wgrid, Rect2(ww[0], Vector2.ZERO).expand(ww[1]).grow(0.1), all_walls.size() - 1)
	# Interiors not built with the kit (tools/build_interiors.gd: the Innerlink corridors, Berkman): their baked
	# wall boxes (tools/bake_collision.gd _box_walls), so what the kit hung on them counts as held.
	var have := {}
	for f in files:
		have[String(f).get_basename()] = true
	for f in DirAccess.get_files_at("res://world/chunks"):
		var cid := String(f).get_basename()
		if not cid.begins_with("in_") or not f.ends_with(".scn") or have.has(cid):
			continue
		var root: Node = (load("res://world/chunks/" + f) as PackedScene).instantiate()
		for body in root.find_children("Walls_*", "StaticBody3D", true, false):
			for cs in body.get_children():
				if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D):
					continue
				var xf: Transform3D = (body as Node3D).transform * (cs as Node3D).transform
				var size: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
				var ax := [xf.basis.x.normalized(), xf.basis.y.normalized(), xf.basis.z.normalized()]
				var dims := [size.x * xf.basis.x.length(), size.y * xf.basis.y.length(), size.z * xf.basis.z.length()]
				var up := -1
				var along := -1
				for k in 3:
					if absf((ax[k] as Vector3).y) > 0.99:
						up = k
				if up < 0:
					continue
				for k in 3:
					if k != up and (along < 0 or dims[k] > dims[along]):
						along = k
				var c := xf.origin
				var d: Vector3 = ax[along] * dims[along] / 2.0
				var ww := [Vector2(c.x - d.x, c.z - d.z), Vector2(c.x + d.x, c.z + d.z), c.y - dims[up] / 2.0, c.y + dims[up] / 2.0, []]
				all_walls.append(ww)
				_put(all_wgrid, Rect2(ww[0], Vector2.ZERO).expand(ww[1]).grow(0.1), all_walls.size() - 1)
		# One-sided wall faces stay in the trimesh: each vertical triangle as a wall piece (its x/z span, its height).
		for body in root.find_children("*", "StaticBody3D", true, false):
			for cs in body.get_children():
				if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is ConcavePolygonShape3D):
					continue
				var xf: Transform3D = (body as Node3D).transform * (cs as Node3D).transform
				var fs: PackedVector3Array = ((cs as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces()
				for t in range(0, fs.size(), 3):
					var p0: Vector3 = xf * fs[t]
					var p1: Vector3 = xf * fs[t + 1]
					var p2: Vector3 = xf * fs[t + 2]
					var nrm := (p1 - p0).cross(p2 - p0)
					if nrm.length() < 1e-6 or absf(nrm.normalized().y) > 0.05:
						continue
					var dir := Vector2(nrm.z, -nrm.x).normalized()
					var ts := [Vector2(p0.x, p0.z).dot(dir), Vector2(p1.x, p1.z).dot(dir), Vector2(p2.x, p2.z).dot(dir)]
					var lo := 0
					var hi := 0
					for k in 3:
						if ts[k] < ts[lo]: lo = k
						if ts[k] > ts[hi]: hi = k
					var pa: Vector3 = [p0, p1, p2][lo]
					var pb: Vector3 = [p0, p1, p2][hi]
					if Vector2(pa.x, pa.z).distance_to(Vector2(pb.x, pb.z)) < 0.05:
						continue
					var ww := [Vector2(pa.x, pa.z), Vector2(pb.x, pb.z), minf(p0.y, minf(p1.y, p2.y)), maxf(p0.y, maxf(p1.y, p2.y)), []]
					all_walls.append(ww)
					_put(all_wgrid, Rect2(ww[0], Vector2.ZERO).expand(ww[1]).grow(0.1), all_walls.size() - 1)
		root.free()
	for f in files:
		if only != "" and not String(f).begins_with(only):
			continue
		var fa := FileAccess.open_compressed("res://world/furniture/" + f, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var d: Dictionary = fa.get_var()
		fa.close()
		var before := fails
		var n := _check(d)
		n_items += n
		n_chunks += 1
		print("CHUNK %s: %d things, %d failures" % [d.id, n, fails - before])
	for l in lines:
		print(l)
	var keys := by_kind.keys()
	keys.sort_custom(func(a, b): return by_kind[a] > by_kind[b])
	for k in keys:
		print("COUNT %5d  %s" % [by_kind[k], k])
	print("FURNITURE CHECK: %d things in %d interiors, %d failures (%.1f s)" % [n_items, n_chunks, fails, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if fails > 0 else 0)


func _allowed(check: String, tag: String) -> bool:
	for s in ALLOW.get(check, []):
		if tag.contains(s):
			return true
	return false


func _fail(id: String, check: String, tag: String, p: Vector3, what: String) -> void:
	fails += 1
	var key := "%s %s: %s" % [id, check, tag]
	by_kind[key] = by_kind.get(key, 0) + 1
	lines.append("FAIL %s %s: %s at (%.2f, %.2f, %.2f): %s" % [id, check, tag, p.x, p.y, p.z, what])


# --- geometry ------------------------------------------------------------------------------------------------------

## An oriented box: centre, unit axes, half sizes, the 8 corners and the world AABB.
func _obb(it: Array) -> Dictionary:
	var xf: Transform3D = it[2]
	var lo: Vector3 = it[3]
	var hi: Vector3 = it[4]
	var c := xf * ((lo + hi) * 0.5)
	var h := (hi - lo).abs() * 0.5
	var ax := [xf.basis.x, xf.basis.y, xf.basis.z]
	var hs := [h.x * ax[0].length(), h.y * ax[1].length(), h.z * ax[2].length()]
	ax = [ax[0].normalized(), ax[1].normalized(), ax[2].normalized()]
	var corners := PackedVector3Array()
	var bb := AABB(c, Vector3.ZERO)
	for i in 8:
		var p: Vector3 = c + ax[0] * hs[0] * (1 if i & 1 else -1) + ax[1] * hs[1] * (1 if i & 2 else -1) + ax[2] * hs[2] * (1 if i & 4 else -1)
		corners.append(p)
		bb = bb.expand(p)
	return {"c": c, "ax": ax, "hs": hs, "corners": corners, "bb": bb, "tag": it[1], "kind": it[0], "basis": xf.basis}


func _cells(r: Rect2) -> Array:
	var out := []
	for x in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
		for z in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
			out.append(Vector2i(x, z))
	return out


func _put(grid: Dictionary, r: Rect2, v) -> void:
	for c in _cells(r):
		if not grid.has(c):
			grid[c] = []
		grid[c].append(v)


func _near(grid: Dictionary, r: Rect2) -> Array:
	var seen := {}
	var out := []
	for c in _cells(r):
		for v in grid.get(c, []):
			if not seen.has(v):
				seen[v] = true
				out.append(v)
	return out


func _xz(bb: AABB) -> Rect2:
	return Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)


# --- the check -----------------------------------------------------------------------------------------------------

func _check(d: Dictionary) -> int:
	var id: String = d.id
	var items: Array = []
	var walls: Array = []
	var surfs: Array = []      # [kind "floor"|"ceil", poly, y]
	var labels: Array = []
	for r in d.recs:
		var X: Transform3D = r.get("xf", Transform3D())
		var X2 := func(q: Vector2) -> Vector2:
			var p3 := X * Vector3(q.x, 0.0, q.y)
			return Vector2(p3.x, p3.z)
		var XP := func(poly: PackedVector2Array) -> PackedVector2Array:
			var out := PackedVector2Array()
			for q in poly:
				out.append(X2.call(q))
			return out
		for it in r.items:
			it = it.duplicate()
			it[2] = X * (it[2] as Transform3D)
			var o := _obb(it)
			if o.bb.size.length() < 0.004:
				continue
			items.append(o)
		for w in r.walls:
			walls.append([X2.call(w[0]), X2.call(w[1]), float(w[2]) + X.origin.y, float(w[3]) + X.origin.y, w[4]])
		for f in r.floors:
			surfs.append(["floor", XP.call(f[0]), float(f[1]) + X.origin.y, true])
		for f in r.ceils:
			surfs.append(["ceil", XP.call(f[0]), float(f[1]) + X.origin.y, true])
		for l in r.labels:
			labels.append([X * (l[0] as Transform3D), l[1]])
		# Horizontal collision triangles (stairs, landings, aprons, tops of solid boxes) are floors too.
		var fc: PackedVector3Array = r.faces
		for i in range(0, fc.size(), 3):
			var a := X * fc[i]; var b := X * fc[i + 1]; var c := X * fc[i + 2]
			var nn := (b - a).cross(c - a)
			if nn.length() < 1e-6 or absf(nn.normalized().y) < 0.99 or absf(a.y - b.y) > 0.005 or absf(a.y - c.y) > 0.005:
				continue
			surfs.append(["floor", PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)]), a.y, false])
	# Grids.
	var sgrid := {}
	for i in surfs.size():
		var poly: PackedVector2Array = surfs[i][1]
		var r := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			r = r.expand(q)
		_put(sgrid, r, i)
	var wgrid := {}
	for i in walls.size():
		var a: Vector2 = walls[i][0]
		var b: Vector2 = walls[i][1]
		_put(wgrid, Rect2(a, Vector2.ZERO).expand(b).grow(0.1), i)
	var igrid := {}
	for i in items.size():
		_put(igrid, _xz(items[i].bb).grow(T), i)
	var zones: Array = d.zones

	# Per item: what it touches.
	var parent := range(items.size())
	var anchored := []
	anchored.resize(items.size())
	anchored.fill(false)
	var floor_under := []              # the nearest floor height at or under each item's base (NAN if none)
	floor_under.resize(items.size())
	for i in items.size():
		var o: Dictionary = items[i]
		var bb: AABB = o.bb
		var base := bb.position.y
		var top := bb.end.y
		var pts := _foot(o)
		var near_s := _near(sgrid, _xz(bb))
		var fu := NAN
		var on_floor := false
		var at_ceil := false
		var sunk := 0.0
		for si in near_s:
			var s: Array = surfs[si]
			var y: float = s[2]
			var hit := false
			for q in pts:
				if Geometry2D.is_point_in_polygon(q, s[1]):
					hit = true
					break
			if not hit:
				continue
			if s[0] == "floor":
				if absf(y - base) <= T + 0.001:
					on_floor = true
				if y <= base + T + 0.001 and (is_nan(fu) or y > fu):
					fu = y
				if s[3] and y > base + T + 0.001 and y < top - T and top - base < 2.4 and Geometry2D.is_point_in_polygon(pts[0], s[1]):
					sunk = maxf(sunk, y - base)
			elif absf(y - top) <= T + 0.001:
				at_ceil = true
		floor_under[i] = fu
		if sunk > 0.0 and not _allowed("sunk", o.tag):
			_fail(id, "sunk", o.tag, Vector3(o.c.x, base, o.c.z), "a floor at %.2f passes %.0f cm up through it" % [base + sunk, sunk * 100.0])
		var on_wall := false
		for wi in _near(wgrid, _xz(bb).grow(T)):
			var w: Array = walls[wi]
			var res := _vs_wall(o, w)
			if res.touch:
				on_wall = true
			if res.cross > 0.0 and not _allowed("wall", o.tag):
				_fail(id, "wall", o.tag, o.c, "passes %.0f cm through the wall from (%.2f, %.2f) to (%.2f, %.2f)" % [res.cross * 100.0, w[0].x, w[0].y, w[1].x, w[1].y])
		if not on_wall:
			for wi in _near(all_wgrid, _xz(bb).grow(T)):
				if _vs_wall(o, all_walls[wi]).touch:
					on_wall = true
					break
		anchored[i] = on_floor or at_ceil or on_wall
		o["walled"] = on_wall
		o["on_floor"] = on_floor
		# Upright.
		if o.kind == "p":
			if o.basis.y.normalized().dot(Vector3.UP) < 0.995:
				_fail(id, "upright", o.tag, o.c, "tilted %.0f degrees" % rad_to_deg(acos(clampf(o.basis.y.normalized().dot(Vector3.UP), -1.0, 1.0))))
		elif o.kind == "b":
			var level := false
			for a in o.ax:
				if absf(a.dot(Vector3.UP)) > 0.995:
					level = true
			if not level and not _allowed("tilt", o.tag):
				_fail(id, "upright", o.tag, o.c, "a tilted box")
		# Inside a room.
		if not zones.is_empty() and not _in_room(o.c, zones) and not on_wall and not _allowed("room", o.tag):
			_fail(id, "room", o.tag, o.c, "outside every room of the interior")
	# Touching pairs: union the groups.
	var find := func(x: int) -> int:
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	var support_top := {}              # item -> true if another thing's top is under its base (it stands on it)
	for i in items.size():
		var bi: AABB = items[i].bb.grow(T)
		for j in _near(igrid, _xz(items[i].bb).grow(T)):
			if j <= i:
				continue
			var bj: AABB = items[j].bb
			if not bi.intersects(bj):
				continue
			var ri: int = find.call(i)
			var rj: int = find.call(j)
			if ri != rj:
				parent[ri] = rj
			# Stands on: j's top within 2 cm of i's base (and the other way).
			if absf(bj.end.y - items[i].bb.position.y) <= T + 0.001:
				support_top[i] = true
			if absf(items[i].bb.end.y - bj.position.y) <= T + 0.001:
				support_top[j] = true
	var groups := {}
	for i in items.size():
		var r: int = find.call(i)
		if not groups.has(r):
			groups[r] = []
		groups[r].append(i)
	for r in groups:
		var g: Array = groups[r]
		var ok := false
		var low := INF
		var lowi := -1
		for i in g:
			if anchored[i]:
				ok = true
			if items[i].bb.position.y < low:
				low = items[i].bb.position.y
				lowi = i
		var o: Dictionary = items[lowi]
		if not ok:
			if not _allowed("float", o.tag):
				var fu: float = floor_under[lowi]
				_fail(id, "float", o.tag, Vector3(o.c.x, low, o.c.z), "%d thing(s) touching nothing that holds them up%s" % [g.size(), "" if is_nan(fu) else " (%.2f m over the floor)" % (low - fu)])
			continue
		# Hovering: the group's lowest point a little over the floor under it, and nothing of it on the floor.
		var fu2: float = floor_under[lowi]
		var any_floor := false
		var has_prop := false
		var walled := false
		for i in g:
			has_prop = has_prop or items[i].kind == "p"
			walled = walled or items[i].get("walled", false)
		if walled and not has_prop:
			any_floor = true            # wall-mounted (a fountain, a heater): its own height over the floor
		for i in g:
			if items[i].on_floor or support_top.has(i):
				any_floor = true
				break
		if not any_floor and not is_nan(fu2) and low - fu2 > T + 0.001 and low - fu2 <= 0.15 and not _allowed("float", o.tag):
			_fail(id, "hover", o.tag, Vector3(o.c.x, low, o.c.z), "%.0f cm over the floor" % ((low - fu2) * 100.0))
	# Props stand on a floor or on something.
	for i in items.size():
		var o: Dictionary = items[i]
		if o.kind != "p" or o.on_floor or support_top.has(i):
			continue
		var fu: float = floor_under[i]
		_fail(id, "floor", o.tag, Vector3(o.c.x, o.bb.position.y, o.c.z), "its base is not on a floor or on anything%s" % ("" if is_nan(fu) else " (%.2f m over the floor)" % (o.bb.position.y - fu)))
	# Text sits on something.
	for l in labels:
		var xf: Transform3D = l[0]
		var p := xf.origin
		var on := false
		for i in _near(igrid, Rect2(p.x, p.z, 0, 0).grow(0.05)):
			if items[i].bb.grow(0.06).has_point(p):
				on = true
				break
		if not on:
			for wi in _near(wgrid, Rect2(p.x, p.z, 0, 0).grow(0.05)):
				var w: Array = walls[wi]
				var a: Vector2 = w[0]
				var b: Vector2 = w[1]
				var u := (b - a).normalized()
				var q := Vector2(p.x, p.z) - a
				var t := q.dot(u)
				if absf(q.dot(Vector2(-u.y, u.x))) <= 0.06 and t > -0.03 and t < a.distance_to(b) + 0.03 and p.y > float(w[2]) - 0.03 and p.y < float(w[3]) + 0.03:
					on = true
					break
		if not on:
			_fail(id, "text", "\"%s\"" % String(l[1]).replace("\n", " "), p, "a label not on any thing or wall")
	return items.size()


## Points of an item's footprint: its centre and its 4 lower corners pulled 5 cm in.
func _foot(o: Dictionary) -> PackedVector2Array:
	var c: Vector3 = o.c
	var out := PackedVector2Array([Vector2(c.x, c.z)])
	var bb: AABB = o.bb
	var m := Vector2(minf(0.05, bb.size.x * 0.25), minf(0.05, bb.size.z * 0.25))
	out.append(Vector2(bb.position.x + m.x, bb.position.z + m.y))
	out.append(Vector2(bb.end.x - m.x, bb.position.z + m.y))
	out.append(Vector2(bb.end.x - m.x, bb.end.z - m.y))
	out.append(Vector2(bb.position.x + m.x, bb.end.z - m.y))
	return out


## Against a wall: touch (within 2 cm of its face, overlapping it) and cross (how far it passes through on the
## shallower side, if over 2 cm on both sides where the wall is solid).
func _vs_wall(o: Dictionary, w: Array) -> Dictionary:
	var a: Vector2 = w[0]
	var b: Vector2 = w[1]
	var y0: float = w[2]
	var y1: float = w[3]
	var L := a.distance_to(b)
	var u := (b - a) / L
	var n := Vector2(-u.y, u.x)
	var dmin := INF; var dmax := -INF; var tmin := INF; var tmax := -INF
	var ymin: float = o.bb.position.y
	var ymax: float = o.bb.end.y
	for p in o.corners:
		var q := Vector2(p.x, p.z) - a
		var dd := q.dot(n)
		var tt := q.dot(u)
		dmin = minf(dmin, dd); dmax = maxf(dmax, dd); tmin = minf(tmin, tt); tmax = maxf(tmax, tt)
	var out := {"touch": false, "cross": 0.0}
	if tmax < -T or tmin > L + T or ymax < y0 - T or ymin > y1 + T:
		return out
	if dmin > T or dmax < -T:
		return out
	out.touch = true
	var depth := minf(-dmin, dmax)
	if depth <= T:
		return out
	# Where it overlaps the wall (inset by 2 cm): any point there on the solid wall, not in an opening?
	var t0 := maxf(tmin, 0.0) + T
	var t1 := minf(tmax, L) - T
	var ya := maxf(ymin, y0) + T
	var yb := minf(ymax, y1) - T
	if t1 <= t0 or yb <= ya:
		return out
	if t1 <= 0.15 or t0 >= L - 0.15:
		return out              # at the wall's end: a junction (a cap or a rail meeting a wall end), not through it
	for i in 25:
		for j in 7:
			var t := lerpf(t0, t1, i / 24.0)
			var y := lerpf(ya, yb, j / 6.0)
			var hole := false
			for op in w[4]:
				if t >= float(op[0]) and t <= float(op[1]) and y >= float(op[2]) and y <= float(op[3]):
					hole = true
					break
			if hole:
				continue
			# that point of the wall's plane is inside the thing (not just inside its span across the wall: a long thing
			# at an angle passes a short wall piece's line beyond its end)
			var q := a + u * t
			var d3 := Vector3(q.x, y, q.y) - (o.c as Vector3)
			var inside := true
			for k in 3:
				if absf(d3.dot(o.ax[k])) > float(o.hs[k]) + 0.001:
					inside = false
					break
			if inside:
				out.cross = depth
				return out
	return out


func _in_room(p: Vector3, zones: Array) -> bool:
	var q := Vector2(p.x, p.z)
	for z in zones:
		if p.y < float(z.y0) - 0.5 or p.y > float(z.y1) + 0.5:
			continue
		var poly: PackedVector2Array = z.poly
		if Geometry2D.is_point_in_polygon(q, poly):
			return true
		for i in poly.size():
			var c := Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])
			if c.distance_to(q) <= 0.3:
				return true
	return false
