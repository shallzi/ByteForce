// A mouse frozen solid: clear blue ice with bright frosty edges, a glint
// sliding over it, and cracks that spread just before it shatters.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, unshaded;

uniform vec4 deep : source_color = vec4(0.35, 0.62, 0.95, 1.0);
uniform vec4 frost : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform float crack = 0.0;
uniform float fade = 1.0;
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.0);
	vec2 uv = vec2(atan(v_local.x, v_local.z) * 0.32, v_local.y * 0.7);
	vec4 noise = texture(paint_noise, uv);
	float cracks = (1.0 - smoothstep(0.0, 0.05, noise.b)) * (0.25 + crack);
	float glint = smoothstep(0.92, 1.0, sin(v_local.y * 3.0 - v_local.x * 2.0 + TIME * 1.7));
	vec3 color = mix(deep.rgb, frost.rgb, clamp(edge * 0.9 + noise.r * 0.15 + cracks, 0.0, 1.0));
	color += vec3(glint * 0.35);
	ALBEDO = color;
	ALPHA = clamp(0.32 + edge * 0.5 + cracks * 0.6 + glint * 0.3, 0.0, 0.95) * fade;
}
