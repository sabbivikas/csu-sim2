extends Node3D
## People are solid (owner's physics bugs, 3 Dec 2026). Two parts:
##  - Bodies: a pool of capsules (StaticBody3D, layer 32, which the player's mask holds) placed every physics frame on
##    the people nearest the player: the crowds' MultiMesh people (group "crowd_mm": walkers, diners, seated
##    students, riders at stops) and the single figures (group "npc": teachers, roommates, other players). The player
##    cannot walk into or through anyone.
##  - Avoidance: walkers steer round the player and each other with the navigation server's RVO avoidance, the same
##    agents NavigationAgent3D drives (NavigationServer3D agent_* on the world's navigation map; no navmesh needed).
##    steer(key, pos, want) returns the velocity to walk at: a walker the player blocks slows and waits, then
##    sidesteps as the avoidance finds room. Everyone else near the player (seated, standing, the player) is an
##    agent that does not move, which walkers go round.
## Used by scripts/crowds/outdoor.gd and indoor.gd (steer) and scripts/features/crowds.gd (tick).

const LAYER := 32
const RADIUS := 0.3
const HEIGHT := 1.7
const POOL := 40
const BODY_RANGE := 8.0          # capsules on people within this of the player (0.65 m between scans at a sprint)
const AVOID_RANGE := 16.0        # walkers within this steer with avoidance (more cost lunch its 60 fps on the web)

var main: Node
var _bodies: Array = []          # [StaticBody3D]
var _shapes: Array = []          # [CollisionShape3D]
var _map: RID
var _agents := {}                # key -> {rid, safe: Vector3, seen: int}
var _frame := 0
var _player_rid: RID
var positions: Array = []        # the people given capsules this frame (tests read it): [Vector3]


func setup(m: Node) -> void:
	main = m
	name = "people_bodies"
	for i in POOL:
		var b := StaticBody3D.new()
		b.name = "Person%d" % i
		b.collision_layer = LAYER
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = RADIUS
		cap.height = HEIGHT
		cs.shape = cap
		cs.position.y = HEIGHT * 0.5
		cs.disabled = true
		b.add_child(cs)
		b.position = Vector3(0, -1000, 0)
		add_child(b)
		_bodies.append(b)
		_shapes.append(cs)
		_pool_positions.append(Vector3.INF)
	_map = get_world_3d().navigation_map       # the world's own map (a map of our own aborted the engine at quit)
	_player_rid = _agent(1.0)
	NavigationServer3D.agent_set_radius(_player_rid, 0.4)


func _exit_tree() -> void:
	# Callbacks off before the agents go: a callback left on a freed agent aborted the engine at quit (exit 134,
	# "recursive_mutex lock failed", 3 Dec 2026).
	_release()


## Everything off the navigation server: callbacks, then agents off the map, then the map. Called on quit (before
## the tree is torn down) and on leaving the tree.
func _release() -> void:
	if not _map.is_valid():
		return
	var rids := []
	for k in _agents:
		rids.append(_agents[k].rid)
	if _player_rid.is_valid():
		rids.append(_player_rid)
	for r in rids:
		NavigationServer3D.agent_set_avoidance_callback(r, Callable())
		NavigationServer3D.agent_set_avoidance_enabled(r, false)
		NavigationServer3D.agent_set_map(r, RID())
	for r in rids:
		NavigationServer3D.free_rid(r)
	_agents.clear()
	_player_rid = RID()
	_map = RID()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_release()


func _agent(priority: float) -> RID:
	var r := NavigationServer3D.agent_create()
	NavigationServer3D.agent_set_map(r, _map)
	NavigationServer3D.agent_set_use_3d_avoidance(r, false)
	NavigationServer3D.agent_set_radius(r, RADIUS + 0.05)
	NavigationServer3D.agent_set_height(r, HEIGHT)
	NavigationServer3D.agent_set_neighbor_distance(r, 4.0)
	NavigationServer3D.agent_set_max_neighbors(r, 10)
	NavigationServer3D.agent_set_time_horizon_agents(r, 1.5)
	NavigationServer3D.agent_set_max_speed(r, 2.5)
	NavigationServer3D.agent_set_avoidance_priority(r, priority)
	NavigationServer3D.agent_set_avoidance_enabled(r, true)
	return r


## The velocity a walker should use this frame, given where it is and the velocity it wants (both 3D, y ignored).
## Walkers far from the player get want back unchanged.
func steer(key, pos: Vector3, want: Vector3) -> Vector3:
	if not _map.is_valid():          # released (quitting)
		return want
	var pp: Vector3 = main.player.global_position
	if absf(pos.x - pp.x) > AVOID_RANGE or absf(pos.z - pp.z) > AVOID_RANGE or absf(pos.y - pp.y) > 4.0:
		return want
	var a: Dictionary = _agents.get(key, {})
	if a.is_empty():
		var r := _agent(0.5)
		a = {"rid": r, "safe": want, "seen": _frame}
		_agents[key] = a
		NavigationServer3D.agent_set_avoidance_callback(r, _on_safe.bind(key))
	if a.get("still", false):
		a.still = false
		a.erase("last_still_at")
		NavigationServer3D.agent_set_avoidance_priority(a.rid, 0.5)
	NavigationServer3D.agent_set_position(a.rid, pos)
	NavigationServer3D.agent_set_velocity(a.rid, Vector3(want.x, 0.0, want.z))
	a.seen = _frame
	var s: Vector3 = a.safe
	return Vector3(s.x, want.y, s.z)


## The avoidance's safe velocity for a walker (a bound method, not a lambda: see _release()).
func _on_safe(v: Vector3, key) -> void:
	var a: Dictionary = _agents.get(key, {})
	if not a.is_empty():
		a.safe = v


## Every physics frame: capsules on the nearest people, still people and the player as agents that do not move.
## Who is nearest is found every RESCAN frames (a scan of everyone in range; nobody 8 m away reaches the player in
## 0.1 s); in between only the chosen capsules follow their people. The full scan every frame cost 0.45 ms natively
## and pulled lunch in the dining hall under 60 fps on the web (4 Dec 2026).
const RESCAN := 6
var _chosen: Array = []          # [crowd node or npc node, person id or -1]
var _scan_at := Vector3.INF
# wardrobe2: avoid resubmitting identical transforms and collision state for seated crowds.
var _pool_positions := PackedVector3Array()
var _used_last := 0
var _last_player_at := Vector3.INF
var _last_player_velocity := Vector3.INF


func tick() -> void:
	if not _map.is_valid():          # released on quit: frames still run before the tree goes
		return
	_frame += 1
	var pl: CharacterBody3D = main.player
	var pp := pl.global_position
	if pp != _last_player_at:
		NavigationServer3D.agent_set_position(_player_rid, pp)
		_last_player_at = pp
	var velocity := Vector3(pl.velocity.x, 0.0, pl.velocity.z)
	if velocity != _last_player_velocity:
		NavigationServer3D.agent_set_velocity(_player_rid, velocity)
		_last_player_velocity = velocity
	if _frame % RESCAN == 1 or pp.distance_squared_to(_scan_at) > 1.0:
		_scan_at = pp                # also at once after a jump (a seat, a lift, a tour placing the player)
		_scan(pp)
	positions.clear()
	var used := 0
	for ch in _chosen:
		var o := Vector3.INF
		if not is_instance_valid(ch[0]):
			continue
		if ch[1] >= 0:
			var p: Dictionary = ch[0]._people.get(ch[1], {})
			if p.is_empty():
				continue
			o = (p.xf as Transform3D).origin
		else:
			o = ch[0].global_position
		if _pool_positions[used].distance_squared_to(o) > 0.000001:   # a move costs Jolt a broadphase update
			_bodies[used].global_position = o
			_pool_positions[used] = o
		if used >= _used_last:
			_shapes[used].disabled = false
		positions.append(o)
		used += 1
	for i in range(used, _used_last):
		_shapes[i].disabled = true
		_bodies[i].position = Vector3(0, -1000, 0)
		_pool_positions[i] = Vector3.INF
	_used_last = used


func _scan(pp: Vector3) -> void:
	var near := []                # [d2, pos, key, moving, node, id]
	for c in get_tree().get_nodes_in_group("crowd_mm"):
		if not c.is_visible_in_tree():
			continue
		var cid := c.get_instance_id()
		for id in c._people:
			var p: Dictionary = c._people[id]
			var o: Vector3 = (p.xf as Transform3D).origin
			var dx := o.x - pp.x
			var dz := o.z - pp.z
			if absf(dx) > AVOID_RANGE or absf(dz) > AVOID_RANGE or absf(o.y - pp.y) > 3.0:
				continue
			near.append([dx * dx + dz * dz, o, Vector2i(cid, id), float(p.speed) > 0.05, c, id])
	for n in get_tree().get_nodes_in_group("npc"):
		if not (n is Node3D) or not n.is_visible_in_tree():
			continue
		var o: Vector3 = n.global_position
		var d2 := Vector2(o.x - pp.x, o.z - pp.z).length_squared()
		if d2 < AVOID_RANGE * AVOID_RANGE and absf(o.y - pp.y) < 3.0:
			near.append([d2, o, n.get_instance_id(), false, n, -1])
	near.sort_custom(func(x, y): return x[0] < y[0])
	_chosen.clear()
	for e in near:
		if e[0] > BODY_RANGE * BODY_RANGE or _chosen.size() >= POOL:
			break
		_chosen.append([e[4], e[5]])
	# Still people near the player are agents standing still, so walkers go round them too.
	for e in near:
		if e[3] or _agents.has(e[2]) and _agents[e[2]].seen >= _frame - 1:
			continue
		var a: Dictionary = _agents.get(e[2], {})
		if a.is_empty():
			a = {"rid": _agent(1.0), "safe": Vector3.ZERO, "seen": _frame, "still": true}
			_agents[e[2]] = a
		if a.get("last_still_at", Vector3.INF) != e[1]:
			NavigationServer3D.agent_set_position(a.rid, e[1])
			NavigationServer3D.agent_set_velocity(a.rid, Vector3.ZERO)
			a.last_still_at = e[1]
		a.still = true
		a.seen = _frame
	# Agents nobody updated for a while leave the map.
	if _frame % 30 == 1:             # a scan frame (RESCAN divides 30)
		for k in _agents.keys():
			if _agents[k].seen < _frame - 30:
				NavigationServer3D.free_rid(_agents[k].rid)
				_agents.erase(k)
