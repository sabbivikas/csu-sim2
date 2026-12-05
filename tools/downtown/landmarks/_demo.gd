extends RefCounted
## A worked example of a landmark module (not baked: names starting with "_" are skipped). A stepped tower with a
## cone top, a glass canopy, a paved apron and a sign, 120 m west of the campus spawn.
##   godot --headless --path . --script res://tools/downtown/landmarks/try.gd -- _demo
const LM := preload("res://tools/downtown/landmarks/lm.gd")


func build(lm: LM) -> void:
	lm.label = 0                                            # no reference: this is only a demo
	var base := lm.rect(-120.0, 60.0, 30.0, 24.0, 0.2)     # centre x, z, width, depth, turned 0.2 rad
	lm.wall(base, 0.0, 16.0, "limestone", 0xcfc4a8, {"storefront": true, "parapet": false})
	lm.wall(lm.inset(base, 4.0), 16.0, 48.0, "limestone", 0xcfc4a8, {"floor_h": 3.6, "bay": 2.2, "glass": 0.35})
	lm.wall(lm.circle(-120.0, 60.0, 5.0, 12), 48.0, 60.0, "limestone", 0xd6ccb4, {"roof": -1})
	lm.prop.add_cone(Vector3(-120, 60, 60), Vector3(-120, 72, 60), 5.4, 0x4d6a5c, 12)
	lm.prop.add_cyl(Vector3(-120, 72, 60), Vector3(-120, 80, 60), 0.15, 0.05, 0x8a8a86)
	lm.glass.add_quad(Vector3(-128, 4.2, 74), Vector3(-112, 4.2, 74), Vector3(-112, 4.6, 78), Vector3(-128, 4.6, 78), 0x9fb7c4)
	lm.flat.add_quad(Vector3(-140, 0.03, 74), Vector3(-100, 0.03, 74), Vector3(-100, 0.03, 84), Vector3(-140, 0.03, 84), 0xb9b3a6, 0.0, 0.0, Vector3.UP)
	lm.sign("DEMO TOWER", Vector3(-120, 5.5, 73.0), 0.0, 0.9)
