shader_type spatial;

uniform vec3 deep_color : source_color = vec3(0.12, 0.32, 0.68);
uniform vec3 shallow_color : source_color = vec3(0.36, 0.66, 0.94);
uniform vec3 crack_color : source_color = vec3(0.88, 0.95, 1.0);
uniform vec3 frost_color : source_color = vec3(0.86, 0.93, 1.0);
uniform vec3 sheen_color : source_color = vec3(0.7, 0.88, 1.0);
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 zone_size = vec2(6.0);
uniform float frost_width = 0.35;
uniform float sheen_strength : hint_range(0.0, 2.0) = 0.6;
uniform float sparkle_strength : hint_range(0.0, 3.0) = 1.2;
uniform vec2 view_axis = vec2(0.7071, 0.7071);

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_world_pos;
varying vec3 v_local;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local = VERTEX;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	vec4 broad = texture(paint_noise, p * 0.045);
	v_brush = 0.5 + (broad.r - 0.5) * 0.4;
	vec3 color = mix(deep_color, shallow_color, smoothstep(0.15, 0.85, broad.r));

	float deep = 1.0 - smoothstep(0.03, 0.1, texture(paint_noise, p * 0.07 + vec2(0.5, 0.2)).b);
	float top = 1.0 - smoothstep(0.025, 0.065, texture(paint_noise, p * 0.11).b);
	float fine = 1.0 - smoothstep(0.02, 0.045, texture(paint_noise, p * 0.26 + vec2(0.37, 0.71)).b);
	top *= smoothstep(0.35, 0.6, broad.g);
	fine *= smoothstep(0.55, 0.75, broad.r);
	color = mix(color, deep_color * 0.75, deep * 0.45);
	color = mix(color, crack_color, max(top * 0.85, fine * 0.5));
	vec4 bub = texture(paint_noise, p * 0.55 + vec2(0.71, 0.29));
	float bubbles = smoothstep(0.86, 0.9, bub.a) * smoothstep(0.3, 0.6, broad.b);
	float ring = bubbles - smoothstep(0.9, 0.93, bub.a) * 0.6;
	color = mix(color, mix(shallow_color, crack_color, 0.7), clamp(ring, 0.0, 1.0) * 0.55);
	float frost_flower = smoothstep(0.7, 0.9, texture(paint_noise, p * 0.17 + vec2(0.2, 0.9)).g) * (1.0 - smoothstep(0.2, 0.5, broad.r));
	color = mix(color, frost_color, frost_flower * 0.22);

	vec2 d = zone_size * 0.5 - abs(v_local.xz);
	float to_edge = min(d.x, d.y);
	float frost = 1.0 - smoothstep(frost_width * (0.4 + broad.g * 0.8), frost_width * (0.4 + broad.g * 0.8) + 0.06, to_edge);
	color = mix(color, frost_color, frost);
	ALBEDO = color;

	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 rp = p - cam * 0.6;
	vec2 streak_uv = vec2(dot(rp, view_axis), dot(rp, vec2(-view_axis.y, view_axis.x))) * vec2(0.03, 0.11);
	float sheen = smoothstep(0.6, 0.8, texture(paint_noise, streak_uv).g);
	float dots = texture(paint_noise, p * 0.25).a;
	float twinkle = smoothstep(0.6, 0.8, texture(paint_noise, p * 0.06 + cam * 0.05).r);
	float star = smoothstep(0.9, 0.97, texture(paint_noise, p * 0.4 + vec2(0.5, 0.1)).a);
	float star_twinkle = smoothstep(0.55, 0.75, texture(paint_noise, p * 0.08 - cam * 0.07).b);
	float glow_crack = top * smoothstep(0.65, 0.85, texture(paint_noise, streak_uv * 1.7 + vec2(0.3, 0.6)).r);
	EMISSION = (sheen_color * sheen * sheen_strength + vec3(dots * twinkle * sparkle_strength)
		+ vec3(star * star_twinkle * 2.2) + crack_color * glow_crack * 0.35) * (1.0 - frost);
}

