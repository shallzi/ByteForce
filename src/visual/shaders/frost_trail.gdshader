// The skating figure: a frosty line behind the Nutcracker (UV.x = age, 0 new
// .. 1 old; UV.y across) and the flash that fills a closed loop (fill = 1,
// UV.y = 0 in the middle .. 1 at the edge). Blue rims and a white core, so
// it shows on snow and on ice.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 edge : source_color = vec4(0.2, 0.45, 1.0, 1.0);
uniform vec4 core : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform float fill = 0.0;
uniform float fade = 1.0;

void fragment() {
	if (fill > 0.5) {
		float rim = smoothstep(0.7, 1.0, UV.y);
		ALBEDO = mix(edge.rgb, core.rgb, rim * 0.6 + 0.2);
		ALPHA = mix(0.22, 0.85, rim) * fade;
	} else {
		float across = abs(UV.y * 2.0 - 1.0);
		float young = 1.0 - UV.x;
		ALBEDO = mix(core.rgb, edge.rgb, smoothstep(0.2, 0.6, across));
		ALPHA = (1.0 - smoothstep(0.75, 1.0, across)) * smoothstep(0.0, 0.5, young) * 0.85 * fade;
	}
}
