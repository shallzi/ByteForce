shader_type spatial;

uniform vec3 stone_a : source_color = vec3(0.56, 0.56, 0.66);
uniform vec3 stone_b : source_color = vec3(0.47, 0.44, 0.52);
uniform vec3 stone_c : source_color = vec3(0.6, 0.52, 0.48);
uniform vec3 gap_color : source_color = vec3(0.2, 0.2, 0.3);
uniform vec3 snow_color : source_color = vec3(0.86, 0.89, 0.98);
uniform vec2 zone_size = vec2(3.0, 20.0);
uniform float stone_size = 0.42;
uniform float edge_snow = 0.55;
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_local;
varying vec3 v_world;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

vec3 voronoi(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 best_cell = vec2(0.0);
	vec2 best_offset = vec2(0.0);
	float best = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g) * 0.75 + 0.125;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < best) {
				best = d;
				best_offset = r;
				best_cell = n + g;
			}
		}
	}
	float edge = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(n + g) * 0.75 + 0.125;
			vec2 r = g + o - f;
			if (dot(best_offset - r, best_offset - r) > 0.00001) {
				edge = min(edge, dot(0.5 * (best_offset + r), normalize(r - best_offset)));
			}
		}
	}
	return vec3(edge, hash2(best_cell * 1.7).x, hash2(best_cell * 3.1).y);
}

void vertex() {
	v_local = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz / stone_size;
	vec3 v = voronoi(p * vec2(1.0, 1.25));
	vec4 broad = texture(paint_noise, v_world.xz * 0.06);
	vec4 fine = texture(paint_noise, v_world.xz * 0.35);
	v_brush = 0.5 + (broad.r - 0.5) * 0.5;
	vec3 stone = v.y < 0.4 ? stone_a : (v.y < 0.75 ? stone_b : stone_c);
	stone *= mix(0.88, 1.08, v.z);
	stone *= mix(0.92, 1.06, fine.r);
	float dome = smoothstep(0.0, 0.18, v.x);
	stone *= mix(0.78, 1.05, dome);
	float gap = 1.0 - smoothstep(0.035, 0.07, v.x);
	vec3 gap_fill = mix(gap_color, snow_color * 0.85, step(0.55, broad.g));
	vec3 color = mix(stone, gap_fill, gap);
	float dust = smoothstep(0.6, 0.8, broad.b * 0.7 + fine.g * 0.4) * (1.0 - dome * 0.5);
	color = mix(color, snow_color, dust * 0.65);
	vec2 d = zone_size * 0.5 - abs(v_local.xz);
	float to_edge = min(d.x, d.y);
	float ragged = edge_snow * (0.3 + broad.r * 0.9 + fine.b * 0.3);
	if (to_edge < ragged * 0.55) {
		discard;
	}
	float covered = 1.0 - smoothstep(ragged * 0.55, ragged + 0.1, to_edge);
	color = mix(color, snow_color, covered * 0.85);
	ALBEDO = color;
	float glint = smoothstep(0.88, 0.97, fine.a) * dust;
	EMISSION = vec3(0.85, 0.95, 1.0) * glint * 0.6;
}

