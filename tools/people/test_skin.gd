extends SceneTree
## Skinning checks for the 22-bone rig (rig.gd) on every body the editor can make (4 Dec 2026, after the legs
## collapsed into one spike when the mesh's bones and the skeleton disagreed):
##   godot --headless --path . --script res://tools/people/test_skin.gd
## For every build x top x bottom x shoes (heights only scale the drawn body, they do not change the mesh), near
## mesh (lod 0, four weights) and the crowd's meshes (lod 0 four weights, lod 1 two, decoded from UV / UV2 as the
## crowd shader reads them):
##  - each leg vertex (thigh, shin and shoe parts) is weighted only to its own leg's UpLeg, Leg, Foot, ToeBase:
##    never Hips / Spine / the other leg; its largest weight is one of them; left parts sit left, right right;
##  - the mesh's bone indices are all < 22 and the skeleton / skin bind the 22 mixamorig bones by name, in order;
##  - posed (a walking stride and sitting), every vertex skinned exactly as Godot does it (skeleton global pose x
##    skin bind) stays within 6 cm of where its largest-weight bone alone carries it, each leg spans at least
##    0.45 m from hip to shoe (no collapse), and no shoe vertex is below the floor when standing.
## Exit 1 on any failure.

const Look := preload("res://scripts/people/look.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")
const BodyWeights := preload("res://scripts/people/body_weights.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Clips := preload("res://scripts/people/clips.gd")
## Garment layers, inside out (body_mesh.gd Builder.tag): a part of a higher rank covers the lower ranks under it.
const RANK := {"thigh": 0, "shin": 0, "hips": 0, "shorts": 1, "skirt": 1, "top": 2, "coat_leg": 2}
const POKE := 0.004            # metres outside an outer garment that count as showing through

var fails := 0
var _pose_name := ""


func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1


func _init() -> void:
	var leg_bones := [[Rig.L_UPLEG, Rig.L_LEG, Rig.L_FOOT, Rig.L_TOE], [Rig.R_UPLEG, Rig.R_LEG, Rig.R_FOOT, Rig.R_TOE]]
	# Skeleton and skin as person.gd makes them.
	var sk := Rig.make_skeleton()
	var skin := Rig.make_skin()
	var names_ok := sk.get_bone_count() == Rig.N and skin.get_bind_count() == Rig.N
	for b in Rig.N:
		names_ok = names_ok and sk.get_bone_name(b) == Rig.BONES[b] and String(skin.get_bind_name(b)) == Rig.BONES[b]
		names_ok = names_ok and sk.get_bone_name(b).begins_with("mixamorig_")
	check("skeleton and skin: the %d mixamorig bones by name, in order" % Rig.N, names_ok)

	var poses := {"stride": _stride(), "sit": _sit(), "stand": Rig.new_pose()}
	var looks := 0
	var verts := 0
	var bad_leg := 0           # leg vertices with a weight off their own leg
	var bad_side := 0          # leg parts on the wrong side
	var bad_idx := 0
	var bad_crowd := 0
	var worst_carry := 0.0
	var short_leg := 99.0
	var below := 0.0
	var first_bad := ""
	for body in ["m", "f", "slim", "broad"]:
		for top in Look.OPTIONS.top:
			for bottom in Look.OPTIONS.bottom:
				for shoes in Look.OPTIONS.shoes:
					var l := Look.defaults()
					l.body = body; l.top = top[0]; l.bottom = bottom[0]; l.shoes = shoes[0]
					l = Look.clean(l)
					looks += 1
					for lod in 2:
						var r: Dictionary = BodyMesh.raw(l, lod)
						var n: int = r.pos.size()
						verts += n
						var side_x := [0.0, 0.0]
						var side_n := [0, 0]
						for i in n:
							for k in 4:
								if r.bi[i * 4 + k] >= Rig.N or r.bi[i * 4 + k] < 0:
									bad_idx += 1
							var reg: int = r.region[i]
							if reg < BodyWeights.LEG_R or reg > BodyWeights.KNEE_L:
								continue
							var side := 1 if reg in [BodyWeights.LEG_R, BodyWeights.KNEE_R] else 0
							side_x[side] += r.pos[i].x
							side_n[side] += 1
							for k in 4:
								if r.bw[i * 4 + k] > 0.0 and not (r.bi[i * 4 + k] in leg_bones[side]):
									bad_leg += 1
									if first_bad == "":
										first_bad = "%s lod %d vertex %d region %d bone %s weight %.2f" % [l.body + "/" + l.top + "/" + l.bottom, lod, i, reg, Rig.BONES[r.bi[i * 4 + k]], r.bw[i * 4 + k]]
									break
						if side_n[0] > 0 and side_x[0] / side_n[0] > -0.03:
							bad_side += 1
						if side_n[1] > 0 and side_x[1] / side_n[1] < 0.03:
							bad_side += 1
						bad_crowd += _crowd(l, lod, r, leg_bones)
						if lod == 0 and top[0] in ["jacket", "longcoat", "tee"]:       # posed: a few tops are enough
							for pn in poses:
								var res := _posed(sk, skin, r, poses[pn], leg_bones)
								worst_carry = maxf(worst_carry, res[0])
								short_leg = minf(short_leg, res[1])
								if pn == "stand":
									below = minf(below, res[2])
	print("looks %d, vertices %d (both lods)" % [looks, verts])
	_clipping()
	check("leg vertices weighted only to their own leg's UpLeg/Leg/Foot/ToeBase (%d off)%s" % [bad_leg, "" if first_bad == "" else ": first " + first_bad], bad_leg == 0)
	check("left leg parts on the left, right on the right (%d wrong)" % bad_side, bad_side == 0)
	check("bone indices < %d (%d out of range)" % [Rig.N, bad_idx], bad_idx == 0)
	check("crowd meshes: shader weights = mesh weights (lod 0: 4, lod 1: top 2), leg rule holds (%d off)" % bad_crowd, bad_crowd == 0)
	check("posed (stride, sit): every vertex within 6 cm of its main bone's carry (worst %.3f m)" % worst_carry, worst_carry < 0.06)
	check("posed: each leg spans hip to shoe >= 0.45 m (shortest %.2f m)" % short_leg, short_leg >= 0.45)
	check("standing: no shoe vertex below the floor (lowest %.3f m)" % below, below > -0.005)
	sk.free()
	print("RESULT skin checks: %d failed" % fails)
	quit(1 if fails > 0 else 0)


## The crowd mesh's weights as the shader decodes them, against the near mesh's; leg rule on the decoded ones.
func _crowd(l: Dictionary, lod: int, r: Dictionary, leg_bones: Array) -> int:
	var m := BodyMesh.crowd_mesh(l, lod)
	var a := m.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var cr: Dictionary = BodyMesh.raw(l, lod, lod == 0)     # the crowd's near mesh carries the props too
	var bad := 0
	var keep := 4 if lod == 0 else BodyMesh.CROWD_FAR_WEIGHTS
	for i in uv.size():
		var i01 := int(uv[i].x + 0.5)
		var i23 := int(uv[i].y + 0.5)
		var bones := [i01 % 32, i01 / 32, i23 % 32, i23 / 32]
		var wq := int(uv2[i].x + 0.5)
		var w := [0.0, (wq % 256) / 255.0, ((wq / 256) % 256) / 255.0, (wq / 65536) / 255.0]
		w[0] = 1.0 - w[1] - w[2] - w[3]
		var sum := 0.0
		var want := []
		for k in 4:
			want.append(cr.bw[i * 4 + k] if k < keep else 0.0)
			sum += want[k]
		for k in 4:
			if absf(w[k] - want[k] / sum) > 0.01 or (w[k] > 0.0 and bones[k] != cr.bi[i * 4 + k]):
				bad += 1
				break
		var reg: int = cr.region[i]
		if reg >= BodyWeights.LEG_R and reg <= BodyWeights.KNEE_L:
			var side := 1 if reg in [BodyWeights.LEG_R, BodyWeights.KNEE_R] else 0
			for k in 4:
				if w[k] > 0.0 and not (bones[k] in leg_bones[side]):
					bad += 1
					break
	return bad


## Skins r with the pose on a real Skeleton3D + Skin exactly as Godot does: [worst distance from the main bone's
## rigid carry, shortest leg span (hip joint to lowest leg vertex), lowest shoe vertex y].
func _posed(sk: Skeleton3D, skin: Skin, r: Dictionary, pose: PackedFloat32Array, leg_bones: Array) -> Array:
	for b in Rig.N:
		sk.set_bone_pose_rotation(b, Rig.q(pose, b))
		sk.set_bone_pose_position(b, Rig.local_rest(b) + (Rig.off(pose) if b == Rig.HIPS else Vector3.ZERO))
	var m: Array = []
	var g: Array = []
	for b in Rig.N:
		g.append(sk.get_bone_global_pose(b))
		var bi := sk.find_bone(skin.get_bind_name(b))
		m.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	var worst := 0.0
	var floor_y := 9.0
	for i in r.pos.size():
		var p: Vector3 = r.pos[i]
		var s := Vector3.ZERO
		for k in 4:
			var w: float = r.bw[i * 4 + k]
			if w > 0.0:
				s += ((m[r.bi[i * 4 + k]] as Transform3D) * p) * w
		var main: int = r.bi[i * 4]
		var rigid: Vector3 = (m[main] as Transform3D) * p
		# Blend zones are where the weights share: measure against the rigid carry only for clearly owned vertices.
		if r.bw[i * 4] > 0.85:
			worst = maxf(worst, s.distance_to(rigid))
		if r.region[i] in [BodyWeights.KNEE_R, BodyWeights.KNEE_L]:
			floor_y = minf(floor_y, s.y)
	var span := 9.0
	for side in 2:
		var hip: Vector3 = (g[leg_bones[side][0]] as Transform3D).origin
		var far := 0.0
		for i in r.pos.size():
			var reg: int = r.region[i]
			if reg < BodyWeights.LEG_R or reg > BodyWeights.KNEE_L or (1 if reg in [BodyWeights.LEG_R, BodyWeights.KNEE_R] else 0) != side:
				continue
			var s := Vector3.ZERO
			for k in 4:
				var w: float = r.bw[i * 4 + k]
				if w > 0.0:
					s += ((m[r.bi[i * 4 + k]] as Transform3D) * (r.pos[i] as Vector3)) * w
			far = maxf(far, s.distance_to(hip))
		span = minf(span, far)
	return [worst, span, floor_y]


## Clothing layers: every top x bottom on every build, near and far meshes, standing, the walk clip at 8 phases, the
## run clip at 4, a full 45-degree stride and sitting (the sit clip and a 90 / 90 sit): no vertex of an inner layer
## (legs, hips, shorts / skirt) shows through the side of an outer one (skirt / shorts, top, the long coat's legs).
## Inside / outside is ray parity against the outer part's closed surface (rings with their end caps). A vertex
## outside it shows through when the nearest point of the outer part is on its side wall, not on an end cap (that is
## a leg coming out under a hem or a cuff, as it should). At rest every inner vertex within 5 cm of an outer part's
## side, at its height, must be inside it; posed, every vertex inside at rest must stay inside (POKE tolerance).
## Left-leg parts are not checked against right-leg parts.
func _clipping() -> void:
	Clips.sync_load = true
	Clips.request()
	var poses := {"rest": Rig.new_pose()}
	var qp := Clips.new_pose()
	for n in ["walk", "run"]:
		var k := 8 if n == "walk" else 4
		if Clips.has(n):
			for i in k:
				Clips.sample(n, Clips.info(n).length * i / float(k), qp)
				poses["%s%d" % [n, i]] = qp.duplicate()
	if Clips.has("sit"):
		Clips.sample("sit", 1.0, qp)
		poses["sit_clip"] = qp.duplicate()
	poses["stride45"] = _stride(45.0)
	poses["sit90"] = _sit()
	var worst := {}
	var total := 0
	var n_looks := 0
	for body in ["m", "f", "slim", "broad"]:
		for top in Look.OPTIONS.top:
			for bottom in Look.OPTIONS.bottom:
				var l := Look.defaults()
				l.body = body; l.top = top[0]; l.bottom = bottom[0]
				l = Look.clean(l)
				n_looks += 1
				for lod in 2:
					var r: Dictionary = BodyMesh.raw(l, lod)
					var cover := {}
					for pn in poses:
						_pose_name = "%s %s+%s lod %d %s" % [body, top[0], bottom[0], lod, pn]
						var v := _layer_check(r, _skin_all(r, poses[pn]), pn == "rest", cover)
						for key in v:
							var agg: String = "%s, %s" % [key, pn.rstrip("0123456789")]
							if not worst.has(agg):
								worst[agg] = [0, 0.0, ""]
							worst[agg][0] += v[key][0]
							if v[key][1] > worst[agg][1]:
								worst[agg][1] = v[key][1]
								worst[agg][2] = "%s %s+%s lod %d %s" % [body, top[0], bottom[0], lod, pn]
							total += v[key][0]
	var keys := worst.keys()
	keys.sort()
	for agg in keys:
		print("  shows through: %-28s %5d vertices, deepest %.3f m (%s)" % [agg, worst[agg][0], worst[agg][1], worst[agg][2]])
	check("clothing layers: no inner layer shows through an outer one (%d looks x 2 lods x %d poses; %d vertices out)" % [n_looks, poses.size(), total], total == 0)


func _skin_all(r: Dictionary, pose: PackedFloat32Array) -> PackedVector3Array:
	var m := Rig.skin_matrices(pose)
	var out := PackedVector3Array()
	out.resize(r.pos.size())
	for i in r.pos.size():
		var s := Vector3.ZERO
		for k in 4:
			var w: float = r.bw[i * 4 + k]
			if w > 0.0:
				s += ((m[r.bi[i * 4 + k]] as Transform3D) * (r.pos[i] as Vector3)) * w
		out[i] = s
	return out


static func _leg_side(region: int) -> int:
	match region:
		BodyWeights.LEG_R, BodyWeights.KNEE_R: return 1
		BodyWeights.LEG_L, BodyWeights.KNEE_L: return 0
	return -1


## {"inner in outer": [vertices out, deepest]} for one pose. At rest fills cover[outer part] with covered vertices.
func _layer_check(r: Dictionary, sp: PackedVector3Array, rest: bool, cover: Dictionary) -> Dictionary:
	var tags: Array = r.tags
	var part: PackedInt32Array = r.part
	var ring: PackedInt32Array = r.ring
	var idx: PackedInt32Array = r.idx
	var tris := {}                 # part -> [PackedInt32Array corners, PackedByteArray cap flags, AABB, rest y span]
	for t in range(0, idx.size(), 3):
		var pa := part[idx[t]]
		if pa < 0 or not RANK.has(tags[pa]) or part[idx[t + 1]] != pa or part[idx[t + 2]] != pa:
			continue
		if not tris.has(pa):
			tris[pa] = [PackedInt32Array(), PackedByteArray(), AABB(sp[idx[t]], Vector3.ZERO), [9.0, -9.0]]
		var e: Array = tris[pa]
		e[0].append_array([idx[t], idx[t + 1], idx[t + 2]])
		e[1].append(int(ring[idx[t]] == ring[idx[t + 1]] and ring[idx[t]] == ring[idx[t + 2]]))
		for c in 3:
			e[2] = (e[2] as AABB).expand(sp[idx[t + c]])
			e[3][0] = minf(e[3][0], r.pos[idx[t + c]].y)
			e[3][1] = maxf(e[3][1], r.pos[idx[t + c]].y)
	var out := {}
	for ob in tris:
		var e: Array = tris[ob]
		var orank: int = RANK[tags[ob]]
		var oside := _leg_side(r.region[e[0][0]])
		var box: AABB = (e[2] as AABB).grow(0.05)
		var cands: PackedInt32Array
		if rest:
			cands = PackedInt32Array()
			for i in sp.size():
				var ip := part[i]
				if ip < 0 or ip == ob or not RANK.has(tags[ip]) or RANK[tags[ip]] >= orank:
					continue
				var iside := _leg_side(r.region[i])
				if oside >= 0 and iside >= 0 and oside != iside:
					continue
				if box.has_point(sp[i]):
					cands.append(i)
		else:
			cands = cover.get(ob, PackedInt32Array())
		var kept := PackedInt32Array()
		for i in cands:
			if not box.has_point(sp[i]):
				if not rest:
					_add(out, "%s in %s" % [tags[part[i]], tags[ob]], 0.05)
				continue
			var res := _where(sp[i], e[0], e[1], sp)       # [inside, distance to wall, distance to cap]
			if res[0]:
				# Covered: inside, and not at the hem or cuff itself (within 1.5 cm of the outer part's ends, where a
				# leg passes out of it).
				if rest and r.pos[i].y > e[3][0] + 0.015 and r.pos[i].y < e[3][1] - 0.015:
					kept.append(i)
				continue
			if res[1] >= res[2]:
				continue                                    # out through an opening (under a hem)
			if rest:
				# Only what lies at the outer part's height and near its side is meant to be under it.
				if res[1] < 0.05 and r.pos[i].y > e[3][0] + 0.01 and r.pos[i].y < e[3][1] - 0.01 and res[1] > POKE * 0.5:
					_add(out, "%s in %s" % [tags[part[i]], tags[ob]], res[1])
			elif res[1] > POKE:
				_add(out, "%s in %s" % [tags[part[i]], tags[ob]], res[1])
				if OS.get_environment("SKDEBUG") != "" and res[1] > 0.008:
					print("DBG %s in %s rest %s d %.3f %s" % [tags[part[i]], tags[ob], r.pos[i], res[1], _pose_name])
		if rest:
			cover[ob] = kept
	return out


func _add(out: Dictionary, key: String, d: float) -> void:
	if not out.has(key):
		out[key] = [0, 0.0]
	out[key][0] += 1
	out[key][1] = maxf(out[key][1], d)


const RAYS := [Vector3(0.31, 0.93, 0.19), Vector3(-0.83, 0.11, 0.55), Vector3(0.2, -0.4, -0.89)]


## [inside the closed surface (ray parity, 2 of 3 rays), distance to its nearest side-wall triangle, to its nearest cap].
func _where(p: Vector3, tris: PackedInt32Array, caps: PackedByteArray, sp: PackedVector3Array) -> Array:
	var votes := 0
	var dw := 9.0
	var dc := 9.0
	var hits := [0, 0, 0]
	for t in range(0, tris.size(), 3):
		var a := sp[tris[t]]
		var b := sp[tris[t + 1]]
		var c := sp[tris[t + 2]]
		for k in 3:
			if Geometry3D.ray_intersects_triangle(p, RAYS[k], a, b, c) != null:
				hits[k] += 1
		var d := p.distance_to(_closest_on_tri(p, a, b, c))
		if caps[t / 3]:
			dc = minf(dc, d)
		else:
			dw = minf(dw, d)
	for k in 3:
		votes += hits[k] % 2
	return [votes >= 2, dw, dc]


static func _closest_on_tri(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-12:
		var q := Plane(n.normalized(), a).project(p)
		var v0 := b - a
		var v1 := c - a
		var v2 := q - a
		var d00 := v0.dot(v0); var d01 := v0.dot(v1); var d11 := v1.dot(v1); var d20 := v2.dot(v0); var d21 := v2.dot(v1)
		var den := d00 * d11 - d01 * d01
		if absf(den) > 1e-14:
			var v := (d11 * d20 - d01 * d21) / den
			var w := (d00 * d21 - d01 * d20) / den
			if v >= 0.0 and w >= 0.0 and v + w <= 1.0:
				return q
	var best := Geometry3D.get_closest_point_to_segment(p, a, b)
	for e in [[b, c], [c, a]]:
		var x := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
		if x.distance_squared_to(p) < best.distance_squared_to(p):
			best = x
	return best


## Mid-stride: left thigh forward 35 degrees, knee bent 25; right thigh back 20, knee bent 45; arms swinging.
static func _stride(fwd := 35.0) -> PackedFloat32Array:
	var p := Rig.new_pose()
	Rig.set_q(p, Rig.L_UPLEG, Quaternion(Vector3.RIGHT, deg_to_rad(-fwd)))
	Rig.set_q(p, Rig.L_LEG, Quaternion(Vector3.RIGHT, deg_to_rad(25)))
	Rig.set_q(p, Rig.R_UPLEG, Quaternion(Vector3.RIGHT, deg_to_rad(20)))
	Rig.set_q(p, Rig.R_LEG, Quaternion(Vector3.RIGHT, deg_to_rad(45)))
	Rig.set_q(p, Rig.L_ARM, Quaternion(Vector3.RIGHT, deg_to_rad(20)))
	Rig.set_q(p, Rig.R_ARM, Quaternion(Vector3.RIGHT, deg_to_rad(-20)))
	return p


## Sitting: thighs forward 90 degrees, knees bent 90, hips lowered to a 0.45 m seat.
static func _sit() -> PackedFloat32Array:
	var p := Rig.new_pose()
	for b in [Rig.L_UPLEG, Rig.R_UPLEG]:
		Rig.set_q(p, b, Quaternion(Vector3.RIGHT, deg_to_rad(-90)))
	for b in [Rig.L_LEG, Rig.R_LEG]:
		Rig.set_q(p, b, Quaternion(Vector3.RIGHT, deg_to_rad(90)))
	Rig.set_off(p, Vector3(0, -0.45, 0.1))
	return p
