shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.32, 0.22, 1.0);
uniform vec4 ink : source_color = vec4(0.08, 0.05, 0.12, 1.0);
uniform float pop = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) - TIME * 1.6;
	float ring = smoothstep(0.08, 0.0, abs(r - 0.78)) * step(0.35, fract(a * 6.0 / 6.2832 * 2.0));
	float ring_ink = smoothstep(0.13, 0.05, abs(r - 0.78)) * step(0.3, fract(a * 6.0 / 6.2832 * 2.0));
	float sector = fract(a / 6.2832 * 3.0) - 0.5;
	float tip = 0.52 - pop * 0.12;
	float arrow = step(abs(sector) * 3.2, (r - tip) * 1.0) * step(r, 0.98) * step(tip, r);
	float arrow_ink = step(abs(sector) * 3.2, (r - tip + 0.06)) * step(r, 1.0) * step(tip - 0.06, r);
	float body = max(ring, arrow);
	float edge = max(ring_ink, arrow_ink);
	ALBEDO = mix(ink.rgb, color.rgb + pop * 0.3, body);
	ALPHA = max(body, edge * 0.85);
}

