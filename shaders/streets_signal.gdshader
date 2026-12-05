// Traffic-signal lamps (tools/outdoor/streets.gd), cycling from the look_time global because tiles are static.
// Each signal has six lamp boxes: red, yellow and green for the main road (axis 0) and for the cross street (axis 1).
// The vertex shader collapses the boxes whose colour is not showing, so one lamp per axis glows, as the three.js
// game moved one lamp between the slots (src/streets.js light()). Like its MeshBasicMaterial with fog off, the lamp
// is its flat colour, unlit and unfogged.
//   UV.x: the junction's phase offset in seconds ((x + z) * 0.035). UV.y: axis * 3 + slot (0 green, 1 yellow, 2 red).
shader_type spatial;

#include "res://shaders/look.gdshaderinc"

uniform float npc_signal_time = -1.0; // npc shared crossing clock when traffic is active
const float CYCLE = 46.0;   // main road green 20, yellow 3, all red 1.5, cross street green 15.5, yellow 3, all red 3

int signal_state(float t, int axis) {          // 0 green, 1 yellow, 2 red
	if (axis == 0) return t < 20.0 ? 0 : t < 23.0 ? 1 : 2;
	return t < 24.5 ? 2 : t < 40.0 ? 0 : t < 43.0 ? 1 : 2;
}

varying vec3 lamp_col;

void vertex() {
	int code = int(UV.y + 0.5);
	int axis = code / 3, slot = code - axis * 3;
	float t = mod((npc_signal_time >= 0.0 ? npc_signal_time : look_time) + UV.x, CYCLE);
	if (signal_state(t, axis) != slot) VERTEX = vec3(0.0);   // a degenerate triangle: not drawn
	lamp_col = slot == 0 ? vec3(0.216, 0.878, 0.478) : slot == 1 ? vec3(1.0, 0.761, 0.227) : vec3(1.0, 0.290, 0.227);   // 0x37e07a 0xffc23a 0xff4a3a
	LOOK_VERTEX
}

void fragment() {
	LookOut o;
	o.shade = lamp_col; o.lit = lamp_col; o.k = 0.0;
	LOOK_FRAGMENT(o)
}

void light() { LOOK_LIGHT }
