extends RefCounted
## Society for Savings Building (127 Public Square, 1890, Burnham & Root): the ten-storey red sandstone block at the
## north edge of Public Square, joined to Key Tower by a dark glass link. A simple faithful massing, not a detailed
## model. Sources: research/downtown-2026-12-04-society_for_savings.md
## Verified (photos named there): red rock-faced sandstone; ten storeys; five window bays on the Public Square
##   front; round-arched windows on the 2nd, 5th and 9th storeys and paired square-headed windows between; the
##   corbelled cornice; round turrets at the roof corners; the dark glass pyramid over the light court on the roof;
##   the arched ground floor.
## Approximate: storey heights (a 5.6 m ground storey and nine of 4.27 m under a 2.9 m cornice: 46.9 m against the
##   46.3 m OSM height tag); the arched windows are flat dark shapes on blank stone bands; turret and skylight sizes;
##   the Ontario Street side repeats the front (seen only from above).
## No reference: the north (alley) side and the side against Key Tower.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [150720144]

const STONE := 0x935848
const STONE_DK := 0x844c3e
const GLASS := 0x262b30
const CORNERS := [Vector2(-1556.8, 203.3), Vector2(-1584.8, 221.2), Vector2(-1606.0, 188.6), Vector2(-1578.0, 170.6)]   # SE, SW, NW, NE
const FH0 := 5.6                            # the ground storey
const FH := 4.27                            # each of the nine above it


## A round-headed window lying flat on a wall: centre m (x, z), the wall's outward normal n, half-width hw, from the
## sill y0 up to the springing y1, with a half-round head above.
func _arch(lm: LM, m: Vector2, n: Vector2, hw: float, y0: float, y1: float) -> void:
	var r := Vector2(n.y, -n.x)             # to the right, seen from the front
	var c := m + n * 0.08
	var bl := Vector3(c.x - r.x * hw, y0, c.y - r.y * hw)
	var br := Vector3(c.x + r.x * hw, y0, c.y + r.y * hw)
	var tl := Vector3(bl.x, y1, bl.z)
	var tr := Vector3(br.x, y1, br.z)
	lm.prop.add_quad(bl, br, tr, tl, GLASS)
	var mid := Vector3(c.x, y1, c.y)
	var prev := tr
	for k in range(1, 7):
		var a := PI * k / 6.0
		var q := Vector3(c.x + r.x * hw * cos(a), y1 + hw * sin(a), c.y + r.y * hw * cos(a))
		lm.prop.add_tri(mid, prev, q, GLASS)
		prev = q


func build(lm: LM) -> void:
	lm.label = 2
	var ring := PackedVector2Array(CORNERS)
	var out: PackedVector2Array = lm.inset(ring, -0.3)                 # just outside the OSM box it replaces
	var blank := {"glass": 0.0, "roof": -1, "parapet": false}
	var rows := {"floor_h": FH, "bay": 3.3, "glass": 0.44, "roof": -1, "parapet": false}
	# storeys 1-2, 5 and 9 carry the arched windows (blank stone here, the arches are laid on below)
	lm.wall(out, 0.0, FH0 + FH, "limestone", STONE_DK, blank)
	lm.wall(out, FH0 + FH, FH0 + FH * 3.0, "limestone", STONE, rows)
	lm.wall(out, FH0 + FH * 3.0, FH0 + FH * 4.0, "limestone", STONE, blank)
	lm.wall(out, FH0 + FH * 4.0, FH0 + FH * 7.0, "limestone", STONE, rows)
	lm.wall(out, FH0 + FH * 7.0, FH0 + FH * 8.0, "limestone", STONE, blank)
	lm.wall(out, FH0 + FH * 8.0, FH0 + FH * 9.0, "limestone", STONE, rows)
	# the corbelled cornice
	lm.wall(lm.inset(ring, -0.75), 44.0, 46.9, "limestone", STONE_DK, {"glass": 0.0, "roof": 0x5d5a57, "floor": true})
	lm.label = 1
	var centre := (out[0] + out[2]) * 0.5
	for e in 4:
		var a: Vector2 = out[e]
		var b: Vector2 = out[(e + 1) % 4]
		var d := b - a
		var n := Vector2(-d.y, d.x).normalized()
		if n.dot((a + b) * 0.5 - centre) < 0.0:
			n = -n
		if e >= 2:
			continue                        # only the Public Square and Ontario Street fronts are seen
		var bays := int(roundf(d.length() / 6.7))
		for i in bays:
			var m: Vector2 = a + d * ((i + 0.5) / bays)
			_arch(lm, m, n, 2.3, 0.0, 2.7)                                                  # the ground arcade
			_arch(lm, m, n, 1.9, FH0 + 1.0, FH0 + 1.7)                                      # the low arches above it
			for st in [3.0, 7.0]:
				_arch(lm, m, n, 1.75, FH0 + FH * st + 0.7, FH0 + FH * st + 2.1)
	# Corner turrets at the roof line, and the glass pyramid over the light court.
	for p in out:
		lm.prop.add_cyl(Vector3(p.x, 35.5, p.y), Vector3(p.x, 48.0, p.y), 1.1, 1.1, STONE, 10)
		lm.prop.add_cyl(Vector3(p.x, 48.0, p.y), Vector3(p.x, 48.6, p.y), 1.4, 1.4, STONE_DK, 10)
	lm.prop.add_cone(Vector3(centre.x, 46.9, centre.y), Vector3(centre.x, 52.4, centre.y), 8.5, 0x3a4147, 4)
