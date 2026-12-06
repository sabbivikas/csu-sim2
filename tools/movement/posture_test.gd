extends "res://tools/movement/side_views.gd"
## Player physics at 60 Hz, renderer at 120 Hz. Inspect the final Skeleton3D,
## after blending, planting and any player-specific pose overrides.
const Rig := preload("res://scripts/people/rig.gd")

func film() -> void:
	setup_world()
	var failures := 0
	var samples := 0
	var profiles := []
	for build in 8:
		for height in ["short", "medium", "tall"]:
			profiles.append([["slim", "f", "m", "broad"][build % 4], height, build])
	for profile in profiles:
		var driver := setup_player(profile, "walk")
		for speed in [1.4, 2.3, 3.5, 6.5]:
			player.drive = Vector3.FORWARD * speed
			var contacts := [0, 0]
			var hip_range := Vector2(INF, -INF)
			for frame in 300:
				await process_frame
				if frame < 140:
					continue
				var source := Rig.globals(person._qp)
				var drawn := []
				for bone in Rig.N:
					drawn.append(person.skeleton.get_bone_global_pose(bone))
				var hips: float = drawn[Rig.HIPS].origin.y
				hip_range = Vector2(minf(hip_range.x, hips), maxf(hip_range.y, hips))
				var torso: Vector3 = drawn[Rig.NECK].origin - drawn[Rig.HIPS].origin
				var authored: Vector3 = source[Rig.NECK].origin - source[Rig.HIPS].origin
				var ok := absf(person.speed - speed) < 0.02 and hips > 0.80 and torso.angle_to(authored) < deg_to_rad(4)
				for leg in [Rig.L_UPLEG, Rig.R_UPLEG]:
					var knee := bend(drawn, leg)
					ok = ok and knee < maxf(deg_to_rad(55), bend(source, leg) + deg_to_rad(30))
				var feet := Rig.feet(drawn)
				var clip_feet := Rig.feet(source)
				var sole := minf(feet[0].y, feet[1].y)
				ok = ok and sole > -0.008
				# Check midstance under the hip. At toe-off the rear heel is
				# already rising, and running includes a flight phase.
				for side in 2:
					if clip_feet[side].y < 0.025 and absf(clip_feet[side].z - source[Rig.HIPS].origin.z) < 0.2:
						ok = ok and feet[side].y < clip_feet[side].y + 0.03
					if feet[side].y < 0.025:
						contacts[side] += 1
				if not ok:
					if failures < 8:
						print("posture failure ", profile, " speed ", person.speed, " hips ", hips, " sole ", sole)
					failures += 1
				samples += 1
			if speed == Player.WALK and hip_range.y - hip_range.x > 0.06:
				print("excessive walking hip travel ", hip_range.y - hip_range.x)
				failures += 1
			if contacts.min() == 0:
				failures += 1
		driver.queue_free()
		player.queue_free()
		await process_frame
	print("RESULT posture: ", samples, " frames, ", failures, " failures")
	Person.release()
	quit(int(failures > 0))

func bend(pose: Array, leg: int) -> float:
	var thigh: Vector3 = pose[leg + 1].origin - pose[leg].origin
	var shin: Vector3 = pose[leg + 2].origin - pose[leg + 1].origin
	return thigh.angle_to(shin)
