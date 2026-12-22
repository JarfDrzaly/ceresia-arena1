shader_type canvas_item;
// Moves parts of the one flat picture of Tilly. Places are in the pixels of
// art/tilly/backdrop.png (1440 by 810), so a new picture needs new numbers here.

uniform float clock = 0.0;
uniform float talk = 0.0;      // 0 to 1: her mouth moves
uniform float cheer = 0.0;     // 0 to 1: hops after a sale
uniform float shake = 0.0;     // 0 to 1: shakes her head at a refusal

const vec2 SIZE = vec2(1440.0, 810.0);

// 1 in the middle of an oval, fading to 0 at its edge.
float soft(vec2 p, vec2 middle, vec2 r) {
	return 1.0 - smoothstep(0.35, 1.0, length((p - middle) / r));
}

// How far a point shifts when turned around a pivot.
vec2 turned(vec2 p, vec2 pivot, float a) {
	vec2 v = p - pivot;
	return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y) - v;
}

vec3 swirl(vec3 col, vec2 q, vec2 middle, vec2 r, float way) {
	vec2 v = (q - middle) / r;
	float d = length(v);
	float line = abs(fract(d * 2.6 - way * atan(v.y, v.x) / TAU - clock * 0.45) - 0.5);
	vec3 lens = mix(vec3(0.70, 0.67, 0.88), vec3(0.97, 0.96, 1.0), smoothstep(0.12, 0.22, line));
	return mix(lens, col, smoothstep(0.86, 0.98, d));
}

void fragment() {
	vec2 p = UV * SIZE;
	vec2 q = p;
	// Breathing, and hopping when she is pleased
	q.y -= 3.5 * sin(clock * 2.1) * soft(p, vec2(300.0, 430.0), vec2(290.0, 280.0));
	q.y += 16.0 * cheer * abs(sin(clock * 9.0)) * soft(p, vec2(270.0, 300.0), vec2(380.0, 480.0));
	// Head tilt around the neck
	float tilt = 0.028 * sin(clock * 1.3) + 0.05 * shake * sin(clock * 22.0);
	q += turned(p, vec2(290.0, 300.0), -tilt) * soft(p, vec2(310.0, 160.0), vec2(250.0, 230.0));
	// Ponytail
	float hair = smoothstep(240.0, 110.0, p.x) * smoothstep(0.0, 50.0, p.x) * smoothstep(60.0, 220.0, p.y) * (1.0 - smoothstep(470.0, 570.0, p.y));
	q.x -= 9.0 * sin(clock * 1.7 - p.y * 0.012) * hair;
	// Raised hand, wagging from the wrist
	q += turned(p, vec2(468.0, 440.0), -0.06 * sin(clock * 2.6)) * soft(p, vec2(470.0, 320.0), vec2(85.0, 150.0));
	// Spark
	vec2 s = q - vec2(498.0, 205.0);
	float grow = 1.0 + 0.28 * sin(clock * 4.0);
	q = vec2(498.0, 205.0) + s / mix(grow, 1.0, smoothstep(30.0, 62.0, length(s)));
	vec3 col = textureLod(TEXTURE, clamp(q / SIZE, vec2(0.001), vec2(0.999)), 0.0).rgb;
	// Mouth: squeezed from below, with plain skin where it was. Kept inside an oval, off the jaw.
	float open = 1.0 - 0.55 * talk * (0.5 + 0.5 * sin(clock * 17.0));
	float inside = 1.0 - smoothstep(0.86, 1.0, length((q - vec2(325.0, 241.0)) / vec2(32.0, 27.0)));
	if (inside > 0.0 && q.y > 218.0 && open < 0.99) {
		float y = 218.0 + (q.y - 218.0) / open;
		vec3 lips = textureLod(TEXTURE, vec2(q.x, min(y, 268.0)) / SIZE, 0.0).rgb;
		vec3 skin = textureLod(TEXTURE, vec2(318.0, 270.0) / SIZE, 0.0).rgb;
		col = mix(col, mix(lips, skin, smoothstep(262.0, 266.0, y)), inside);
	}
	col = swirl(col, q, vec2(302.0, 174.5), vec2(28.0, 29.0), 1.0);
	col = swirl(col, q, vec2(374.5, 192.0), vec2(21.5, 28.0), -1.0);
	// Forge light flickering across the room
	float fire = 0.5 * sin(clock * 9.0) + 0.3 * sin(clock * 14.3 + 1.0) + 0.2 * sin(clock * 23.0);
	col *= 1.0 + 0.09 * fire * smoothstep(380.0, 640.0, p.x);
	COLOR = vec4(col, 1.0);
}
