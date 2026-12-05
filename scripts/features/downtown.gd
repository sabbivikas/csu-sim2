extends Node
## downtown: the downtown and lakefront extension (branch `downtown`). Everything it does lives in scripts/downtown/;
## this file only hooks it into the game as a feature module (scripts/main.gd loads every scripts/features/*.gd).

var part: Node


func setup(main: Node) -> void:
	var scr = load("res://scripts/downtown/downtown.gd")
	if scr == null or not FileAccess.file_exists("res://world/manifest_parts/downtown.json"):
		return                       # the downtown bake has not run: the game is the campus map alone
	part = scr.new()
	part.name = "Downtown"
	add_child(part)
	part.setup(main)
	# downtown-life: attach the venue and street activities to the existing downtown feature.
	var life := preload("res://scripts/life/life.gd").new()
	life.name = "Life"
	part.add_child(life)
	life.setup(main)
