extends Node
## Stair frame strips and foot checks on the real stairs (Berkman Hall and the 1900 Euclid Lofts), in the combined
## game. The player walks a flight up and down (player.drive at walk pace, 2.3 m/s, on the smooth ramp, layer 64);
## its Avatar (person.gd) puts its feet on the drawn treads (layer 128) with the foot IK. Sheets at 12 frames a
## second, side view and 3/4 view, plus checks on every frame of each walk:
##   feet on treads    a planted foot (locked) is never more than 1.5 cm below the tread under it, nor more than
##                     3 cm over it
##   foot slide        a planted foot's contact point (heel or ball, followed through the roll) drifts < 3 cm a step
##   knees             never bent backward
## Needs a window and a fixed frame time:
##   godot --fixed-fps 60 --resolution 1280x720 --path . -- --notitle --server=off --time=2026-12-03T14:00 \
##     --tour=stairs --tour-script=res://tools/anim/stair_strips.gd --tour-out=shots/rig_2026-12-04/after
## Prints "STAIRSTRIP ..." lines and "STAIRSTRIP TEST: N walks, K failed".

const Clips := preload("res://scripts/people/clips.gd")
const Rig := preload("res://scripts/people/rig.gd")
const StairTest := preload("res://tools/test/stair_test.gd")
const FPS := 12
const STEP := 5
const CW := 420
const CH := 640
const PLANTED := 0.023
const TREADS := 1 | 4 | 16 | 128     # what a foot stands on: floors and treads (person.IK_MASK; not the ramp, 64)
## [label, chunk, which flight there (index after sorting by rise, tallest first; real stairs only: 26-40 degrees,
## not the auditorium's aisle steps), which side to film from (+1 / -1: the Lofts flight has an open stairwell door
## beside its foot on the + side, inside the near plane, that would stand between the camera and the person; it is
## part of the merged interior mesh, so it cannot be hidden), and for the 3/4 view whether the camera is down (-1) or
## up (+1) the flight going up, mirrored going down: always from behind the walker (in front, the near plane cuts
## into the head leaning toward the camera)]
const STAIRS := [["berkman", "in_BH", 0, 1.0, -1.0], ["lofts", "in_LOFTS_1900", 0, -1.0, -1.0]]

var main: Node
var which := "stairs"
var out_dir := "shots/rig_2026-12-04/after"
var player: CharacterBody3D
var cam: Camera3D
var fails := 0
var walks := 0


func _ready() -> void:
	_run.call_deferred()


func _abs(p: String) -> String:
	return p if p.is_absolute_path() else ProjectSettings.globalize_path("res://" + p.trim_prefix("res://"))


func _run() -> void:
	player = main.player
	while main._playable_ms < 0:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_abs(out_dir))
	var st = StairTest.new()          # its flight finder and landing helpers only (never added to the tree)
	st.main = main
	st.player = player
	var flights: Array = st._flights()
	cam = Camera3D.new()
	cam.fov = 55
	cam.near = 0.05
	get_tree().root.add_child(cam)
	for s in STAIRS:
		if OS.get_environment("STRIP_ONLY") not in ["", s[0]]:      # debugging: one staircase
			continue
		var mine := flights.filter(func(f): return f.chunk == s[1] and f.rise > 1.2 and f.slope > 27.0 and f.slope < 40.0)
		for f in mine:
			print("STAIRSTRIP flight %s (%.1f, %.1f, %.1f) rise %.2f slope %.0f width %.2f" % [f.chunk, f.a.x, f.a.y, f.a.z, f.rise, f.slope, f.width])
		mine.sort_custom(func(x, y): return x.rise > y.rise)
		if mine.size() <= s[2]:
			print("STAIRSTRIP FAIL no flight in %s" % s[1])
			fails += 1
			continue
		var fl: Dictionary = mine[s[2]]
		await _flight(st, s[0], fl, s[3], s[4])
	st.free()
	print("STAIRSTRIP TEST: %d walks, %d failed" % [walks, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _flight(st, label: String, fl: Dictionary, sgn: float, along: float) -> void:
	var a: Vector3 = fl.a
	var b: Vector3 = fl.b
	var u: Vector3 = fl.u
	st._place(a - u * 0.6 + Vector3(0, 0.1, 0), u)
	var t0 := Time.get_ticks_msec()
	while not main.streamer.loaded.has(fl.chunk) and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().physics_frame
	for i in 30:
		await get_tree().physics_frame
	var lo: Dictionary = st._landing(a, -u)
	var hi: Dictionary = st._landing(b, u)
	var w := Vector3(u.z, 0, -u.x)
	var lo_path: Array = [lo.at] if not lo.is_empty() else st._side_way(a, -u, w, fl.width)
	var hi_path: Array = [hi.at] if not hi.is_empty() else st._side_way(b, u, w, fl.width)
	if lo_path.is_empty() or hi_path.is_empty():
		print("STAIRSTRIP FAIL %s: no landing" % label)
		fails += 1
		return
	print("STAIRSTRIP %s: %s flight at (%.1f, %.1f, %.1f), %.2f m up at %.0f deg" % [label, fl.chunk, a.x, a.y, a.z, fl.rise, fl.slope])
	for dir in ["up", "down"]:
		for view in ["side", "34"]:
			var path := lo_path.duplicate()
			var back := hi_path.duplicate()
			back.reverse()
			path.append_array(back)
			if dir == "down":
				path.reverse()
			await _walk(st, path, "stairs_%s_%s_%s" % [label, dir, view], view, fl, sgn, along if dir == "up" else -along)


## Walk the path at the player's walk pace, filming and checking the feet.
func _walk(st, path: Array, name: String, view: String, fl: Dictionary, sgn: float, along: float) -> void:
	var v := 2.3
	var from: Vector3 = path[0]
	var d0 := Vector3(path[1].x - from.x, 0, path[1].z - from.z)
	st._place(from + Vector3(0, 0.02, 0), d0.normalized())
	for i in 40:
		await get_tree().physics_frame
	var person: Node3D = player.get_node_or_null("Avatar")
	if person == null:
		print("STAIRSTRIP FAIL no Avatar")
		fails += 1
		return
	var u: Vector3 = fl.u
	var side := Vector3(u.z, 0, -u.x) * sgn
	var cdir := side if view == "side" else (side + u * along).normalized()
	cam.current = true
	var frames := []
	var n := 0
	var chk := {"below": 0.0, "hover": 0.0, "planted": 0, "slide": 0.0, "steps": 0, "knees": true}
	var tr := [{}, {}]
	for k in range(1, path.size()):
		var a: Vector3 = path[k - 1]
		var b: Vector3 = path[k]
		var last := k == path.size() - 1
		var dd := Vector3(b.x - a.x, 0, b.z - a.z)
		var dir := dd / dd.length()
		var stop := 0
		for i in int((dd.length() / v + 2.0) * 60.0):
			var p := player.global_position
			var left := Vector2(b.x - p.x, b.z - p.z).dot(Vector2(dir.x, dir.z))
			if left <= 0.02:
				if not last:
					break
				player.drive = Vector3.ZERO
				stop += 1
				if stop > 30:
					break
			else:
				var off := Vector2(b.x - p.x, b.z - p.z) - Vector2(dir.x, dir.z) * left
				player.drive = Vector3(dir.x + off.x * 2.0, 0, dir.z + off.y * 2.0).normalized() * (minf(v, left * 60.0) if last else v)
			await get_tree().physics_frame
			# After every node's _process this frame (SceneTree.process_frame fires before them: the person would
			# still hold last frame's pose over this frame's position).
			await RenderingServer.frame_pre_draw
			_aim(person, cdir)
			_check(person, chk, tr)
			if n % STEP == 1:         # (not the very first frame: the Avatar is shown from it on)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var iw := img.get_width()
				var ih := img.get_height()
				var c := img.get_region(Rect2i(iw / 2 - CW / 2, ih / 2 - CH / 2, CW, CH))
				c.resize(CW / 2, CH / 2, Image.INTERPOLATE_BILINEAR)
				frames.append(c)
			n += 1
	player.drive = Vector3.ZERO
	main.player.cam.current = true
	_sheet(frames, name)
	walks += 1
	var ok: bool = chk.below <= 0.015 and chk.hover <= 0.03 and chk.slide < 0.03 and chk.knees and chk.planted > 20
	if not ok:
		fails += 1
	print("STAIRSTRIP %s %s: %d planted foot-frames, deepest under a tread %.1f cm, highest over one %.1f cm, slide max %.1f cm over %d steps, knees %s, %d frames" % [
		"ok  " if ok else "FAIL", name, chk.planted, chk.below * 100, chk.hover * 100, chk.slide * 100, chk.steps,
		"ok" if chk.knees else "BACKWARD", frames.size()])


## A fixed offset from the Hips, looking at them: side view 3 m out square to the flight and 1 m up; 3/4 view 3 m out
## between the side and along the flight, 1 m up. The near clip plane sits 0.35 m in front of the Hips and at least
## 0.25 m in front of every bone (the head is nearer a camera that looks down), so the stairwell walls and
## balustrades between the camera and the person are cut away, never the person: every frame shows the whole body
## and the treads under it.
func _aim(person: Node3D, dir: Vector3) -> void:
	var xf: Transform3D = person.skeleton.global_transform
	var g := Clips.globals(person._out)
	var c: Vector3 = xf * (g[Rig.HIPS] as Transform3D).origin
	var off := dir * 3.0 + Vector3(0, 1.0, 0)
	var eye := c + off
	var fwd := -off.normalized()
	# 0.35 m in front of the Hips, and never past any part of the person: the head sits higher, so nearer a camera
	# that looks down, and a cut through the beanie showed the inside of the face from behind.
	var near := off.length() - 0.35
	for t: Transform3D in g:
		near = minf(near, (xf * t.origin - eye).dot(fwd) - 0.25)
	cam.near = maxf(near, 0.05)
	person.visible = true       # player_extras hides the Avatar while the (unused) player camera is pressed into it
	cam.look_at_from_position(eye, c)


func _check(person: Node3D, chk: Dictionary, tr: Array) -> void:
	var g := Clips.globals(person._out)
	chk.knees = chk.knees and _knees_ok(g)
	var so := Rig.soles(g)
	var xf: Transform3D = person.skeleton.global_transform
	var space := person.get_world_3d().direct_space_state
	for foot in 2:                   # foot 0 = left (soles order); person._lock is [right, left]
		var L: Dictionary = person._lock[1 - foot]
		var h: Vector3 = so[foot][0]
		var b: Vector3 = so[foot][1]
		var kind := 0 if h.y <= b.y else 1
		var m: Vector3 = so[foot][kind]
		var wpt: Vector3 = xf * m
		var t: Dictionary = tr[foot]
		var planted: bool = L.on and float(L.w) > 0.9
		if planted:
			chk.planted += 1
			# the tread under the contact point (and under the other sole point: the foot may roll)
			# Below: neither sole point inside a tread. Hover: the foot stands on a tread when its heel or its ball
			# does (going down the toes may reach out over a nosing): the lower of the two gaps.
			var gap := INF
			for pt in [xf * h, xf * b]:
				var q := PhysicsRayQueryParameters3D.create(pt + Vector3(0, 0.25, 0), pt + Vector3(0, -0.6, 0), TREADS)
				q.exclude = [player.get_rid()]
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					continue
				var dy: float = (pt as Vector3).y - (hit.position.y + Rig.HEEL[0].y)
				chk.below = maxf(chk.below, -dy)
				if OS.has_environment("SSDBG") and dy < -0.015:
					print("SSDBG below foot %d %.3f: pt %s hit %s contact %s lock.at %s kind %d node %s" % [foot, -dy, pt, hit.position, wpt, L.at, kind, person.global_position])
				gap = minf(gap, dy)
			if gap < INF:
				chk.hover = maxf(chk.hover, gap)
				if OS.has_environment("SSDBG") and gap > 0.03:
					print("SSDBG hover foot %d %.3f: contact %s lock.at %s node y %.3f gnd %s hips %.3f kind %d rel %s" % [foot, gap, wpt, L.at, person.global_position.y, person._gnd, person._gnd_hips, kind, L.get("rel", 0.0)])
			if t.has("prev") and int(t.kind) == kind and OS.has_environment("SSDBG") and Vector2(wpt.x - t.prev.x, wpt.z - t.prev.z).length() > 0.02:
				print("SSDBG foot %d jump %.3f at %s lock.at %s w %.2f speed %.2f stair %.2f warp %.2f fy?" % [foot, Vector2(wpt.x - t.prev.x, wpt.z - t.prev.z).length(), wpt, L.at, L.w, person.speed, person._stair, person._warp])
			if t.has("prev") and int(t.kind) == kind:
				t.acc = (t.acc as Vector2) + Vector2(wpt.x - t.prev.x, wpt.z - t.prev.z)
				t.cur = maxf(float(t.cur), (t.acc as Vector2).length())
			elif not t.has("acc"):
				t.acc = Vector2.ZERO
				t.cur = 0.0
			t.prev = wpt
			t.kind = kind
		elif t.has("acc"):
			chk.slide = maxf(chk.slide, float(t.cur))
			chk.steps += 1
			tr[foot] = {}


static func _knees_ok(g: Array) -> bool:
	for up in [Rig.L_UPLEG, Rig.R_UPLEG]:
		var th: Transform3D = g[up]
		var d: Vector3 = th.basis.orthonormalized().inverse() * ((g[up + 2] as Transform3D).origin - (g[up + 1] as Transform3D).origin)
		if d.z < -0.018 * d.length():
			return false
	return true


func _sheet(frames: Array, name: String) -> void:
	if frames.is_empty():
		return
	var fw: int = frames[0].get_width()
	var fh: int = frames[0].get_height()
	var rows := int(ceil(frames.size() / float(FPS)))
	var sheet := Image.create(fw * FPS, fh * rows, false, frames[0].get_format())
	sheet.fill(Color.WHITE)
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, fw, fh), Vector2i((i % FPS) * fw, (i / FPS) * fh))
	sheet.save_png(_abs(out_dir) + "/%s.png" % name)
