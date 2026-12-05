extends RefCounted
## wardrobe2: a close actor updates facial weights on a budget; crowds animate eyes in the shader.
const Detail := preload("res://scripts/wardrobe2_heads/head.gd")
var elapsed := 0.0
var sampling := 0.0
var seed_offset := 0.0


func step(view: MeshInstance3D, dt: float, activity: String, gesture: String, holding: bool) -> void:
	elapsed += dt
	sampling += dt
	if sampling < 1.0 / 30.0 or not view.mesh or view.get_blend_shape_count() == 0:
		return
	sampling = 0.0
	var t := elapsed + seed_offset
	var blink := maxf(0.0, 1.0 - absf(fposmod(t, 4.21 + fmod(seed_offset, 1.9)) - .12) / .09)
	var look := sin(floorf(t / 2.1) * 2.39) * .7
	var smile := 0.60 if activity in ["talk", "sit_talk", "laugh"] or gesture == "wave" else 0.0
	var focused := .65 if activity in ["sit_read", "sit_type", "sit_write", "read"] else 0.0
	var tired := .72 if gesture == "yawn" or activity == "sleep" else 0.0
	var laugh := .60 + .21 * sin(t * 11.0) if activity == "laugh" else 0.0
	var values := [blink, maxf(-look, 0.0), maxf(look, 0.0), smile, focused, tired, laugh, float(holding)]
	for i in Detail.BLENDS.size():
		view.set_blend_shape_value(i, values[i])
