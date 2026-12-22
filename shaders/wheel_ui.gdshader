// The wheel: a ring of eight places, in the soft blocks everything here is made of.
shader_type canvas_item;

global uniform float shift_time;

uniform vec4 colors[24] : source_color; // three for each place, the top one first, then clockwise
uniform float light[8];                 // 0 empty, 0.5 there, 1 picked
uniform float across = 480.0;           // pixels
uniform float block = 8.0;
uniform float inner = 98.0;
uniform float outer = 222.0;
uniform float there = 1.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float slow(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float many = floor(across / block);
	vec2 cell = floor(UV * many);
	vec2 p = (cell + 0.5) * block - across * 0.5;
	float r = length(p);
	float turn = atan(p.x, -p.y) / (TAU / 8.0);
	int place = int(mod(floor(turn + 0.5) + 8.0, 8.0));
	float side = (0.5 - abs(turn - floor(turn + 0.5))) * TAU / 8.0 * r; // how far to the next place
	float lit = light[place];
	float out_to = outer + block * 2.0 * smoothstep(0.55, 1.0, lit);
	float n = slow(cell * 0.31 + vec2(float(place) * 7.1 + shift_time * 0.09, float(place) * 3.3 - shift_time * 0.05));
	int which = n < 0.42 ? 0 : (n < 0.66 ? 1 : 2);
	vec3 col = colors[place * 3 + which].rgb;
	float grey = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(vec3(grey) * vec3(0.5, 0.55, 0.75), col, mix(0.3, 1.0, lit)) * mix(0.8, 1.15, lit);
	bool rim = r < inner + block || r > out_to - block;
	col = rim ? col * 1.22 + 0.03 : col;
	float a = r > inner && r < out_to ? mix(0.86, 1.0, smoothstep(0.0, 0.4, lit)) : 0.0;
	if (side < block * 0.6) { // a dark line between two places
		col = vec3(0.05, 0.06, 0.12);
		a *= 0.85;
	}
	if (r <= inner) { // the hole, so you can read who it is
		col = vec3(0.05, 0.06, 0.12);
		a = 0.55;
	}
	COLOR = vec4(col, a * there);
}
