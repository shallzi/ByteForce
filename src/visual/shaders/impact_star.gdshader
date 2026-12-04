// Hit star: a camera-facing four-pointed comic flash with an ink outline
// that pops and fades.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform float age = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 ink : source_color = vec4(0.06, 0.07, 0.16, 1.0);

void vertex() {
	// Billboard: keep the position, face the camera.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float spikes = pow(abs(cos(angle * 2.0)), 14.0);
	float size = mix(0.45, 0.85, smoothstep(0.0, 0.3, age));
	float d = r / (size * (0.2 + 0.8 * spikes));
	float star = 1.0 - smoothstep(0.82, 0.92, d);
	float outline = 1.0 - smoothstep(1.05, 1.15, d);
	float core = 1.0 - smoothstep(0.1, 0.3, r / size);
	vec3 fill = mix(color.rgb, vec3(1.0), core);
	ALBEDO = mix(ink.rgb, fill, star);
	ALPHA = outline * (1.0 - smoothstep(0.45, 1.0, age));
}
