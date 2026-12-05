extends SceneTree
const Density := preload("res://scripts/npc/density.gd")
var failures := 0


func check(ok: bool, reason: String) -> void:
	if not ok:
		printerr("DENSITY FAIL ", reason)
		failures += 1


func advance(budget: Density, fps: int, seconds: int) -> void:
	for i in fps * seconds:
		budget.observe(1.0 / fps)


func _init() -> void:
	var fast := Density.new(false, 10, 8)
	var slow := Density.new(true, 4, 0)
	var manual := Density.new(true, 2, 2, 40)
	check(fast.visitors == 40 and slow.visitors == 16 and manual.visitors == 40, "initial device limits")
	check(Density.new(true, 8, 8).visitors == 24 and Density.new(false, 8, 2).visitors == 16, "phone and low memory")
	fast.observe(3.5)
	check(fast.visitors == 40, "suspended tab")
	advance(fast, 50, 4)
	check(fast.visitors == 32, "sustained slow frames")
	advance(fast, 30, 12)
	check(fast.visitors == 0, "only unnamed visitors can be removed")
	advance(fast, 60, 8)
	check(fast.visitors == 0, "brief recovery should not refill the crowd")
	advance(fast, 60, 10)
	check(fast.visitors == 4, "sustained recovery")
	advance(slow, 120, 45)
	advance(manual, 20, 8)
	check(slow.visitors == 16 and manual.visitors == 40, "cap and explicit override")
	print("NPC DENSITY failures=", failures)
	quit(1 if failures else 0)
