extends SceneTree
## Build the original procedural skating loop and merge it into the existing clip library.
## No downloaded animation is used. Every pre-existing clip is verified key-for-key after saving.
##   godot --headless --path . --script res://tools/anim/skate.gd
const Anim := preload("res://scripts/people/anim.gd")
const Rig := preload("res://scripts/people/rig.gd")
const Bake := preload("res://tools/anim/bake.gd")
const PATH := "res://assets/anim/clips.res"


func _init() -> void:
	var before := ResourceLoader.load(PATH, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	if before == null:
		push_error("Existing clip library not found")
		quit(1)
		return
	var lib := AnimationLibrary.new()
	for name in before.get_animation_list():
		lib.add_animation(name, before.get_animation(name))
	var a := Animation.new()
	a.length = 2.0
	a.step = 1.0 / 30.0
	a.loop_mode = Animation.LOOP_LINEAR
	var hp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hp, "Visual/Skeleton:" + Rig.BONES[Rig.HIPS])
	var tracks := []
	for b in Rig.N:
		var tr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, "Visual/Skeleton:" + Rig.BONES[b])
		tracks.append(tr)
	var e := PackedFloat32Array()
	e.resize(Anim.N * 3 + 3)
	for f in 61:
		var t := float(f) / 30.0
		Anim.pose("skate", TAU * float(f) / 60.0, 0.0, 1.4, e)
		var pose := Rig.new_pose()
		Rig.from_legacy_euler(e, pose)
		Rig.lift_soles(pose, 0.008)
		a.position_track_insert_key(hp, t, Rig.off(pose))
		for b in Rig.N:
			a.rotation_track_insert_key(tracks[b], t, Rig.q(pose, b))
	a.set_meta("kind", "loco")
	a.set_meta("speed", TAU / Anim.stride_rate(1.4))
	a.set_meta("cycles", 1)
	a.set_meta("src", "Original procedural skating, authored in tools/anim/skate.gd")
	a.compress()
	if lib.has_animation("skate"):
		lib.remove_animation("skate")
	lib.add_animation("skate", a)
	var err := ResourceSaver.save(lib, PATH, ResourceSaver.FLAG_COMPRESS)
	var after := ResourceLoader.load(PATH, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var bad := []
	for name in before.get_animation_list():
		if not Bake._same(before.get_animation(name), after.get_animation(name)):
			bad.append(name)
	print("SKATE CLIP: 60-frame alternating push/glide loop; %d existing clips unchanged; save=%d" % [before.get_animation_list().size() - bad.size(), err])
	quit(0 if err == OK and bad.is_empty() else 1)
