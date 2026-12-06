shader_type spatial;

uniform int pattern = 0;
uniform vec3 color_a : source_color = vec3(0.62, 0.42, 0.26);
uniform vec3 color_b : source_color = vec3(0.5, 0.33, 0.2);
uniform vec3 grout_color : source_color = vec3(0.2, 0.12, 0.08);
uniform vec3 accent_color : source_color = vec3(0.96, 0.74, 0.26);
uniform float tile_size = 1.0;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 view_axis = vec2(0.7071, 0.7071);
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_local;
varying vec3 v_world;

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

float edge_line(vec2 f, vec2 size, float width) {
	vec2 d = min(f, size - f);
	return 1.0 - smoothstep(width * 0.5, width, min(d.x, d.y));
}

vec4 planks(vec2 p, out float grain) {
	float width = 0.6 * tile_size;
	float board = 3.2 * tile_size;
	float column = floor(p.x / width);
	float offset = hash(vec2(column, 3.0)) * board;
	float row = floor((p.y + offset) / board);
	vec2 f = vec2(p.x - column * width, p.y + offset - row * board);
	float id = hash(vec2(column, row));
	grain = texture(paint_noise, vec2(p.x * 1.8, p.y * 0.12) + id).g;
	float line = edge_line(f, vec2(width, board), 0.035);
	return vec4(id, line, f.x / width, f.y / board);
}

vec4 herringbone(vec2 p, out float grain) {
	float w = 0.22 * tile_size;
	vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678 / w;
	float n = 4.0;
	float s = (q.x + q.y) * 0.5;
	float t = (q.x - q.y) / (2.0 * n);
	vec2 base = floor(vec2(s, t));
	for (int ds = -2; ds <= 1; ds++) {
		for (int dt = -1; dt <= 1; dt++) {
			vec2 cell = base + vec2(float(ds), float(dt));
			vec2 origin = vec2(cell.x + n * cell.y, cell.x - n * cell.y);
			vec2 h = q - origin;
			if (h.x >= 0.0 && h.x < n && h.y >= 0.0 && h.y < 1.0) {
				float id = hash(cell * vec2(1.0, 7.0));
				grain = texture(paint_noise, vec2(h.x * 0.25, h.y * 1.5) * 0.6 + id).g;
				return vec4(id, edge_line(h, vec2(n, 1.0), 0.09), h.x / n, h.y);
			}
			vec2 v = q - origin - vec2(n, 1.0 - n);
			if (v.x >= 0.0 && v.x < 1.0 && v.y >= 0.0 && v.y < n) {
				float id = hash(cell * vec2(5.0, 3.0) + 0.5);
				grain = texture(paint_noise, vec2(v.x * 1.5, v.y * 0.25) * 0.6 + id).g;
				return vec4(id, edge_line(v, vec2(1.0, n), 0.09), v.y / n, v.x);
			}
		}
	}
	grain = 0.5;
	return vec4(0.5, 0.0, 0.5, 0.5);
}

vec4 tiles(vec2 p) {
	float size = tile_size;
	vec2 cell = floor(p / size);
	vec2 f = p - cell * size;
	float id = hash(cell);
	return vec4(id, edge_line(f, vec2(size), 0.05), f / size);
}

void vertex() {
	v_local = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_local.xz;
	vec4 broad = texture(paint_noise, v_world.xz * 0.035);
	vec4 fine = texture(paint_noise, v_world.xz * 0.21 + vec2(0.37, 0.11));
	v_brush = 0.5 + (broad.r - 0.5) * 0.5;
	vec3 color = color_a;
	float grain = 0.5;
	float sheen_mask = 0.0;
	if (pattern == 0) {
		vec4 b = planks(p, grain);
		color = mix(color_a, color_b, step(0.5, b.x)) * mix(0.9, 1.08, b.x);
		color *= mix(0.86, 1.12, grain);
		color = mix(color, grout_color, b.y);
	} else if (pattern == 1) {
		vec4 b = herringbone(p, grain);
		color = mix(color_a, color_b, smoothstep(0.3, 0.7, b.x)) * mix(0.92, 1.08, hash(vec2(b.x, 1.3)));
		color *= mix(0.84, 1.14, grain);
		float lit_edge = smoothstep(0.75, 1.0, b.w) * 0.08;
		color += lit_edge;
		color = mix(color, grout_color, b.y);
		sheen_mask = 0.5;
	} else if (pattern == 2) {
		vec4 b = tiles(p);
		vec3 tone = mix(color_a, color_b, b.x);
		tone = mix(tone, tone * vec3(1.1, 0.68, 0.52), step(0.78, b.x) * 0.85);
		vec2 c = b.zw - 0.5;
		float wear = smoothstep(0.25, 0.5, max(abs(c.x), abs(c.y)));
		tone *= mix(1.04, 0.86, wear * (0.6 + fine.g * 0.6));
		tone *= mix(0.92, 1.06, fine.r);
		float chip = step(0.86, fine.b) * wear;
		tone = mix(tone, grout_color * 1.4, chip * 0.6);
		color = mix(tone, grout_color, b.y);
	} else if (pattern == 3) {
		vec2 cell = floor(p / tile_size);
		vec2 f = p - cell * tile_size;
		float odd = mod(cell.x + cell.y, 2.0);
		color = mix(color_a, color_b, odd) * mix(0.93, 1.07, broad.g);
		float star = 1.0 - smoothstep(0.08 * tile_size, 0.1 * tile_size, length(min(f, tile_size - f)));
		color = mix(color, accent_color, star * 0.85);
		color = mix(color, accent_color * 0.8, edge_line(f, vec2(tile_size), 0.035));
		sheen_mask = 0.6;
	} else {
		vec2 cell = floor(p / tile_size);
		vec2 f = p - cell * tile_size;
		float odd = mod(cell.x + cell.y, 2.0);
		vec3 stone = mix(color_a, color_b, odd);
		float warp = texture(paint_noise, v_world.xz * 0.05 + cell * 0.31).r * 6.0;
		float vein = abs(sin((v_world.x * 0.9 + v_world.z * 0.4) * 1.3 + warp));
		vein = 1.0 - smoothstep(0.0, 0.06 + fine.g * 0.05, vein);
		float vein2 = abs(sin((v_world.z * 1.7 - v_world.x * 0.6) + warp * 1.4));
		vein2 = 1.0 - smoothstep(0.0, 0.035, vein2);
		vec3 vein_color = odd > 0.5 ? color_a * 1.08 : color_b * 0.8;
		stone = mix(stone, vein_color, max(vein * 0.55, vein2 * 0.3));
		stone *= mix(0.95, 1.05, broad.b);
		color = mix(stone, grout_color, edge_line(f, vec2(tile_size), 0.03));
		sheen_mask = 1.0;
	}
	ALBEDO = color;
	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 rp = v_world.xz - cam * 0.6;
	vec2 streak_uv = vec2(dot(rp, view_axis), dot(rp, vec2(-view_axis.y, view_axis.x))) * vec2(0.025, 0.09);
	float sheen = smoothstep(0.62, 0.82, texture(paint_noise, streak_uv).g);
	EMISSION = vec3(0.9, 0.95, 1.0) * sheen * sheen_strength * sheen_mask * 0.35;
}

