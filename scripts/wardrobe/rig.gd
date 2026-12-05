extends RefCounted
## Mixamo hierarchy in the game's metre-scale, arms-down bind pose. The first
## eleven indices are the animated subset shared with the crowd texture and
## existing bike/IK code. Unanimated joints inherit their parent's motion.
const Anim := preload("res://scripts/people/anim.gd")
const DRIVEN := [
	"Hips",
	"Spine",
	"Head",
	"RightArm",
	"RightForeArm",
	"LeftArm",
	"LeftForeArm",
	"RightUpLeg",
	"RightLeg",
	"LeftUpLeg",
	"LeftLeg"
]
const PREFIX := "mixamorig_"


static func make() -> Skeleton3D:
	var skeleton := Skeleton3D.new()
	var rests := {}
	var parents := {}
	for i in DRIVEN.size():
		rests[DRIVEN[i]] = Anim.REST[i]
	parents.merge(
		{
			"Hips": "",
			"Spine": "Hips",
			"Spine1": "Spine",
			"Spine2": "Spine1",
			"Neck": "Spine2",
			"Head": "Neck",
			"HeadTop_End": "Head"
		}
	)
	rests.merge(
		{
			"Spine1": Vector3(0, 1.15, 0),
			"Spine2": Vector3(0, 1.37, 0),
			"Neck": Vector3(0, 1.48, 0),
			"HeadTop_End": Vector3(0, 1.77, 0)
		}
	)
	for side in ["Right", "Left"]:
		var sign_x := 1.0 if side == "Right" else -1.0
		for joint in [
			["Shoulder", "Spine2"],
			["Arm", side + "Shoulder"],
			["ForeArm", side + "Arm"],
			["Hand", side + "ForeArm"],
			["UpLeg", "Hips"],
			["Leg", side + "UpLeg"],
			["Foot", side + "Leg"],
			["ToeBase", side + "Foot"],
			["Toe_End", side + "ToeBase"]
		]:
			parents[side + joint[0]] = joint[1]
		rests[side + "Shoulder"] = Vector3(sign_x * 0.085, 1.432, 0)
		rests[side + "Hand"] = Vector3(sign_x * 0.209, 0.922, -0.004)
		rests[side + "Foot"] = Vector3(sign_x * 0.094, 0.115, 0)
		rests[side + "ToeBase"] = Vector3(sign_x * 0.094, 0.05, -0.095)
		rests[side + "Toe_End"] = Vector3(sign_x * 0.094, 0.04, -0.15)
		for digit in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			var offset := float(["Thumb", "Index", "Middle", "Ring", "Pinky"].find(digit))
			var previous: String = side + "Hand"
			for segment in range(1, 5):
				var joint: String = side + "Hand" + digit + str(segment)
				parents[joint] = previous
				rests[joint] = Vector3(
					sign_x * (0.198 + offset * 0.004), 0.90 - segment * 0.017, -0.023 + offset * 0.011
				)
				previous = joint
	for joint in rests:
		skeleton.add_bone(PREFIX + joint)
	for joint in rests:
		var index := skeleton.find_bone(PREFIX + joint)
		var parent: String = parents[joint]
		var local: Vector3 = rests[joint]
		if not parent.is_empty():
			skeleton.set_bone_parent(index, skeleton.find_bone(PREFIX + parent))
			local -= rests[parent]
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, local))
		skeleton.set_bone_pose_position(index, local)
	return skeleton
