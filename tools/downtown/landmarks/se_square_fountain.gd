extends RefCounted
## Seasonal (key "square_fountain", scripts/downtown/seasons.gd): the jets of Public Square's fountain. They run
## from May to the end of September (research/downtown-2026-12-05-seasons.md, item 1); the rest of the year the
## fountain is the dry dark oval that tools/downtown/landmarks/public_square.gd draws all year.
## Verified (photos named in research/downtown-2026-12-04-public_square.md): a crescent of low arching jets on the
##   north-west side, thrown towards the middle.
## Approximate: about 30 arcs in two rows (the real ring has more, finer jets); heights; the season's first and
##   last day.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Square := preload("res://tools/downtown/landmarks/public_square.gd")


func build(lm: LM) -> void:
	lm.label = 1
	var W: Array = Square.WATER
	var ring := PackedVector2Array()
	for i in range(0, W.size(), 2):
		ring.append(Vector2(W[i], W[i + 1]))
	var c: Vector2 = Square.WATER_C
	var outer := PackedVector2Array()
	for i in [12, 13, 14, 15, 16, 17, 0, 1, 2, 3]:
		outer.append(ring[i])
	# two rows, each a thin arch of water thrown towards the middle
	for row in 2:
		var t0: float = 0.1 + row * 0.16
		var acc := 0.0
		for i in outer.size() - 1:
			var seg := outer[i].distance_to(outer[i + 1])
			while acc < seg:
				var e := outer[i].lerp(outer[i + 1], acc / seg)
				var toc := c - e
				var reach := toc.length()
				toc /= reach
				var a := e + toc * (reach * t0)
				var span: float = 2.3 - row * 0.5
				var top: float = 1.7 - row * 0.4
				var prev := Vector3(a.x, 0.06, a.y)
				for s in 6:
					var f: float = (s + 1) / 6.0
					var q2 := a + toc * (span * f)
					var q := Vector3(q2.x, 0.06 + top * 4.0 * f * (1.0 - f), q2.y)
					lm.flat.add_cyl(prev, q, 0.04, 0.04, 0xe6f0f6, 3, 0.25, 1.0, false)
					prev = q
				acc += 2.7
			acc -= seg
