extends RefCounted
## Offline retargeting of Mixamo clips onto the shared eleven-bone rig (scripts/people/anim.gd).
##
## Why offline: our people are procedural meshes skinned to eleven bones (pelvis, torso, head, upper arm, forearm,
## thigh, shin) with no hands, feet or spine chain, and the crowd draws them from a baked bone texture, not from
## Skeleton3D. So instead of a humanoid Skeleton3D per person we read each clip once, map its bones through
## Godot's BoneMap + SkeletonProfileHumanoid (the same profile names Godot's importer retargets to), and bake the
## motion onto our bone names: Animation resources with one rotation track per bone and a pelvis position track.
##
## Method (world-space delta retargeting):
##   M      = 180 degrees about +Y (Mixamo faces +Z, our rig faces -Z; the source's right side becomes our +X)
##   D_b(t) = M * G_src(t) * G_src_rest^-1 * M^-1         the source bone's motion away from its T-pose
##   G_b(t) = D_b(t) * A_b                                 A_b turns our rest segment onto the source's rest segment
##                                                         (arms: hanging down -> T-pose out to the side)
##   L_b(t) = G_parent(t)^-1 * G_b(t)                      our local pose rotation (our rest rotations are identity)
##   pelvis offset = k * M * (hips(t) - hips_rest), k = our hip height / source hip height, root motion removed.
## Runs from FBX through FBXDocument at bake time only (assets/anim_src/ has a .gdignore: never imported, never
## exported, never committed).

const Anim := preload("res://scripts/people/anim.gd")

## Our bone -> SkeletonProfileHumanoid bone, and the profile bone at the far end of its segment (for A_b).
const MAP := {
	"pelvis": ["Hips", ""], "torso": ["UpperChest", ""], "head": ["Head", ""],
	"armR": ["RightUpperArm", "RightLowerArm"], "elbowR": ["RightLowerArm", "RightHand"],
	"armL": ["LeftUpperArm", "LeftLowerArm"], "elbowL": ["LeftLowerArm", "LeftHand"],
	"legR": ["RightUpperLeg", "RightLowerLeg"], "kneeR": ["RightLowerLeg", "RightFoot"],
	"legL": ["LeftUpperLeg", "LeftLowerLeg"], "kneeL": ["LeftLowerLeg", "LeftFoot"],
}
## Our segment ends at rest (model space) for the limb bones.
const OUR_END := {"armR": Vector3(0.209, 1.16, 0), "elbowR": Vector3(0.209, 0.86, 0), "armL": Vector3(-0.209, 1.16, 0),
	"elbowL": Vector3(-0.209, 0.86, 0), "legR": Vector3(0.094, 0.51, 0), "kneeR": Vector3(0.094, 0.08, -0.03),
	"legL": Vector3(-0.094, 0.51, 0), "kneeL": Vector3(-0.094, 0.08, -0.03)}
## Mixamo bone names for the profile (BoneMap: profile name -> skeleton bone name).
const MIXAMO := {
	"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head",
	"LeftShoulder": "LeftShoulder", "LeftUpperArm": "LeftArm", "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
	"RightShoulder": "RightShoulder", "RightUpperArm": "RightArm", "RightLowerArm": "RightForeArm", "RightHand": "RightHand",
	"LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg", "LeftFoot": "LeftFoot", "LeftToes": "LeftToeBase",
	"RightUpperLeg": "RightUpLeg", "RightLowerLeg": "RightLeg", "RightFoot": "RightFoot", "RightToes": "RightToeBase",
}

const M := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))      # 180 degrees about +Y


class Source:
	var skel: Skeleton3D
	var anim: Animation
	var root: Node
	var bone_map: BoneMap
	var idx := {}               # profile name -> source bone index
	var rest_global: Array = []  # Transform3D per source bone
	var tracks: Array = []       # [bone, type, track]

	func free_all() -> void:
		if root:
			root.free()


static func load_fbx(path: String) -> Source:
	var doc := FBXDocument.new()
	var st := FBXState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path(path), st)
	if err != OK:
		push_error("cannot read %s (%d)" % [path, err])
		return null
	var s := Source.new()
	s.root = doc.generate_scene(st, 30.0)
	s.skel = s.root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = s.root.find_children("*", "AnimationPlayer", true, false)[0]
	# "With Skin" downloads carry an empty "Take 001" next to the real "mixamo_com" take: use the take with the
	# most tracks (ties: the first, as Without Skin files have just one).
	var best := StringName()
	var most := -1
	for an in ap.get_animation_list():
		var c := ap.get_animation(an).get_track_count()
		if c > most:
			most = c
			best = an
	s.anim = ap.get_animation(best)
	# Bone prefix: "mixamorig_" / "mixamorig:" (Without Skin) or "mixamorig6_" and the like (With Skin).
	var prefix := "mixamorig_"
	for b in s.skel.get_bone_count():
		var bn := s.skel.get_bone_name(b)
		if bn.ends_with("Hips"):
			prefix = bn.substr(0, bn.length() - 4)
			break
	# BoneMap over Godot's humanoid profile: the mapping a Godot import retarget would use.
	s.bone_map = BoneMap.new()
	s.bone_map.profile = SkeletonProfileHumanoid.new()
	for prof in MIXAMO:
		s.bone_map.set_skeleton_bone_name(prof, prefix + String(MIXAMO[prof]))
	for prof in MIXAMO:
		s.idx[prof] = s.skel.find_bone(s.bone_map.get_skeleton_bone_name(prof))
		assert(s.idx[prof] >= 0, "missing bone " + prof)
	var n := s.skel.get_bone_count()
	s.rest_global.resize(n)
	for b in n:
		s.rest_global[b] = s.skel.get_bone_global_rest(b)
	for t in s.anim.get_track_count():
		var p := String(s.anim.track_get_path(t).get_concatenated_subnames())
		var b := s.skel.find_bone(p)
		if b >= 0:
			s.tracks.append([b, s.anim.track_get_type(t), t])
	return s


## Global transforms of every source bone at time t (manual forward kinematics; no scene tree needed).
static func source_globals(s: Source, t: float) -> Array:
	var n := s.skel.get_bone_count()
	var pos: Array = []
	var rot: Array = []
	var scl: Array = []
	pos.resize(n); rot.resize(n); scl.resize(n)
	for b in n:
		var r := s.skel.get_bone_rest(b)
		pos[b] = r.origin
		rot[b] = r.basis.get_rotation_quaternion()
		scl[b] = r.basis.get_scale()
	for tr in s.tracks:
		match tr[1]:
			Animation.TYPE_POSITION_3D:
				pos[tr[0]] = s.anim.position_track_interpolate(tr[2], t)
			Animation.TYPE_ROTATION_3D:
				rot[tr[0]] = s.anim.rotation_track_interpolate(tr[2], t)
			Animation.TYPE_SCALE_3D:
				scl[tr[0]] = s.anim.scale_track_interpolate(tr[2], t)
	var g: Array = []
	g.resize(n)
	for b in n:
		var local := Transform3D(Basis(rot[b]).scaled(scl[b]), pos[b])
		var p := s.skel.get_bone_parent(b)
		g[b] = (g[p] * local) if p >= 0 else local
	return g


## One retargeted frame: [quats (11), pelvis offset Vector3 (root motion not yet removed)].
static func frame(s: Source, t: float, k: float) -> Array:
	var g := source_globals(s, t)
	var glob: Array = []
	glob.resize(Anim.N)
	var quats: Array = []
	quats.resize(Anim.N)
	for b in Anim.N:
		var name: String = Anim.BONES[b]
		var sb: int = s.idx[MAP[name][0]]
		var gs: Basis = (g[sb] as Transform3D).basis.orthonormalized()
		var gr: Basis = (s.rest_global[sb] as Transform3D).basis.orthonormalized()
		var d := M * gs * gr.inverse() * M.inverse()
		var a := Basis()
		if OUR_END.has(name):
			var se: int = s.idx[MAP[name][1]]
			var src_dir: Vector3 = M * ((s.rest_global[se] as Transform3D).origin - (s.rest_global[sb] as Transform3D).origin)
			var our_dir: Vector3 = OUR_END[name] - Anim.REST[b]
			a = Basis(Quaternion(our_dir.normalized(), src_dir.normalized()))
		glob[b] = (d * a).orthonormalized()
		var p: int = Anim.PARENT[b]
		var local: Basis = glob[b] if p < 0 else (glob[p] as Basis).inverse() * glob[b]
		quats[b] = local.get_rotation_quaternion().normalized()
	var hips: int = s.idx["Hips"]
	var off: Vector3 = M * ((g[hips] as Transform3D).origin - (s.rest_global[hips] as Transform3D).origin) * k
	return [quats, off]


## Hip height ratio (ours / source), from the thighs' rest heights.
static func hip_scale(s: Source) -> float:
	var src: float = (s.rest_global[s.idx["RightUpperLeg"]] as Transform3D).origin.y
	return Anim.REST[Anim.LEG_R].y / src


## Model-space transforms of our bones for a frame (quats + pelvis offset): for analysis (feet).
static func our_globals(quats: Array, off: Vector3) -> Array:
	var glob: Array = []
	glob.resize(Anim.N)
	for b in Anim.N:
		var local_pos: Vector3 = Anim.REST[b] - (Anim.REST[Anim.PARENT[b]] if Anim.PARENT[b] >= 0 else Vector3.ZERO)
		if b == Anim.PELVIS:
			local_pos += off
		var tr := Transform3D(Basis(quats[b] as Quaternion), local_pos)
		glob[b] = (glob[Anim.PARENT[b]] * tr) if Anim.PARENT[b] >= 0 else tr
	return glob


## Our foot point (sole under the ankle) in model space: index 0 = right, 1 = left.
static func feet(glob: Array) -> Array:
	var out := []
	for side in 2:
		var kb := Anim.KNEE_R if side == 0 else Anim.KNEE_L
		var x := 0.094 if side == 0 else -0.094
		var rest_pt := Vector3(x, 0.03, -0.04)
		out.append((glob[kb] as Transform3D) * (rest_pt - Anim.REST[kb]))
	return out
