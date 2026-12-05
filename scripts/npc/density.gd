extends RefCounted
## Local rendering budget for unnamed visitors. Schedules and reservations always use the full cast.
const MAX_VISITORS := preload("res://scripts/npc/day.gd").BACKGROUND_COUNT
var ceiling: int
var visitors: int
var automatic: bool
var _seconds := 0.0
var _frames := 0
var _steady := 0


func _init(phone: bool, cores: int, memory_gb: int, override_count = null) -> void:
	automatic = override_count == null
	ceiling = 24 if phone else MAX_VISITORS
	if (cores > 0 and cores <= 4) or (memory_gb > 0 and memory_gb <= 4):
		ceiling = mini(16, ceiling)
	if not automatic:
		ceiling = clampi(int(override_count), 0, MAX_VISITORS)
	visitors = ceiling


func observe(seconds: float) -> void:
	if not automatic: return
	if seconds <= 0.0 or seconds > 0.5:
		# A suspended tab does not measure the cost of this scene.
		_seconds = 0.0
		_frames = 0
		_steady = 0
		return
	_seconds += seconds
	_frames += 1
	if _seconds < 3.0: return
	var fps := _frames / _seconds
	_seconds = 0.0
	_frames = 0
	if fps < 58.0:
		visitors = maxi(0, visitors - (16 if fps < 45.0 else 8))
		_steady = 0
	elif fps >= 59.5:
		_steady += 1
		if _steady >= 5:
			visitors = mini(ceiling, visitors + 4)
			_steady = 0
	else:
		_steady = 0
