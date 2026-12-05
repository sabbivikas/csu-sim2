extends RefCounted
## Mixamo clips onto our people's skeleton (scripts/people/rig.gd), bone for bone (4 Dec 2026).
##
## Our skeleton IS the Mixamo skeleton (the same 22 mixamorig bones and hierarchy), sized to our bodies, with its
## rest in our bind pose (arms down, every rest rotation the identity). So nothing is collapsed or invented: each of
## our bones takes the world rotation its Mixamo bone makes away from Mixamo's T-pose,
##   D_b(t) = M * G_src(t) * G_src_rest^-1 * M^-1        M = 180 degrees about +Y (Mixamo faces +Z, we face -Z)
##   G_b(t) = D_b(t) * A_b                                A_b turns our rest segment onto Mixamo's rest segment
## A_b is the identity except on the arms (hanging down in our rest, straight out in Mixamo's T-pose) and the legs
## (Mixamo's stand a few degrees apart): there it is the smallest rotation from our segment to theirs, so each arm
## and leg segment points exactly where Mixamo's points. Feet, toes, spine, neck, head and shoulders take Mixamo's
## rotations unchanged (our rest foot is flat when theirs is). Local rotation L_b = G_parent^-1 * G_b.
## The Hips move by Mixamo's hips motion scaled by leg length (ours / theirs: Mixamo's Ch09 character, used by most
## of the owner's downloads, has short legs and a big head), so feet keep their contacts and strides scale with the
## legs. Root motion is taken out in bake.gd.
## Mixamo files are in centimetres; Godot's FBX reader returns metres, so only the leg-length ratio is applied.

const Rig := preload("res://scripts/people/rig.gd")

const M := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))      # 180 degrees about +Y
## Bones aimed (A_b): bone -> Mixamo bone at the far end of its segment.
const AIM := {Rig.L_ARM: "LeftForeArm", Rig.L_FOREARM: "LeftHand", Rig.L_HAND: "LeftHandMiddle1",
	Rig.R_ARM: "RightForeArm", Rig.R_FOREARM: "RightHand", Rig.R_HAND: "RightHandMiddle1",
	Rig.L_UPLEG: "LeftLeg", Rig.L_LEG: "LeftFoot", Rig.R_UPLEG: "RightLeg", Rig.R_LEG: "RightFoot"}


class Source:
	var skel: Skeleton3D
	var anim: Animation
	var root: Node
	var idx := PackedInt32Array()     # rig bone -> source bone
	var rest_global: Array = []       # Transform3D per source bone
	var tracks: Array = []            # [bone, type, track]
	var a := []                       # A_b per rig bone (Basis)
	var k := 1.0                      # leg length ratio, ours / source

	func free_all() -> void:
		if root:
			root.free()


## Our rest segment end for an aimed bone.
static func _our_end(b: int) -> Vector3:
	match b:
		Rig.L_HAND: return Rig.HAND_END[0]
		Rig.R_HAND: return Rig.HAND_END[1]
	return Rig.POS[b + 1]


static func load_fbx(path: String) -> Source:
	var doc := FBXDocument.new()
	var st := FBXState.new()
	var p := path if path.begins_with("/") else ProjectSettings.globalize_path(path)
	if doc.append_from_file(p, st) != OK:
		push_error("cannot read " + path)
		return null
	var s := Source.new()
	s.root = doc.generate_scene(st, 30.0)
	s.skel = s.root.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = s.root.find_children("*", "AnimationPlayer", true, false)[0]
	var best := StringName()
	var most := -1
	for an in ap.get_animation_list():         # the take with the most tracks
		var c := ap.get_animation(an).get_track_count()
		if c > most:
			most = c
			best = an
	s.anim = ap.get_animation(best)
	var prefix := ""
	for b in s.skel.get_bone_count():           # "mixamorig_", "mixamorig6_", ...
		var bn := s.skel.get_bone_name(b)
		if bn.ends_with("Hips"):
			prefix = bn.substr(0, bn.length() - 4)
			break
	var n := s.skel.get_bone_count()
	s.rest_global.resize(n)
	for b in n:
		s.rest_global[b] = s.skel.get_bone_global_rest(b)
	s.idx.resize(Rig.N)
	for b in Rig.N:
		var nm: String = Rig.BONES[b].trim_prefix("mixamorig_")
		s.idx[b] = s.skel.find_bone(prefix + nm)
		assert(s.idx[b] >= 0, "missing bone " + nm)
	s.a.resize(Rig.N)
	for b in Rig.N:
		s.a[b] = Basis()
		if AIM.has(b):
			var e := s.skel.find_bone(prefix + String(AIM[b]))
			assert(e >= 0, "missing bone " + String(AIM[b]))
			var src_dir: Vector3 = M * ((s.rest_global[e] as Transform3D).origin - (s.rest_global[s.idx[b]] as Transform3D).origin)
			var our_dir: Vector3 = _our_end(b) - Rig.POS[b]
			s.a[b] = Basis(Quaternion(our_dir.normalized(), src_dir.normalized()))
	for t in s.anim.get_track_count():
		var tp := String(s.anim.track_get_path(t).get_concatenated_subnames())
		var b := s.skel.find_bone(tp)
		if b >= 0:
			s.tracks.append([b, s.anim.track_get_type(t), t])
	var src_leg: float = (s.rest_global[s.idx[Rig.L_UPLEG]] as Transform3D).origin.y - (s.rest_global[s.idx[Rig.L_FOOT]] as Transform3D).origin.y
	var our_leg: float = Rig.POS[Rig.L_UPLEG].y - Rig.POS[Rig.L_FOOT].y
	s.k = our_leg / src_leg
	return s


## Global transforms of every source bone at time t (forward kinematics, no scene tree).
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


## One frame on our rig: [quats (Rig.N local rotations), hips offset Vector3 (root motion still in)].
static func frame(s: Source, t: float) -> Array:
	var g := source_globals(s, t)
	var glob: Array = []
	glob.resize(Rig.N)
	var quats: Array = []
	quats.resize(Rig.N)
	for b in Rig.N:
		var sb: int = s.idx[b]
		var gs: Basis = (g[sb] as Transform3D).basis.orthonormalized()
		var gr: Basis = (s.rest_global[sb] as Transform3D).basis.orthonormalized()
		glob[b] = (M * gs * gr.inverse() * M.inverse() * (s.a[b] as Basis)).orthonormalized()
		var p: int = Rig.PARENT[b]
		var local: Basis = glob[b] if p < 0 else (glob[p] as Basis).inverse() * glob[b]
		quats[b] = local.get_rotation_quaternion().normalized()
	var hips: int = s.idx[Rig.HIPS]
	var off: Vector3 = M * ((g[hips] as Transform3D).origin - (s.rest_global[hips] as Transform3D).origin) * s.k
	return [quats, off]


## A frame as a quat pose (Rig layout).
static func to_pose(f: Array) -> PackedFloat32Array:
	var p := Rig.new_pose()
	for b in Rig.N:
		Rig.set_q(p, b, f[0][b])
	Rig.set_off(p, f[1])
	return p


## Source joint positions at time t, in our frame (turned by M, scaled by k about the floor point under the hips at
## rest): for comparing against our rig's joints (tests, the Blender comparison).
static func source_joints(s: Source, t: float) -> Array:
	var g := source_globals(s, t)
	var h0: Vector3 = (s.rest_global[s.idx[Rig.HIPS]] as Transform3D).origin
	var out := []
	for b in Rig.N:
		var p: Vector3 = (g[s.idx[b]] as Transform3D).origin - Vector3(h0.x, 0, h0.z)
		out.append(M * p * s.k)
	return out
