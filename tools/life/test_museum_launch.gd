extends SceneTree
## Run the game with a unique offline save so the admission test cannot spend the player's money.
func _initialize() -> void:
	var before := OS.get_user_data_dir()
	var slug := "csu-museum-qa-%d" % OS.get_process_id()
	ProjectSettings.set_setting("application/config/use_custom_user_dir",true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name",slug)
	var args := OS.get_cmdline_user_args()
	if before==OS.get_user_data_dir() or not OS.get_user_data_dir().ends_with(slug) or not "--econ-offline" in args:
		printerr("Museum QA requires an isolated user directory and --econ-offline.")
		quit(2)
		return
	print("Isolated museum QA save: ",OS.get_user_data_dir())
	scene_changed.connect(_attach_tour,CONNECT_ONE_SHOT)
	change_scene_to_file.call_deferred("res://scenes/main.tscn")

func _attach_tour() -> void:
	var tour := preload("res://tools/life/test_museum_visit.gd").new()
	tour.main = current_scene
	tour.out_dir = "shots/life/museum"
	current_scene.add_child(tour)
