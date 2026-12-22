// Colours and settings shared by all the Mewcid shaders.

global uniform float block_px;    // row height of the glitch smears, in pixels
global uniform vec2 block_origin;
global uniform float fx_time;     // background lines and floor
global uniform float square_time; // squares fading, sliding and drifting in colour
global uniform float color_spread;
global uniform float color_mix;
global uniform float brightness;

// Render layers, matching scripts/main.gd.
const uint LAYER_WHITE = 4u;
const uint LAYER_MIRROR = 16u; // only the mirror camera has this one

const float MASK_DEPTH_RANGE = 100.0;

const int KIND_FUR = 0;
const int KIND_EYE_WHITE = 1;
const int KIND_PUPIL = 2;
const int KIND_NOSE = 3;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 to_linear(vec3 c) {
	return pow(c, vec3(2.2));
}

// Looping palette picked from the reference picture. phase 0..1 goes once round.
vec3 palette(float phase) {
	const vec3 colors[8] = {
		vec3(0.27, 0.42, 0.86), // blue
		vec3(0.42, 0.87, 0.90), // cyan
		vec3(0.68, 0.88, 0.45), // green
		vec3(0.94, 0.87, 0.45), // yellow
		vec3(0.93, 0.43, 0.27), // orange
		vec3(0.90, 0.42, 0.62), // pink
		vec3(0.71, 0.30, 0.79), // purple
		vec3(0.86, 0.62, 0.93)  // lavender
	};
	float x = fract(phase) * 8.0;
	int i = int(x) % 8;
	return to_linear(mix(colors[i], colors[(i + 1) % 8], smoothstep(0.2, 0.8, fract(x))));
}

// Colour fill under the squares, from a mask pixel (see cat.gdshader).
vec3 fill_color(vec3 mask) {
	return palette(mask.g) * brightness * 0.9;
}

// Smooth rainbow running across the resting body.
float body_phase(vec3 body_pos) {
	return dot(body_pos, vec3(1.0, 0.75, 0.6)) * color_spread + square_time * 0.02;
}
