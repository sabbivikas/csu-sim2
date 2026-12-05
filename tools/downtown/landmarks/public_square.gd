extends RefCounted
## Public Square, Cleveland, as rebuilt in 2016 (James Corner Field Operations): what stands on the mapped lawns
## and paths. Sources: research/downtown-2026-12-04-public_square.md
## The map already draws the lawns, the paths and the fountain's water; this module adds, without redrawing them:
## Verified (photos named in the research file): the granite plaza round the fountain; the fountain as a flush
##   dark oval with a crescent of arching jets on its north-west side; the cafe pavilion (a low faceted building,
##   silver metal on three sides, glass to the north; tenant REBoL, open in 2026); white precast kerbs and seat
##   walls edging every lawn and bed; the five seat steps of the concert hill; Moses Cleaveland standing on a round
##   pedestal at the south end and Tom L. Johnson seated on a pink granite base at the north end; tall dark light
##   poles with spot heads; flat-roofed glass bus shelters on Superior Avenue and the South Roadway.
## Approximate: every dimension and height (scaled from photos); kerb lines follow the mapped lawn edges, not a
##   survey; pole positions (spaced along the promenades, not located one by one); the bollards along Superior
##   Avenue (reported installed in the 2024 Superior Crossing works: no photo of the finished row was found);
##   the statues are plain massing with no likeness; the cafe's facets are simplified to its mapped outline.
## No reference: the shelters' exact form; bench and table positions.
## Left out on purpose: the hills (the ground is flat), the winter rink, the seasonal stage and tents.
## Nothing here crosses a mapped path: kerbs, bollards and poles within 1.9 to 2.3 m of a path centre line were
## dropped when the lists below were made (see the research file), and kerbs are low enough to step over.
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [427402007, 1078274638, 1078274639, 1078274640, 1078274641, 1080340178]

const YAW := 0.578                      # the square's street grid: 33.1 degrees
const WHITE := 0xe4e2da                 # precast concrete kerbs and seat walls
const GRANITE := 0xb7b8b6               # plaza paving
const WET := 0x343b41                   # the fountain's dark granite
const BRONZE := 0x3a3028
const POLE := 0x2a2e31

## Kerb segments x0, z0, x1, z1 along the mapped lawn and bed edges (made by a script from data/downtown/world.json).
const KERBS := [-1585.7, 261.5, -1582.3, 267.8, -1582.2, 267.5, -1586.6, 268.8, -1586.6, 268.8, -1591.1, 270.0, -1591.1, 270.0, -1595.6, 271.3, -1595.5, 271.3, -1600.6, 272.0, -1600.6, 272.0, -1605.6, 272.8, -1605.6, 272.8, -1610.7, 273.5, -1610.7, 273.5, -1615.7, 274.2, -1615.6, 274.6, -1611.3, 272.7, -1611.3, 272.7, -1607.0, 270.9, -1607.0, 270.9, -1602.7, 269.0, -1602.7, 269.0, -1598.4, 267.2, -1598.4, 267.2, -1594.0, 265.3, -1594.0, 265.3, -1589.7, 263.4, -1589.7, 263.4, -1585.4, 261.6, -1581.0, 318.4, -1586.0, 316.8, -1586.0, 316.8, -1591.0, 315.1, -1591.0, 315.1, -1596.0, 313.5, -1596.0, 313.5, -1601.0, 311.8, -1601.0, 311.8, -1606.0, 310.2, -1606.0, 310.2, -1611.0, 308.5, -1611.0, 308.5, -1616.0, 306.8, -1616.0, 306.8, -1621.0, 305.2, -1620.8, 304.9, -1617.8, 307.8, -1617.8, 307.8, -1614.8, 310.8, -1614.8, 310.8, -1611.8, 313.8, -1611.7, 319.7, -1609.0, 324.3, -1609.0, 324.3, -1606.2, 328.8, -1606.2, 328.8, -1603.4, 333.4, -1602.7, 324.8, -1607.3, 322.4, -1607.3, 322.4, -1612.0, 320.0, -1568.4, 376.2, -1567.8, 380.8, -1567.8, 380.7, -1565.0, 385.2, -1565.0, 385.2, -1562.1, 389.7, -1562.5, 389.8, -1562.0, 385.0, -1562.0, 385.0, -1561.5, 380.2, -1561.5, 380.2, -1561.0, 375.5, -1561.0, 375.5, -1560.6, 370.7, -1560.6, 370.7, -1560.1, 365.9, -1560.1, 365.9, -1559.6, 361.2, -1559.6, 361.2, -1559.1, 356.4, -1559.1, 356.4, -1559.2, 351.3, -1518.9, 235.2, -1519.2, 240.0, -1519.2, 240.0, -1519.6, 244.7, -1519.6, 244.7, -1519.9, 249.5, -1520.3, 254.3, -1520.6, 259.0, -1520.6, 259.0, -1520.9, 263.8, -1520.9, 263.8, -1521.3, 268.5, -1521.3, 268.5, -1521.6, 273.3, -1521.6, 273.3, -1522.0, 278.1, -1522.4, 278.0, -1522.7, 282.8, -1522.3, 282.9, -1520.8, 278.2, -1521.2, 278.1, -1519.7, 273.4, -1519.7, 273.4, -1518.2, 268.7, -1518.2, 268.7, -1516.7, 264.1, -1516.7, 264.1, -1515.2, 259.4, -1515.1, 250.0, -1516.5, 245.1, -1516.5, 245.1, -1517.9, 240.2, -1517.9, 240.2, -1519.3, 235.3, -1516.3, 280.1, -1512.7, 277.5, -1512.7, 277.5, -1509.1, 274.9, -1509.2, 275.2, -1510.8, 270.1, -1509.7, 251.6, -1509.2, 256.4, -1501.7, 268.2, -1498.3, 265.5, -1498.3, 265.5, -1494.8, 262.8, -1494.9, 263.0, -1495.7, 259.6, -1495.7, 259.7, -1498.9, 255.8, -1498.9, 255.8, -1502.1, 251.9, -1502.1, 251.9, -1505.3, 248.0, -1505.3, 248.0, -1508.5, 244.0, -1508.3, 244.1, -1510.0, 243.7, -1509.8, 243.5, -1509.8, 247.5, -1509.8, 247.5, -1509.7, 251.6, -1573.5, 376.3, -1574.0, 371.0, -1574.0, 371.0, -1574.6, 365.7, -1572.3, 352.5, -1571.0, 357.8, -1571.0, 357.8, -1569.7, 363.2, -1567.6, 349.8, -1572.4, 352.7, -1590.4, 323.8, -1584.6, 323.2, -1460.3, 313.0, -1458.4, 316.9, -1458.1, 316.7, -1456.3, 320.5, -1456.3, 320.5, -1454.4, 324.4, -1454.4, 324.5, -1453.3, 331.8, -1453.5, 331.6, -1448.0, 331.7, -1448.2, 332.0, -1449.8, 326.6, -1449.8, 326.6, -1453.3, 322.1, -1453.3, 322.1, -1456.8, 317.6, -1456.4, 317.3, -1459.9, 312.8, -1582.4, 309.0, -1577.7, 308.6, -1577.7, 308.6, -1573.1, 308.3, -1573.1, 308.3, -1568.4, 307.9, -1568.4, 307.9, -1563.7, 307.5, -1563.8, 307.5, -1558.9, 305.3, -1558.9, 305.3, -1554.0, 303.1, -1554.0, 303.1, -1549.1, 300.9, -1549.1, 301.0, -1545.2, 297.1, -1545.2, 297.1, -1541.2, 293.2, -1541.2, 293.2, -1537.2, 289.3, -1537.3, 289.3, -1534.8, 284.4, -1534.8, 284.4, -1532.3, 279.4, -1532.3, 279.4, -1529.8, 274.5, -1565.3, 264.6, -1569.5, 267.2, -1569.5, 267.2, -1573.6, 269.9, -1573.6, 269.9, -1577.7, 272.6, -1611.8, 295.3, -1615.1, 292.0, -1582.4, 309.0, -1587.6, 307.7, -1587.6, 307.7, -1592.8, 306.4, -1592.8, 306.4, -1598.1, 305.1, -1598.1, 305.1, -1603.3, 303.8, -1603.3, 303.8, -1608.6, 302.5, -1608.5, 302.5, -1613.8, 300.0, -1613.8, 300.0, -1619.1, 297.5, -1619.0, 297.6, -1623.1, 292.9, -1623.1, 293.0, -1623.5, 285.9, -1623.6, 286.0, -1620.8, 283.2, -1620.8, 283.2, -1618.0, 280.4, -1618.1, 280.5, -1613.0, 279.5, -1613.0, 279.5, -1608.0, 278.5, -1608.0, 278.5, -1602.9, 277.5, -1602.9, 277.5, -1597.9, 276.5, -1587.8, 274.6, -1582.8, 273.6, -1582.8, 273.6, -1577.8, 272.6, -1568.1, 258.4, -1565.4, 254.6, -1565.4, 254.6, -1562.7, 250.8, -1554.8, 238.5, -1552.3, 233.9, -1552.3, 233.9, -1549.9, 229.2, -1549.8, 229.2, -1553.1, 232.5, -1552.8, 232.8, -1556.1, 236.2, -1556.1, 236.2, -1559.4, 239.5, -1559.4, 239.5, -1562.7, 242.9, -1562.7, 242.9, -1566.0, 246.2, -1566.0, 246.2, -1569.3, 249.6, -1467.2, 346.4, -1463.4, 344.3, -1463.4, 344.3, -1459.7, 342.2, -1459.7, 342.1, -1454.6, 336.8, -1454.8, 336.9, -1449.7, 339.5, -1470.4, 309.6, -1467.6, 313.4, -1500.6, 321.0, -1498.1, 322.2, -1498.3, 322.2, -1494.1, 319.1, -1481.3, 309.5, -1477.3, 308.3, -1482.2, 308.5, -1486.9, 311.3, -1486.9, 311.3, -1491.7, 314.1, -1491.7, 314.1, -1496.5, 316.9, -1496.5, 316.8, -1500.6, 321.3, -1472.7, 292.1, -1470.2, 296.1, -1470.2, 296.1, -1467.6, 300.0, -1467.6, 300.0, -1465.1, 304.0, -1464.8, 303.7, -1468.9, 301.8, -1468.9, 301.8, -1473.1, 299.9, -1529.8, 274.6, -1528.7, 269.9, -1528.7, 269.9, -1527.7, 265.3, -1527.7, 265.3, -1526.6, 260.6, -1526.6, 260.6, -1525.6, 256.0, -1525.6, 256.0, -1525.6, 250.6, -1525.6, 250.6, -1525.7, 245.3, -1525.7, 245.3, -1525.7, 239.9, -1525.7, 239.9, -1525.8, 234.5, -1525.8, 234.6, -1527.8, 231.2, -1527.8, 231.2, -1529.9, 227.8, -1529.7, 227.9, -1537.0, 226.3, -1536.9, 226.3, -1540.3, 228.6, -1540.3, 228.6, -1543.7, 231.0, -1543.6, 230.9, -1546.2, 234.9, -1546.2, 234.9, -1548.9, 239.0, -1548.9, 239.0, -1551.5, 243.0, -1551.5, 243.0, -1554.1, 247.1, -1554.1, 247.1, -1556.7, 251.1, -1556.7, 251.1, -1559.3, 255.1, -1559.3, 255.1, -1561.9, 259.2, -1561.9, 259.2, -1564.5, 263.2, -1499.7, 329.2, -1497.1, 333.4, -1489.4, 346.1, -1486.8, 350.3, -1486.6, 350.0, -1490.5, 349.1, -1490.3, 349.2, -1492.9, 345.4, -1492.9, 345.4, -1495.4, 341.7, -1495.4, 341.7, -1497.9, 337.9, -1497.9, 337.9, -1500.4, 334.2, -1500.4, 334.2, -1502.1, 329.2, -1502.3, 329.5, -1499.5, 329.3, -1492.4, 301.7, -1487.6, 302.5, -1487.6, 302.5, -1482.8, 301.7, -1482.5, 298.2, -1487.0, 295.1, -1534.0, 394.5, -1530.1, 391.3, -1530.4, 391.0, -1526.5, 387.9, -1526.5, 387.9, -1522.6, 384.8, -1522.6, 384.8, -1518.7, 381.7, -1518.7, 381.7, -1514.9, 378.6, -1514.9, 378.6, -1511.0, 375.5, -1511.0, 375.5, -1507.1, 372.3, -1507.2, 372.6, -1510.9, 366.7, -1510.5, 366.7, -1513.9, 370.7, -1513.9, 370.7, -1517.2, 374.6, -1517.2, 374.6, -1520.6, 378.6, -1520.6, 378.6, -1523.9, 382.6, -1523.9, 382.6, -1527.3, 386.5, -1527.3, 386.5, -1530.6, 390.5, -1530.9, 390.2, -1534.3, 394.2, -1472.0, 352.1, -1476.4, 354.6, -1476.4, 354.6, -1480.9, 357.0, -1480.9, 357.0, -1485.4, 359.4, -1485.4, 359.4, -1489.9, 361.8, -1489.9, 361.8, -1494.3, 364.2, -1494.3, 364.2, -1498.8, 366.6, -1498.5, 366.7, -1502.2, 360.7, -1502.3, 361.0, -1497.3, 359.4, -1497.3, 359.4, -1492.3, 357.9, -1492.3, 357.9, -1487.3, 356.3, -1487.3, 356.3, -1482.3, 354.8, -1482.3, 354.8, -1477.3, 353.2]
## Bollards x, z: both sides of Superior Avenue across the square, 3.5 m apart, none near a mapped path.
const BOLLARDS := [-1596.2, 344.9, -1590.0, 354.1, -1593.3, 342.9, -1587.1, 352.2, -1590.5, 340.9, -1584.2, 350.2, -1587.6, 339.0, -1581.3, 348.2, -1584.7, 337.0, -1578.4, 346.3, -1581.8, 335.0, -1575.5, 344.3, -1578.9, 333.1, -1572.6, 342.4, -1576.0, 331.1, -1569.7, 340.4, -1573.1, 329.2, -1566.8, 338.4, -1570.2, 327.2, -1563.9, 336.5, -1567.3, 325.2, -1561.0, 334.5, -1564.4, 323.3, -1558.1, 332.5, -1555.7, 317.4, -1549.4, 326.7, -1552.8, 315.4, -1546.5, 324.7, -1549.9, 313.5, -1543.6, 322.7, -1547.0, 311.5, -1540.7, 320.8, -1541.2, 307.6, -1534.9, 316.8, -1538.3, 305.6, -1532.0, 314.9, -1535.4, 303.7, -1529.1, 312.9, -1532.5, 301.7, -1526.2, 311.0, -1529.6, 299.7, -1523.8, 295.8, -1517.5, 305.1, -1520.9, 293.8, -1514.6, 303.1, -1518.0, 291.9, -1511.7, 301.2, -1515.1, 289.9, -1508.8, 299.2, -1512.2, 288.0, -1505.9, 297.2, -1509.3, 286.0, -1503.0, 295.3, -1506.4, 284.0, -1500.1, 293.3, -1503.5, 282.1, -1497.2, 291.3, -1500.6, 280.1, -1494.3, 289.4, -1497.7, 278.1, -1491.4, 287.4, -1494.8, 276.2, -1488.5, 285.5, -1491.9, 274.2, -1485.6, 283.5]
## Light poles x, z beside the promenades.
const POLES := [-1522.5, 278.5, -1519.2, 251.3, -1527.1, 227.9, -1548.9, 228.1, -1563.4, 250.3, -1579.4, 272.6, -1607.0, 272.6, -1501.2, 276.6, -1549.3, 302.2, -1567.6, 323.1, -1593.5, 332.7, -1558.4, 350.6, -1561.6, 377.4, -1526.8, 385.7, -1514.1, 361.1, -1486.4, 356.3, -1461.5, 344.4, -1490.3, 290.9, -1512.8, 306.0, -1532.0, 325.7, -1557.6, 336.1, -1580.0, 351.2]
## The fountain's mapped water outline (OpenStreetMap), x, z.
const WATER := [-1528.5, 332.8, -1524.6, 330.6, -1517.7, 329.0, -1513.7, 329.5, -1510.7, 331.1, -1509.0, 333.4, -1508.6, 337.2, -1510.1, 342.3, -1511.8, 345.1, -1516.2, 349.1, -1521.9, 351.9, -1527.3, 352.8, -1532.0, 352.2, -1533.9, 351.2, -1536.0, 348.1, -1536.3, 345.9, -1535.7, 341.7, -1533.7, 337.6]
const WATER_C := Vector2(-1522.6, 341.0)
## The paved plaza between the mapped paths round the fountain and the cafe, x, z.
const PLAZA := [-1519, 314, -1554, 337.5, -1552, 350, -1551, 368, -1551, 378, -1546, 385, -1542, 385, -1535, 382, -1530, 375, -1523, 362, -1516, 355, -1507, 350, -1495, 347, -1500, 338, -1506, 330, -1507, 323, -1513, 320]
## The cafe's mapped outline (OSM way 427402007): A, B, C face the fountain (north), then round by the south. The
## three southern corners are pulled 1 to 2 m in from the mapped outline, which touches a mapped path.
const CAFE := [-1546.8, 361.9, -1538.8, 367.5, -1531.4, 371.2, -1540.0, 381.2, -1547.9, 378.2]
## Bus shelters: the mapped outlines of ways 1078274638..41 (Superior Avenue) and 1080340178 (South Roadway).
const SHELTERS := [
	[-1486.2, 287.1, -1484.7, 289.3, -1489.1, 292.3, -1490.6, 290.1],
	[-1499.1, 295.7, -1497.6, 297.8, -1502.0, 300.8, -1503.5, 298.6],
	[-1502.4, 276.2, -1500.9, 278.3, -1505.3, 281.3, -1506.8, 279.1],
	[-1515.8, 285.2, -1514.3, 287.3, -1518.7, 290.3, -1520.2, 288.2],
	[-1530.4, 398.1, -1528.7, 400.6, -1519.1, 394.0, -1520.8, 391.5]]

var U := Vector2(cos(YAW), -sin(YAW))   # "east" along the grid
var V := Vector2(sin(YAW), cos(YAW))    # "south" along the grid
var lm: LM


func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## A box lying along a to b on the ground: `w` wide, from y0 to y1.
func bar(kit, a: Vector2, b: Vector2, w: float, y0: float, y1: float, colour: int) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.05:
		return
	d /= len
	var m := (a + b) * 0.5
	kit.add_box(Vector3(m.x, (y0 + y1) * 0.5, m.y), Vector3(len * 0.5, (y1 - y0) * 0.5, w * 0.5), colour,
		Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)))


func pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


func build(l: LM) -> void:
	lm = l
	lm.label = 1
	_paving()
	_fountain()
	_cafe()
	_kerbs()
	_hill_steps()
	_statues()
	_bollards()
	_poles()
	_shelters()
	_furniture()


func _fill(ring: PackedVector2Array, y: float, colour: int) -> void:
	var idx := Geometry2D.triangulate_polygon(ring)
	for i in range(0, idx.size(), 3):
		lm.flat.add_tri(v3(ring[idx[i]], y), v3(ring[idx[i + 1]], y), v3(ring[idx[i + 2]], y), colour, 0.0, 0.0, Vector3.UP)


func _paving() -> void:
	_fill(pts(PLAZA), 0.045, GRANITE)
	# the raised crossing in the middle of Superior Avenue, on the line of Ontario Street
	var c := Vector2(-1540.6, 314.0)
	var ring := PackedVector2Array([c - U * 4.5 - V * 6.5, c + U * 4.5 - V * 6.5, c + U * 4.5 + V * 6.5, c - U * 4.5 + V * 6.5])
	_fill(ring, 0.07, 0xc6c3ba)
	# the paved circle round the Tom L. Johnson statue
	_fill(lm.circle(-1576.8, 260.3, 4.6, 16), 0.045, 0xbdb7ab)


# --- the fountain: a flush oval of dark granite; a crescent of arching jets on the north-west side ---------------

func _fountain() -> void:
	var ring := pts(WATER)
	var closed := PackedVector2Array(ring)
	closed.append(ring[0])
	lm.flat.add_ribbon(closed, 0.9, 0.06, WET)
	var arc: Array = [12, 13, 14, 15, 16, 17, 0, 1, 2, 3]
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in arc:
		var p: Vector2 = ring[i]
		var k: float = 0.42 if i != 12 and i != 3 else 0.12          # the crescent tapers to its two tips
		outer.append(p)
		inner.append(p.lerp(WATER_C, k))
	for i in outer.size() - 1:
		lm.flat.add_quad(v3(outer[i], 0.055), v3(outer[i + 1], 0.055), v3(inner[i + 1], 0.055), v3(inner[i], 0.055), WET, 0.0, 0.0, Vector3.UP)
	# jets: two rows, each a thin arch of water thrown towards the middle
	for row in 2:
		var t0: float = 0.1 + row * 0.16
		var acc := 0.0
		for i in outer.size() - 1:
			var seg := outer[i].distance_to(outer[i + 1])
			while acc < seg:
				var e := outer[i].lerp(outer[i + 1], acc / seg)
				var toc := (WATER_C - e)
				var reach := toc.length()
				toc /= reach
				var a := e + toc * (reach * t0)
				var span: float = 2.3 - row * 0.5
				var top: float = 1.7 - row * 0.4
				var prev := v3(a, 0.06)
				for s in 6:
					var f: float = (s + 1) / 6.0
					var q := v3(a + toc * (span * f), 0.06 + top * 4.0 * f * (1.0 - f))
					lm.flat.add_cyl(prev, q, 0.04, 0.04, 0xe6f0f6, 3, 0.25, 1.0, false)
					prev = q
				acc += 2.7
			acc -= seg


# --- the cafe pavilion --------------------------------------------------------------------------------------------

func _cafe() -> void:
	var r := pts(CAFE)
	var glass := PackedVector2Array([r[0], r[1], r[2]])
	var metal := PackedVector2Array([r[2], r[3], r[4], r[0]])
	lm.wall(glass, 0.0, 3.6, "curtain", 0x7f95a0, {"open": true, "floor_h": 3.6, "bay": 1.5, "parapet": false, "storefront": true})
	lm.wall(metal, 0.0, 3.6, "panel", 0xc3c7ca, {"open": true, "glass": 0.0, "parapet": false})
	lm.wall(r, 3.6, 4.5, "panel", 0xc9cdd0, {"glass": 0.0, "roof": 0xe3e5e4})
	var m := (r[0] + r[1]) * 0.5
	var d := (r[1] - r[0]).normalized()
	var n := Vector2(d.y, -d.x)
	lm.sign("REBoL", v3(m + n * 0.06, 4.05), atan2(n.x, n.y), 0.5, Color("#2c3136"))
	# cafe tables on the plaza in front of the glass
	for i in 5:
		var t := r[0].lerp(r[2], 0.12 + i * 0.19) + n * (4.0 + (i % 2) * 1.8)
		lm.prop.add_cyl(v3(t, 0.0), v3(t, 0.72), 0.04, 0.04, 0x3c4043, 4, 0.0, 0.0, false)
		lm.prop.add_cyl(v3(t, 0.72), v3(t, 0.76), 0.4, 0.4, 0xe0b83c, 8)
		for e in [-1.0, 1.0]:
			var ch: Vector2 = t + d * (0.75 * e)
			lm.prop.add_box(v3(ch, 0.23), Vector3(0.2, 0.23, 0.2), 0x3f8f6a)
			lm.prop.add_box(v3(ch + d * (0.2 * e), 0.6), Vector3(0.03, 0.22, 0.2), 0x3f8f6a, Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)))


# --- kerbs and seat walls -----------------------------------------------------------------------------------------

func _kerbs() -> void:
	for i in range(0, KERBS.size(), 4):
		bar(lm.prop, Vector2(KERBS[i], KERBS[i + 1]), Vector2(KERBS[i + 2], KERBS[i + 3]), 0.42, 0.0, 0.3, WHITE)
	# the stepped seat wall between the fountain plaza and the monument (east of the mapped path)
	var a := Vector2(-1502.1, 331.8)
	var b := Vector2(-1493.1, 346.8)
	var out := Vector2(0.858, -0.515)
	bar(lm.prop, a, b, 0.9, 0.0, 0.2, WHITE)
	bar(lm.prop, a + out * 0.65, b + out * 0.65, 0.5, 0.0, 0.42, WHITE)


## The concert hill's seat steps: five white arcs facing the lawn (the hill itself is flat here).
func _hill_steps() -> void:
	var c := Vector2(-1561.0, 286.0)                    # the middle of the lawn they face
	var mid := atan2(248.0 - 286.0, -1538.0 + 1561.0)
	for k in 5:
		var rad := 37.0 + k * 2.4
		var half := 0.2 + k * 0.012
		var prev := c + Vector2(cos(mid - half), sin(mid - half)) * rad
		for j in 6:
			var ang := mid - half + 2.0 * half * (j + 1) / 6.0
			var q := c + Vector2(cos(ang), sin(ang)) * rad
			bar(lm.prop, prev, q, 0.6, 0.0, 0.34, WHITE)
			prev = q


# --- the two statues: plain massing, no likeness ------------------------------------------------------------------

func _statues() -> void:
	var p := lm.prop
	# Moses Cleaveland (1888): a standing bronze figure with a staff on a round granite pedestal, at the south end
	# on the line of Ontario Street, facing north into the square.
	var m := Vector2(-1504.2, 366.5)       # mapped at (-1505.0, 366.9); moved 0.9 m off the mapped path beside it
	var stone := 0xa79e95
	p.add_cyl(v3(m, 0.0), v3(m, 0.35), 1.15, 1.1, stone, 12)
	p.add_cyl(v3(m, 0.35), v3(m, 2.3), 0.82, 0.74, stone, 12)
	p.add_cyl(v3(m, 2.3), v3(m, 2.5), 0.9, 0.86, stone, 12)
	p.add_cyl(v3(m, 2.5), v3(m, 2.65), 0.6, 0.58, BRONZE, 10)
	p.add_cyl(v3(m, 2.65), v3(m, 3.85), 0.3, 0.32, BRONZE, 6)
	p.add_cyl(v3(m, 3.85), v3(m, 4.6), 0.36, 0.3, BRONZE, 6)
	p.add_sphere(v3(m, 4.82), 0.2, BRONZE, 0.0, 0.0, 6, 4)
	p.add_cyl(v3(m + U * 0.42, 2.65), v3(m + U * 0.4, 4.35), 0.035, 0.03, BRONZE, 4)
	# Tom L. Johnson (1915): a seated bronze figure on a low pink granite base with a block at each side, at the
	# north end on the line of Ontario Street, facing south into the square.
	var t := Vector2(-1576.8, 260.3)
	var pink := 0xb98d84
	var bas := Basis(Vector3(U.x, 0, U.y), Vector3.UP, Vector3(V.x, 0, V.y))
	p.add_box(v3(t, 0.15), Vector3(2.2, 0.15, 1.6), pink, bas)
	p.add_box(v3(t, 0.45), Vector3(1.8, 0.15, 1.3), pink, bas)
	p.add_cyl(v3(t, 0.6), v3(t, 0.96), 1.28, 1.24, pink, 14)                           # the round drum under the chair
	for e in [-1.0, 1.0]:
		p.add_box(v3(t + U * (1.75 * e) + V * 0.3, 0.92), Vector3(0.62, 0.32, 0.3), pink, bas)
	p.add_box(v3(t, 1.22), Vector3(0.45, 0.26, 0.45), BRONZE, bas)                      # the chair
	p.add_box(v3(t - V * 0.4, 1.75), Vector3(0.45, 0.45, 0.07), BRONZE, bas)            # its back
	p.add_box(v3(t - V * 0.12, 1.85), Vector3(0.36, 0.42, 0.22), BRONZE, bas)           # the body
	p.add_box(v3(t + V * 0.32, 1.25), Vector3(0.3, 0.3, 0.2), BRONZE, bas)              # the knees
	p.add_sphere(v3(t - V * 0.1, 2.47), 0.19, BRONZE, 0.0, 0.0, 6, 4)


func _bollards() -> void:
	for i in range(0, BOLLARDS.size(), 2):
		var b := Vector2(BOLLARDS[i], BOLLARDS[i + 1])
		lm.prop.add_cyl(v3(b, 0.0), v3(b, 1.0), 0.1, 0.1, 0x8d9195, 5)


## Tall slender poles carrying a cluster of spot heads.
func _poles() -> void:
	for i in range(0, POLES.size(), 2):
		var b := Vector2(POLES[i], POLES[i + 1])
		lm.prop.add_cyl(v3(b, 0.0), v3(b, 9.2), 0.11, 0.07, POLE, 5, 0.0, 0.0, false)
		for k in 3:
			var ang := YAW + k * TAU / 3.0 + i
			var arm := Vector2(cos(ang), sin(ang)) * 0.42
			var h: float = 8.9 - k * 0.55
			lm.prop.add_cyl(v3(b, h), v3(b + arm, h - 0.1), 0.03, 0.03, POLE, 3, 0.0, 0.0, false)
			lm.prop.add_box(v3(b + arm, h - 0.18), Vector3(0.12, 0.1, 0.12), 0xefe9d8, Basis(), 1.0, 1.0)


## Flat-roofed glass shelters on the mapped shelter outlines.
func _shelters() -> void:
	for s in SHELTERS:
		var r := pts(s)
		var c := (r[0] + r[1] + r[2] + r[3]) * 0.25
		var roof := PackedVector2Array()
		for q in r:
			roof.append(c + (q - c) * 1.06)
		lm.wall(roof, 2.75, 2.95, "panel", 0xd5d8d8, {"glass": 0.0, "roof": 0xd9dcdc, "floor": true, "solid": false})
		for q in r:
			var post: Vector2 = c + (q - c) * 0.92
			lm.prop.add_cyl(v3(post, 0.0), v3(post, 2.75), 0.06, 0.06, 0x4a4f53, 4, 0.0, 0.0, false)
		# glass along the long side away from the nearer roadway, and on the two ends
		var long_first: bool = r[0].distance_to(r[1]) > r[1].distance_to(r[2])
		var a: Vector2 = c + ((r[0] if long_first else r[1]) - c) * 0.92
		var b: Vector2 = c + ((r[1] if long_first else r[2]) - c) * 0.92
		lm.glass.add_quad(v3(a, 0.15), v3(b, 0.15), v3(b, 2.5), v3(a, 2.5), 0x9fb7c4)
		lm.glass.add_quad(v3(b, 0.15), v3(a, 0.15), v3(a, 2.5), v3(b, 2.5), 0x9fb7c4)
		var bench_a := a.lerp(c, 0.25) + (b - a) * 0.15
		var bench_b := b.lerp(c, 0.25) - (b - a) * 0.15
		bar(lm.prop, bench_a, bench_b, 0.4, 0.4, 0.48, 0x5a5f63)


## Benches round the fountain plaza.
func _furniture() -> void:
	for q in [Vector2(-1541.0, 345.5), Vector2(-1532.5, 357.5), Vector2(-1513.0, 349.6), Vector2(-1505.5, 341.0), Vector2(-1530.0, 327.0)]:
		var d: Vector2 = (WATER_C - q).normalized()
		var t := Vector2(-d.y, d.x)
		bar(lm.prop, q - t * 0.95, q + t * 0.95, 0.75, 0.0, 0.45, 0x2f3336)
