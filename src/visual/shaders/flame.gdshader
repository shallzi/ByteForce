// A flickering cartoon flame on a camera-facing quad: teardrop shape that
// sways and licks upward, hot core, glowing over dark hearths and braziers.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 inner : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 outer : source_color = vec4(1.0, 0.4, 0.08, 1.0);
uniform float seed = 0.0;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * scale.x, INV_VIEW_MATRIX[1] * scale.y,
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float t = TIME * 1.0 + seed * 7.13;
	float h = 1.0 - UV.y;  // 0 at the bottom, 1 at the top
	h /= 0.85 + 0.15 * sin(t * 11.0) * sin(t * 4.3);
	float width = 0.46 * pow(clamp(1.0 - h, 0.0, 1.0), 0.75) * smoothstep(0.0, 0.22, h);
	float sway = (sin(t * 6.0 + h * 5.0) * 0.07 + sin(t * 13.0 + h * 9.0) * 0.03) * h;
	float d = abs(UV.x - 0.5 - sway) / max(width, 0.001);
	float body = 1.0 - smoothstep(0.75, 1.0, d);
	float core = (1.0 - smoothstep(0.2, 0.6, d)) * (1.0 - smoothstep(0.2, 0.75, h));
	ALBEDO = mix(outer.rgb, inner.rgb, core) * body * 1.4;
	ALPHA = body;
}
