extends "res://scripts/traffic/riders.gd"
## Downtown uses the campus boarding, alighting, platform caps and bus holds.
## Event passengers change the arrival rate, without adding bus departures.
var event_demand := 0.0

func _clock() -> void:
	super._clock()
	_rate += 1.4 * event_demand
	stats.rate = snappedf(_rate, 0.01)
