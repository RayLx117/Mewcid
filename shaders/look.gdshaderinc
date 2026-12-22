// Shared by all the Mewcid shaders.
//
// How the look is made:
//  1. cat.gdshader paints colour patches onto the model, seen only by hidden cameras.
//  2. blocks.gdshader averages that picture into a small one: one pixel per block.
//  3. filter.gdshader draws those blocks over the scene with soft edges.
// Averaging means blocks fade in and out as the model moves; they never pop.

global uniform float block_px;     // size of a block on screen, in pixels
global uniform vec2 block_origin;  // the grid is pinned here, so it follows the cat
global uniform float block_soft;   // 0 crisp block edges, 1 fully blurred
global uniform float fx_time;      // background lines and floor
global uniform float shift_time;   // colour patches
global uniform float brightness;

const float MASK_DEPTH_RANGE = 100.0;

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
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

// Turns a colour's hue without changing how light it looks.
vec3 turn_hue(vec3 c, float angle) {
	const vec3 k = vec3(0.57735);
	float s = sin(angle);
	float co = cos(angle);
	return c * co + cross(k, c) * s + k * dot(k, c) * (1.0 - co);
}

// The mask stores r = distance, g and b = a 7-7-7 bit colour (exact in half floats).
vec3 pack_mask(float dist, vec3 srgb) {
	vec3 q = floor(clamp(srgb, 0.0, 1.0) * 127.0 + 0.5);
	float hi = floor(q.b / 8.0);
	return vec3(dist / MASK_DEPTH_RANGE, (q.r * 16.0 + hi) / 2048.0, (q.g * 8.0 + q.b - hi * 8.0) / 2048.0);
}

vec3 unpack_mask_color(vec3 m) {
	float a = floor(m.g * 2048.0 + 0.5);
	float b = floor(m.b * 2048.0 + 0.5);
	float r = floor(a / 16.0);
	float g = floor(b / 8.0);
	return vec3(r, g, (a - r * 16.0) * 8.0 + b - g * 8.0) / 127.0;
}

// Grid index of the top-left block in the small picture.
vec2 first_block() {
	return floor(-block_origin / block_px);
}

// Soft-edged lookup of the block picture. Returns premultiplied colour and coverage.
vec4 sample_blocks(sampler2D blocks, vec2 pixel) {
	vec2 size = vec2(textureSize(blocks, 0));
	vec2 p = (pixel - block_origin) / block_px - first_block() - 0.5;
	vec2 f = fract(p);
	float s = max(0.5 * block_soft, 0.6 / block_px);
	f = smoothstep(vec2(0.5 - s), vec2(0.5 + s), f);
	return textureLod(blocks, (floor(p) + f + 0.5) / size, 0.0);
}
