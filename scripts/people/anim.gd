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
	"idle": ["auto", ""], "stretch": ["auto", "stretch"], "crossed": ["auto", "crossed"], "pockets": ["auto", "pockets"], "weight_shift": ["auto", "weight_shift"], "walk": ["auto", ""], "run": ["auto", ""], "jump": ["air", ""],
	"ride": ["sit", ""], "sit": ["sit", ""], "sit_eat": ["sit", "eat"], "sit_drink": ["sit", "drink"], "sit_type": ["sit", "type"],
	"sit_write": ["sit", "write"], "sit_read": ["sit", "read"], "sit_phone": ["sit", "phone"], "sit_talk": ["sit", "talk"],
	"sit_raise": ["sit", "raise"],
	"sit_floor": ["floor", ""], "carry_tray": ["auto", "tray"], "queue_idle": ["auto", "queue"], "wave": ["auto", "wave"],
	"skate": ["skate", ""],
	"phone": ["auto", "phone"], "talk": ["auto", "talk"], "laugh": ["auto", "laugh"], "read": ["auto", "read"],
	"eat": ["auto", "eat"], # codex/food: use the existing bite gesture while standing.
	"drink": ["auto", "drink"], "point": ["auto", "point"], "raise": ["auto", "raise"], "board": ["auto", "board"],
	"adjust": ["auto", "adjust"], "door": ["auto", "door"],
	"sleep": ["lie", ""], "lean_wall": ["auto", "lean_wall"],
}
## Emotes (person.gd play_emote). Once clips.res is loaded, person.gd plays dance1-3 and yawn from their clips
## (lengths from the clips); these procedural versions are the fallback until then, and the wave is always this one.
## name -> [seconds (0 = until the person moves), whole body (false = arms and head only, over the legs)].
const EMOTES := {"wave": [2.6, false], "dance1": [8.0, true], "dance2": [8.0, true], "dance3": [8.0, true],
	"yawn": [3.2, false]}
## The crowd's baked animations (crowd_mm.gd): row = index here. Walk and run loop over the stride phase;
## the others loop over a 4-second idle cycle.
const BAKED := ["idle", "walk", "run", "sit", "sit_eat", "carry_tray_walk", "carry_tray", "queue_idle", "wave",
	"talk", "phone", "sit_phone", "sit_floor", "jump", "sit_read", "sit_type", "sit_write", "sit_raise", "sit_talk", "sleep", "crossed", "pockets", "weight_shift", "laugh", "stretch", "ride", "skate", "point"]
## Radians of stride phase per metre from the motion-capture clips once loaded ([walk, run]; clips.gd sets them).
static var clip_stride := [0.0, 0.0]


## Radians per metre of the stride (old: walking 4.2, running 2.9): feet do not slide.
static func stride_rate(speed: float) -> float:
	if clip_stride[0] > 0.0:
		return clip_stride[1] if speed > 4.0 else clip_stride[0]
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
	if legs == "skate":
		_skate(out, phase, speed)
		return
	var arm_out := 0.06
	if PROP.has(spec[1]) or spec[1] == "queue":     # hands full (or folded in a queue): the arms do not swing
		sh_l = 0.0; sh_r = 0.0; elbow = 0.0
	if legs == "lie":
		_lying(out, t)
		return
	if legs == "air":                 # the crowd's baked jump row: near the top (person.gd drives it live)
		air_pose(out, 0.6, 1.0, false)
		return
	if legs == "sit":
		hip_l = 1.5; hip_r = 1.5; knee_l = 1.5; knee_r = 1.5; sh_l = 0.5; sh_r = 0.5; elbow = -0.5; lean = -0.05
		drop = 0.4; bob = sin(t * W * 2.0) * 0.003
	elif legs == "floor":
		# wardrobe2: bring one knee up and extend the other leg. The heels
		# meet the lawn at the same pelvis height as the seated fabric.
		hip_l = 1.832; hip_r = 2.135; knee_l = .52; knee_r = 1.08
		sh_l = -.35; sh_r = -.35; elbow = -.1; lean = -.08
		drop = .817; bob = 0.0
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
	var thigh_yaw := .17 if legs == "floor" else 0.0 # wardrobe2
	_put(out, LEG_L, hip_l, thigh_yaw, 0.0)
	_put(out, LEG_R, hip_r, -thigh_yaw, 0.0)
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
	match g_name: # wardrobe2
		"stretch":
			var reach := .8 + .2 * cos(t * W)
			_put(out, ARM_L, 2.35 * reach, -.13, -.27)
			_put(out, ARM_R, 2.27 * reach, .12, .30)
			_put(out, ELBOW_L, .25, 0.0, .16)
			_put(out, ELBOW_R, .29, 0.0, -.15)
			_put(out, HEAD, -.08, .06 * sway, .04 * sway)
		"crossed":
			_put(out, ARM_L, .36, -.32, -.03)
			_put(out, ARM_R, .42, .32, .03)
			_put(out, ELBOW_L, 1.55, -.50, .22)
			_put(out, ELBOW_R, 1.58, .48, -.22)
		"pockets":
			_put(out, ARM_L, .09, 0, -.03)
			_put(out, ARM_R, .12, 0, .03)
			_put(out, ELBOW_L, .47, -.25, .19)
			_put(out, ELBOW_R, .45, .23, -.19)
		"weight_shift":
			_put(out, TORSO, -.015, .07 * sway, .05 * sway)
			_put(out, HEAD, .02, -.22 * sway, .04 * sway)
	out[N * 3] = shift * 0.3
	out[N * 3 + 1] = bob - drop
	out[N * 3 + 2] = 0.0


## Original in-place skating cycle: one foot glides while the other extends sideways
## and pushes, then recovers under the hip. The shared route supplies forward travel;
## this pose deliberately contains no forward root motion. Arms counter the push and
## the hips stay softly bent instead of replaying a slowed walking stride.
static func _skate(out: PackedFloat32Array, phase: float, speed: float) -> void:
	var s := sin(phase)
	var c := cos(phase)
	var push_l := maxf(0.0, s)
	var push_r := maxf(0.0, -s)
	var amount := clampf(speed / 1.2, 0.35, 1.0)
	_put(out, LEG_L, (0.16 + 0.12 * c) * amount, -0.05 * push_l, -(0.05 + 0.25 * push_l) * amount)
	_put(out, LEG_R, (0.16 - 0.12 * c) * amount, 0.05 * push_r, (0.05 + 0.25 * push_r) * amount)
	_put(out, KNEE_L, -(0.48 + 0.22 * push_r) * amount, 0.0, 0.0)
	_put(out, KNEE_R, -(0.48 + 0.22 * push_l) * amount, 0.0, 0.0)
	_put(out, ARM_L, -0.20 * s * amount, 0.0, -0.20 - 0.08 * push_l)
	_put(out, ARM_R, 0.20 * s * amount, 0.0, 0.20 + 0.08 * push_r)
	_put(out, ELBOW_L, 0.30 + 0.12 * push_l, 0.0, 0.0)
	_put(out, ELBOW_R, 0.30 + 0.12 * push_r, 0.0, 0.0)
	_put(out, TORSO, -0.20, 0.055 * s * amount, -0.045 * s * amount)
	_put(out, HEAD, 0.09, -0.035 * s * amount, 0.02 * s * amount)
	_put(out, PELVIS, 0.0, 0.035 * s * amount, 0.04 * s * amount)
	out[N * 3] = 0.025 * s * amount
	out[N * 3 + 1] = -0.065 - 0.018 * absf(c) * amount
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
		"skate":
			return ["skate", a, 0.0, 1.4]
		"carry_tray_walk":
			return ["carry_tray", a, 0.0, 1.1]
	# Idle cycles: t runs once round the LOOP; every idle sine in pose() is a whole multiple of it.
	return [name, 0.0, LOOP * f / frames, 0.0]


## Jumping and falling, hand-made (no jump, fall or land clip on this Mac), as a full Euler pose. vy = vertical
## speed (m/s, + up), air_t = seconds since leaving the ground, takeoff = it left the ground going up (a jump, not
## a step off a ledge). Takeoff: a crouch (knees bent, leaning in, arms back) springing open over the first
## 0.17 s; going up: one leg trailing, arms swung up over the head; the top: knees tucked up; coming down: legs
## reaching for the ground, arms out to the sides for balance. The landing squash is person.gd _additive().
static func air_pose(out: PackedFloat32Array, vy: float, air_t: float, takeoff: bool) -> void:
	out.fill(0.0)
	var crouch := (1.0 - smoothstep(0.02, 0.17, air_t)) if takeoff else 0.0
	var fall := smoothstep(0.3, 4.0, -vy)
	var tuck := smoothstep(0.0, 1.0, clampf(1.0 - absf(vy) / 4.5, 0.0, 1.0))
	# legs [hip L, hip R, knee L, knee R]: rising (one leg trailing), tucked, reaching down, crouched
	var lg := _mix4([0.2, 0.45, 0.35, 0.75], [1.1, 0.9, 1.65, 1.5], tuck)
	lg = _mix4(lg, [0.42, 0.1, 0.5, 0.2], fall)
	lg = _mix4(lg, [1.0, 1.0, 1.75, 1.75], crouch)
	_put(out, LEG_L, lg[0], 0.0, -0.05)
	_put(out, LEG_R, lg[1], 0.0, 0.05)
	_put(out, KNEE_L, -lg[2], 0.0, 0.0)
	_put(out, KNEE_R, -lg[3], 0.0, 0.0)
	# arms [shoulder forward, shoulder out, elbow]: up over the head, out to the sides, swung back for the push
	var ar := _mix4([2.55, 0.4, 0.35, 0.0], [0.2, 1.5, 0.3, 0.0], fall)
	ar = _mix4(ar, [-0.95, 0.15, 0.3, 0.0], crouch)
	_put(out, ARM_L, ar[0], 0.0, -ar[1])
	_put(out, ARM_R, ar[0] * 0.92, 0.0, ar[1])
	_put(out, ELBOW_L, ar[2], 0.0, 0.0)
	_put(out, ELBOW_R, ar[2], 0.0, 0.0)
	_put(out, TORSO, -0.12 * tuck + 0.05 * fall - 0.5 * crouch, 0.0, 0.0)
	_put(out, HEAD, 0.08 * tuck - 0.2 * fall + 0.25 * crouch, 0.0, 0.0)
	out[N * 3 + 1] = -0.26 * crouch + 0.04 * tuck


static func _mix4(a: Array, b: Array, k: float) -> Array:
	return [lerpf(a[0], b[0], k), lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]


## Asleep on the back (beds): the body lies along the person's +Z (head) from its origin on the mattress top,
## face up, breathing slowly. Place the person on the bed with -Z toward the foot end.
static func _lying(out: PackedFloat32Array, t: float) -> void:
	var br := sin(t * W * 2.0)          # one breath per 4 s
	_put(out, PELVIS, PI * 0.5, 0.0, 0.0)
	_put(out, TORSO, 0.015 * br, 0.0, 0.0)
	_put(out, HEAD, -0.22, 0.12, 0.0)
	_put(out, LEG_L, 0.06, 0.0, -0.03)
	_put(out, LEG_R, 0.1, 0.0, 0.05)
	_put(out, KNEE_L, -0.12, 0.0, 0.0)
	_put(out, KNEE_R, -0.2, 0.0, 0.0)
	_put(out, ARM_L, 0.1, 0.0, -0.12)
	_put(out, ARM_R, 0.35, 0.0, 0.1)
	_put(out, ELBOW_L, 0.35, 0.0, 0.0)
	_put(out, ELBOW_R, 0.9, 0.0, 0.0)
	out[N * 3] = 0.0
	out[N * 3 + 1] = -REST[PELVIS].y + 0.11 + 0.004 * br
	out[N * 3 + 2] = 0.0


## An emote at time t (seconds since it started), as a full Euler pose. The wave, and stand-ins for the Hip Hop
## Dancing, Macarena Dance, Bboy Hip Hop Move and Yawn clips while clips.res loads (docs/overnight/anim.md).
## Dances keep 120 beats a minute.
static func emote_pose(name: String, t: float, out: PackedFloat32Array) -> void:
	out.fill(0.0)
	var b := t * 2.0                      # beats
	var sb := sin(PI * b)                 # one side per beat
	var bounce := 0.5 - 0.5 * cos(TAU * b)
	match name:
		"wave":                           # hand-made: the right arm up above the shoulder, the forearm swinging
			var up := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(2.15, 2.6, t))     # side to side 2.5 times
			var amp := smoothstep(0.3, 0.6, t) * (1.0 - smoothstep(1.95, 2.3, t))
			var sw := sin(TAU * 1.45 * (t - 0.4)) * amp
			_put(out, ARM_R, -0.3 * up, 0.0, 2.2 * up + 0.06 + 0.06 * sw)
			_put(out, ELBOW_R, 0.0, 0.0, up * (0.92 + 0.55 * sw))
			_put(out, ARM_L, 0.05, 0.0, -0.08 - 0.06 * up)
			_put(out, TORSO, 0.0, -0.06 * up, 0.075 * up + 0.012 * sw)
			_put(out, HEAD, 0.05 * up, -0.1 * up, -0.07 * up)
		"yawn":
			var u := clampf(t / 3.2, 0.0, 1.0)
			var k := pow(sin(PI * u), 1.5)
			_put(out, ARM_R, 2.5 * k, 0.0, 0.35 * k + 0.06)
			_put(out, ARM_L, 2.5 * k, 0.0, -0.35 * k - 0.06)
			_put(out, ELBOW_R, 0.7 * k, 0.0, 0.0)
			_put(out, ELBOW_L, 0.7 * k, 0.0, 0.0)
			_put(out, HEAD, 0.38 * k, 0.0, 0.0)
			_put(out, TORSO, 0.12 * k, 0.0, 0.0)
		"dance1":                         # hip-hop bounce: knees on the beat, arms pumping
			_put(out, LEG_L, 0.28 * bounce, 0.0, -0.05)
			_put(out, LEG_R, 0.28 * bounce, 0.0, 0.05)
			_put(out, KNEE_L, -0.55 * bounce, 0.0, 0.0)
			_put(out, KNEE_R, -0.55 * bounce, 0.0, 0.0)
			_put(out, PELVIS, 0.0, 0.18 * sb, 0.0)
			_put(out, TORSO, -0.14 - 0.1 * bounce, -0.12 * sb, 0.0)
			_put(out, ARM_R, 0.7 + 0.55 * sb, 0.0, 0.25)
			_put(out, ARM_L, 0.7 - 0.55 * sb, 0.0, -0.25)
			_put(out, ELBOW_R, 1.5, 0.0, 0.0)
			_put(out, ELBOW_L, 1.5, 0.0, 0.0)
			_put(out, HEAD, -0.18 * bounce, 0.0, 0.0)
			out[N * 3 + 1] = -0.06 * bounce
		"dance2":                         # side steps, arms up swaying overhead
			_put(out, PELVIS, 0.0, 0.0, -0.07 * sb)
			_put(out, LEG_L, 0.1 * bounce, 0.0, -0.12 - 0.08 * sb)
			_put(out, LEG_R, 0.1 * bounce, 0.0, 0.12 - 0.08 * sb)
			_put(out, KNEE_L, -0.25 * bounce, 0.0, 0.0)
			_put(out, KNEE_R, -0.25 * bounce, 0.0, 0.0)
			_put(out, TORSO, 0.0, 0.0, 0.12 * sb)
			_put(out, ARM_R, 0.2, 0.0, 2.55 + 0.3 * sb)
			_put(out, ARM_L, 0.2, 0.0, -2.55 + 0.3 * sb)
			_put(out, ELBOW_R, 0.0, 0.0, 0.35)
			_put(out, ELBOW_L, 0.0, 0.0, -0.35)
			_put(out, HEAD, 0.0, 0.0, 0.12 * sb)
			out[N * 3] = 0.1 * sb
			out[N * 3 + 1] = -0.03 * bounce
		"dance3":                         # robot: snapping arms, twisting torso, alternating knees
			var snap := tanh(5.0 * sb)
			var snap2 := tanh(5.0 * sin(PI * b * 0.5))
			_put(out, LEG_L, 0.32 * maxf(0.0, snap), 0.0, -0.04)
			_put(out, LEG_R, 0.32 * maxf(0.0, -snap), 0.0, 0.04)
			_put(out, KNEE_L, -0.6 * maxf(0.0, snap), 0.0, 0.0)
			_put(out, KNEE_R, -0.6 * maxf(0.0, -snap), 0.0, 0.0)
			_put(out, TORSO, -0.05, 0.38 * snap2, 0.0)
			_put(out, HEAD, 0.0, -0.45 * snap2, 0.0)
			_put(out, ARM_R, 0.25 + 0.35 * snap, 0.0, 0.6 + 0.3 * snap)
			_put(out, ARM_L, 0.25 - 0.35 * snap, 0.0, -0.6 + 0.3 * snap)
			_put(out, ELBOW_R, 1.57, 0.0, 0.0)
			_put(out, ELBOW_L, 1.57 * (0.5 + 0.5 * snap), 0.0, 0.0)
			out[N * 3 + 1] = -0.04 * absf(snap)
