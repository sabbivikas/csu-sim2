extends SceneTree
## Export the same food anchors that the runtime reads, in JSON for Chrome.
const Locations := preload("res://data/food/locations.gd")


func _init() -> void:
	var rows := []
	for venue in Locations.ALL:
		var anchor: Array = Locations.ALL[venue]
		var counter: Vector3 = anchor[0]
		var outward: Vector3 = anchor[1]
		var floor_y := 4.7 if anchor[2] == "in_SC_hall" else 0.1
		var eye := counter + outward * 2.15
		eye.y = floor_y + 1.64
		var target := counter + Vector3.UP * 0.17
		rows.append({
			"venue": venue, "chunk": anchor[2], "streetfront": anchor[3], "floor": floor_y,
			"camera": [eye.x, eye.y, eye.z, target.x, target.y, target.z],
		})
	print("BENCH_VIEWS ", JSON.stringify(rows))
	quit()
