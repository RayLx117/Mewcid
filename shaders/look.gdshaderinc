// Shared by all the Mewcid shaders.
//
// Soft things (the cat, sculptures) are made in three steps:
//  1. soft_paint.gdshader paints colour patches on the model, seen only by hidden cameras.
//  2. blocks.gdshader averages that picture into blocks. Every thing has its own grid, sized
//     by its distance and pinned to it, in one shared picture (the atlas).
//  3. soft_draw.gdshader draws each thing's blocks over the scene with soft edges.
// The environment (walls, podiums, floor) has no squares: see solid.gdshader, floor.gdshader.

global uniform float block_soft;   // 0 crisp block edges, 1 fully blurred
global uniform float fx_time;      // background lines and floor
global uniform float shift_time;   // colour patches
global uniform float brightness;
global uniform vec4 look_through;    // who the camera watches (xyz), and how much whatever is in front of it lets you through
global uniform float look_keep;      // metres before it in which soft things stay whole, so it and what it's busy with never fade
global uniform float look_size;      // metres around it that stay in view
global uniform float clear_air;    // 1 shows far things as clearly as near ones: for looking at the whole world from above
global uniform float dull_color;   // how much colour the dullest things keep
global uniform float dull_light;   // how bright the dullest things are

const uint LAYER_WHITE = 4u;        // see scripts/block_filter.gd
const uint LAYER_MIRROR_ONLY = 16u;
const uint LAYER_PORTRAIT = 512u;    // a camera that takes a picture of something: nothing gets out of its way
const float MASK_DEPTH_RANGE = 100.0;
const int SOLID_ID = 63;            // marks solid things in the mirrored picture
const vec3 BACKDROP = vec3(0.0085, 0.0162, 0.0405);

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

// vivid 1 is full glowing colour, 0 is a faded, darker gray that still has a little colour.
vec3 apply_vivid(vec3 c, float vivid) {
	float light = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 gray = vec3(mix(0.62, light, 0.55)) * vec3(0.97, 0.99, 1.06);
	return mix(gray, c, mix(dull_color, 1.0, vivid)) * mix(dull_light, 1.0, vivid);
}

// Far things sink into the background colour.
float haze(float dist) {
	return smoothstep(22.0, 70.0, dist) * 0.9 * (1.0 - clear_air);
}

// What is right in your face, whatever it is.
float in_your_face(vec3 at, vec3 eye) {
	return look_through.w <= 0.0 ? 0.0 : (1.0 - smoothstep(1.2, 2.2, length(at - vec3(eye.x, abs(eye.y), eye.z)))) * look_through.w;
}

// How much of something at this spot is let through, so you still see who the camera watches: a cone that starts as a
// round just big enough for them and gets wider toward the camera, so nothing in between is left, least of all right in
// your face. Walls beside them stay. 0 is untouched. A few multiplications, nothing is sorted.
float in_the_way(vec3 at, vec3 eye, float keep) {
	if (look_through.w <= 0.0) {
		return 0.0;
	}
	eye.y = abs(eye.y); // the floor mirrors only what is there
	vec3 to = eye - look_through.xyz;
	float far = length(to);
	vec3 way = to / max(far, 0.01);
	vec3 v = at - look_through.xyz;
	float before = dot(v, way); // metres in front of them
	float off = length(v - way * before);
	float wide = look_size + max(before, 0.0) * 0.9;
	float open = (1.0 - smoothstep(wide, wide + 0.7, off)) * smoothstep(keep, keep + 0.45, before);
	open = max(open, 1.0 - smoothstep(1.2, 2.2, length(at - eye)));
	return open * look_through.w;
}

// Which pixels stay when something is partly let through: 4 by 4 even steps. screen_finish.gdshader finds this pattern
// and smooths it away, so what's left is a soft fade, and everything is still drawn as solid.
float even_steps(vec2 pixel) {
	uvec2 p = uvec2(pixel) & uvec2(3u);
	uint x = p.x ^ p.y;
	return (float(((x & 1u) << 3u) | ((p.y & 1u) << 2u) | ((x & 2u)) | ((p.y & 2u) >> 1u)) + 0.5) / 16.0;
}

bool lets_through(float open, vec2 pixel, uint layers) {
	return (layers & LAYER_PORTRAIT) == 0u && open > ((layers & LAYER_MIRROR_ONLY) != 0u ? 0.5 : even_steps(pixel));
}

// The hidden pictures store r = distance, and in g and b a 6-6-6 bit colour plus a 6-bit
// id saying which thing it is. Each channel carries 12 bits as a half-float bit pattern,
// spaced three apart so that a rounding error of one can't change the value.
float bits_to_half(uint n) {
	return unpackHalf2x16(n * 3u + 1537u).x;
}

uint half_to_bits(float x) {
	return (max(packHalf2x16(vec2(x, 0.0)) & 0xFFFFu, 1536u) - 1536u) / 3u;
}

vec3 pack_mask(float dist, vec3 srgb, int id) {
	uvec3 q = uvec3(clamp(srgb, 0.0, 1.0) * 63.0 + 0.5);
	return vec3(dist / MASK_DEPTH_RANGE, bits_to_half((q.r << 6u) | q.g), bits_to_half((q.b << 6u) | uint(id)));
}

int mask_id(vec3 m) {
	return m.r > 0.0 ? int(half_to_bits(m.b) & 63u) : 0;
}

vec3 mask_color(vec3 m) {
	uint rg = half_to_bits(m.g);
	return vec3(uvec3(rg >> 6u, rg & 63u, half_to_bits(m.b) >> 6u)) / 63.0;
}

// Soft-edged lookup of one thing's blocks. Returns premultiplied colour and coverage.
// grid: xy = where the grid is pinned (pixels), z = block size (pixels)
// cell: xy = corner in the atlas, zw = size; first: grid index of the corner block
vec4 sample_blocks(sampler2D atlas, vec2 pixel, vec4 grid, vec4 cell, vec2 first) {
	vec2 p = (pixel - grid.xy) / grid.z - first - 0.5;
	if (p.x < 0.0 || p.y < 0.0 || p.x > cell.z - 1.0 || p.y > cell.w - 1.0) {
		return vec4(0.0);
	}
	vec2 f = fract(p);
	float s = max(0.5 * block_soft, 0.6 / grid.z);
	f = smoothstep(vec2(0.5 - s), vec2(0.5 + s), f);
	return textureLod(atlas, (cell.xy + floor(p) + f + 0.5) / vec2(textureSize(atlas, 0)), 0.0);
}

// How much of a reflection is left. Close to where a thing stands it's clear, higher up it gets lost, like on a
// polished floor instead of a mirror. eye: how high the camera is. spot, thing: how far away the floor and the thing
// seen in it are, both straight ahead.
float gloss(float eye, float spot, float thing) {
	float height = max(eye * (thing / max(spot, 0.01) - 1.0), 0.0);
	return mix(1.0, 0.22, smoothstep(0.0, 2.8, height));
}
