shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float fill = 0.0;
uniform float fade = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float inside = 1.0 - smoothstep(0.97, 1.0, r);
	float rim = smoothstep(0.86, 0.92, r) * inside;
	float disc = (1.0 - smoothstep(fill - 0.03, fill, r)) * inside;
	float blink = fill > 0.85 ? 0.75 + 0.25 * sin(TIME * 40.0) : 1.0;
	ALBEDO = mix(color.rgb, vec3(1.0), rim * 0.3);
	ALPHA = clamp((rim * 0.85 + disc * 0.32 + inside * 0.08) * fade * blink, 0.0, 1.0);
}

