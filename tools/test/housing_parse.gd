extends SceneTree
## Parse check for the housing part's scripts (housing agent).
func _init() -> void:
	for p in ["res://scripts/features/housing.gd", "res://scripts/features/onboarding.gd", "res://scripts/econ/housing_rules.gd"]:
		var s = load(p)
		print(p, " ", s != null and s.can_instantiate())
	quit()
