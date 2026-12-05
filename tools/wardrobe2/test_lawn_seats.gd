extends SceneTree
## Exercise the baked floor pose with the same joint counts as the two crowd tiers.
const Anim := preload("res://scripts/people/anim.gd")
const Body := preload("res://scripts/people/body_mesh.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Look := preload("res://scripts/people/look.gd")
const Library := preload("res://scripts/wardrobe2/library.gd")
const Gestures := preload("res://scripts/wardrobe2_heads/body_language.gd")

func _init() -> void:
	var row := Anim.BAKED.find("sit_floor")
	var failures := int(row != 12) # floor-contact row in people_crowd.gdshader
	var social := {"anim": "sit_floor", "target": "lawn0", "activity": "meet friends"}
	for t in 18:
		if Gestures.pose({"look_seed": 0, "traits": {"extraversion": 99}}, social, float(t)) != "sit_floor":
			failures += 1
	var pose := Clips.new_pose()
	Clips.baked_pose(row, 14, 32, pose)
	var matrices := Rig.skin_matrices(pose)
	var left: Vector3 = matrices[Rig.L_FOOT] * Rig.POS[Rig.L_FOOT]
	var right: Vector3 = matrices[Rig.R_FOOT] * Rig.POS[Rig.R_FOOT]
	if right.x - left.x < .25:
		printerr("Seated feet overlap: ", left, " ", right)
		failures += 1
	var max_heel := -INF
	var min_heel := INF
	var outfits := 0
	var shoes := Look.ids("shoes")
	var bottoms := Look.ids("bottom")
	for shoe in shoes:
		var key := "shoes-" + String(shoe)
		Library.fetch(key)
		for mesh in Library.meshes[key]:
			for side in [-1, 1]:
				var area := 0.0
				for t in range(0, mesh.idx.size(), 3):
					var a: Vector3 = mesh.pos[mesh.idx[t]]
					var b: Vector3 = mesh.pos[mesh.idx[t + 1]]
					var c: Vector3 = mesh.pos[mesh.idx[t + 2]]
					if a.x * side <= 0 or maxf(absf(a.y-.009), maxf(absf(b.y-.009), absf(c.y-.009))) > .0001:
						continue
					if mesh.nrm[mesh.idx[t]].y < -.95:
						area += .5 * (b-a).cross(c-a).length()
				if area < .018:
					printerr("Open outsole: ", key, " left/right ", side, " area ", area)
					failures += 1
	for build in Look.ids("body"):
		for idx in bottoms.size():
			var look := Look.defaults()
			look.body = build
			look.bottom = bottoms[idx]
			look.shoes = shoes[idx % shoes.size()]
			if idx % 2:
				look.top = "longpuffer"
			for lod in 2:
				var raw := Body.raw(look, lod)
				var count := 4 if lod == 0 else Body.CROWD_FAR_WEIGHTS
				var heel := INF
				var seat := INF
				for i in raw.pos.size():
					var v: Vector3 = raw.pos[i]
					if v.y > 1.07:
						continue
					var y := 0.0
					var total := 0.0
					for j in count:
						var w: float = raw.bw[i * 4 + j]
						y += w * (matrices[raw.bi[i * 4 + j]] * v).y
						total += w
					y /= total
					if v.y < .15 and raw.slot[i] in [Body.SLOT_SHOES, Body.SLOT_SOLE, Body.SLOT_DARK]:
						heel = minf(heel, y)
					if v.y > .76 and absf(v.x) < .19:
						seat = minf(seat, y)
				min_heel = minf(min_heel, heel)
				max_heel = maxf(max_heel, heel)
				if heel < -.012 or heel > .035 or maxf(.002, seat) > .04:
					printerr("Floor contact ", build, " ", look.bottom, " ", look.shoes, " LOD ", lod, " heel ", heel, " seat ", seat)
					failures += 1
				outfits += 1
	print("%d clothed floor seats, sole range %.1f to %.1f mm, %d failures" %
		[outfits, min_heel * 1000, max_heel * 1000, failures])
	quit(int(failures > 0))
