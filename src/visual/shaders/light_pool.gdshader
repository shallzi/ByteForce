// Fake light on the ground under lamps, braziers and the fireplace: two
// toon bands of tinted light that breathe a little. Normal blending, so it
// reads on white snow as well as on dark floors.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.7, 0.35, 1.0);
uniform float strength = 0.4;
uniform float flicker = 0.0;
uniform float seed = 0.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float breathe = 1.0 + flicker * (sin(TIME * 9.0 + seed) * 0.05 + sin(TIME * 23.0 + seed * 3.0) * 0.03);
	r /= breathe;
	float bands = 0.6 * (1.0 - smoothstep(0.4, 0.46, r)) + 0.4 * (1.0 - smoothstep(0.82, 0.97, r));
	ALBEDO = color.rgb;
	ALPHA = bands * strength;
}
