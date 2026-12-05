extends SceneTree
## Our skin weight rules (scripts/people/body_weights.gd) against Blender's Automatic Weights on the reference
## bodies (tools/people/export_bodies.gd -> tools/people/weights_blender.py -> blender_weights.json):
##   godot --headless --path . --script res://tools/people/test_weights.gd -- --ref=<dir> [--fit]
## Per vertex the difference is half the summed absolute weight differences over all bones (0 = the same weights,
## 1 = no bone in common). Prints the mean, the 90th percentile and the share of vertices within 0.2, per region and
## overall; --fit searches the blend zone widths (W) for the lowest mean and prints them. Exit 1 if the overall mean
## is over 0.15.

const BodyWeights := preload("res://scripts/people/body_weights.gd")
const Rig := preload("res://scripts/people/rig.gd")
const REGION := ["pelvis", "torso", "head", "upper arm R", "forearm R", "upper arm L", "forearm L", "thigh R", "shin R",
	"thigh L", "shin L", "skirt"]

var verts := []          # [region, pos, {bone: blender weight}]


func _init() -> void:
	var ref := "/tmp/ref"
	var fit := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ref="):
			ref = a.substr(6)
		elif a == "--fit":
			fit = true
	var bl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ref + "/blender_weights.json"))
	for name in bl:
		var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/body_%s.json" % [ref, name]))
		var ws: Array = bl[name].weights
		for i in ws.size():
			var reg := int(body.region[i])
			if reg < 0:
				continue
			var d := {}
			for bw in ws[i]:
				d[int(bw[0])] = float(bw[1])
			var p: Array = body.pos[i]
			verts.append([reg, Vector3(p[0], p[1], p[2]), d])
	print("vertices: %d on %d bodies" % [verts.size(), bl.size()])
	if fit:
		_fit()
	var r := _score(true)
	print("RESULT weights vs Blender: mean difference %.3f, 90th percentile %.3f, %.0f%% of vertices within 0.2" % [r[0], r[1], r[2] * 100.0])
	quit(0 if r[0] <= 0.15 else 1)


func _diff(ours: Dictionary, theirs: Dictionary) -> float:
	var s := 0.0
	for b in ours:
		s += absf(ours[b] - theirs.get(b, 0.0))
	for b in theirs:
		if not ours.has(b):
			s += theirs[b]
	return s * 0.5


## Our weights as the mesh stores them: the four largest, renormalised.
func _ours(reg: int, p: Vector3) -> Dictionary:
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	BodyWeights.top4(BodyWeights.weigh(reg, p), bi, bw)
	var d := {}
	for k in 4:
		if bw[k] > 0.0:
			d[bi[k]] = d.get(bi[k], 0.0) + bw[k]
	return d


## [mean, p90, share within 0.2]; per region lines when verbose.
func _score(verbose := false) -> Array:
	var all := PackedFloat32Array()
	var per := {}
	for v in verts:
		var e := _diff(_ours(v[0], v[1]), v[2])
		all.append(e)
		if verbose:
			if not per.has(v[0]):
				per[v[0]] = PackedFloat32Array()
			per[v[0]].append(e)
	if verbose:
		var keys := per.keys()
		keys.sort()
		for k in keys:
			var s := _stats(per[k])
			print("  %-12s %5d verts  mean %.3f  p90 %.3f  within 0.2: %.0f%%" % [REGION[k], per[k].size(), s[0], s[1], s[2] * 100.0])
	return _stats(all)


func _stats(a: PackedFloat32Array) -> Array:
	var s := a.duplicate()
	s.sort()
	var m := 0.0
	var ok := 0
	for x in s:
		m += x
		ok += int(x <= 0.2)
	return [m / s.size(), s[int(s.size() * 0.9)], float(ok) / s.size()]


## Coordinate descent over W: each value tried at a few multiples, kept if the mean drops; three rounds.
func _fit() -> void:
	var best: float = _score()[0]
	print("fit: start mean %.4f" % best)
	for round in 5:
		for key: String in BodyWeights.W.keys():
			var v0: float = BodyWeights.W[key]
			var free: bool = key.ends_with("_dy") or key.ends_with("_dz") or key.contains("_y") or key.contains("_x") or key == "sh_k"
			var cands := [v0 - 0.04, v0 - 0.02, v0 - 0.01, v0 + 0.01, v0 + 0.02, v0 + 0.04] if free else [v0 - 0.02, v0 - 0.01, v0 + 0.01, v0 + 0.02, v0 * 0.7, v0 * 1.4]
			for c in cands:
				if not free and c <= 0.004:
					continue
				BodyWeights.W[key] = c
				var m: float = _score()[0]
				if m < best - 1e-5:
					best = m
					v0 = c
			BodyWeights.W[key] = v0
		print("fit: round %d mean %.4f" % [round, best])
	var keys := BodyWeights.W.keys()
	var parts := []
	for k in keys:
		parts.append("\"%s\": %.3f" % [k, BodyWeights.W[k]])
	print("fit: W = {%s}" % ", ".join(parts))
