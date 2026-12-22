shader_type canvas_item;
// Thins the leaves around anyone standing behind them. The rest of the crown stays solid.

const int MOST = 8;
uniform vec3 spots[MOST];          // x, y: the middle of a body in crown pixels.  z: how open, 0 to 1
uniform float frame_x = 0.0;       // where this picture starts in the sheet
uniform float solid = 0.4;         // how much leaf is left over a body
uniform bool dither = true;

float bayer2(vec2 p) {
	p = mod(p, 2.0);
	return p.y < 0.5 ? (p.x < 0.5 ? 0.0 : 2.0) : (p.x < 0.5 ? 3.0 : 1.0);
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 at = p - vec2(frame_x, 0.0);
	float open = 0.0;
	for (int i = 0; i < MOST; i++) {
		float d = length((at - spots[i].xy) / vec2(27.0, 37.0));
		open = max(open, spots[i].z * (1.0 - smoothstep(0.75, 1.15, d)));
	}
	float keep = mix(1.0, solid, open);
	if (dither) {
		float level = (4.0 * bayer2(p) + bayer2(floor(p / 2.0)) + 0.5) / 16.0;
		COLOR.a *= step(level, keep);
	} else {
		COLOR.a *= keep;
	}
}
