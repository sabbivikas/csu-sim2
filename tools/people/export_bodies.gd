extends SceneTree
## Writes reference bodies for the weight check in Blender (tools/people/weights_blender.py) as JSON:
## rest positions, triangles, region (body_weights.gd) and our rule weights per vertex, and the rig's joints.
##   godot --headless --path . --script res://tools/people/export_bodies.gd -- --out=/tmp/ref
## -> <out>/body_<name>.json and <out>/rig.json
## Bodies and joints are also written in a T-pose for binding (pos_t, head_t / tail_t): automatic weights in our
## arms-down rest would give the hands' bones the hips and thighs they hang beside (as in any arms-down bind), so,
## as usual, the bind is made with the arms out (each arm part turned 90 degrees about its shoulder joint) and the
## legs a little apart (8 degrees about the hip joint). Weights belong to the vertices, so they carry back.

const Look := preload("res://scripts/people/look.gd")
const BodyMesh := preload("res://scripts/people/body_mesh.gd")
const Rig := preload("res://scripts/people/rig.gd")

## Reference looks: the default build in a hoodie and trousers; narrow build, tee, skirt, long hair; broad build in
## a puffer and boots; slim build, long coat, shorts, sneakers; a sweater with a backpack and a hijab.
const REFS := {
	"classic": {"body": "m", "top": "hoodie", "bottom": "trousers", "hair": "short", "shoes": "sneakers"},
	"narrow": {"body": "f", "top": "tee", "bottom": "skirt", "hair": "long", "shoes": "hightops"},
	"broad": {"body": "broad", "top": "puffer", "bottom": "trousers", "hair": "buzz", "shoes": "boots", "hat": "beanie"},
	"slim": {"body": "slim", "top": "longcoat", "bottom": "shorts", "hair": "curly", "shoes": "sneakers"},
	"sweater": {"body": "m", "top": "sweater", "bottom": "trousers", "hat": "hijab", "bag": "backpack", "shoes": "sneakers"},
	# The shortest and tallest heights (person.gd scales the drawn body 0.92 / 1.075 tall; weights_blender.py builds
	# them at that size): a jacket over trousers, the look the owner saw the legs collapse in.
	"short": {"body": "m", "top": "jacket", "bottom": "trousers", "shoes": "sneakers", "height": "short"},
	"tall": {"body": "f", "top": "jacket", "bottom": "trousers", "shoes": "boots", "height": "tall"},
}


func _init() -> void:
	var out := "/tmp/ref"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var joints := []
	for b in Rig.N:
		var side := _side_of_bone(b)
		joints.append({"name": Rig.BONES[b], "parent": Rig.PARENT[b], "head": _v(Rig.POS[b]), "tail": _v(_tail(b)),
			"head_t": _v(_tpose(Rig.POS[b], side)), "tail_t": _v(_tpose(_tail(b), side))})
	_save(out + "/rig.json", {"bones": joints})
	for name in REFS:
		var l := Look.defaults()
		for k in REFS[name]:
			l[k] = REFS[name][k]
		var r: Dictionary = BodyMesh.raw(Look.clean(l), 0)
		var pos := []
		var pos_t := []
		for i in r.pos.size():
			pos.append(_v(r.pos[i]))
			pos_t.append(_v(_tpose(r.pos[i], _side_of_region(r.region[i], r.pos[i]))))
		_save("%s/body_%s.json" % [out, name], {"look": Look.clean(l), "pos": pos, "pos_t": pos_t, "idx": Array(r.idx), "region": Array(r.region),
			"slot": Array(r.slot), "bi": Array(r.bi), "bw": Array(r.bw)})
		print("body %s: %d verts" % [name, r.pos.size()])
	quit()


## Which limb a point moves with in the T-pose: "armL", "armR", "legL", "legR" or "".
static func _side_of_bone(b: int) -> String:
	if b in [Rig.L_ARM, Rig.L_FOREARM, Rig.L_HAND]:
		return "armL"
	if b in [Rig.R_ARM, Rig.R_FOREARM, Rig.R_HAND]:
		return "armR"
	if b in [Rig.L_UPLEG, Rig.L_LEG, Rig.L_FOOT, Rig.L_TOE]:
		return "legL"
	if b in [Rig.R_UPLEG, Rig.R_LEG, Rig.R_FOOT, Rig.R_TOE]:
		return "legR"
	return ""


static func _side_of_region(reg: int, p: Vector3) -> String:
	match reg:
		3, 4: return "armR"
		5, 6: return "armL"
		7, 8: return "legR"
		9, 10: return "legL"
	return ""


static func _tpose(p: Vector3, side: String) -> Vector3:
	match side:
		"armR": return _turn(p, Rig.POS[Rig.R_ARM], deg_to_rad(90.0))
		"armL": return _turn(p, Rig.POS[Rig.L_ARM], deg_to_rad(-90.0))
		"legR": return _turn(p, Rig.POS[Rig.R_UPLEG], deg_to_rad(8.0))
		"legL": return _turn(p, Rig.POS[Rig.L_UPLEG], deg_to_rad(-8.0))
	return p


## p turned by a (radians) about the forward axis through c (+a lifts a point below c toward +X).
static func _turn(p: Vector3, c: Vector3, a: float) -> Vector3:
	return c + Basis(Vector3(0, 0, 1), a) * (p - c)


static func _tail(b: int) -> Vector3:
	match b:
		Rig.HEAD: return Rig.HEAD_TOP
		Rig.L_HAND: return Rig.HAND_END[0]
		Rig.R_HAND: return Rig.HAND_END[1]
		Rig.L_TOE: return Rig.TOE_END[0]
		Rig.R_TOE: return Rig.TOE_END[1]
		Rig.HIPS: return Rig.POS[Rig.SPINE]
		Rig.SPINE2: return Rig.POS[Rig.NECK]
	for c in Rig.N:
		if Rig.PARENT[c] == b:
			return Rig.POS[c]
	return Rig.POS[b] + Vector3(0, 0.05, 0)


static func _v(p: Vector3) -> Array:
	return [p.x, p.y, p.z]


static func _save(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
