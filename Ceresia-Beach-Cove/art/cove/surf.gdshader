shader_type canvas_item;
// The moving water over the painted room: shimmer, travelling breakers, and the wash
// running up the sand and back. It loops, and stays locked to the room.

uniform sampler2D shape : filter_linear;   // R waterline distance, G distance to rock, B water hidden by rock
uniform vec2 room = vec2(768.0, 504.0);
uniform float clock = 0.0;
uniform float reach = 15.0;
const float PERIOD = 5.2;                  // same as SURF_PERIOD in cove_map.gd

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float wash(float x) {
	float turn = TAU * clock / PERIOD;
	return reach * (0.5 + 0.5 * sin(turn + sin(x * 0.011) * 1.1)) + 1.6 * sin(x * 0.07 + turn * 0.5) + 1.1 * sin(x * 0.19);
}

void fragment() {
	// Same pixel size as the sprites: 1.5 to one world pixel.
	vec2 p = (floor(UV * room * 1.5) + 0.5) / 1.5;
	vec4 s = texture(shape, p / room);
	float shore = (s.r - 0.5) * 256.0;     // above 0 is sand
	float rock = s.g * 64.0;
	float edge = wash(p.x);
	float into = edge - shore;             // how far inside the water's edge
	vec4 c = vec4(0.0);

	if (into > 0.0) {
		float out_deep = clamp(-shore / 150.0, 0.0, 1.0);
		// The thin sheet running over the sand.
		if (shore > 0.0) {
			c = vec4(0.52, 0.85, 0.84, 0.42 + 0.46 * (1.0 - clamp(shore / max(reach, 1.0), 0.0, 1.0)));
		}
		// Slow light ripples, stretched along the shore.
		float a = noise(vec2(p.x * 0.055 + clock * 0.32, p.y * 0.15 - clock * 0.20));
		float b = noise(vec2(p.x * 0.075 - clock * 0.26, p.y * 0.19 + clock * 0.13));
		float glint = 1.0 - abs(a - b) * 7.0;
		if (glint > 0.55 && shore < 2.0) {
			c = vec4(0.80, 0.97, 0.94, mix(0.34, 0.17, out_deep));
		}
		if (glint > 0.88 && shore < -14.0) {
			c = vec4(0.93, 1.0, 0.98, 0.42);
		}
		// Breakers roll in from the deep and fade out as they meet the wash.
		for (int i = 0; i < 2; i++) {
			float t = fract(clock / PERIOD + float(i) * 0.5);
			float line = mix(-92.0, -3.0, t) + 5.0 * sin(p.x * 0.035 + float(i) * 2.0) + 2.0 * sin(p.x * 0.11);
			float d = shore - line;
			float strong = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.86, 1.0, t));
			float torn = noise(vec2(p.x * 0.10 + float(i) * 9.0, clock * 0.5));
			if (d > -1.3 - 1.6 * strong && d < 1.0 && torn > 0.62 - 0.45 * strong) {
				c = vec4(0.97, 1.0, 0.97, 0.90 * strong);
			} else if (d <= -1.3 && d > -11.0 * strong && noise(p * 0.24 + vec2(0.0, clock * 0.6)) > 0.60 + 0.030 * -d) {
				c = vec4(0.90, 1.0, 0.97, 0.55 * strong);
			} else if (d >= 1.0 && d < 4.0) {
				c = vec4(0.05, 0.38, 0.48, 0.28 * strong);   // the dark face under the crest
			}
		}
		// The bright lip of the wash, with lace behind it.
		if (into < 1.4 + 1.8 * noise(vec2(p.x * 0.16, clock * 0.7))) {
			c = vec4(1.0, 1.0, 0.98, 0.95);
		} else if (into < 15.0) {
			float cell = abs(noise(p * 0.19 + vec2(clock * 0.12, -clock * 0.25)) - 0.5);
			if (cell < 0.085 * (1.0 - into / 15.0)) {
				c = vec4(1.0, 1.0, 0.98, 0.80);
			}
		}
		// Foam rocks against the cliffs and boulders.
		float slap = 2.2 + 1.6 * sin(clock * 1.7 + p.x * 0.09 + p.y * 0.07) + 2.2 * noise(p * 0.14 + clock * 0.35);
		if (rock < slap && shore < 0.0) {
			c = vec4(0.95, 1.0, 0.98, 0.88);
		} else if (rock < slap + 5.0 && shore < 0.0 && noise(p * 0.22 - clock * 0.3) > 0.62) {
			c = vec4(0.90, 1.0, 0.98, 0.50);
		}
	} else {
		// Sand the last wave left wet, drying as the water draws away.
		float wet = 1.0 - clamp((shore - edge) / max(reach - edge + 4.0, 1.0), 0.0, 1.0);
		if (shore < reach + 2.0) {
			c = vec4(0.36, 0.25, 0.22, 0.20 * wet + 0.05);
		}
	}
	c.a *= 1.0 - step(0.5, s.b);
	COLOR = c;
}
