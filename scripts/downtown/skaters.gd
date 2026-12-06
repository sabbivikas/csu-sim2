extends RefCounted
## Skaters on Public Square's seasonal rink (stage 5). They are walkers of downtown's own pool (street_crowd.gd, a
## scripts/crowds/outdoor.gd): no new people, no new draw calls. While the rink is open (seasons.gd rink_open) and
## the camera is within NEAR metres, some walkers are taken from the pool and moved round the oval here; when it
## shuts, the camera leaves or the pool is put away, they are handed back.
##
## How a walker is taken (the pool's own mechanism, nothing in outdoor.gd is changed): outdoor.gd's _walk() leaves
## every walker whose "rank" is above the share that is out alone (it only parks it once, while "on" is set). A
## skater is a walker with rank OUT (above any share) and on = false, so the walking code skips it; its place,
## heading, animation and speed are written to the shared crowd (set_xform, set_anim, set_speed).
## Handing back restores the rank: _walk() then puts the walker on a footway out of sight by its own
## _relocate(). Walkers are taken from the end of the pool (the last to be out on the streets), so the streets
## lose nobody unless they are nearly full.
##
## The motion: each skater keeps a lane, an oval the shape of the rink scaled by `s` (2.5 to 8 m inside the boards
## on the short axis, 3.75 to 12 m on the long one), and goes round it counter-clockwise (seen from above) at its
## own speed (2.5 to 5 m/s; every fourth one is slow and keeps near the boards), slower where its lane bends
## tightly. Everyone is compared in the oval's own terms: the angle says who is ahead, the lane who is beside.
## Behind a slower skater in its lane it slows to follow 1.1 m back, and moves a lane inwards (or outwards) to pass
## when that lane is free, going back towards its own lane later. For a player on the ice it does the same, 1.3 m
## to the side (as far as 1.5 m from the boards if it must), or stops 1.3 m short when there is no way round; no
## step ever ends within 0.8 m of the player. All of it is plain arithmetic on packed arrays: no physics queries,
## nothing allocated per frame. (Joining and leaving, four times a second at most, read the camera's frustum.)
##
## Labels. Verified: the oval's size and place (se_square_rink.gd), the opening hours (seasons.gd), that up to 150
## skaters fit. Approximate: how many skate (no count was published: wanted() is a rule). No reference: the
## direction (counter-clockwise is the usual rule at public rinks), lanes, speeds. The original skating
## clip alternates a sideways push with a glide; the existing forward lean and roll still follow the turn.

const Seasons := preload("res://scripts/downtown/seasons.gd")

# The oval: the same numbers as tools/downtown/landmarks/se_square_rink.gd (tools/downtown/street_test.gd checks).
const YAW := 0.578
const C := Vector2(-1521.76, 340.45)
const A := 15.09                     # half the long axis
const B := 10.06                     # half the short axis
const ICE_Y := 0.105                 # the ice is a floor this far above the ground

const S_MIN := (B - 8.0) / B         # lanes: the oval scaled by s
const S_MAX := (B - 2.5) / B
const S_OUT := (B - 1.5) / B         # as near the boards as a skater goes to get round the player
const S_IN := 0.15                   # ... and as near the middle
const STEP := 1.4 / B                # one lane to the side when passing (1.4 m on the short axis)
const PASS_PLAYER := 1.3             # metres to the side of the player when going by
const LANE_RATE := 1.2 / B           # how fast a skater moves across lanes, in s per second
const LATERAL := 4.5                 # m/s2: the most a skater turns with (limits speed on a tight lane)
const NEAR := 250.0                  # metres from the rink's centre: the camera is near
const SEEN := 155.0                  # further than this from the camera nobody is drawn (crowd_mm view_distance 150)
const MAX := 40                      # the most this code moves (--dt-skaters=N is cut to it)
const WEEKDAY := 6                   # skaters on a weekday evening (approximate)
const BUSY := 14                     # ... on a Saturday or Sunday and from 21 to 31 December (approximate)
const OUT := 2.0                     # a walker's rank while it skates: above any share outdoor.gd puts out

const UX := cos(YAW)                 # U: the long axis (the grid's east), V: the short axis (the grid's south)
const UZ := -sin(YAW)
const VX := sin(YAW)
const VZ := cos(YAW)

var pool: Node                       # street_crowd.gd, or null in the test (the motion alone)
var crowd: Node3D
var forced := -1                     # --dt-skaters=N
var n := 0                           # skaters on the ice: slots 0 .. n - 1 of the arrays below
var want := 0

var _w: Array = []                   # the walker (outdoor.gd's dictionary) in each slot
var _id := PackedInt32Array()        # its person in the shared crowd
var _rank := PackedFloat64Array()    # its own rank, given back when it leaves
var _th := PackedFloat64Array()      # angle round the oval (0 = east tip, PI/2 = south; they go towards smaller angles)
var _s := PackedFloat64Array()       # lane now
var _tgt := PackedFloat64Array()     # lane it is moving to
var _home := PackedFloat64Array()    # its own lane
var _v := PackedFloat64Array()       # its own speed, m/s
var _cv := PackedFloat64Array()      # speed now
var _hold := PackedFloat64Array()    # seconds before it thinks of going back to its own lane
var _x := PackedFloat64Array()
var _z := PackedFloat64Array()
var _hd := PackedFloat64Array()      # heading, as outdoor.gd's (atan2(x, z) of the way it goes)
var _roll := PackedFloat64Array()    # lean into the turn, radians
var _anim := PackedFloat64Array()    # the speed last given to the crowd's animation
var _plan_t := 0.0
var _want_t := 0.0
var _join_t := 0.0
var _open_n := 0
var _near := false
var _far := false                    # too far to be drawn: stepped every fourth frame
var _fresh := true                   # the player cannot have been watching the rink: fill it at once
var _golden := 0.0
var _frame := 0
var _acc := 0.0
var _planes: Array[Plane] = []
var _cam_pos := Vector3.ZERO


func _init(p: Node = null, seed_value := 5151) -> void:
	pool = p
	crowd = p.crowd if p != null else null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_w.resize(MAX)
	for a in [_rank, _th, _s, _tgt, _home, _v, _cv, _hold, _x, _z, _hd, _roll, _anim]:
		a.resize(MAX)
	_id.resize(MAX)
	for i in MAX:
		# Each slot's character: every fourth is slow and keeps near the boards; the others spread over the lanes,
		# more of them in the outer half.
		var inset := 2.5 + rng.randf() * 0.5
		var v := 2.5 + rng.randf() * 0.4
		if i % 4 != 3:
			var r := rng.randf()
			inset = 3.6 + 4.4 * r * r
			v = 3.0 + rng.randf() * 2.0
		_home[i] = (B - inset) / B
		_v[i] = v


## How many skate at Unix time `unix`, before the frame-rate cap: 0 while the rink is away or shut; while it is
## open WEEKDAY on a weekday, BUSY on a Saturday or Sunday and from 21 to 31 December; half of that at the opening
## minute, all of it half an hour on, and thinning over the last 45 minutes. A rule (approximate).
static func wanted(unix: float) -> int:
	if not Seasons.on("square_rink", unix):
		return 0
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix + Clock.utc_offset_h(unix) * 3600.0))
	var h := Seasons.rink_hours(d.year, d.month, d.day, d.weekday)
	var now: float = d.hour + d.minute / 60.0
	if now < h.x or now >= h.y:
		return 0
	var peak := BUSY if d.weekday == 0 or d.weekday == 6 or (d.month == 12 and d.day >= 21) else WEEKDAY
	var f := clampf(0.5 + (now - h.x), 0.5, 1.0) * clampf(0.4 + (h.y - now) * 0.8, 0.4, 1.0)
	return clampi(roundi(peak * f), 2, BUSY)


## The point of lane s at angle th.
static func point(th: float, s: float) -> Vector2:
	var cs := cos(th) * A * s
	var sn := sin(th) * B * s
	return Vector2(C.x + UX * cs + VX * sn, C.y + UZ * cs + VZ * sn)


## Every frame the pool runs (street_crowd.gd tick_dt, outdoors and awake). `cap` is the pool's frame-rate cap.
func tick(dt: float, cam: Camera3D, player: Vector3, cap: float) -> void:
	_plan_t -= dt
	if _plan_t <= 0.0:
		_join_t -= 0.25 - _plan_t
		_want_t -= 0.25 - _plan_t
		_plan_t = 0.25
		_plan(cam, player, cap)
	if n == 0:
		return
	_frame += 1
	_acc += minf(dt, 0.1)
	if _far and _frame % 4 != 0:
		return
	step(_acc, player)
	_acc = 0.0


## Four times a second: is the camera near, how many should skate, who joins and who leaves.
func _plan(cam: Camera3D, player: Vector3, cap: float) -> void:
	_cam_pos = cam.global_position
	var dx := _cam_pos.x - C.x
	var dz := _cam_pos.z - C.y
	var d2 := dx * dx + dz * dz
	var reach := NEAR + 20.0 if _near else NEAR
	_near = d2 < reach * reach
	if not _near:
		put_away()
		return
	_far = d2 > (SEEN + 20.0) * (SEEN + 20.0)
	if _want_t <= 0.0:
		_want_t = 5.0
		var by_hour := forced if forced >= 0 else wanted(Clock.unix())
		if by_hour != _open_n:
			_open_n = by_hour
			print("downtown skaters: %d on the rink by the hour (%s; frame-rate cap %.2f)" % [_open_n, "forced" if forced >= 0 else Clock.local_string(), cap])
	want = mini(mini(_open_n if forced >= 0 else roundi(_open_n * cap), MAX), pool.walkers.size())
	pool.state["skaters"] = n
	if n == want:
		_fresh = false
		return
	_planes = cam.get_frustum()
	if n < want:
		# Joining: all at once when nobody can have been watching (the camera has just come near, the pool has just
		# woken or come back outdoors, the game has just started); otherwise one every two seconds, out of sight.
		if _fresh:
			for tries in want * 3:
				if n < want:
					_join(player, true)
		elif _join_t <= 0.0 and _join(player, false):
			_join_t = 2.0
	else:
		for i in range(n - 1, -1, -1):
			if n > want and not _seen(_x[i], _z[i]):
				_release(i)
	_fresh = false
	pool.state["skaters"] = n


## Is a person standing at x, z drawn on screen (never mind what stands in front)?
func _seen(x: float, z: float) -> bool:
	var dx := x - _cam_pos.x
	var dz := z - _cam_pos.z
	if dx * dx + dz * dz > SEEN * SEEN:
		return false
	var p := Vector3(x, 1.0, z)
	for pl in _planes:
		if pl.distance_to(p) > 1.2:      # outside this side of the view by more than a body's width
			return false
	return true


## One more walker onto the ice, at an angle of its lane with room round it. False when there is no room out of
## sight (or no walker to take) just now.
func _join(player: Vector3, anywhere: bool) -> bool:
	var i := n
	for tries in 8:
		_golden = fmod(_golden + 0.6180339887, 1.0)
		var th := _golden * TAU
		var q := point(th, _home[i])
		if not anywhere and _seen(q.x, q.y):
			continue
		var free := Vector2(player.x, player.z).distance_squared_to(q) > 9.0
		for j in n:
			if free and (_x[j] - q.x) * (_x[j] - q.x) + (_z[j] - q.y) * (_z[j] - q.y) < 4.0:
				free = false
		if not free:
			continue
		var w := _take()
		if w.is_empty():
			return false
		_w[i] = w
		_id[i] = w.id
		_rank[i] = w.rank
		w.rank = OUT
		w.on = false
		_th[i] = th
		_s[i] = _home[i]
		_tgt[i] = _home[i]
		_cv[i] = _v[i] * 0.8
		_hold[i] = 0.0
		_x[i] = q.x
		_z[i] = q.y
		_hd[i] = atan2(UX * A * sin(th) - VX * B * cos(th), UZ * A * sin(th) - VZ * B * cos(th))
		_roll[i] = 0.0
		_anim[i] = -1.0
		n += 1
		return true
	return false


## A walker of the pool that is not out on the streets (or is, but out of sight), from the end of the pool.
func _take() -> Dictionary:
	if pool == null:                     # the test: the motion alone
		return {"id": 0, "rank": 0.0, "on": false, "placed": true}
	var ws: Array = pool.walkers
	for k in range(ws.size() - 1, -1, -1):
		var w: Dictionary = ws[k]
		if w.rank >= OUT or (w.on and _seen(w.x, w.z)):
			continue
		return w
	return {}


## Slot i's skater is a walker again: parked now, and put on a footway out of sight by the pool's own _walk() if
## its rank is out at this hour.
func _release(i: int) -> void:
	var w: Dictionary = _w[i]
	w.rank = _rank[i]
	w.on = false
	w.placed = true                      # so that _walk() relocates it out of sight, not "anywhere"
	if crowd != null:
		crowd.set_xform(w.id, pool._far_xf())
		crowd.set_anim(w.id, "walk")
		crowd.set_speed(w.id, 0.0)
	n -= 1
	_w[i] = _w[n]
	_w[n] = null
	_id[i] = _id[n]
	_rank[i] = _rank[n]
	for a in [_th, _s, _tgt, _home, _v, _cv, _hold, _x, _z, _hd, _roll, _anim]:   # the slot's character goes to the free end
		var t: float = a[i]
		a[i] = a[n]
		a[n] = t


## Everyone off the ice at once (the camera is away, or the pool is asleep or hidden: nobody is looking).
func put_away() -> void:
	while n > 0:
		_release(n - 1)
	_fresh = true
	_join_t = 0.0
	if pool != null:
		pool.state["skaters"] = 0


## Move every skater by dt seconds. `pp` is the player (a skater slows, passes or stops for a player on the ice).
func step(dt: float, pp: Vector3) -> void:
	# The player, in the oval's own terms (angle and lane), when on the ice.
	var px := pp.x
	var pz := pp.z
	var p_th := 0.0
	var p_s := 9.0
	if pp.y < 2.5:
		var du := ((px - C.x) * UX + (pz - C.y) * UZ) / A
		var dv := ((px - C.x) * VX + (pz - C.y) * VZ) / B
		p_s = sqrt(du * du + dv * dv)
		p_th = atan2(dv, du)
	var p_on := p_s < 1.05
	var ease_h := minf(1.0, dt * 8.0)
	var ease_r := minf(1.0, dt * 4.0)
	for i in n:
		var th := _th[i]
		var s := _s[i]
		var cv := _cv[i]
		var own := _v[i]
		var sn := sin(th)
		var cs := cos(th)
		var g := A * A * sn * sn + B * B * cs * cs
		var sq := sqrt(g)
		var along := s * sq                              # metres along its lane to a radian
		var side := A * B / sq                           # metres sideways to one unit of lane
		var bend := s * g * sq / (A * B)                 # the lane's radius here
		var allow := minf(own, sqrt(LATERAL * bend))
		var look := 1.6 + cv * 0.7
		var ahead := (look + 1.0) / along
		var behind := -2.0 / along
		var inner := false
		var outer := false
		var passing := false
		# The others, by angle (how far ahead along the lane) and lane (how far to the side; one that is changing
		# lanes takes up every lane from where it is to where it is going). Lanes less than 0.9 m apart are one lane.
		for j in n:
			if j == i:
				continue
			var d := th - _th[j]
			if d > PI:
				d -= TAU
			elif d < -PI:
				d += TAU
			if d < behind or d > ahead:
				continue
			var sj := _s[j]
			var tj := _tgt[j]
			var lo := ((sj if sj < tj else tj) - s) * B      # in metres on the short axis (half as much again at the tips)
			var hi := ((tj if sj < tj else sj) - s) * B
			if lo < 0.9 and hi > -0.9 and d > 0.0:
				var f := d * along
				if f < look:
					var a := maxf(0.0, _cv[j] + (f - 1.1) * 1.5)
					if a < allow:
						allow = a
					if own > _cv[j] + 0.3:
						passing = true
			elif cv < 0.5 and _cv[j] < 0.5 and d * along < -0.8:
				continue                                     # both stopped, and it is behind: not in the way of moving over
			if lo < -0.4 and hi > -2.4:
				inner = true
			if hi > 0.4 and lo < 2.4:
				outer = true
		# The player on the ice: slow down behind, and steer round on the nearer side that is free.
		var pd2 := 1e9
		var p_block := false
		var p_f := 0.0
		var p_l := 0.0
		var p_in := false
		var p_out := false
		if p_on:
			var d := th - p_th
			if d > PI:
				d -= TAU
			p_f = d * along
			if p_f > -2.0 and p_f < look + 3.0:
				p_l = (p_s - s) * side
				pd2 = (px - _x[i]) * (px - _x[i]) + (pz - _z[i]) * (pz - _z[i])
				if p_l > -1.0 and p_l < 1.0 and p_f > 0.0:
					var a := maxf(0.0, (p_f - 1.3) * 1.2)
					if a < allow:
						allow = a
					p_block = true
				if p_l < -0.3 and p_l > -2.5:
					p_in = true
				elif p_l > 0.3 and p_l < 2.5:
					p_out = true
		# Lanes: round the player; one to the side to pass a skater (inwards first); and back towards its own a lane
		# at a time when that side is free.
		var tgt := _tgt[i]
		if absf(tgt - s) < 0.02:
			if p_block:
				var d_out := (p_l + PASS_PLAYER) / side      # to go by outside the player
				var d_in := (p_l - PASS_PLAYER) / side       # ... or inside
				# (the side that means crossing behind the player only with room to do it)
				var out_ok := s + d_out <= S_OUT and not outer and (p_l <= 0.0 or p_f > 1.0)
				var in_ok := s + d_in >= S_IN and not inner and (p_l >= 0.0 or p_f > 1.0)
				if out_ok and (d_out < -d_in or not in_ok):
					tgt = s + d_out
					_hold[i] = 4.0
				elif in_ok:
					tgt = s + d_in
					_hold[i] = 4.0
			elif passing:
				inner = inner or p_in
				outer = outer or p_out
				if s - STEP >= S_MIN and not inner:
					tgt = s - STEP
					_hold[i] = 4.0
				elif s + STEP <= S_MAX and not outer:
					tgt = s + STEP
					_hold[i] = 4.0
			elif _hold[i] > 0.0:
				_hold[i] -= dt
			elif absf(_home[i] - s) > 0.001 and not ((inner or p_in) if _home[i] < s else (outer or p_out)):
				tgt = move_toward(s, _home[i], STEP)
			_tgt[i] = tgt
		cv = minf(allow, cv + 1.5 * dt) if allow > cv else maxf(allow, cv - 6.5 * dt)
		s += clampf(tgt - s, -LANE_RATE * dt, LANE_RATE * dt)
		th = fposmod(th - cv * dt / (s * sq), TAU)
		var cs2 := cos(th) * A * s
		var sn2 := sin(th) * B * s
		var x2 := C.x + UX * cs2 + VX * sn2
		var z2 := C.y + UZ * cs2 + VZ * sn2
		# Never into the player: no step that ends within 0.8 m of the player and closer than before.
		if pd2 < 25.0:
			var e2 := (px - x2) * (px - x2) + (pz - z2) * (pz - z2)
			if e2 < 0.64 and e2 < pd2:
				_cv[i] = 0.0
				_tgt[i] = _s[i]              # and think again about which side to go round
				_write(i, 0.0)
				continue
		var mx := x2 - _x[i]
		var mz := z2 - _z[i]
		if mx * mx + mz * mz > 1e-7:
			_hd[i] += wrapf(atan2(mx, mz) - _hd[i], -PI, PI) * ease_h
		_roll[i] += (minf(0.22, cv * cv / (bend * 9.8) * 0.6) - _roll[i]) * ease_r
		_th[i] = th
		_s[i] = s
		_x[i] = x2
		_z[i] = z2
		_cv[i] = cv
		_write(i, cv)


## Slot i's place, heading and stride to the shared crowd, as outdoor.gd's _walk() writes a walker's. The stride
## is the walking animation at a third of the real speed (a long glide to each step), standing when stopped.
func _write(i: int, cv: float) -> void:
	if crowd == null:
		return
	var b := Basis(Vector3.UP, _hd[i] + PI) * Basis.from_euler(Vector3(-0.035 * cv, 0.0, _roll[i]))
	crowd.set_xform(_id[i], Transform3D(b, Vector3(_x[i], ICE_Y, _z[i])))
	crowd.set_anim(_id[i], "skate")
	var a := 0.0 if cv < 0.25 else snappedf(cv, 0.1)
	if a != _anim[i]:
		_anim[i] = a
		crowd.set_speed(_id[i], a)
