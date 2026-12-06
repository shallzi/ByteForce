shader_type spatial;

uniform vec3 snow_shade : source_color = vec3(0.6, 0.66, 0.85);
uniform vec3 snow_light : source_color = vec3(0.83, 0.87, 0.97);
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float sparkle_strength : hint_range(0.0, 3.0) = 0.8;
uniform vec3 sparkle_color : source_color = vec3(0.85, 0.95, 1.0);
uniform float mound_height = 0.0;
uniform vec2 zone_size = vec2(0.0);
uniform float mound_edge = 1.2;
uniform vec3 foot_color : source_color = vec3(0.58, 0.66, 0.9);
uniform vec3 ink_color : source_color = vec3(0.3, 0.38, 0.68);
uniform float bump_strength : hint_range(0.0, 2.0) = 1.0;
uniform vec2 wind_dir = vec2(0.8, 0.6);

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_world_pos;
varying float v_edge;
varying vec3 v_world_normal;

float edge_factor(vec2 local) {
	vec2 d = zone_size * 0.5 - abs(local);
	return clamp(min(d.x, d.y) / mound_edge, 0.0, 1.0);
}

float mound(vec2 local, vec2 world) {
	float bump = textureLod(paint_noise, world * 0.08, 0.0).r;
	return mound_height * smoothstep(0.0, 1.0, edge_factor(local)) * (0.75 + 0.35 * bump);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_edge = 1.0;
	if (mound_height > 0.0) {
		float e = 0.08;
		float h = mound(VERTEX.xz, world.xz);
		float hx = mound(VERTEX.xz + vec2(e, 0.0), world.xz + vec2(e, 0.0));
		float hz = mound(VERTEX.xz + vec2(0.0, e), world.xz + vec2(0.0, e));
		VERTEX.y += h;
		NORMAL = normalize(vec3(h - hx, e, h - hz));
		v_edge = edge_factor(VERTEX.xz);
		world.y += h;
	}
	v_world_pos = world;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float snow_height(vec2 p) {
	float lumps = texture(paint_noise, p * 0.11).r;
	vec2 along = vec2(dot(p, wind_dir), dot(p, vec2(-wind_dir.y, wind_dir.x)));
	float ripples = texture(paint_noise, along * vec2(0.05, 0.42) + lumps * 0.15).g;
	return lumps * 0.8 + ripples * 0.35;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float broad = texture(paint_noise, p * 0.025).r;
	float mid = texture(paint_noise, p * 0.09 + vec2(0.31, 0.17)).r;
	float strokes = texture(paint_noise, p * vec2(0.06, 0.16) + broad * 0.35).g;
	v_brush = broad * 0.6 + mid * 0.4;
	vec3 color = mix(snow_shade, snow_light, smoothstep(0.2, 0.85, broad * 0.65 + mid * 0.35));
	color *= mix(0.95, 1.04, strokes);
	if (mound_height > 0.0) {
		color = mix(foot_color, color, smoothstep(0.0, 0.5, v_edge));
		float ragged = (v_brush - 0.5) * 0.08;
		color = mix(ink_color, color, smoothstep(0.03 + ragged, 0.07 + ragged, v_edge));
	}
	float e = 0.25;
	float h0 = snow_height(p);
	float hx = snow_height(p + vec2(e, 0.0));
	float hz = snow_height(p + vec2(0.0, e));
	vec2 slope = vec2(h0 - hx, h0 - hz) / e * 0.35 * bump_strength;
	vec3 bumped = normalize(v_world_normal + vec3(slope.x, 0.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	float facing = dot(slope, vec2(-0.55, -0.45));
	color *= 1.0 + clamp(facing, -0.4, 0.4) * 0.22;
	color = mix(color, snow_shade * 0.92, smoothstep(0.62, 0.9, 1.0 - h0) * 0.18 * bump_strength);
	ALBEDO = color;

	vec2 cam = CAMERA_POSITION_WORLD.xz;
	float dots = texture(paint_noise, p * 0.22).a;
	float twinkle = texture(paint_noise, p * 0.05 + cam * 0.04).r;
	float glints = smoothstep(0.82, 0.95, texture(paint_noise, p * 0.47 + vec2(0.13, 0.71)).a);
	float glint_twinkle = smoothstep(0.62, 0.78, texture(paint_noise, p * 0.09 - cam * 0.06).g);
	vec3 prism = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.82, 0.95), texture(paint_noise, p * 0.3).b);
	EMISSION = sparkle_color * dots * smoothstep(0.55, 0.8, twinkle) * sparkle_strength
		+ prism * glints * glint_twinkle * sparkle_strength * 1.6;
}

