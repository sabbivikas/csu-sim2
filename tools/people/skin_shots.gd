extends SceneTree
## Skin check pictures (rig rebuild, 4 Dec 2026): every build (classic, narrow, slim, broad) at every height (short,
## medium, tall), standing, walking and sitting, from the front and the side, drawn three ways: near people
## (person.gd, Skeleton3D skinning), the crowd's near bodies (crowd_mm.gd lod 0, four weights in the shader) and its
## far bodies (lod 1, two weights). Needs a window:
##   gtimeout 600 godot --path . --resolution 1920x560 --script res://tools/people/skin_shots.gd -- --out=shots/rig_2026-12-04/after/skin_check
## -> <out>/<set>_<near|crowd_near|crowd_far>_<stand|walk1..3|sit>_<front|side>.png. Sets: "builds" (twelve people:
## every build at every height, in the outfits below) and "tops_over_<trousers|shorts|skirt>" (every top over that
## bottom, classic build). Builds left to
## right as seen from the front (broad, slim, narrow, classic on screen), short / medium / tall within each.

const Person := preload("res://scripts/people/person.gd")
const Look := preload("res://scripts/people/look.gd")
const Clips := preload("res://scripts/people/clips.gd")
const CrowdMM := preload("res://scripts/people/crowd_mm.gd")

const BUILDS := ["m", "f", "slim", "broad"]
const HEIGHTS := ["short", "medium", "tall"]
## An outfit per build with the legs easy to see against the top (a jacket over trousers is what the owner saw).
const OUTFIT := {
	"m": {"top": "jacket", "bottom": "trousers", "topColor": 0x9c2b2b, "pants": 0x3b5a80, "shoes": "sneakers"},
	"f": {"top": "tee", "bottom": "skirt", "topColor": 0xd7a739, "pants": 0x1c1d21, "shoes": "hightops", "hair": "long"},
	"slim": {"top": "longcoat", "bottom": "shorts", "topColor": 0x70757d, "pants": 0x7a6a52, "shoes": "sneakers"},
	"broad": {"top": "puffer", "bottom": "trousers", "topColor": 0x27406b, "pants": 0xb9a582, "shoes": "boots"},
}
const GAP := 0.75

var cam: Camera3D
var world: Node3D
var out_dir := "res://shots/rig_2026-12-04/after/skin_check"


func _init() -> void:
	_run.call_deferred()


func _looks() -> Array:
	var out := []
	for b in BUILDS:
		for h in HEIGHTS:
			var l := Look.defaults()
			for k in OUTFIT[b]:
				l[k] = OUTFIT[b][k]
			l.body = b
			l.height = h
			out.append(Look.clean(l))
	return out


func _run() -> void:
	Clips.sync_load = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6) if a.substr(6).begins_with("/") else "res://" + a.substr(6).trim_prefix("res://")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	world = Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.86, 0.88, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.7, 0.68, 0.62)
	ground.material_override = gm
	world.add_child(ground)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	world.add_child(cam)
	cam.current = true
	await process_frame
	Clips.request()
	for i in 10:
		await process_frame
	var sets := {"builds": _looks()}
	for bottom in Look.OPTIONS.bottom:              # every top over each bottom, classic build, medium height
		var row := []
		for top in Look.OPTIONS.top:
			var l := Look.defaults()
			l.top = top[0]
			l.bottom = bottom[0]
			l.topColor = 0x27406b if top[0] in Look.COATS else 0xd7a739
			l.pants = 0x7a6a52
			row.append(Look.clean(l))
		sets["tops_over_" + bottom[0]] = row
	for set_name in sets:
		var looks: Array = sets[set_name]
		var x0 := -GAP * (looks.size() - 1) * 0.5
		for kind in ["near", "crowd_near", "crowd_far"]:
			for pose in ["stand", "walk", "sit"]:
				for view in ["front", "side"]:
					var yaw := 0.0 if view == "front" else -PI * 0.5      # side: turned to show the right side
					var nodes := []
					var crowd: Node3D = null
					if kind != "near":
						crowd = CrowdMM.new()
						crowd.lod_distance = 1000.0 if kind == "crowd_near" else 0.0
						world.add_child(crowd)
					for i in looks.size():
						var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(x0 + GAP * i, 0, 0))
						var anim: String = {"stand": "idle", "walk": "walk", "sit": "sit"}[pose]
						var sp := 1.4 if pose == "walk" else 0.0
						if crowd:
							crowd.add(looks[i], xf, anim, sp)
						else:
							var p := Person.new()
							p.always_near = true
							p.foot_lock = false
							world.add_child(p)
							p.set_look(looks[i])
							p.global_transform = xf
							p.play(anim, 0.01)
							p.set_speed(sp)
							nodes.append(p)
					cam.look_at_from_position(Vector3(0, 0.95, -12), Vector3(0, 0.95, 0))
					# Walking: three moments a sixth of a second apart (contact, passing, full stride on the other
					# side; the crowd's people are each at their own phase as well). Standing and sitting: once.
					var shots := 3 if pose == "walk" else 1
					for k in shots:
						for f in (75 if k == 0 else 10):
							await process_frame
						await RenderingServer.frame_post_draw
						var img := root.get_texture().get_image()
						var tagname: String = pose if shots == 1 else "%s%d" % [pose, k + 1]
						var path := "%s/%s_%s_%s_%s.png" % [out_dir, set_name, kind, tagname, view]
						img.save_png(ProjectSettings.globalize_path(path))
						print("WROTE ", path)
					for p in nodes:
						p.queue_free()
					if crowd:
						crowd.queue_free()
					await process_frame
					await process_frame
	Person.release()
	quit()
