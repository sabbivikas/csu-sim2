extends RefCounted
## The traffic-signal cycle at the street poles, the same maths as tools/outdoor/streets.gd phase() and the lamp
## shader shaders/streets_signal.gdshader (both from the three.js game's src/streets.js light()). Kept here because
## tools/ is not in the web export. The clock is the look_time shader global (scripts/world/sky.gd _wind_t), so cars,
## walkers and the lamps all see the same light.

const CYCLE := 46.0        # seconds: main road green 20, yellow 3, all red 1.5, cross street green 15.5, yellow 3, all red 3


## 0 green, 1 yellow, 2 red, for a junction's main road (axis 0) or cross street (axis 1) at `clock` seconds.
## offset = (junction x + z) * 0.035.
static func phase(clock: float, offset: float, axis: int) -> int:
	var t := fposmod(clock + offset, CYCLE)
	if axis == 0:
		return 0 if t < 20.0 else (1 if t < 23.0 else 2)
	return 2 if t < 24.5 else (0 if t < 40.0 else (1 if t < 43.0 else 2))
