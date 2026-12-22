// The Mewcid look, shared by every shader that needs it.
//
// 1. cat.gdshader draws anything "filtered" into a hidden image (the mask).
//    Each mask pixel stores: r = distance from camera, g = kind + colour phase,
//    b = brightness. Black means "nothing filtered here".
// 2. filter_overlay.gdshader (screen) and floor.gdshader (reflection) call
//    sample_filtered(), which snaps to the block grid and turns data into colour.

global uniform float block_px;
global uniform vec2 block_origin;
global uniform float filter_on;
global uniform float fx_time;
global uniform float fx_motion;
global uniform float patch_size;
global uniform float color_spread;
global uniform float color_mix;
global uniform float body_lock;
global uniform float brightness;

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
	return to_linear(mix(colors[i], colors[(i + 1) % 8], smoothstep(0.25, 0.75, fract(x))));
}

// Uneven boxy patches. p is a position on the body, so patches ride along with it.
// Returns (colour phase, brightness).
vec2 color_patch(vec3 p) {
	vec3 q = p / patch_size;
	vec3 cell = floor(q);
	float best = 1e9;
	vec3 best_seed = vec3(0.0);
	vec3 best_hash = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 c = cell + vec3(float(x), float(y), float(z));
				vec3 h = hash33(c + 71.0);
				vec3 seed = c + 0.5 + 0.42 * sin(h * TAU + (fx_time + fx_motion) * (0.6 + h.yzx));
				vec3 d = abs(q - seed) * (0.75 + 0.5 * h.zxy);
				float dist = max(d.x, max(d.y, d.z)); // box distance gives square-ish patches
				if (dist < best) {
					best = dist;
					best_seed = seed;
					best_hash = h;
				}
			}
		}
	}
	vec3 at = mix(best_seed * patch_size, p, 0.4);
	float phase = dot(at, vec3(1.0, 0.75, 0.6)) * color_spread
			+ (best_hash.x - 0.5) * color_mix * 1.6
			+ (fx_time + fx_motion) * 0.06;
	return vec2(phase, 0.55 + 0.35 * best_hash.y);
}

vec3 encode_mask(float view_dist, int kind, float phase, float value) {
	return vec3(view_dist / MASK_DEPTH_RANGE,
			(float(kind) + 0.02 + 0.96 * fract(phase)) * 0.25,
			value);
}

vec2 snap_to_block(vec2 pixel) {
	return (floor((pixel - block_origin) / block_px) + 0.5) * block_px + block_origin;
}

// Returns colour + coverage (0 or 1); view_dist is how far away the filtered thing is.
vec4 decode_mask(vec3 data, float block_noise, out float view_dist) {
	view_dist = data.r * MASK_DEPTH_RANGE;
	if (data.r <= 0.0001) {
		return vec4(0.0);
	}
	if (filter_on < 0.5) {
		return vec4(vec3(1.0), 1.0);
	}
	float k = data.g * 4.0;
	int kind = int(k);
	if (kind == KIND_EYE_WHITE) {
		return vec4(vec3(0.95), 1.0);
	}
	if (kind == KIND_PUPIL) {
		return vec4(vec3(0.03, 0.04, 0.05), 1.0);
	}
	if (kind == KIND_NOSE) {
		return vec4(to_linear(vec3(0.10, 0.22, 0.80)), 1.0);
	}
	vec3 col = palette((fract(k) - 0.02) / 0.96);
	col = mix(col, vec3(0.75, 0.72, 0.8), 0.22 * smoothstep(0.55, 1.0, data.b)); // some patches go pastel
	col *= (0.55 + 0.65 * data.b) * (0.96 + 0.08 * block_noise) * brightness;
	return vec4(col, 1.0);
}
