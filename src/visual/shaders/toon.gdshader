shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform bool vertex_albedo = false;
uniform vec3 emission : source_color = vec3(0.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.2;
uniform vec3 rim_color : source_color = vec3(0.8, 0.9, 1.0);
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec3 snow_color : source_color = vec3(0.93, 0.95, 1.0);
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float brush_scale = 0.35;
uniform bool brush_local = false;
uniform bool brush_rest = false;
uniform bool vertex_look = false;
uniform bool see_through = false;
uniform vec3 see_through_center = vec3(0.0, -1000.0, 0.0);
uniform vec3 see_through_dir = vec3(0.0, 0.0, -1.0);
uniform float see_through_radius = 2.0;
uniform float occlusion : hint_range(0.0, 1.0) = 0.5;
uniform float ambient_depth : hint_range(0.0, 1.0) = 0.86;

#define TOON_VERTEX_GLOSS
#define TOON_FORM

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_brush_pos;
varying vec3 v_brush_normal;
varying float v_up;
varying vec4 v_look;
varying vec3 v_world;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float bayer4(vec2 pixel) {
	int x = int(mod(pixel.x, 4.0));
	int y = int(mod(pixel.y, 4.0));
	return (BAYER[x + y * 4] + 0.5) / 16.0;
}

void vertex() {
	vec3 world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_brush_pos = brush_local ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_brush_normal = brush_local ? NORMAL : world_normal;
	if (brush_rest) {
		v_brush_pos = CUSTOM0.xyz;
		v_brush_normal = CUSTOM1.xyz;
	}
	v_look = vertex_look ? CUSTOM2 : vec4(0.0);
	v_up = world_normal.y;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (see_through && dot(-INV_VIEW_MATRIX[2].xyz, see_through_dir) > 0.99) {
		vec3 rel = v_world - see_through_center;
		float depth = dot(rel, see_through_dir);
		if (depth < -0.4 && v_world.y > 0.3) {
			float r = length(rel - see_through_dir * depth) / see_through_radius;
			if (1.0 - smoothstep(0.6, 1.0, r) > bayer4(FRAGCOORD.xy)) {
				discard;
			}
		}
	}
	vec3 n = abs(v_brush_normal);
	vec2 uv = n.y > max(n.x, n.z) ? v_brush_pos.xz : (n.x > n.z ? v_brush_pos.zy : v_brush_pos.xy);
	vec2 paint = texture(paint_noise, uv * brush_scale).rg;
	v_brush = paint.r;
	vec3 base = albedo.rgb;
	if (vertex_albedo) {
		base *= COLOR.rgb;
	}
	vec3 color = base * mix(0.86, 1.1, paint.r * 0.7 + paint.g * 0.3);

	float snow = smoothstep(0.55, 0.65, v_up + (paint.r - 0.5) * 0.7) * snow_cover;
	color = mix(color, snow_color, snow);
	ALBEDO = color;
	AO = ambient_depth - ambient_depth * occlusion * (1.0 - smoothstep(-0.85, 0.75, v_up + (paint.g - 0.5) * 0.2)) * (1.0 - snow);
	AO_LIGHT_AFFECT = 0.0;

	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.55, 0.65, fresnel + (paint.r - 0.5) * 0.15);
	EMISSION = emission + v_look.yzw + rim_color * rim * rim_strength;
	if (lacquer > 0.0) {
		float window = dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.66))) + (paint.g - 0.5) * 0.05;
		EMISSION += vec3(1.0, 0.96, 0.88) * smoothstep(0.93, 0.965, window) * lacquer * 0.28;
	}
	v_gloss = v_look.x;
}

