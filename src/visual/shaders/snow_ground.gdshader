// Walkable snow: matte, soft lavender-white with broad painted patches and
// stroke marks, and tiny glints that twinkle as the camera moves.
// With mound_height > 0 the (subdivided plane) patch rises into a rounded
// snowdrift that matches its rectangle, with a cool shadow line at the foot.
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
// Ink line around the foot of a drift: where deep snow starts is never in doubt.
uniform vec3 ink_color : source_color = vec3(0.3, 0.38, 0.68);

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_world_pos;
varying float v_edge;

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
		// Height field plus a finite-difference normal, so the drift is lit as a mound.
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
}

void fragment() {
	vec2 p = v_world_pos.xz;
	// Big soft patches of shade and light, with faint brush strokes on top.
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
	ALBEDO = color;

	float dots = texture(paint_noise, p * 0.22).a;
	float twinkle = texture(paint_noise, p * 0.05 + CAMERA_POSITION_WORLD.xz * 0.04).r;
	EMISSION = sparkle_color * dots * smoothstep(0.55, 0.8, twinkle) * sparkle_strength;
}
