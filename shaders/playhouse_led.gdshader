// The theatres' LED marquee faces (tools/outdoor/playhouse.gd), animated from look_time. Generic graphics and words
// only, as src/playhouse.js drawLed drew its 512 x 64 canvas (redrawn every 0.14 s):
//  - a colour gradient across the canvas, hsl(hue, 70%, 22%) at both ends and hsl(hue + 50, 75%, 30%) in the middle,
//    with hue = 14 degrees a second from the start (so at t = 0: amber in the middle, dark red at the ends);
//  - chasing lights along the top and bottom (6 x 4 px every 16 px, every third lit, stepping 4 times a second);
//  - two generic lines (left and right half of the canvas), changing every 6 s and sliding up into place over 0.6 s:
//    LIVE ON STAGE, TONIGHT, NOW PLAYING, BOX OFFICE OPEN, WELCOME. No show titles, names or artwork.
// The old game used a 700 30 px Helvetica; here the words are a 5 x 7 dot font with 3 px dots (about the same size).
// Unlit (MeshBasicMaterial in the old game), both sides.
//   UV: the old canvas UVs (u wraps; each marquee starts at its own offset), v 0 at the bottom.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

global uniform float look_time;

// glyphs, 7 rows of 5 bits each (bit 4 = left): space A B C E F G H I L M N O P S T V W X Y
const int FONT[140] = int[](0, 0, 0, 0, 0, 0, 0, 14, 17, 17, 31, 17, 17, 17, 30, 17, 17, 30, 17, 17, 30, 14, 17, 16, 16, 16, 17, 14, 31, 16, 16, 30, 16, 16, 31, 31, 16, 16, 30, 16, 16, 16, 14, 17, 16, 23, 17, 17, 15, 17, 17, 17, 31, 17, 17, 17, 14, 4, 4, 4, 4, 4, 14, 16, 16, 16, 16, 16, 16, 31, 17, 27, 21, 21, 17, 17, 17, 17, 25, 21, 19, 17, 17, 17, 14, 17, 17, 17, 17, 17, 14, 30, 17, 17, 30, 16, 16, 16, 15, 16, 16, 14, 1, 1, 30, 31, 4, 4, 4, 4, 4, 4, 17, 17, 17, 17, 17, 10, 4, 17, 17, 17, 21, 21, 21, 10, 17, 17, 10, 4, 10, 17, 17, 17, 17, 10, 4, 4, 4, 4);
const int TEXT[80] = int[](9, 8, 16, 4, 0, 12, 11, 0, 14, 15, 1, 6, 4, 0, 0, 0, 15, 12, 11, 8, 6, 7, 15, 0, 0, 0, 0, 0, 0, 0, 0, 0, 11, 12, 17, 0, 13, 9, 1, 19, 8, 11, 6, 0, 0, 0, 0, 0, 2, 12, 18, 0, 12, 5, 5, 8, 3, 4, 0, 12, 13, 4, 11, 0, 17, 4, 9, 3, 12, 10, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0);
const int LEN[5] = int[](13, 7, 11, 15, 7);

vec3 hsl(float h, float s, float l) {
	vec3 k = clamp(abs(mod(h / 60.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return l + s * (k - 0.5) * (1.0 - abs(2.0 * l - 1.0));
}

// Is canvas pixel (x, y) on a letter of line ln, centred at (cx, cy)?
bool lit_text(float x, float y, int ln, float cx, float cy) {
	int n = LEN[ln];
	float left = cx - (float(n) * 18.0 - 3.0) * 0.5, top = cy - 10.5;
	if (x < left || y < top || y >= top + 21.0) return false;
	int col = int(floor((x - left) / 3.0)), row = int(floor((y - top) / 3.0));
	int ch = col / 6, cc = col - ch * 6;
	if (ch >= n || cc > 4) return false;
	int bits = FONT[TEXT[ln * 16 + ch] * 7 + row];
	return ((bits >> (4 - cc)) & 1) == 1;
}

void fragment() {
	float t = floor(look_time / 0.14) * 0.14;
	float x = fract(UV.x) * 512.0, y = (1.0 - UV.y) * 64.0;          // canvas pixels, y down
	float hue = mod(t * 14.0, 360.0);
	float f = abs(x / 256.0 - 1.0);                                   // 0 in the middle, 1 at the ends
	vec3 c = mix(hsl(mod(hue + 50.0, 360.0), 0.75, 0.30), hsl(hue, 0.70, 0.22), f);
	float i = floor(x / 16.0), lx = x - i * 16.0;
	bool on = mod(i + floor(t * 4.0), 3.0) < 0.5 && lx >= 5.0 && lx < 11.0 && ((y >= 3.0 && y < 7.0) || (y >= 57.0 && y < 61.0));
	if (on) c = mix(c, vec3(1.0, 0.863, 0.549), 0.9);
	int k = int(mod(floor(t / 6.0), 5.0));
	float slide = min(1.0, mod(t, 6.0) / 0.6);
	int hf = x > 256.0 ? 1 : 0;
	if (lit_text(x, y, (k + hf) % 5, hf == 1 ? 384.0 : 128.0, 33.0 + (1.0 - slide) * 40.0)) c = vec3(1.0, 0.965, 0.863);
	ALBEDO = c;
}
