extends RefCounted
## The shared rig and its animations, computed procedurally (no clips), after the old game's character.js:
## legs swing from the hip with the knee bending on the back-swing, arms counter-swing, and upper-body gestures
## (the old `poses` table) lay over whatever the legs are doing. Person (Skeleton3D) and the crowd (bone texture
## baked from these same poses, crowd_mm.gd) both read this file, so near and far people move alike.
##
## The rig faces -Z (Godot forward), +X is the person's right, metres, feet at y = 0. Eleven bones, as in the old
## game's campus-people rig (pelvis, torso, head, upper arm and forearm, thigh and shin on each side).

const BONES := ["pelvis", "torso", "head", "armR", "elbowR", "armL", "elbowL", "legR", "kneeR", "legL", "kneeL"]
const PARENT := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]
const REST := [Vector3(0, 0.95, 0), Vector3(0, 0.95, 0), Vector3(0, 1.53, 0),
	Vector3(0.209, 1.44, 0), Vector3(0.209, 1.16, 0), Vector3(-0.209, 1.44, 0), Vector3(-0.209, 1.16, 0),
	Vector3(0.094, 0.95, 0), Vector3(0.094, 0.51, 0), Vector3(-0.094, 0.95, 0), Vector3(-0.094, 0.51, 0)]
const N := 11
const LOOP := 8.0             # idle motions repeat every 8 s, so the crowd's baked idle loops cleanly
const W := TAU / LOOP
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

## Upper-body gestures [left shoulder fwd, right shoulder fwd, left elbow, right elbow, head turn] (old poses,
## mirrored so the busy hand is the right one) and their sway (old gestureMotion).
const GESTURE := {
	"": [0, 0, 0, 0, 0], "type": [.57, .55, -.91, -.83, 0], "write": [.37, .62, -.55, -.91, 0],
	"read": [.47, .50, -.97, -.93, -.12], "phone": [.16, .43, -.29, -1.52, -.16], "talk": [.23, .48, -.7, -.92, 0],
	"laugh": [.42, .48, -.85, -.95, 0], "eat": [.28, .58, -.55, -1.14, -.1], "drink": [.18, .8, -.35, -1.52, -.12],
	"tray": [.52, .52, -.96, -.96, 0], "queue": [.1, .17, -.22, -.38, 0], "door": [.12, .8, -.15, -.4, .07],
	"wave": [.14, 1.95, -.25, -.55, 0], "adjust": [.22, .49, -.28, -1.7, .11], "raise": [.12, 2.55, -.37, -.09, .13],
	"point": [.12, 1.32, -.36, -.1, .16], "board": [.2, 1.52, -.32, -.42, .12],
}
const SWAY := {"type": [0, 0, 0, 0, .08], "write": [0, .06, 0, -.09, .12], "talk": [0, .13, 0, 0, .12],
	"laugh": [0, .06, 0, -.05, .08], "eat": [0, .28, 0, -.38, 0], "wave": [0, 0, 0, .28, .10], "board": [0, .11, 0, .13, 0]}
## What each gesture holds in the right hand (person.gd / crowd_mm.gd props).
const PROP := {"read": "book", "phone": "phone", "tray": "tray", "drink": "cup", "write": "pencil", "board": "pencil", "eat": "fork",
	"type": "laptop"}

## Seated upper bodies (legs "sit"), absolute rather than laid over the standing gestures (those, plus the sitting
## arm offset, put the forearm straight up: every seated reader, eater or phone user looked like a raised hand).
## [left shoulder fwd, right shoulder fwd, left elbow bend, right elbow bend, head turn, head pitch (- = down)].
## Seated shoulder ~1.04 m, desk ~0.74 m: shoulder 0.3-0.6 with forearm 1.25-1.45 rad from down puts the hands on
## the desk (or the lap on a bench). Upper arm 0.28 m, forearm 0.30 m.
const SEAT := {
	"": [0.3, 0.32, 0.95, 0.9, 0.0, -0.05],             # listening: hands resting, head to the front
	"write": [0.45, 0.55, 0.85, 0.85, 0.05, -0.32],     # left hand holds the page, right hand writes
	"type": [0.5, 0.5, 0.95, 0.95, 0.0, -0.2],          # both hands on a laptop
	"read": [0.45, 0.45, 1.2, 1.2, 0.0, -0.38],         # book on the desk
	"phone": [0.3, 0.3, 0.9, 1.55, -0.1, -0.35],        # phone held at the chest, looking down
	"eat": [0.4, 0.5, 0.9, 0.9, 0.0, -0.25],            # fork at the plate; lifts to the mouth now and then (pose())
	"drink": [0.35, 0.5, 0.9, 1.0, 0.0, -0.1],
	"talk": [0.4, 0.42, 1.1, 1.05, 0.0, 0.0],           # hands on the table, head turning to a neighbour (sway)
	"raise": [0.32, 2.75, 0.9, 0.25, 0.0, 0.08],        # hand up to ask a question (indoor.gd: a few, briefly)
}

## Named animations: [legs, gesture]. legs "auto" follows the speed (idle, walk or run), "sit" a chair or bench,
## "floor" sitting on the ground, "air" a jump.
const ANIMS := {
	"idle": ["auto", ""], "walk": ["auto", ""], "run": ["auto", ""], "jump": ["air", ""],
	"sit": ["sit", ""], "sit_eat": ["sit", "eat"], "sit_drink": ["sit", "drink"], "sit_type": ["sit", "type"],
	"sit_write": ["sit", "write"], "sit_read": ["sit", "read"], "sit_phone": ["sit", "phone"], "sit_talk": ["sit", "talk"],
	"sit_raise": ["sit", "raise"],
	"sit_floor": ["floor", ""], "carry_tray": ["auto", "tray"], "queue_idle": ["auto", "queue"], "wave": ["auto", "wave"],
	"phone": ["auto", "phone"], "talk": ["auto", "talk"], "laugh": ["auto", "laugh"], "read": ["auto", "read"],
	"drink": ["auto", "drink"], "point": ["auto", "point"], "raise": ["auto", "raise"], "board": ["auto", "board"],
	"adjust": ["auto", "adjust"], "door": ["auto", "door"],
}
## The crowd's baked animations (crowd_mm.gd): row = index here. Walk and run loop over the stride phase;
## the others loop over a 4-second idle cycle.
const BAKED := ["idle", "walk", "run", "sit", "sit_eat", "carry_tray_walk", "carry_tray", "queue_idle", "wave",
	"talk", "phone", "sit_phone", "sit_floor", "jump", "sit_read", "sit_type", "sit_write", "sit_raise", "sit_talk"]


## Radians per metre of the stride (old: walking 4.2, running 2.9): feet do not slide.
static func stride_rate(speed: float) -> float:
	return 2.9 if speed > 4.0 else 4.2


## A pose: 11 bones x (x, y, z) Euler radians, then the pelvis offset (x, y, z). `phase` is the stride phase
## (radians), `t` idle time (s), `speed` m/s for the auto legs. `out` must have N * 3 + 3 floats.
static func pose(anim: String, phase: float, t: float, speed: float, out: PackedFloat32Array) -> void:
	out.fill(0.0)
	var spec: Array = ANIMS.get(anim, ANIMS.idle)
	var legs: String = spec[0]
	var g_name: String = spec[1]
	var blend := clampf(speed / 1.2, 0.0, 1.0) if legs == "auto" else 0.0
	var running := speed > 4.0 and legs == "auto"
	var s := sin(phase)
	var c := cos(phase)
	var swing := (0.95 if running else 0.55) * blend
	var hip_l := s * swing
	var hip_r := -s * swing
	var knee_l := maxf(0.0, -c) * swing * 1.5
	var knee_r := maxf(0.0, c) * swing * 1.5
	var sh_l := -s * swing * 0.8
	var sh_r := s * swing * 0.8
	var elbow := (-1.2 if running else -0.25) * blend
	var lean := (0.18 if running else 0.04) * blend
	var bob := absf(c) * 0.035 * blend + sin(t * W * 2.0) * 0.004
	var drop := 0.0
	var arm_out := 0.06
	if PROP.has(spec[1]) or spec[1] == "queue":     # hands full (or folded in a queue): the arms do not swing
		sh_l = 0.0; sh_r = 0.0; elbow = 0.0
	if legs == "air":
		hip_l = 0.5; hip_r = 0.2; knee_l = 0.9; knee_r = 0.6; sh_l = 0.6; sh_r = 0.6; arm_out = 0.35
		elbow = -0.3; bob = 0.0
	elif legs == "sit":
		hip_l = 1.5; hip_r = 1.5; knee_l = 1.5; knee_r = 1.5; sh_l = 0.5; sh_r = 0.5; elbow = -0.5; lean = -0.05
		drop = 0.4; bob = sin(t * W * 2.0) * 0.003
	elif legs == "floor":
		hip_l = 1.45; hip_r = 1.3; knee_l = 0.25; knee_r = 0.7; sh_l = -0.35; sh_r = -0.35; elbow = -0.1; lean = -0.08
		drop = 0.8; bob = 0.0
	# Queueing: the weight shifts from one foot to the other every few seconds.
	var shift := 0.0
	if g_name == "queue" and blend < 0.2:
		shift = sin(t * W) * 0.05
	if legs == "sit" and SEAT.has(g_name):
		_seated(out, g_name, t, hip_l, knee_l, drop, bob)
		return
	var g: Array = GESTURE.get(g_name, GESTURE[""])
	var m: Array = SWAY.get(g_name, [0, 0, 0, 0, 0])
	var sway := sin(t * W * 3.0)
	var gw := 1.0
	_put(out, LEG_L, hip_l, 0.0, 0.0)
	_put(out, LEG_R, hip_r, 0.0, 0.0)
	_put(out, KNEE_L, -knee_l, 0.0, 0.0)
	_put(out, KNEE_R, -knee_r, 0.0, 0.0)
	_put(out, ARM_L, sh_l + (g[0] + m[0] * sway) * gw, 0.0, -arm_out)
	_put(out, ARM_R, sh_r + (g[1] + m[1] * sway) * gw, 0.0, arm_out + (0.3 if g_name == "wave" else 0.0))
	_put(out, ELBOW_L, -(elbow + (g[2] + m[2] * sway) * gw), 0.0, 0.0)
	_put(out, ELBOW_R, -(elbow + (g[3] + m[3] * sway) * gw), 0.0, 0.0)
	var idle_k := 1.0 - blend
	_put(out, TORSO, -lean, 0.0, 0.018 * sin(t * W) * idle_k + shift * 0.4)
	_put(out, HEAD, 0.0, g[4] + m[4] * sway + 0.045 * sin(t * W) * idle_k, 0.0)
	_put(out, PELVIS, 0.0, 0.0, -shift * 0.5)
	out[N * 3] = shift * 0.3
	out[N * 3 + 1] = bob - drop
	out[N * 3 + 2] = 0.0


static func _seated(out: PackedFloat32Array, g_name: String, t: float, hip: float, knee: float, drop: float, bob: float) -> void:
	var g: Array = SEAT[g_name]
	var sh_l: float = g[0]
	var sh_r: float = g[1]
	var el_l: float = g[2]
	var el_r: float = g[3]
	var yaw: float = g[4] + 0.04 * sin(t * W)
	var pitch: float = g[5]
	var lean := 0.06
	var in_r := 0.0          # right upper arm turned in toward the body's midline (radians about the vertical)
	match g_name:
		"write":           # the pen moves along the line; the head follows a little
			sh_r += 0.04 * sin(t * W * 6.0)
			el_r += 0.07 * sin(t * W * 6.0 + 1.0)
			yaw += 0.05 * sin(t * W * 6.0)
			lean = 0.14
		"type":
			el_r += 0.025 * sin(t * W * 12.0)
			el_l += 0.025 * sin(t * W * 12.0 + 2.0)
			lean = 0.1
		"read":
			lean = 0.12
		"eat":             # a short lift to the mouth once per 8 s (each diner at its own time), at the plate otherwise
			var k := pow(maxf(0.0, sin(t * W)), 4.0)
			sh_r = lerpf(sh_r, 0.55, k)
			el_r = lerpf(el_r, 2.25, k)
			in_r = 0.55 * k
			pitch = lerpf(pitch, -0.05, k)
			lean = 0.1
		"talk":
			yaw += 0.35 * sin(t * W)
			el_r += 0.15 * maxf(0.0, sin(t * W * 3.0))
		"raise":
			lean = 0.0
	_put(out, LEG_L, hip, 0.0, 0.0)
	_put(out, LEG_R, hip, 0.0, 0.0)
	_put(out, KNEE_L, -knee, 0.0, 0.0)
	_put(out, KNEE_R, -knee, 0.0, 0.0)
	_put(out, ARM_L, sh_l, 0.0, -0.08)
	_put(out, ARM_R, sh_r, in_r, 0.08 if g_name != "raise" else 0.12)
	_put(out, ELBOW_L, el_l, 0.0, 0.0)
	_put(out, ELBOW_R, el_r, 0.0, 0.0)
	_put(out, TORSO, -lean, 0.0, 0.012 * sin(t * W))
	_put(out, HEAD, pitch + 0.03 * sin(t * W + 1.0), yaw, 0.0)
	out[N * 3] = 0.0
	out[N * 3 + 1] = bob - drop
	out[N * 3 + 2] = 0.0


static func _put(out: PackedFloat32Array, b: int, x: float, y: float, z: float) -> void:
	out[b * 3] = x
	out[b * 3 + 1] = y
	out[b * 3 + 2] = z


## Blend two poses (Euler lerp is fine for these small, mostly one-axis angles).
static func mix(a: PackedFloat32Array, b: PackedFloat32Array, k: float, out: PackedFloat32Array) -> void:
	for i in out.size():
		out[i] = lerpf(a[i], b[i], k)


static func quat(p: PackedFloat32Array, b: int) -> Quaternion:
	return Quaternion.from_euler(Vector3(p[b * 3], p[b * 3 + 1], p[b * 3 + 2]))


## Model-space skinning matrices (pose * inverse rest) for every bone: the crowd bakes these into a texture.
static func skin_matrices(p: PackedFloat32Array) -> Array:
	var glob: Array = []
	glob.resize(N)
	var off := Vector3(p[N * 3], p[N * 3 + 1], p[N * 3 + 2])
	for b in N:
		var local_pos: Vector3 = REST[b] - (REST[PARENT[b]] if PARENT[b] >= 0 else Vector3.ZERO)
		if b == PELVIS:
			local_pos += off
		var tr := Transform3D(Basis(quat(p, b)), local_pos)
		glob[b] = (glob[PARENT[b]] * tr) if PARENT[b] >= 0 else tr
	var out: Array = []
	for b in N:
		out.append(glob[b] * Transform3D(Basis(), -REST[b]))
	return out


## The baked crowd animation `row` at frame f of `frames`: (anim, phase, t, speed) for pose().
static func baked_args(row: int, f: int, frames: int) -> Array:
	var name: String = BAKED[row]
	var a := TAU * f / frames
	match name:
		"walk":
			return ["walk", a, 0.0, 1.4]
		"run":
			return ["run", a, 0.0, 5.0]
		"carry_tray_walk":
			return ["carry_tray", a, 0.0, 1.1]
	# Idle cycles: t runs once round the LOOP; every idle sine in pose() is a whole multiple of it.
	return [name, 0.0, LOOP * f / frames, 0.0]
