// Saber slash: a brush-stroke crescent that sweeps along the arc (UV.x) and
// fades. Thick and white-hot at the head, thin at the tail, with an ink edge
// so it reads on bright snow as well as on dark floors.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float tail = 0.6;
uniform vec4 color : source_color = vec4(1.0, 0.78, 0.4, 1.0);
uniform vec4 ink : source_color = vec4(0.06, 0.07, 0.16, 1.0);

void fragment() {
	float body = smoothstep(progress - tail, progress, UV.x) * step(UV.x, progress);
	// Width of the stroke, measured in from the outer edge.
	float width = 0.12 + 0.75 * body;
	float inside = smoothstep(1.0 - width, 1.0 - width + 0.06, UV.y);
	vec3 paint = mix(color.rgb, vec3(1.0), smoothstep(0.55, 0.85, UV.y) * body);
	vec3 stroke = mix(paint, ink.rgb, smoothstep(0.9, 0.95, UV.y));
	ALBEDO = stroke;
	ALPHA = inside * step(0.001, body) * fade * mix(0.55, 1.0, body);
}
