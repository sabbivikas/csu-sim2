extends "res://scripts/people/rig.gd"
## Streamed recipes name the joint where a piece is worn. BodyMesh.Builder
## accepts anatomical regions and computes the canonical four weights at each
## model-space vertex. A mitten can therefore bend continuously at its cuff.
const Weights := preload("res://scripts/people/body_weights.gd")
const REGIONS := {
	"mixamorig_Head": Weights.HEAD,
	"mixamorig_Spine2": Weights.TORSO,
	"mixamorig_LeftForeArm": Weights.ELBOW_L,
	"mixamorig_RightForeArm": Weights.ELBOW_R,
	"mixamorig_LeftHand": Weights.ELBOW_L,
	"mixamorig_RightHand": Weights.ELBOW_R,
	"mixamorig_LeftUpLeg": Weights.LEG_L,
	"mixamorig_RightUpLeg": Weights.LEG_R,
	"mixamorig_LeftLeg": Weights.KNEE_L,
	"mixamorig_RightLeg": Weights.KNEE_R,
}
