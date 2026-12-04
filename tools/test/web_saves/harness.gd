extends Node
## Browser check of the save paths (tools/test/web_saves/run.sh): reads every saved key through the game's own code
## (common.gd load_text / load_json, look.gd, school model.gd, settings.gd), writes them back the way the game does,
## and prints one line "WEB_SAVES {json}" for run.mjs to check. Runs in a tiny project of its own (run.sh copies
## only these scripts in), so it needs no world bake and no Git LFS art.

const C := preload("res://scripts/ui/common.gd")
const Look := preload("res://scripts/people/look.gd")
const Model := preload("res://scripts/school/model.gd")
const Settings := preload("res://scripts/features/settings.gd")


func _ready() -> void:
	var out := {"web": OS.has_feature("web")}
	var look := Look.load_saved()
	out.look = look
	var m := Model.new()
	out.school_loaded = m.from_json(C.load_text(Model.KEY))
	out.school = m.st
	var s = Settings.new()
	s._load()
	out.settings = s.values.duplicate(true)
	out.run = C.load_json("csu.run")
	out.home = C.load_text("csu.home") != ""     # home.gd load_visited()
	# Write back the way the game saves (editor Done, school _save, settings change).
	Look.save(look)
	if out.school_loaded:
		C.save_text(Model.KEY, m.to_json())
	s._save()
	s.free()
	print("WEB_SAVES " + JSON.stringify(out, "", false, true))
