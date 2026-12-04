extends "res://scripts/people/crowd_mm.gd"
## The crowds part's crowd: scripts/people/crowd_mm.gd with one fix in _process. crowd_mm.gd writes the baked row
## as `row * 64 + frame`, but shaders/people_crowd.gdshader reads that number as the bone texture's row, and the
## texture is `row * 32 + frame` (FRAMES = 32): every crowd person showed the pose of another animation (walkers the
## run, sitters a standing pose) or none (rows past 8 fall off the texture). Integration request in
## docs/parts/crowds.md: change that one line in crowd_mm.gd; this file can then be deleted (use crowd_mm.gd).


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position if cam else Vector3.ZERO
	var vd2 := view_distance * view_distance
	var ld2 := lod_distance * lod_distance
	draw_calls = 0
	drawn = 0
	_tick += 1
	var skip_far := _tick % 2 == 1 and not _changed
	_changed = false
	for key in _shapes:
		var s: Dictionary = _shapes[key]
		var members: Array = s.members
		var n := members.size()
		var bn: PackedFloat32Array = s.buf_n
		var bf: PackedFloat32Array = s.buf_f
		s.buf_n = PackedFloat32Array()      # drop the dictionary's reference, so writing does not copy the array
		s.buf_f = PackedFloat32Array()
		if bn.size() != n * STRIDE:
			bn.resize(n * STRIDE)
			bf.resize(n * STRIDE)
		var nn := 0
		var nf := 0
		for id in members:
			var p: Dictionary = _people[id]
			var spd: float = p.speed
			p.phase = fmod(p.phase + spd * dt * Anim.stride_rate(spd), TAU)
			p.t = fmod(p.t + dt, Anim.LOOP)
			var xf: Transform3D = p.xf
			var d2 := xf.origin.distance_squared_to(cp)
			if d2 > vd2:
				continue
			var near := d2 < ld2
			if not near and skip_far:
				continue         # far people are redrawn from last frame's upload: they update at half rate
			var row: int = p.row
			var cyc: float = p.phase / TAU if p.stride else p.t / Anim.LOOP
			var frame := int(cyc * FRAMES) % FRAMES
			var buf := bn if near else bf
			var o := (nn if near else nf) * STRIDE
			var b := xf.basis.scaled_local(p.scale) if p.scale != Vector3.ONE else xf.basis
			buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = xf.origin.x
			buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = xf.origin.y
			buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = xf.origin.z
			buf[o + 12] = float(row * FRAMES + frame)      # the texture row (fix: crowd_mm.gd writes row * 64)
			buf[o + 13] = p.pal_g
			buf[o + 14] = p.pal_b
			buf[o + 15] = float(p.prop + 8 * int(p.eye))
			if near:
				nn += 1
			else:
				nf += 1
		s.buf_n = bn
		s.buf_f = bf
		_upload(s.near, bn, n, nn)
		if not skip_far:
			_upload(s.far, bf, n, nf)
			s.far_count = nf
		elif s.far.visible:
			draw_calls += 1
		drawn += nn + int(s.get("far_count", 0))


