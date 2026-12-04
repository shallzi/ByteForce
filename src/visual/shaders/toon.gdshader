// Hand-painted toon look for every ordinary mesh (ArtStyle swaps it in for
// plain StandardMaterial3D colours): brushed colour variation, cel bands,
// a crisp rim light that separates figures from the ground, and snow that
// settles on upward-facing surfaces outdoors.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission : source_color = vec3(0.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.2;
uniform vec3 rim_color : source_color = vec3(0.8, 0.9, 1.0);
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec3 snow_color : source_color = vec3(0.93, 0.95, 1.0);
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float brush_scale = 0.35;
// Moving things sample the brush in their own space, so strokes don't swim.
uniform bool brush_local = false;

#include "res://src/visual/shaders/toon_light.gdshaderinc"

varying vec3 v_brush_pos;
varying vec3 v_brush_normal;
varying float v_up;

void vertex() {
	vec3 world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_brush_pos = brush_local ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_brush_normal = brush_local ? NORMAL : world_normal;
	v_up = world_normal.y;
}

void fragment() {
	// Project the brush onto the plane the surface faces most (cheap triplanar).
	vec3 n = abs(v_brush_normal);
	vec2 uv = n.y > max(n.x, n.z) ? v_brush_pos.xz : (n.x > n.z ? v_brush_pos.zy : v_brush_pos.xy);
	vec2 paint = texture(paint_noise, uv * brush_scale).rg;
	v_brush = paint.r;
	vec3 color = albedo.rgb * mix(0.86, 1.1, paint.r * 0.7 + paint.g * 0.3);

	float snow = smoothstep(0.55, 0.65, v_up + (paint.r - 0.5) * 0.7) * snow_cover;
	color = mix(color, snow_color, snow);
	ALBEDO = color;

	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.55, 0.65, fresnel + (paint.r - 0.5) * 0.15);
	EMISSION = emission + rim_color * rim * rim_strength;
}
