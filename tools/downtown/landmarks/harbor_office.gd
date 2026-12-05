extends RefCounted
## The Goodtime III ticket office on the East 9th Street pier: it stands all year, so it is a landmark of its own and
## not part of the seasonal ship (tools/downtown/landmarks/se_harbor_goodtime.gd, whose office() builds it).
## Sources and labels: that module's header and research/downtown-2026-12-05-harbor-seasons.md (a blue-and-white
## modular building with a blue gable roof on the pier's east edge: verified, 2025 photo; its place and size, the
## mapped outline 925753252: approximate).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Ship := preload("res://tools/downtown/landmarks/se_harbor_goodtime.gd")
const REPLACES := [925753252]          # the mapped outline of the ticket office


func build(lm: LM) -> void:
	lm.label = 1
	var s = Ship.new()
	s.P = lm.prop
	s.office(lm)
