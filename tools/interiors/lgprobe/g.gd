extends SceneTree
func _init():
	var net = load("res://scripts/traffic/network.res")
	for g in net.get_meta("net").garages:
		if g.code in ["WG","EG"]:
			print(g)
	quit()
