extends SceneTree
const RT := preload("res://tools/anim/retarget.gd")
func _init() -> void:
	for f in ["walk", "jog", "run-forward", "walking-texting", "standing-idle", "seated-at-table", "seated-breathing", "seated-talking", "phone-call", "standing-texting", "looking-around", "leaning", "get-up", "arguing"]:
		var s := RT.load_fbx("res://assets/anim_src/%s.fbx" % f)
		var k := RT.hip_scale(s)
		var L := s.anim.length
		var n := int(round(L * 30.0))
		var first: Array = RT.frame(s, 0.0, k)
		var last: Array = RT.frame(s, L, k)
		var miny := [9.0, 9.0]
		var hy := []
		for i in n + 1:
			var fr := RT.frame(s, i / 30.0, k)
			var ft := RT.feet(RT.our_globals(fr[0], fr[1]))
			for sd in 2:
				miny[sd] = minf(miny[sd], ft[sd].y)
			if i % maxi(1, n / 6) == 0:
				hy.append("%.2f:(%.2f,%.2f,%.2f) fz %.2f/%.2f fy %.2f/%.2f" % [i / 30.0, fr[1].x, fr[1].y, fr[1].z, ft[0].z, ft[1].z, ft[0].y, ft[1].y])
		var dq := 0.0
		for b in 11:
			dq = maxf(dq, (first[0][b] as Quaternion).angle_to(last[0][b]))
		print("%s len=%.3f k=%.3f drift=%s loopErr=%.3f rad footMin=%.3f/%.3f" % [f, L, k, str(last[1] - first[1]), dq, miny[0], miny[1]])
		for h in hy: print("   ", h)
		s.free_all()
	quit()
