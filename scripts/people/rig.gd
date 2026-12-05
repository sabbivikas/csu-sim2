extends RefCounted
## The people's skeleton (4 Dec 2026): the Mixamo standard skeleton, 22 bones with mixamorig names, sized to our
## procedural bodies (body_mesh.gd). Every person (player, NPCs, roommates, other players) and the crowd's baked
## bone texture (crowd_mm.gd) use it; Mixamo clips are baked onto it bone for bone (tools/anim/bake.gd).
##
## Space: model space of a person, metres, feet at y = 0, facing -Z, +X = the person's right (so Mixamo's "Left"
## bones are at -X). Rest = bind pose = the pose the meshes are built in: standing straight, arms hanging at the
## sides, every bone's rest rotation the identity (bone axes = model axes). A pose is then just a rotation per bone
## relative to its parent, and the Hips' offset from its rest position.
##
## Quat poses (QP): PackedFloat32Array of N * 4 (x, y, z, w per bone, BONES order) + 3 (Hips offset, metres).
##
## The hand-made poses in anim.gd are written for the old eleven-bone rig (pelvis, torso, head, upper arm, forearm,
## thigh, shin). LEGACY maps them on: pelvis -> Hips; torso spread over Spine, Spine1, Spine2 (a third each); head
## over Neck and Head (half each); arms, forearms, thighs and shins one to one; shoulders, hands, feet and toes
## keep their rest. Both rigs have identity rests with the arms down, so the mapping is exact for those bones.

const BONES := ["mixamorig_Hips", "mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2", "mixamorig_Neck",
	"mixamorig_Head", "mixamorig_LeftShoulder", "mixamorig_LeftArm", "mixamorig_LeftForeArm", "mixamorig_LeftHand",
	"mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand",
	"mixamorig_LeftUpLeg", "mixamorig_LeftLeg", "mixamorig_LeftFoot", "mixamorig_LeftToeBase",
	"mixamorig_RightUpLeg", "mixamorig_RightLeg", "mixamorig_RightFoot", "mixamorig_RightToeBase"]
const N := 22
const QN := N * 4 + 3
const OFF := N * 4

const HIPS := 0
const SPINE := 1
const SPINE1 := 2
const SPINE2 := 3
const NECK := 4
const HEAD := 5
const L_SHOULDER := 6
const L_ARM := 7
const L_FOREARM := 8
const L_HAND := 9
const R_SHOULDER := 10
const R_ARM := 11
const R_FOREARM := 12
const R_HAND := 13
const L_UPLEG := 14
const L_LEG := 15
const L_FOOT := 16
const L_TOE := 17
const R_UPLEG := 18
const R_LEG := 19
const R_FOOT := 20
const R_TOE := 21

const PARENT := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]

## Joint positions at rest (model space). Read off the body meshes: hip joints at the top of the thighs, knees and
## ankles in the legs' rings, shoulders at the top of the sleeves, elbows and wrists in the arm rings, the ball of
## the foot two thirds along the shoe.
const POS := [
	Vector3(0, 0.97, 0),                                                    # Hips
	Vector3(0, 1.06, 0), Vector3(0, 1.18, 0), Vector3(0, 1.30, 0),          # Spine, Spine1, Spine2
	Vector3(0, 1.46, 0.0), Vector3(0, 1.54, 0.0),                           # Neck, Head
	Vector3(-0.05, 1.42, 0), Vector3(-0.209, 1.425, 0), Vector3(-0.209, 1.16, 0), Vector3(-0.209, 0.92, 0),
	Vector3(0.05, 1.42, 0), Vector3(0.209, 1.425, 0), Vector3(0.209, 1.16, 0), Vector3(0.209, 0.92, 0),
	Vector3(-0.094, 0.92, 0), Vector3(-0.094, 0.51, 0), Vector3(-0.094, 0.095, 0.012), Vector3(-0.094, 0.026, -0.10),
	Vector3(0.094, 0.92, 0), Vector3(0.094, 0.51, 0), Vector3(0.094, 0.095, 0.012), Vector3(0.094, 0.026, -0.10)]
## Where the end bones end (head top, finger tips, toe tips), for clip aiming and tests.
const HEAD_TOP := Vector3(0, 1.78, 0)
const HAND_END := [Vector3(-0.209, 0.815, 0), Vector3(0.209, 0.815, 0)]          # [left, right]
const TOE_END := [Vector3(-0.094, 0.02, -0.172), Vector3(0.094, 0.02, -0.172)]
## Sole points used for ground contact (under the heel and under the ball of each foot), model space at rest.
const HEEL := [Vector3(-0.094, 0.008, 0.06), Vector3(0.094, 0.008, 0.06)]
const BALL := [Vector3(-0.094, 0.008, -0.10), Vector3(0.094, 0.008, -0.10)]

## Masks.
const ARMS := [L_SHOULDER, L_ARM, L_FOREARM, L_HAND, R_SHOULDER, R_ARM, R_FOREARM, R_HAND]
const ARMS_HEAD := [L_SHOULDER, L_ARM, L_FOREARM, L_HAND, R_SHOULDER, R_ARM, R_FOREARM, R_HAND, NECK, HEAD]
const UPPER := [SPINE, SPINE1, SPINE2, NECK, HEAD, L_SHOULDER, L_ARM, L_FOREARM, L_HAND, R_SHOULDER, R_ARM,
	R_FOREARM, R_HAND]
const LEGS := [L_UPLEG, L_LEG, L_FOOT, L_TOE, R_UPLEG, R_LEG, R_FOOT, R_TOE]

## Old eleven-bone index (anim.gd BONES: pelvis torso head armR elbowR armL elbowL legR kneeR legL kneeL) ->
## [[new bone, fraction of the old rotation], ...].
const LEGACY := [[[HIPS, 1.0]], [[SPINE, 1.0 / 3.0], [SPINE1, 1.0 / 3.0], [SPINE2, 1.0 / 3.0]], [[NECK, 0.5], [HEAD, 0.5]],
	[[R_ARM, 1.0]], [[R_FOREARM, 1.0]], [[L_ARM, 1.0]], [[L_FOREARM, 1.0]],
	[[R_UPLEG, 1.0]], [[R_LEG, 1.0]], [[L_UPLEG, 1.0]], [[L_LEG, 1.0]]]
const LEGACY_N := 11


## Rest position of bone b relative to its parent.
static func local_rest(b: int) -> Vector3:
	return POS[b] - (POS[PARENT[b]] if PARENT[b] >= 0 else Vector3.ZERO)


## Skeleton3D with this rig at rest (named "Skeleton").
static func make_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	for b in N:
		sk.add_bone(BONES[b])
	for b in N:
		sk.set_bone_parent(b, PARENT[b])
		sk.set_bone_rest(b, Transform3D(Basis(), local_rest(b)))
		sk.set_bone_pose_position(b, local_rest(b))
	return sk


## Skin binds (inverse bind pose: rest is the bind pose, rotations identity).
static func make_skin() -> Skin:
	var s := Skin.new()
	for b in N:
		s.add_named_bind(BONES[b], Transform3D(Basis(), -POS[b]))
	return s


# ---- quat poses --------------------------------------------------------------------------------------------------

static func new_pose() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(QN)
	for b in N:
		p[b * 4 + 3] = 1.0
	return p


static func q(p: PackedFloat32Array, b: int) -> Quaternion:
	return Quaternion(p[b * 4], p[b * 4 + 1], p[b * 4 + 2], p[b * 4 + 3])


static func set_q(p: PackedFloat32Array, b: int, v: Quaternion) -> void:
	p[b * 4] = v.x; p[b * 4 + 1] = v.y; p[b * 4 + 2] = v.z; p[b * 4 + 3] = v.w


static func off(p: PackedFloat32Array) -> Vector3:
	return Vector3(p[OFF], p[OFF + 1], p[OFF + 2])


static func set_off(p: PackedFloat32Array, v: Vector3) -> void:
	p[OFF] = v.x; p[OFF + 1] = v.y; p[OFF + 2] = v.z


static func copy(src: PackedFloat32Array, dst: PackedFloat32Array) -> void:
	for i in QN:
		dst[i] = src[i]


## out = a blended toward b by k (normalised lerp per bone; out may be a or b).
static func blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float, out: PackedFloat32Array) -> void:
	if k <= 0.0:
		if out != a:
			copy(a, out)
		return
	for bone in N:
		var o := bone * 4
		var s := 1.0 if a[o] * b[o] + a[o + 1] * b[o + 1] + a[o + 2] * b[o + 2] + a[o + 3] * b[o + 3] >= 0.0 else -1.0
		var x := a[o] + (b[o] * s - a[o]) * k
		var y := a[o + 1] + (b[o + 1] * s - a[o + 1]) * k
		var z := a[o + 2] + (b[o + 2] * s - a[o + 2]) * k
		var w := a[o + 3] + (b[o + 3] * s - a[o + 3]) * k
		var l := sqrt(x * x + y * y + z * z + w * w)
		out[o] = x / l; out[o + 1] = y / l; out[o + 2] = z / l; out[o + 3] = w / l
	for c in 3:
		out[OFF + c] = a[OFF + c] + (b[OFF + c] - a[OFF + c]) * k


## Blend only some bones of b over a (a mask), in place in a.
static func blend_bones(a: PackedFloat32Array, b: PackedFloat32Array, bones: Array, k: float) -> void:
	for bone in bones:
		set_q(a, bone, q(a, bone).slerp(q(b, bone), k) if k < 1.0 else q(b, bone))


## Model-space bone transforms of a quat pose.
static func globals(p: PackedFloat32Array) -> Array:
	var g: Array = []
	g.resize(N)
	for b in N:
		var par: int = PARENT[b]
		var lp := local_rest(b)
		if b == HIPS:
			lp += off(p)
		var tr := Transform3D(Basis(q(p, b)), lp)
		g[b] = (g[par] * tr) if par >= 0 else tr
	return g


## Skinning matrices (global * inverse bind) of a quat pose.
static func skin_matrices(p: PackedFloat32Array) -> Array:
	var g := globals(p)
	var out: Array = []
	for b in N:
		out.append((g[b] as Transform3D) * Transform3D(Basis(), -POS[b]))
	return out


## A point given at rest (model space) carried by bone b in globals g.
static func carry(g: Array, b: int, rest_point: Vector3) -> Vector3:
	return (g[b] as Transform3D) * (rest_point - POS[b])


## Sole points of the posed feet: [[heel, ball] left, [heel, ball] right] in model space.
static func soles(g: Array) -> Array:
	return [[carry(g, L_FOOT, HEEL[0]), carry(g, L_TOE, BALL[0])], [carry(g, R_FOOT, HEEL[1]), carry(g, R_TOE, BALL[1])]]


## The lowest sole point of each foot ([left, right], model space).
static func feet(g: Array) -> Array:
	var s := soles(g)
	var out := []
	for side in 2:
		var h: Vector3 = s[side][0]
		var b: Vector3 = s[side][1]
		out.append(h if h.y < b.y else b)
	return out


## Two-bone leg IK: turn thigh `upleg` (L_UPLEG or R_UPLEG) and its shin in pose p (globals g) so that the foot point
## f (model space, carried by that leg) reaches t, the knee bending in its own plane.
static func leg_ik(p: PackedFloat32Array, g: Array, upleg: int, f: Vector3, t: Vector3) -> void:
	var gl: Transform3D = g[upleg]
	var gk: Transform3D = g[upleg + 1]
	var gp: Transform3D = g[HIPS]
	var h := gl.origin
	var k := gk.origin
	var a := h.distance_to(k)
	var b := k.distance_to(f)
	var ht := t - h
	var d := clampf(ht.length(), absf(a - b) + 0.001, a + b - 0.001)
	var u := ht.normalized()
	# The knee's hinge is the thigh's own X axis (the Mixamo legs bend about it, knee forward): taken from the bone,
	# not from the leg's current bend, so a straight or nearly straight leg never folds the knee backward.
	var ax := gl.basis.x.normalized()
	ax = (ax - u * ax.dot(u)).normalized()
	var alpha := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var k2 := h + Basis(ax, alpha) * u * a
	var q1 := Quaternion((k - h).normalized(), (k2 - h).normalized())
	var f1 := k2 + q1 * (f - k)
	var q2 := Quaternion((f1 - k2).normalized(), (h + u * d - k2).normalized())
	var gl2 := Basis(q1) * gl.basis
	var gk2 := Basis(q2 * q1) * gk.basis
	set_q(p, upleg, (gp.basis.inverse() * gl2).get_rotation_quaternion())
	set_q(p, upleg + 1, (gl2.inverse() * gk2).get_rotation_quaternion())


## Lift any sole point under the floor (model y < floor_y) back onto it with the leg IK, keeping the rest of the
## pose. Returns how far it lifted (metres, the most of either foot).
static func lift_soles(p: PackedFloat32Array, floor_y: float) -> float:
	var most := 0.0
	for pass_i in 2:                        # twice: lifting the heel can tip the ball under, and back
		var g := globals(p)
		var so := soles(g)
		for side in 2:
			var h: Vector3 = so[side][0]
			var bl: Vector3 = so[side][1]
			var lo := h if h.y <= bl.y else bl
			if lo.y < floor_y - 0.0005:
				most = maxf(most, floor_y - lo.y)
				leg_ik(p, g, L_UPLEG if side == 0 else R_UPLEG, lo, Vector3(lo.x, floor_y, lo.z))
				g = globals(p)
				so = soles(g)
	return most


# ---- the old eleven-bone poses --------------------------------------------------------------------------------

## anim.gd Euler pose (11 x 3 + 3) -> quat pose on this rig.
static func from_legacy_euler(e: PackedFloat32Array, out: PackedFloat32Array) -> void:
	for b in N:
		out[b * 4] = 0.0; out[b * 4 + 1] = 0.0; out[b * 4 + 2] = 0.0; out[b * 4 + 3] = 1.0
	for ob in LEGACY_N:
		var x: float = e[ob * 3]
		var y: float = e[ob * 3 + 1]
		var z: float = e[ob * 3 + 2]
		if x == 0.0 and y == 0.0 and z == 0.0:
			continue
		_put_legacy(out, ob, Quaternion.from_euler(Vector3(x, y, z)))
	set_off(out, Vector3(e[LEGACY_N * 3], e[LEGACY_N * 3 + 1], e[LEGACY_N * 3 + 2]))


## An old eleven-bone quat pose (11 x 4 + 3, the old clips.res layout) -> quat pose on this rig.
static func from_legacy_quat(o: PackedFloat32Array, out: PackedFloat32Array) -> void:
	for b in N:
		out[b * 4] = 0.0; out[b * 4 + 1] = 0.0; out[b * 4 + 2] = 0.0; out[b * 4 + 3] = 1.0
	for ob in LEGACY_N:
		_put_legacy(out, ob, Quaternion(o[ob * 4], o[ob * 4 + 1], o[ob * 4 + 2], o[ob * 4 + 3]))
	set_off(out, Vector3(o[LEGACY_N * 4], o[LEGACY_N * 4 + 1], o[LEGACY_N * 4 + 2]))


static func _put_legacy(out: PackedFloat32Array, ob: int, rot: Quaternion) -> void:
	var parts: Array = LEGACY[ob]
	if parts.size() == 1:
		set_q(out, parts[0][0], rot)
		return
	var part := Quaternion.IDENTITY.slerp(rot, parts[0][1])
	for pr in parts:
		set_q(out, pr[0], part)
