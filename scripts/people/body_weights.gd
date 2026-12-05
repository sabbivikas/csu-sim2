extends RefCounted
## Skin weights for the procedural bodies (body_mesh.gd) on the 22-bone rig (rig.gd): per-part rules that
## reproduce Blender's automatic weights (Armature Deform with Automatic Weights, i.e. bone heat) on our bodies.
##
## A part is built for a region (the old eleven-bone index of anim.gd it was weighted to before: pelvis, torso, head,
## upper arm R/L, forearm R/L, thigh R/L, shin R/L). Within a region the weight runs along a chain of bones: up the
## spine (Hips, Spine, Spine1, Spine2, Neck, Head), down each arm (Shoulder, Arm, ForeArm, Hand) and leg (Hips,
## UpLeg, Leg, Foot), and forward along the foot (Foot, ToeBase). At each joint it passes from one bone to the next
## over a blend zone [joint - W, joint + W] (smoothstep), so the weights always add up to 1 and at most two bones
## overlap except where zones meet. Sideways: the top of the torso blends into each Shoulder and Arm, the bottom of
## the pelvis (and skirts, coat hems) into each UpLeg.
##
## W (zone half-widths, metres) and the sideways zones were fitted to Blender's weights on reference bodies:
## tools/people/test_weights.gd compares them vertex by vertex (numbers in DESIGN.md "Mixamo rig").

const Rig := preload("res://scripts/people/rig.gd")

## Fitted parameters (metres). Per joint: half-width of the blend zone, and "_dy" a shift of the zone's centre
## up (+) or down from the joint. Sideways zones: the thighs take the bottom of the torso below th_y1 (all of it
## below th_y0), split left / right across the middle over |x| < mid_x; the shoulders take a share of the upper
## torso rising from sh_y0 to sh_y1 (peak sh_k) and falling again from sh_y2 to sh_y3, split the same way, and of
## that the arm takes the part beyond arm_x0 .. arm_x1 from the middle.
static var W := {
	"spine": 0.192, "spine_dy": -0.020, "spine1": 0.118, "spine1_dy": 0.020, "spine2": 0.150, "spine2_dy": 0.020,
	"neck": 0.126, "neck_dy": 0.000, "head": 0.097, "head_dy": -0.010,
	"arm": 0.110, "arm_dy": 0.010, "elbow": 0.084, "elbow_dy": -0.010, "wrist": 0.049, "wrist_dy": 0.000,
	"knee": 0.070, "knee_dy": 0.000, "ankle": 0.090, "ankle_dy": 0.020,
	"toe": 0.075, "toe_dz": -0.010,
	"th_y0": 0.880, "th_y1": 1.130, "mid_x": 0.120,
	"sh_y0": 1.200, "sh_y1": 1.420, "sh_y2": 1.410, "sh_y3": 1.590, "sh_k": 0.700, "arm_x0": 0.170, "arm_x1": 0.250,
}

const PELVIS := 0
const TORSO := 1
const HEAD := 2
const ARM_R := 3
const ELBOW_R := 4
const ARM_L := 5
const ELBOW_L := 6
const LEG_R := 7
const KNEE_R := 8
const LEG_L := 9
const KNEE_L := 10
## Skirts: the torso's weights, but below the hips each side follows its own thigh almost to the middle (a narrow
## blend where the legs meet), so a thigh swinging forward carries the cloth in front of it, and the back follows
## the thighs too (no seat share: sitting, the skirt stays under the thighs).
const SKIRT := 11
## Half-width (metres) of the left / right blend of a skirt between the thighs.
const SKIRT_MID := 0.05
## Share of the hips kept at the back of the seat (see _torso).
static var BACK_K := 0.5
## Share of the hips kept in front at the hip crease (see _torso).
static var FRONT_K := 0.45


## Weights {rig bone: weight} for a vertex of `region` at rest position p (model space).
static func weigh(region: int, p: Vector3) -> Dictionary:
	match region:
		PELVIS, TORSO:
			return _torso(p)
		SKIRT:
			return _torso(p, SKIRT_MID, 0.0)
		HEAD:
			return _chain(p.y, [Rig.NECK, Rig.HEAD], [Rig.POS[Rig.HEAD].y], [W.head])
		ARM_R, ELBOW_R:
			return _arm(p, 1)
		ARM_L, ELBOW_L:
			return _arm(p, 0)
		LEG_R, KNEE_R:
			return _leg(p, 1)
		LEG_L, KNEE_L:
			return _leg(p, 0)
	return {Rig.HIPS: 1.0}


## Partition of unity along s: bones[0] below joints[0], bones[i] between joints[i-1] and joints[i], ...
static func _chain(s: float, bones: Array, joints: Array, widths: Array) -> Dictionary:
	var out := {}
	var prev := 1.0
	for i in bones.size():
		var nxt := 0.0
		if i < joints.size():
			nxt = smoothstep(joints[i] - widths[i], joints[i] + widths[i], s)
		var w := prev - nxt
		if w > 1e-4:
			out[bones[i]] = out.get(bones[i], 0.0) + w
		prev = nxt
	return out


static func _torso(p: Vector3, mid := -1.0, back_k := -1.0) -> Dictionary:
	if back_k < 0.0:
		back_k = BACK_K
	if mid < 0.0:
		mid = W.mid_x
	var P: Array = Rig.POS
	var out := _chain(p.y, [Rig.HIPS, Rig.SPINE, Rig.SPINE1, Rig.SPINE2, Rig.NECK, Rig.HEAD],
		[P[Rig.SPINE].y + W.spine_dy, P[Rig.SPINE1].y + W.spine1_dy, P[Rig.SPINE2].y + W.spine2_dy,
			P[Rig.NECK].y + W.neck_dy, P[Rig.HEAD].y + W.head_dy],
		[W.spine, W.spine1, W.spine2, W.neck, W.head])
	var right: float = smoothstep(-mid, mid, p.x)       # 1 on the right, 0 on the left, 0.5 in the middle
	var th: float = 1.0 - smoothstep(W.th_y0, W.th_y1, p.y)
	# Behind the hip joints (the seat) the hips keep a share, so sitting folds the thighs forward under the seat
	# instead of swinging the back of the pelvis (and the coat over it) down into the seat.
	th *= 1.0 - back_k * smoothstep(0.0, 0.1, p.z) * smoothstep(0.72, 0.86, p.y)
	# In front, at the hip crease (level with the hip joints), the cloth folds between hips and thigh rather than
	# swinging round the joint with the thigh into the lap.
	th *= 1.0 - FRONT_K * smoothstep(0.0, 0.08, -p.z) * smoothstep(0.84, 0.92, p.y)
	var sh: float = W.sh_k * smoothstep(W.sh_y0, W.sh_y1, p.y) * (1.0 - smoothstep(W.sh_y2, W.sh_y3, p.y))
	var k := clampf(1.0 - th - sh, 0.0, 1.0)
	_scale(out, k)
	if th > 1e-4:
		_add(out, Rig.R_UPLEG, th * right)
		_add(out, Rig.L_UPLEG, th * (1.0 - right))
	if sh > 1e-4:
		var to_arm: float = smoothstep(W.arm_x0, W.arm_x1, absf(p.x))
		_add(out, Rig.R_SHOULDER, sh * right * (1.0 - to_arm))
		_add(out, Rig.L_SHOULDER, sh * (1.0 - right) * (1.0 - to_arm))
		_add(out, Rig.R_ARM if p.x > 0.0 else Rig.L_ARM, sh * to_arm)
	return out


static func _add(d: Dictionary, b: int, w: float) -> void:
	if w > 1e-4:
		d[b] = d.get(b, 0.0) + w


static func _arm(p: Vector3, side: int) -> Dictionary:
	var P: Array = Rig.POS
	var sh: int = Rig.R_SHOULDER if side == 1 else Rig.L_SHOULDER
	var a: int = sh + 1
	return _chain(-p.y, [sh, a, a + 1, a + 2],
		[-(P[a].y + W.arm_dy), -(P[a + 1].y + W.elbow_dy), -(P[a + 2].y + W.wrist_dy)], [W.arm, W.elbow, W.wrist])


static func _leg(p: Vector3, side: int) -> Dictionary:
	var P: Array = Rig.POS
	var up: int = Rig.R_UPLEG if side == 1 else Rig.L_UPLEG
	# Legs and shoes go with the leg's own bones only (the blend into the hips is on the pelvis side, _torso()).
	var out := _chain(-p.y, [up, up + 1, up + 2], [-(P[up + 1].y + W.knee_dy), -(P[up + 2].y + W.ankle_dy)], [W.knee, W.ankle])
	var fw: float = out.get(up + 2, 0.0)
	if fw > 1e-4:                     # the shoe: foot behind the ball, toes in front of it
		var bz: float = P[up + 3].z + W.toe_dz
		var toe := smoothstep(bz + W.toe, bz - W.toe, p.z)
		if toe > 1e-4:
			out[up + 2] = fw * (1.0 - toe)
			out[up + 3] = fw * toe
	return out


static func _scale(d: Dictionary, k: float) -> void:
	for key in d:
		d[key] *= k


## The four largest weights of acc, renormalised, sorted largest first, appended to bi / bw (zero-padded).
static func top4(acc: Dictionary, bi: PackedInt32Array, bw: PackedFloat32Array) -> void:
	var keys := acc.keys()
	keys.sort_custom(func(x, y): return acc[x] > acc[y])
	var sum := 0.0
	for k in mini(4, keys.size()):
		sum += acc[keys[k]]
	for k in 4:
		if k < keys.size() and sum > 0.0:
			bi.append(keys[k])
			bw.append(acc[keys[k]] / sum)
		else:
			bi.append(keys[0] if keys.size() > 0 else 0)
			bw.append(0.0)
