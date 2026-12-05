extends Node3D
## The player's bike, after the old game's (three.js src/character.js "Bike"): two wheels (0.33 m, 1.04 m apart),
## a diamond frame, bars and a saddle at 0.95 m, painted dark green and black. Generic city bike, no brand, built
## in code (no imported file). Three draw calls: the frame and the two wheels (they turn as it rolls).
## Faces -Z; origin on the ground between the wheels. Parked, it leans 0.22 rad on its stand.
## Label: approximate (the old game's shape; not modelled on any photographed bike).

const FRAME := Color("#1d2a26")
const TYRE := Color("#18181a")
const R := 0.33

var _front: MeshInstance3D
var _back: MeshInstance3D
var _lean := 0.22
var _roll := 0.0
var _steer := 0.0
var _last_heading := 0.0
var _was_riding := false


func _init() -> void:
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# old tubes, z negated (old bikes faced +Z)
	for t in [[0, 0.36, 0.52, 0, 0.82, 0.2], [0, 0.82, 0.2, 0, 0.8, -0.36], [0, 0.36, 0.52, 0, 0.34, 0.0],
			[0, 0.34, 0.0, 0, 0.82, 0.2], [0, 0.34, 0.0, 0, 0.8, -0.36], [0, 0.36, -0.52, 0, 0.98, -0.34],
			[-0.24, 0.98, -0.34, 0.24, 0.98, -0.34], [0, 0.82, 0.2, 0, 0.93, 0.24],
			[0.06, 0.36, 0.52, 0.06, 0.36, 0.0], [-0.06, 0.36, 0.52, -0.06, 0.36, 0.0]]:
		_tube(st, Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), 0.022)
	_box(st, Vector3(0, 0.95, 0.25), Vector3(0.13, 0.04, 0.26))         # saddle
	st.generate_normals()
	frame.mesh = st.commit()
	frame.material_override = _mat(FRAME)
	add_child(frame)
	var wheel := _wheel_mesh()
	var wm := _mat(TYRE)
	_front = MeshInstance3D.new()
	_back = MeshInstance3D.new()
	for w in [_front, _back]:
		w.mesh = wheel
		w.material_override = wm
		add_child(w)
	_front.position = Vector3(0, 0.36, -0.52)
	_back.position = Vector3(0, 0.36, 0.52)
	for c in get_children():
		c.visibility_range_end = 180.0


## Put the bike at `p` facing `h` (radians about +Y, 0 = -Z); `dist` metres rolled this frame turns the wheels.
func place(p: Vector3, h: float, riding: bool, dist: float) -> void:
	_lean = lerpf(_lean, 0.0 if riding else 0.22, 0.2)
	global_transform = Transform3D(Basis.from_euler(Vector3(0, h, _lean)), p)
	if riding and _was_riding and dist > 0.0001:
		# Steer the front wheel into the path. Heading change per metre
		# is curvature, and the axles are 1.04 m apart.
		var turn := wrapf(h - _last_heading, -PI, PI)
		var target := clampf(atan(1.04 * turn / dist), -0.55, 0.55)
		_steer = lerpf(_steer, target, 1.0 - exp(-dist / 0.18))
	elif not riding:
		_steer = 0.0
	_last_heading = h
	_was_riding = riding
	if dist > 0.0:
		_roll = fmod(_roll - dist / R, TAU)
	_front.basis = Basis(Vector3.UP, _steer) * Basis(Vector3.RIGHT, _roll)
	_back.rotation.x = _roll


static func _mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/solid.gdshader")      # lit like the world (shaders/look.gdshaderinc)
	var lin := c.srgb_to_linear()
	m.set_shader_parameter("albedo", Vector4(lin.r, lin.g, lin.b, 1.0))
	return m


## A five-sided tube from a to b.
static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := ax.cross(u)
	var n := 5
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var o0 := (u * cos(a0) + v * sin(a0)) * r
		var o1 := (u * cos(a1) + v * sin(a1)) * r
		_quad(st, a + o0, a + o1, b + o1, b + o0)


static func _box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var p := []
	for i in 8:
		p.append(c + Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		_quad(st, p[f[0]], p[f[1]], p[f[2]], p[f[3]])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for q in [a, b, c, a, c, d, a, c, b, a, d, c]:     # both windings: thin parts, no need to get them right
		st.add_vertex(q)


## A tyre (torus, 18 x 6) with three spokes through the hub, so the turning shows. Axis along X.
static func _wheel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	var side := 6
	var tr := 0.028
	for i in seg:
		for j in side:
			var p := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * k[0] / seg
				var b: float = TAU * k[1] / side
				var ring := Vector3(0, cos(a), sin(a))
				var q := ring * (R + tr * cos(b)) + Vector3(tr * sin(b), 0, 0)
				p.append(q)
			_quad(st, p[0], p[1], p[2], p[3])
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(0, cos(a), sin(a)) * (R - 0.01)
		_tube(st, -d, d, 0.008)
	st.generate_normals()
	return st.commit()
