// What the raccoon builds: many plain blocks in one go. Quiet like the rest of the environment, see solid.gdshader.
// Each block brings its own color (COLOR) and how light it is, how much it shines and whether it's part of
// the roof (INSTANCE_CUSTOM).
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/look.gdshaderinc"

instance uniform float ghost = 0.0;  // 1 is only an idea

uniform vec3 set_of_colors[6]; // what the light goes through when somebody chose the colors, see WayLook.paint
uniform int set_many = 0;

instance uniform float grand = 0.0;  // so big that one still sees it from the other end of the city

varying vec3 local_pos;
varying vec3 half_size;
varying vec3 local_normal;
varying vec3 world_normal;
varying vec3 world_pos;
varying float view_dist;
varying flat vec4 about; // shade, lamp, cover, seed
varying flat vec3 tint;

// From one chosen color to the next, and round again. Nothing in between that nobody asked for, or hardly.
vec3 through_the_set(float at) {
	if (set_many < 1) {
		return turn_hue(vec3(1.0, 0.16, 0.3), at * TAU);
	}
	float x = fract(at) * float(set_many);
	int i = int(x);
	return mix(set_of_colors[i % 6], set_of_colors[(i + 1) % max(set_many, 1)], smoothstep(0.3, 0.9, fract(x)));
}

void vertex() {
	if (INSTANCE_CUSTOM.z > 3.5 && INSTANCE_CUSTOM.z < 9.5) {
		// A wheel: it turns around its own middle, all of its parts together.
		vec2 wide = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
		float turned = TIME * INSTANCE_CUSTOM.w;
		mat2 turn = mat2(vec2(cos(turned), sin(turned)), vec2(-sin(turned), cos(turned)));
		VERTEX.xy = turn * (VERTEX.xy * wide) / wide;
		NORMAL.xy = turn * NORMAL.xy;
	}
	half_size = 0.5 * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_pos = VERTEX * 2.0 * half_size;
	local_normal = NORMAL;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	about = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
}

void fragment() {
	if (lets_through(in_the_way(world_pos, CAMERA_POSITION_WORLD, 0.5) * smoothstep(0.2, 0.3, world_pos.y), FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS)) {
		discard;
	}
	bool mirrored = (CAMERA_VISIBLE_LAYERS & LAYER_MIRROR_ONLY) != 0u;
	vec3 n = normalize(world_normal);
	vec3 a = abs(local_normal);
	float about_lamp = 0.0;
	float light = 0.76 + 0.26 * n.y + 0.13 * dot(n, normalize(vec3(-0.7, 0.0, 0.6)));
	light *= mix(0.82, 1.0, smoothstep(0.0, 0.9, world_pos.y));
	light += grand * 0.1 * dot(n, vec3(-0.55, 0.0, 0.83)); // its sides are as different as day and evening, so one sees its shape
	vec3 col = tint * mix(0.5, 1.12, about.x);
	bool whole = about.z > 0.4 && about.z < 0.6; // part of one big surface: nobody may see where one piece ends
	if (!whole) {
		col = turn_hue(col, (hash12(vec2(about.w, 3.0)) - 0.5) * 0.16) * (0.965 + 0.07 * hash12(vec2(about.w, 9.0)));
	}
	float shines = about.y;
	if (about.z > 9.5) {
		// Light that lives: still, breathing, running along, all the colors, or like fire. See way_look.gd.
		float how = floor(about.z + 0.004) - 10.0;
		float pace = 0.15 + fract(about.z + 0.004) * 4.0;
		float on = 1.0;
		col = tint;
		if (how > 4.5) {
			col = through_the_set(about.w + TIME * pace * 0.12);
		} else if (how > 3.5) {
			float beat = TIME * (3.0 + pace * 6.0) + about.w * 57.0;
			on = 0.6 + 0.4 * mix(hash12(vec2(floor(beat), about.w)), hash12(vec2(floor(beat) + 1.0, about.w)), smoothstep(0.0, 1.0, fract(beat)));
		} else if (how > 2.5) {
			col = turn_hue(vec3(1.0, 0.16, 0.3), (about.w + TIME * pace * 0.12) * TAU);
		} else if (how > 1.5) {
			float wave = fract(about.w - TIME * pace * 0.4);
			on = 0.4 + 0.6 * smoothstep(0.55, 1.0, wave) + 0.2 * smoothstep(0.12, 0.0, wave);
		} else if (how > 0.5) {
			on = 0.68 + 0.32 * sin(TIME * (0.4 + pace * 1.6) + about.w * TAU);
		}
		col *= on * mix(0.6, 1.1, about.x) * mix(1.0, light, 0.45);
		about_lamp = 2.4 * about.y * on;
	} else if (about.z > 2.5 && about.z < 3.5) {
		// A floor that moves: slats, and arrows that say which way. Their color comes along as a number, see movers.gd
		shines = 0.0;
		vec3 points = about.y < 0.01 ? vec3(1.0, 0.86, 0.62) : turn_hue(vec3(1.0, 0.24, 0.34), about.y * TAU);
		if (about.z > 3.3) {
			points = through_the_set(dot(world_pos.xz, vec2(0.06)) + TIME * 0.06);
		} else if (about.z > 3.1) {
			points = turn_hue(vec3(1.0, 0.16, 0.3), (dot(world_pos.xz, vec2(0.06)) + TIME * 0.06) * TAU);
		}
		if (dot(tint, vec3(0.3, 0.6, 0.1)) > 0.55) {
			points *= 0.5;
		}
		col *= light;
		if (a.y > 0.5) {
			float many = max(floor(half_size.z * 2.0 / 0.85 + 0.5), 1.0);
			float along = (local_pos.z / half_size.z * 0.5 + 0.5) * many - TIME * about.w * many / (half_size.z * 2.0);
			float across = abs(local_pos.x) / half_size.x;
			float near = smoothstep(26.0, 8.0, view_dist);
			float slat = abs(fract(along * 4.0) - 0.5);
			col *= 1.0 - 0.2 * near * smoothstep(0.36, 0.46, slat);
			float arrow = abs(fract(along + across * 0.42) - 0.5);
			float soft = fwidth(along) + 0.02;
			float on = (1.0 - smoothstep(0.1, 0.1 + soft, arrow)) * (1.0 - smoothstep(0.6, 0.66, across)) * smoothstep(0.7, 0.2, soft);
			col = mix(col, points, on * 0.78);
			about_lamp = on * 0.6;
		}
	} else if (about.z > 1.5 && about.z < 2.5) {
		// Small windows all over it, in rows as high as somebody is. Nobody made them one by one.
		vec2 on = a.x > 0.5 ? local_pos.zy : local_pos.xy;
		vec2 room = a.x > 0.5 ? half_size.zy : half_size.xy;
		if (a.y < 0.5 && room.x > 0.7) {
			vec2 count = max(floor(room * 2.0 / vec2(1.05, 1.5)), 1.0);
			vec2 at = (on / room * 0.5 + 0.5) * count;
			vec2 which = floor(at);
			vec2 off = abs(fract(at) - 0.5);
			vec2 soft = fwidth(at) + 0.02;
			vec2 inside = 1.0 - smoothstep(vec2(0.26, 0.3) - soft, vec2(0.26, 0.3) + soft, off);
			float pane = inside.x * inside.y * smoothstep(1.4, 0.4, max(soft.x, soft.y));
			float who = hash12(which + about.w * 7.0);
			float lit = step(0.62, who) * (0.75 + 0.25 * sin(shift_time * 0.05 + who * 40.0));
			vec3 glass = mix(tint * 0.24, vec3(1.0, 0.82, 0.55) * (0.75 + 0.3 * who), lit);
			col = mix(col * light, glass, pane);
			about_lamp = pane * lit;
		} else {
			col *= light;
		}
	} else {
		col *= mix(light, 1.0, about.y);
	}
	vec3 to_edge = half_size - abs(local_pos) + step(0.5, a) * 100.0;
	float d = min(to_edge.x, min(to_edge.y, to_edge.z));
	float line = whole ? 0.0 : 1.0 - smoothstep(0.006, 0.02 + fwidth(d), d);
	col = mix(col, vec3(0.85, 0.88, 1.0), line * 0.13 * smoothstep(16.0, 3.0, view_dist) * (1.0 - shines));
	if (ghost > 0.0) {
		// Only the edges, and a flicker.
		float there = 0.5 + 0.5 * sin(shift_time * (0.7 + hash12(vec2(about.w, 1.0))) + about.w);
		if (line < 0.35 && hash12(floor(FRAGCOORD.xy / 2.0)) > 0.1 * ghost || there > 0.4 + 0.6 * ghost) {
			discard;
		}
		col = mix(col, vec3(0.6, 0.85, 1.0), 0.6);
	}
	if (mirrored) {
		if (ghost > 0.0) {
			discard;
		}
		ALBEDO = pack_mask(view_dist, col, SOLID_ID);
	} else {
		// What is that big stands in the haze like a mountain, and its lamps shine through.
		float gone = mix(haze(view_dist), smoothstep(25.0, 210.0, view_dist) * 0.72 * (1.0 - clear_air), grand);
		gone *= 1.0 - 0.6 * grand * max(shines, about_lamp);
		ALBEDO = mix(to_linear(col) * (1.0 + max(shines, about_lamp) * 0.25), BACKDROP, gone);
	}
}
