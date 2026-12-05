extends SceneTree
## Enumerate interacting layer choices. Body and height are affine transforms
## of the whole dressed mesh, so check their transforms separately. A passing
## sample is a regression check for the covered region named in probe().
const Look := preload("res://scripts/people/look.gd")
const Meshes := preload("res://scripts/people/body_mesh.gd")
const Person := preload("res://scripts/people/person.gd")
const Clips := preload("res://scripts/people/clips.gd")
const Weights := preload("res://scripts/people/body_weights.gd")
const Pieces := preload("res://scripts/wardrobe/pieces.gd")
const Protocol := preload("res://scripts/net/protocol.gd")
const Rig := preload("res://scripts/wardrobe/rig.gd")
var failures := 0
var scanned := 0
var clothing_cases := 0
var head_cases := 0
var probes := 0
var bindings := 0
var poses: Array = []
var last_probe_mesh: Dictionary
var last_probe_pose: Array
var posed_probe_vertices := PackedVector3Array()


func check(value: bool, label: String) -> void:
	if not value:
		if failures < 12:
			printerr("FAIL ", label)
		failures += 1


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var person := Person.new()
	person.indoor = true
	person.foot_lock = false
	person.foot_ik = false
	root.add_child(person)
	person.set_process(false)
	Clips.sync_load = true
	Clips.request()
	check(Clips.ready(), "motion library loaded")
	for action in ["idle", "walk", "run", "sit", "stairs"]:
		person.play("walk" if action == "stairs" else action, 0)
		person.speed = 1.5 if action in ["walk", "stairs"] else (4.8 if action == "run" else 0.0)
		# Advance the real movement controller through the transitions before sampling.
		var frames := 67
		if action in ["sit", "stairs"]:
			var transition := "stand_to_sit" if action == "sit" else "sit_to_stand"
			frames += ceili(float(Clips.info(transition).get("length", 0.0)) * 30)
		for frame in frames:
			person.position.z -= person.speed / 30.0
			if action == "stairs":
				person.position.y += person.speed * 0.55 / 30.0
			person._process(1.0 / 30.0)
		check(person._sit_c.is_empty(), "settled " + action)
		if action == "stairs":
			check(Clips.has("stairs_up") and person._stair > 0.6, "ascending stairs motion active")
		var skin := Clips.skin_matrices(person._out)
		for b in Rig.N:
			var rig_pose := person.skeleton.get_bone_global_pose(b) * person.shared_skin().get_bind_pose(b)
			check(rig_pose.is_equal_approx(skin[b]), "Mixamo bind motion " + str(b) + " " + action)
			check(person.skeleton.get_bone_name(b) == Rig.BONES[b], "Mixamo name")
		poses.append(skin)
	check(person.skeleton.get_bone_count() == Rig.N and person.shared_skin().get_bind_count() == Rig.N, "full hierarchy")
	for body in Look.ids("body"):
		for height in Look.ids("height"):
			var l := Look.defaults()
			l.body = body
			l.height = height
			person.set_look(l)
			check(
				person._visual.scale.x > 0 and person._visual.scale.y > 0 and person._visual.scale.z > 0,
				"invertible shared body scale"
			)
	for group in ["recipes", "clothing", "headwear", "veil", "upper_accessories", "concealed_accessories", "pairwise", "layers", "profiles", "wire"]:
		var args := OS.get_cmdline_user_args()
		if args.is_empty() or ("--fit-group=" + group) in args:
			call(group)
	print(
		"FIT layer meshes=",
		clothing_cases + head_cases,
		" vertices=",
		bindings,
		" posed hem vertices=",
		scanned,
		" sightlines=",
		probes,
		" failures=",
		failures
	)
	person.free()
	Person.release()
	quit(int(failures > 0))


## Split the unchanged Cartesian products by upper garment across independent test processes.
func assigned(top: String) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fit-shard="):
			var pair := arg.trim_prefix("--fit-shard=").split("/")
			return Look.ids("top").find(top) % int(pair[1]) == int(pair[0])
	return true


func fit_builds() -> Array:
	var args := OS.get_cmdline_user_args()
	if "--fit-builds=all" in args:
		return Look.ids("body")
	if "--fit-builds=extended" in args:
		return ["slim","broad"]
	return ["m","f"]


func clothing() -> void:
	# Heights are positive final transforms shared by every layer. Body shapes
	# alter the actual vertex positions. The wardrobe2 runner exercises all four.
	for body in fit_builds():
		var l := Look.defaults()
		l.body = body
		for top in Look.ids("top"):
			if not assigned(top): # wardrobe2
				continue
			l.top = top
			for bottom in Look.ids("bottom"):
				l.bottom = bottom
				for outer in Look.ids("outerwear"):
					l.outerwear = outer
					for shoe in Look.ids("shoes"):
						l.shoes = shoe
						for cut in Look.ids("cut"):
							l.cut = cut
							var dressed := Look.outer_layer(l)
							for lod in 2:
								var mesh := Meshes.raw(dressed, lod)
								verify_geometry(mesh)
								if top in ["sari", "gown", "thobe"] or bottom == "chima":
									probe_hem(mesh, top in ["sari", "gown", "thobe"])
								clothing_cases += 1
	print("Complete top, bottom, outerwear, footwear and cut cross-product: ", clothing_cases)


func headwear() -> void:
	for hat in Look.ids("hat"):
		for hair in Look.ids("hair"):
			for texture in Look.ids("texture"):
				for ceremony in Look.ids("ceremony"):
					var l := Look.defaults()
					l.merge({"hat": hat, "hair": hair, "texture": texture, "ceremony": ceremony}, true)
					for lod in 2:
						var mesh := Meshes.raw(l, lod)
						verify_geometry(mesh)
						check_crown(mesh, l)
						head_cases += 1
	print("Complete headwear, haircut, texture and academic cap cross-product: ", head_cases)


func veil() -> void:
	# A visible garment must be the nearest triangle along the sightline,
	# including on wide jaws and the largest nose. Face mesh, veil and eyes
	# share the head joint so convert the probe to pose space before casting.
	for face in Look.ids("face"):
		for feature in Look.N_FEATURES:
			for beard in Look.ids("facialHair"):
				var l := Look.defaults()
				l.merge({"hat": "niqab", "face": face, "features": feature, "facialHair": beard}, true)
				for lod in 2:
					var mesh := Meshes.raw(l, lod)
					for skin in poses:
						for y in [1.583, 1.622, 1.65]:
							var hit := probe(
								mesh,
								skin,
								Vector3(0.039 if y > 1.64 else 0.0, y, -0.4),
								Vector3(0.039 if y > 1.64 else 0.0, y, 0.02)
							)
							check(
								hit != -1 and (hit != 6 if y > 1.64 else hit == 6),
								"niqab eye/mouth/nose " + face + " lod " + str(lod) + " y " + str(y)
							)


func wire() -> void:
	for key in Look.Styles.EXTRA:
		for option in Look.Styles.EXTRA[key]:
			var look := Look.defaults()
			look[key] = option[0]
			var sent := Protocol.wire_look(look)
			if key == "hat" and option[0] == "niqab":
				check(sent.hat == "facecover", "protected wire placeholder")
			else:
				check(Look.OPTIONS[key].any(func(entry): return entry[0] == sent[key]), "legacy compatible " + key)
			check(Look.clean(sent) == look, "v1 restore " + key)
			check(Protocol.wire_look(sent) == sent, "v1 re-encoding " + key)
	for label in Look.Styles.PRESETS:
		var look := Look.Styles.preset(label, Look.defaults())
		check(Look.clean(Protocol.wire_look(look)) == Look.clean(look), "profile round trip " + label)


func check_crown(mesh: Dictionary, look: Dictionary) -> void:
	var board_slot := Meshes.SLOT_HAT if look.hat == "gradcap" else Meshes.SLOT_DARK
	var board := -INF
	var hair := -INF
	var covering := -INF
	for i in mesh.pos.size():
		if mesh.region[i] != Weights.HEAD:
			continue
		var y: float = mesh.pos[i].y
		match mesh.slot[i]:
			Meshes.SLOT_HAIR:
				hair = maxf(hair, y)
			Meshes.SLOT_HAT:
				covering = maxf(covering, y)
		if mesh.slot[i] == board_slot:
			board = maxf(board, y)
	if look.hat in Look.Styles.COVERS:
		check(hair <= 1.692, "hair above brow escaped " + look.hat)
	if look.ceremony != "gradcap" and look.hat != "gradcap":
		return
	check(is_finite(board), "missing academic cap")
	var upper := maxf(hair, covering if look.hat != "gradcap" else -INF)
	if not is_finite(upper):
		return
	# Test the posed separation along the crown normal. Both points share
	# the head joint, so colours, body scale and other worn pieces cannot
	# change the sign of the separation.
	for skin in poses:
		var head: Transform3D = skin[Rig.HEAD]
		var delta: Vector3 = (head * Vector3(0, board - 0.014, 0)) - (head * Vector3(0, upper, 0))
		check(delta.dot(head.basis.y) >= -0.0001, "academic board intersection " + look.hat + "/" + look.hair)


func verify_geometry(mesh: Dictionary) -> void:
	var bi: PackedInt32Array = mesh.bi
	var bw: PackedFloat32Array = mesh.bw
	check(bi.size() == 4 * mesh.pos.size() and bi.size() == bw.size(), "four bindings per vertex")
	for i in mesh.pos.size():
		var offset: int = i * 4
		var total := 0.0
		for j in range(offset, offset + 4):
			var weight := bw[j]
			if bi[j] < 0 or bi[j] >= Rig.N or not is_finite(weight) or weight < 0.0 or weight > 1.000001:
				check(false, "invalid skin influence")
			total += weight
		if not is_equal_approx(total, 1.0) or not mesh.pos[i].is_finite() or not mesh.nrm[i].is_finite() or mesh.slot[i] < 0 or mesh.slot[i] >= Meshes.N_SLOTS:
			check(false, "invalid bound vertex")
	bindings += mesh.pos.size()


func probe_hem(mesh: Dictionary, closed_top: bool) -> void:
	for i in mesh.pos.size():
		var p: Vector3 = mesh.pos[i]
		var bone: int = mesh.region[i]
		if bone not in [Weights.LEG_L, Weights.LEG_R, Weights.KNEE_L, Weights.KNEE_R, Weights.SKIRT]:
			continue
		# Detect retained skin or an underlying trouser shell in the region
		# between knee and hem. A chima uses the pants colour for its own cloth.
		if p.y > 0.26 and p.y < 0.48:
			check(mesh.slot[i] != 0 and (mesh.slot[i] != 4 or not closed_top), "opaque hem intersection")
			for skin in poses:
				check(deform(mesh, i, skin).is_finite(), "posed hem")
				scanned += 1


func deform(mesh: Dictionary, i: int, skin: Array) -> Vector3:
	var p: Vector3 = mesh.pos[i]
	var posed := Vector3.ZERO
	for j in range(i * 4, i * 4 + 4):
		posed += (skin[mesh.bi[j]] * p) * mesh.bw[j]
	return posed


func probe(
	mesh: Dictionary, skin: Array, origin: Vector3, target: Vector3, reference := Rig.HEAD
) -> int:
	var start: Vector3 = skin[reference] * origin
	var end: Vector3 = skin[reference] * target
	return first_slot(mesh, skin, start, end, Weights.HEAD if reference == Rig.HEAD else -1)


func first_slot(mesh: Dictionary, skin: Array, start: Vector3, end: Vector3, region: int) -> int:
	# wardrobe2: neighbouring triangles and the two hip rays share the same posed vertices.
	if not is_same(mesh, last_probe_mesh) or not is_same(skin, last_probe_pose):
		posed_probe_vertices.resize(mesh.pos.size())
		for i in mesh.pos.size():
			posed_probe_vertices[i] = deform(mesh, i, skin)
		last_probe_mesh = mesh
		last_probe_pose = skin
	var distance := INF
	var slot := -1
	for t in range(0, mesh.idx.size(), 3):
		var i: int = mesh.idx[t]
		if region >= 0 and mesh.region[i] != region:
			continue
		var hit = Geometry3D.segment_intersects_triangle(
			start,
			end,
			posed_probe_vertices[i],
			posed_probe_vertices[mesh.idx[t + 1]],
			posed_probe_vertices[mesh.idx[t + 2]]
		)
		if hit != null and start.distance_squared_to(hit) < distance:
			distance = start.distance_squared_to(hit)
			slot = mesh.slot[i]
	probes += 1
	return slot


## Cast through the centre of the actual articulated ID surface. Its four
## corners follow different spine/shoulder weights under the new skeleton.
func badge_visible(mesh: Dictionary, pose: Array, label: String) -> void:
	var front := PackedVector3Array()
	for i in mesh.pos.size():
		if mesh.slot[i] != Meshes.SLOT_BADGE or mesh.nrm[i].z > -0.99:
			continue
		var p: Vector3 = mesh.pos[i]
		if absf(p.x) < 0.05 and p.y >= 1.24 and p.y <= 1.32:
			front.append(deform(mesh, i, pose))
	check(front.size() == 4, "four front corners of ID " + label)
	if front.size() != 4:
		return
	var center := (front[0] + front[1] + front[2] + front[3]) / 4.0
	var normal := (front[1] - front[0]).cross(front[2] - front[0]).normalized()
	if normal.dot(pose[Rig.SPINE2].basis.z) > 0.0:
		normal = -normal
	var hit := first_slot(mesh, pose, center + normal * 0.30, center - normal * 0.04, Weights.TORSO)
	check(hit == Meshes.SLOT_BADGE, "ID occluded " + label + " hit slot " + str(hit))


## A coat replaces the torso surface. Its inner top only changes geometry
## below the waist, so enumerate each effective top once for chest/arm fit.
func upper_accessories() -> void:
	var keys := ["bag", "lanyard", "scarf", "neckwear", "wrist", "gloves"]
	var choices := {}
	var total := 1
	for key in keys:
		choices[key] = Look.ids(key)
		total *= choices[key].size()
	var cases := 0
	for body in fit_builds():
		var l := Look.defaults()
		l.body = body
		for j in keys.size():
			l[keys[j] + "Color"] = Look.OPTIONS.hatColor[j]
		for top in Look.ids("top"):
			if not assigned(top): # wardrobe2
				continue
			l.top = top
			for cut in Look.ids("cut"):
				l.cut = cut
				for state in total:
					var code := state
					for key in keys:
						var options: Array = choices[key]
						l[key] = options[code % options.size()]
						code = code / options.size()
					for lod in 2:
						var mesh := Meshes.raw(l, lod)
						for j in keys.size():
							var k: String = keys[j]
							var worn: bool = l[k] not in ["none", "no"]
							check(mesh.slot.has(16 + j) == worn, "mounted " + k + " on " + top)
						if l.lanyard == "yes":
							check(mesh.slot.has(Meshes.SLOT_BADGE), "badge present at both mesh levels")
						# Bag, watch and gloves do not change the card or torso surface.
						# Vary every torso, cut, scarf and neck cloth for its sightline.
						if l.lanyard == "yes" and l.bag == "none" and l.wrist == "none" and l.gloves == "none":
							for pose in poses:
								badge_visible(mesh, pose, "%s/%s/%s/%s/%s" % [top, cut, l.scarf, l.neckwear, lod])
						cases += 1
	print("Complete upper garment, cut and six torso and hand accessory cross-product: ", cases)


## Each part has a unique dye here. Omitting its vertices makes concealment
## independent of every other slot, movement, body transform and skin tone.
func concealed_accessories() -> void:
	var cases := 0
	var keys := ["audio", "hearing", "earring", "nose", "forehead"]
	for hat in Look.ids("hat"):
		var l := Look.defaults()
		l.hat = hat
		for j in keys.size():
			l[keys[j] + "Color"] = Look.OPTIONS.hatColor[j]
		for bits in 48:
			var state := bits
			for key in keys:
				var options := Look.ids(key)
				l[key] = options[state % options.size()]
				state = state / options.size()
			for lod in 2:
				var mesh := Meshes.raw(l, lod)
				for j in keys.size():
					var key: String = keys[j]
					var veiled: bool = hat == "niqab" and key in ["nose", "forehead"]
					var has_cover: bool = hat in Look.Styles.COVERS
					var covered_ear: bool = (
						has_cover and (key in ["hearing", "earring"] or (key == "audio" and l.audio == "earbuds"))
					)
					var visible: bool = l[key] != "none" and not (veiled or covered_ear)
					check(mesh.slot.has(16 + j) == visible, "accessory exposure " + hat + "/" + key)
				cases += 1
	print("Complete covering and five face-accessory cross-product: ", cases)


func pairwise() -> void:
	var keys: Array = (
		["top", "bottom", "hair", "hat", "shoes", "bag", "glasses", "face", "facialHair", "scarf", "lanyard"]
		+ Look.Styles.FIELDS.keys()
	)
	var lists := {}
	for key in keys:
		lists[key] = Look.ids(key)
		check(lists[key].size() <= 37, "pairwise alphabet bound")
	check(keys.size() <= 37, "pairwise column bound")
	var pose_count := 0
	var max_per_vertex := Vector3(1.35, 2.3, 1.6)
	for a in 37:
		for b in 37:
			var look := Look.defaults()
			for j in keys.size():
				var options: Array = lists[keys[j]]
				look[keys[j]] = options[((a + j * b) % 37) % options.size()]
			for body in Look.ids("body"):
				look.body = body
				var dressed := Look.outer_layer(look)
				var mesh := Meshes.raw(dressed, (a + b) % 2)
				verify_geometry(mesh)
				var samples := PackedInt32Array()
				# Sample the extents of each bone and palette region. Includes small
				# parts such as earrings that a fixed-stride vertex sample can miss.
				var seen := {}
				for i in mesh.pos.size():
					var region: int = mesh.slot[i] * Rig.N + mesh.bi[4 * i]
					if not seen.has(region):
						seen[region] = true
						samples.append(i)
				for skin in poses:
					var max_extent := Vector3.ZERO
					for i in samples:
						max_extent = max_extent.max(deform(mesh, i, skin).abs())
					for height in Look.ids("height"):
						var scale := Vector3(
							{"slim": 0.84, "broad": 1.16, "f": 0.91}.get(body, 1.0),
							{"short": 0.92, "tall": 1.075}.get(height, 1.0),
							1.10 if body == "broad" else 0.99
						)
						var extent := max_extent * scale
						check(
							(
								extent.x <= max_per_vertex.x
								and extent.y <= max_per_vertex.y
								and extent.z <= max_per_vertex.z
							),
							"posed garment outside character bounds"
						)
						pose_count += 1
	print("Pairwise all-option coverage on four builds, three heights and five poses: ", pose_count)


func layers() -> void:
	for covering in Look.Styles.COVERS + ["kippah"]:
		var l := Look.defaults()
		l.hat = covering
		l.hatColor = 0x27406b
		for label in ["Graduation", "Rec Center", "Snow day"]:
			var dressed := Look.Styles.preset(label, l)
			check(dressed.hat == covering and dressed.hatColor == l.hatColor, "keep chosen head covering " + label)
			check(label != "Graduation" or dressed.ceremony == "gradcap", "academic cap stacks")
	for k in Look.Styles.DYES:
		var l := Look.defaults()
		var opts := Look.ids(k)
		l[k] = "keffiyeh" if k == "neckwear" else opts[-1] # wardrobe2: check the woven item explicitly
		for i in Look.OPTIONS.hatColor.size():
			l[k + "Color"] = Look.OPTIONS.hatColor[i]
			var mesh := Meshes.raw(l, 0)
			check(mesh.slot.has(16 + i), "independent dye " + k)
			if k == "neckwear":
				check(mesh.slot.has(29 + i), "dyed keffiyeh retains woven atlas")
			check(Look.clean(Protocol.wire_look(l)) == l, "dye wire roundtrip " + k)
	check_hip_layers(Look.defaults())


# wardrobe2: the eight scanned breadth profiles vary independently of the four builds.
func profiles() -> void:
	for body in Look.ids("body"):
		for feature in Meshes.HeadDetail.BUILD_BREADTH.size():
			var look := Look.defaults()
			look.body = body
			look.features = feature
			check_hip_layers(look)


func check_hip_layers(base: Dictionary) -> void:
	for top in ["thobe", "sari", "gown"]:
		for outerwear in Look.ids("outerwear"):
			var l := base.duplicate()
			l.merge({"top": top, "outerwear": outerwear}, true)
			var dressed := Look.outer_layer(l)
			var mesh := Meshes.raw(dressed, 0)
			for pose in poses:
				for side in [-1, 1]:
					var slot := probe(
						mesh,
						pose,
						Vector3(side * 0.051, 0.89, -0.55),
						Vector3(side * 0.051, 0.89, 0.14),
						Rig.HIPS
					)
					check(slot >= 0 and slot != Meshes.SLOT_PANTS, "covered hip %s/%s/%s/%d" % [top, outerwear, l.body, l.features])


## Build each recipe by itself so a hidden or empty piece cannot pass on
## the strength of the body mesh beneath it.
func recipes() -> void:
	Pieces.prepare()
	var total := 0
	for key: String in Pieces.pieces:
		if not key.contains("/"):
			continue
		var fields := key.split("/")
		var look := Look.defaults()
		for layer in Pieces.KEYS:
			look[layer] = "none"
		look[fields[0]] = fields[1]
		for lod in 2:
			var builder := Meshes.Builder.new()
			builder.lod = lod
			Pieces.draw(builder, look, Look.OPTIONS.hatColor)
			var mesh := builder.result()
			check(mesh.pos.size() > 0 and mesh.idx.size() >= 3, "empty recipe " + key)
			verify_geometry(mesh)
			check_recipe_joints(mesh, key)
			for pose in poses:
				for i in mesh.pos.size():
					check(deform(mesh, i, pose).is_finite(), "posed recipe " + key)
			total += 1
	check(total == 86, "all 43 kit pieces at both LODs")
	print("Streamed recipes built at both detail levels: ", total)

## Catch a rigidly reattached piece even when all its weights are valid and normalized.
func check_recipe_joints(mesh: Dictionary, key: String) -> void:
	var used := {}
	for i in mesh.bw.size():
		if mesh.bw[i] > 0.005:
			used[mesh.bi[i]] = true
	var required: Array
	match key.get_slice("/", 0):
		"top", "bag", "neckwear":
			required = [Rig.SPINE2]
		"bottom":
			required = [Rig.L_UPLEG, Rig.R_UPLEG, Rig.L_LEG, Rig.R_LEG]
		"gloves":
			required = [Rig.L_HAND, Rig.R_HAND, Rig.L_FOREARM, Rig.R_FOREARM]
		"wrist":
			required = [Rig.L_HAND, Rig.L_FOREARM]
		_:
			required = [Rig.HEAD]
	if key in ["hair/boxbraids", "hair/twists", "hat/niqab", "hat/hijabwrap", "hat/sporthijab"]:
		required.append_array([Rig.NECK, Rig.SPINE2])
	if key in ["top/sari", "top/gown", "top/thobe", "top/aodai"]:
		required.append_array([Rig.L_LEG, Rig.R_LEG])
	for joint in required:
		check(used.has(joint), key + " must deform with " + Rig.BONES[joint])
