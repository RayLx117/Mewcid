// Put this on soft things. The normal camera sees them plain white to gray (filter off);
// the hidden cameras see it painted with overlapping, slowly shifting patches.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

const int MAX_PATCHES = 20;

instance uniform float vivid : hint_range(0.0, 1.0) = 1.0;
instance uniform int thing_id = 0;
instance uniform float placed = 1000000.0; // cubes that are there already, for something with a fine skin that is being built
instance uniform vec4 tint = vec4(0.0); // the cat's mood; a is how strong
uniform bool dark = false; // pupils
uniform bool cube_colors = false; // colours come from the mesh, one per cube
// From mesh space to this part's paint box, where each side is at -1 or 1.
uniform mat4 to_paint = mat4(1.0);
uniform vec3 paint_size = vec3(1.0); // half size of the paint box, in metres
uniform vec3 base_color = vec3(1.0);
uniform int patch_count = 0;
uniform vec3 patch_center[MAX_PATCHES];
uniform vec3 patch_half[MAX_PATCHES];
uniform vec3 patch_color[MAX_PATCHES];
uniform float seed = 0.0;

global uniform float color_drift;
global uniform float patch_wander;

varying vec3 paint_pos;
varying vec3 world_normal;
varying float view_dist;
varying vec3 spot_seen;
varying vec4 cube_color; // how it's seen is in the fourth: 1 a thing, 0.94 a piece of somebody, 0.69 wanders, 0.44 glows, 0.19 goes through every color
varying vec3 metres_pos;

void vertex() {
	if (UV.x >= placed) {
		VERTEX = vec3(0.0);
	}
	spot_seen = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint_pos = (to_paint * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cube_color = COLOR;
	metres_pos = VERTEX;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

vec3 drift(vec3 c, float id, float along) {
	// Starts at the painted colour; every patch then swings at its own slow pace.
	vec2 pace = (vec2(fract(id * 0.618), fract(id * 0.414)) - 0.5) * 0.5;
	pace += sign(pace) * 0.1;
	float a = sin(shift_time * pace.x) + 0.6 * sin(shift_time * pace.y);
	return turn_hue(c, a * color_drift + along * 0.16);
}

// Cubes keep their own colour; whole patches of them drift together.
vec3 paint_cubes() {
	vec3 patch_id = floor(metres_pos / 0.37 + seed);
	vec3 col = drift(cube_color.rgb, seed + hash12(patch_id.xy + patch_id.z * 7.0) * 40.0, 0.0);
	float tone = sin(shift_time * 0.3 + hash12(patch_id.zy + patch_id.x * 5.0) * TAU);
	if (cube_color.a < 0.97 && cube_color.a > 0.87) { // somebody, not a thing: a face stays a face
		col = mix(cube_color.rgb, col, 0.22);
	} else if (cube_color.a < 0.87) {
		if (cube_color.a > 0.62) {
			col = turn_hue(cube_color.rgb, 0.75 * sin(shift_time * 0.6 + metres_pos.y * 7.0 + metres_pos.x * 3.0));
		} else if (cube_color.a > 0.37) {
			col = mix(cube_color.rgb * 1.25, vec3(1.0), 0.22 + 0.16 * sin(shift_time * 1.3));
		} else {
			float bright = max(max(cube_color.r, cube_color.g), cube_color.b);
			float a = shift_time * 0.5 + metres_pos.y * 5.0 + metres_pos.x * 2.0;
			col = bright * (0.62 + 0.38 * cos(a + vec3(0.0, 2.094, 4.189)));
		}
	}
	return col * (1.0 + tone * 0.06);
}

vec3 paint() {
	vec3 metres = paint_pos * paint_size;
	// Shift whole rows and columns a little, so patch borders are clean stair steps.
	float across = metres.x - metres.z;
	float row = hash12(vec2(floor(metres.y / 0.13 + seed), seed + 3.0)) - 0.5;
	float column = hash12(vec2(floor(across / 0.17 + seed), seed + 8.0)) - 0.5;
	float step_size = min(0.1, min(paint_size.x, paint_size.y) * 0.45);
	vec3 p = (metres + vec3(row, column, row) * step_size) / paint_size;

	vec3 col = drift(base_color, seed, p.y);
	for (int i = 0; i < patch_count; i++) {
		float id = seed + float(i) * 1.7 + 1.0;
		vec3 wander = sin(shift_time * vec3(0.23, 0.29, 0.21) + id * vec3(3.1, 4.7, 2.3)) * patch_wander / paint_size;
		vec3 grow = 1.0 + 0.1 * sin(shift_time * vec3(0.27, 0.17, 0.2) + id * vec3(1.3, 2.9, 5.3)) * vec3(1.0);
		vec3 d = (abs(p - patch_center[i] - wander) - patch_half[i] * grow) * paint_size;
		float outside = max(d.x, max(d.y, d.z));
		float cover = smoothstep(0.012, -0.012, outside);
		// Patches are almost solid, so a little of what's underneath mixes in.
		cover *= 0.93 + 0.07 * sin(shift_time * 0.37 + id * 6.0);
		vec3 local = (p - patch_center[i]) / max(patch_half[i], vec3(0.01));
		col = mix(col, drift(patch_color[i], id, clamp(local.y, -1.0, 1.0)), cover);
	}

	// Faint larger squares of light and shade that fade in and out on top.
	vec3 h = hash33(vec3(floor(across / 0.23 + 0.31 + seed), floor(metres.y / 0.23 + 0.31 + seed), 9.0));
	float tone = sin(shift_time * mix(0.25, 0.5, h.x) + h.y * TAU);
	col = mix(col, tone > 0.0 ? mix(col, vec3(1.0), 0.45) : col * 0.72, abs(tone) * 0.2 * step(0.5, h.z));
	return mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 1.16);
}

void fragment() {
	if (lets_through(in_the_way(spot_seen, CAMERA_POSITION_WORLD, look_keep), FRAGCOORD.xy, 0u)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float shade = 0.96 + 0.06 * n.y;
	if ((CAMERA_VISIBLE_LAYERS & LAYER_WHITE) != 0u) {
		float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		ALBEDO = dark ? vec3(0.03) : vec3(mix(0.62, 1.15, facing)) * mix(0.3, 1.0, vivid);
	} else {
		vec3 col = (cube_colors ? paint_cubes() : (patch_count == 0 ? base_color : paint())) * shade;
		float light = dot(col, vec3(0.3, 0.55, 0.15));
		col = mix(col, tint.rgb * (0.3 + light * 0.9), tint.a);
		col = apply_vivid(col, vivid);
		// Things without a number are far away: drawn directly, without blocks.
		ALBEDO = thing_id > 0 ? pack_mask(view_dist, col, thing_id)
				: mix(to_linear(col) * brightness, BACKDROP, haze(view_dist));
	}
}
