extends RefCounted
## Seasonal (key "harbor_goodtime_winter", scripts/downtown/seasons.gd: 11 Oct to 22 May): the excursion ship
## Goodtime III laid up at its off-season berth, the inner basin's north wall at the south edge of Voinovich
## Bicentennial Park. The same vessel as tools/downtown/landmarks/se_harbor_goodtime.gd (its ship() builds both).
## Sources and labels: research/downtown-2026-12-05-harbor-seasons.md, section 1; what was built and why:
## research/downtown-2026-12-05-seasons-build-harbor.md.
## Verified (the harbor district's page; photos of 16 Mar 2016 and 10 Apr 2021): out of season the ship lies at
##   its original dock at the south edge of Voinovich Park: the basin's north wall, bow east, port side to the
##   wall, the stern near the script sign, the ship reaching east towards the pier corner.
## Approximate: that it lies there this winter (no photo of winter 2026-27; on 1 Oct 2026 the wall was still
##   empty); its place along the wall (the stern 6 m east of the sign's middle, so the sign keeps its view of the
##   Rock Hall across the water); 0.8 m of water between the wall and the ship's side.
## No ticket office, no gangway; cabin windows dark. The string lights are kept (lit at dusk in the March 2016 photo).
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const Goodtime := preload("res://tools/downtown/landmarks/se_harbor_goodtime.gd")

## The basin's north wall as tools/downtown/landmarks/harbor.gd has it: the bridge corner, the way along the edge
## (east), the way inland (north).
const B0 := Vector2(-1841.3, -790.8)
const E := Vector2(0.8307, -0.5566)
const INL := Vector2(-0.5566, -0.8307)
const STERN_AT := 40.0                 # metres along the wall from the bridge corner (the sign stands at 33.7)
const OFF_QUAY := 0.8


func build(lm: LM) -> void:
	lm.label = 1
	var stern := B0 + E * STERN_AT - INL * (OFF_QUAY + Goodtime.BEAM * 0.5)
	# harbor.gd's bollards along this edge: from 37.4 to 124 m, about every 2.6 m, 0.15 m in from the edge. The
	# lines go to the first one astern and the first one more than 2 m ahead of the bow.
	var gap := (124.0 - 37.4) / roundf((124.0 - 37.4) / 2.6)
	var k_bow := ceilf((STERN_AT + Goodtime.LEN + 2.0 - 37.4) / gap)
	var bow_b := B0 + E * (37.4 + k_bow * gap) + INL * 0.15
	var stern_b := B0 + E * 37.4 + INL * 0.15
	Goodtime.new().ship(lm, stern, E, {"lit": false, "moor": [Vector3(bow_b.x, 0.6, bow_b.y), Vector3(stern_b.x, 0.6, stern_b.y)]})
