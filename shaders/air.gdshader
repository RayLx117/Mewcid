// Small soft bits in the air over a thing. Where each one is follows from the time alone. See scripts/air.gd.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

uniform int way = 0;           // fall, rise, spout, burst, swirl, drift, band
uniform vec3 color0 : source_color = vec3(1.0);
uniform vec3 color1 : source_color = vec3(1.0);
uniform vec3 color2 : source_color = vec3(1.0);
uniform float grain = 0.06;    // metres
uniform float drawn_out = 1.0; // longer than wide, along its way
uniform float glow = 0.0;
uniform float wide = 1.0;      // of the thing below, from its middle
uniform float high = 1.0;
uniform float seed = 0.0;
uniform float much = 1.0;

const float MANY = 64.0;

varying vec3 paint;
varying float far;
varying float light;
varying float rise;

vec3 place(float i, float t, vec3 h, out float size) {
	float around = h.y * TAU;
	vec2 out_ = vec2(cos(around), sin(around));
	vec3 p = vec3(0.0);
	size = 1.0;
	if (way == 0) { // fall
		float top = high + 1.9;
		p = vec3(out_ * sqrt(h.z) * wide * 1.35, 0.0).xzy;
		p.y = mix(top, 0.02, t);
		float loose = clamp(1.6 - drawn_out, 0.0, 1.0);
		p.xz += vec2(sin(t * 9.0 + h.x * 40.0), cos(t * 7.0 + h.z * 40.0)) * 0.16 * loose;
		size = smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.94, t);
	} else if (way == 1) { // rise
		p.y = high * 0.85 + t * 1.9;
		p.xz = out_ * (0.12 + t * 0.55) * sqrt(h.z) * wide + vec2(sin(t * 5.0 + h.x * 30.0), cos(t * 4.0 + h.z * 30.0)) * 0.13 * t;
		size = smoothstep(0.0, 0.15, t) * (1.0 - t);
	} else if (way == 2) { // spout
		float up = 1.5 + 0.5 * h.z;
		p.y = high * 0.95 + up * 4.0 * t * (1.0 - t) - t * t * high * 0.9;
		p.xz = out_ * t * (0.45 + 0.5 * h.z) * (0.5 + wide * 0.6);
		size = smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.8, t);
	} else if (way == 3) { // burst, a third of them at a time
		float up = h.z * 2.0 - 1.0;
		vec3 dir = vec3(out_ * sqrt(1.0 - up * up), up).xzy;
		float third = mod(i, 3.0);
		vec3 mid = vec3(sin(third * 2.1 + seed) * 0.8, high + 1.5 + third * 0.35, cos(third * 2.6 + seed) * 0.8);
		p = mid + dir * 0.95 * (1.0 - exp(-5.0 * t)) - vec3(0.0, 0.55 * t * t, 0.0);
		size = smoothstep(0.0, 0.05, t) * pow(1.0 - t, 0.7) * step(t, 0.99);
	} else if (way == 4) { // swirl
		float r = wide * (0.85 + 0.55 * h.z);
		float a = around + (t + floor(h.x * 2.0)) * TAU;
		p = vec3(cos(a) * r, high * (0.25 + 0.95 * h.x) + sin(a * 2.0 + h.z * 6.0) * 0.18, sin(a) * r);
	} else if (way == 5) { // drift
		float a = t * TAU;
		p = vec3(out_ * (0.5 + h.z) * wide, 0.0).xzy;
		p += vec3(sin(a + h.x * 6.0) * 0.35, 0.35 + h.x * (high + 0.7) + sin(a * 2.0 + h.z * 6.0) * 0.14, cos(a + h.y * 6.0) * 0.35);
		size = 0.25 + 0.75 * smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(a * 5.0 + h.z * 40.0));
	} else { // band: a curtain, sixteen across and four deep
		float x = mod(i, 32.0) / 31.0;
		float row = floor(i / 32.0);
		p.x = (x - 0.5) * (wide * 2.0 + 1.6);
		p.z = sin(x * 5.0 + fx_time * 0.5 + row * 1.7) * 0.4 + (row - 0.5) * 0.7;
		p.y = high + 1.45 + sin(x * 7.0 - fx_time * 0.7 + row * 2.0) * 0.16 + row * 0.2;
		size = smoothstep(0.0, 0.18, x) * smoothstep(1.0, 0.82, x);
	}
	return p;
}

void vertex() {
	float i = float(INSTANCE_ID);
	vec3 h = hash33(vec3(i + 1.0, seed + 3.0, i * 0.37 + 7.0));
	float speed = way == 0 ? mix(0.22, 0.9, clamp((drawn_out - 1.0) / 5.0, 0.0, 1.0)) : (way == 2 ? 0.6 : (way == 3 ? 0.33 : (way == 1 ? 0.3 : (way == 4 ? 0.13 : 0.05))));
	float start = way == 3 ? mod(i, 3.0) / 3.0 : h.x;
	float t = fract(fx_time * speed * (way == 3 ? 1.0 : 0.8 + 0.4 * h.z) + start);
	if (way == 3) { // every burst goes another way
		h = hash33(vec3(i + 1.0, seed + floor(fx_time * speed + start), 5.0));
	}
	float size;
	float later;
	vec3 at = place(i, t, h, size);
	vec3 along = place(i, min(t + 0.01, 1.0), h, later) - at;
	float shown = step((i + 0.5) / MANY, much) * size;
	if (way == 6) {
		shown = size * much;
	}
	vec3 box = vec3(grain * (0.75 + 0.5 * h.z)) * shown;
	vec3 up = length(along) > 0.0001 ? normalize(along) : vec3(0.0, 1.0, 0.0);
	if (way == 6) {
		up = vec3(0.0, 1.0, 0.0);
		box = vec3((wide * 2.0 + 1.6) / 30.0, (0.85 + 0.3 * sin(i * 0.35 + fx_time * 0.6)) * shown, 0.03);
	} else {
		box.y *= drawn_out;
	}
	float up_there = VERTEX.y + 0.5; // 0 at the bottom of a bit, 1 at its top
	vec3 side = normalize(abs(up.y) < 0.95 ? cross(up, vec3(0.0, 1.0, 0.0)) : vec3(1.0, 0.0, 0.0));
	// Flat things tumble.
	if (drawn_out < 0.9) {
		float a = fx_time * (1.0 + h.x) + h.y * TAU;
		up = normalize(vec3(sin(a), 1.2, cos(a * 0.8)));
		side = normalize(cross(up, vec3(0.3, 0.1, 1.0)));
	}
	VERTEX = at + side * VERTEX.x * box.x + up * VERTEX.y * box.y + cross(side, up) * VERTEX.z * box.z;
	paint = h.x < 0.45 ? color0 : (h.x < 0.75 ? color1 : color2);
	if (way == 6) {
		paint = mix(mix(color0, color1, smoothstep(0.1, 0.6, mod(i, 32.0) / 31.0)), color2, smoothstep(0.55, 1.0, mod(i, 32.0) / 31.0 + floor(i / 32.0) * 0.2));
		// Bright along the lower edge, gone toward the top.
		light = 0.34 + 0.12 * sin(i * 0.5 - fx_time);
		rise = up_there;
	}
	if (way != 6) {
		light = 1.0;
		rise = 0.0;
	}
	far = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float shows = light * pow(clamp(1.0 - rise, 0.0, 1.0), 1.4) * (way == 6 ? smoothstep(0.0, 0.12, rise) : 1.0);
	ALBEDO = mix(BACKDROP, paint * (1.0 + glow) * brightness, shows * (1.0 - haze(far)));
}
