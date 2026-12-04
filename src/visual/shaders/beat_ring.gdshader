// The waltz metronome on the ground around the Nutcracker: a warm ring
// closes in on the ink base ring exactly on each beat (bigger before "раз"),
// pips show the streak, and everything turns gold when the Grand Waltz is
// charged. Normal blending in ink and saturated colours: it has to read on
// white snow, blue ice and dark floors alike.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float phase = 0.0;
uniform float next_downbeat = 0.0;
uniform float pulse = 0.0;
uniform float streak = 0.0;
uniform float charged = 0.0;
uniform float flash = 0.0;
uniform vec4 ink : source_color = vec4(0.12, 0.18, 0.45, 1.0);
uniform vec4 warm : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.8, 0.25, 1.0);

float ring(float r, float radius, float width) {
	return 1.0 - smoothstep(width * 0.5, width, abs(r - radius));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float target = 0.45;
	float glow_on = max(charged, flash);
	float base = ring(r, target, 0.035 + 0.02 * pulse + 0.03 * glow_on);
	float incoming = ring(r, mix(0.95, target, phase), 0.025 + 0.015 * next_downbeat)
		* smoothstep(0.1, 0.4, phase) * (1.0 - charged);
	float pips = 0.0;
	for (int i = 0; i < 3; i++) {
		float angle = 1.5708 + float(i) * 2.0944;
		vec2 c = vec2(cos(angle), sin(angle)) * 0.6;
		pips += (1.0 - smoothstep(0.04, 0.06, length(p - c))) * step(float(i) + 0.5, streak);
	}
	vec3 base_color = mix(ink.rgb, gold.rgb, glow_on);
	vec3 color = base_color * base;
	float alpha = base * (0.4 + 0.3 * pulse + 0.3 * glow_on);
	color = mix(color, warm.rgb, incoming);
	alpha = max(alpha, incoming * (0.55 + 0.35 * next_downbeat));
	color = mix(color, gold.rgb, clamp(pips, 0.0, 1.0));
	alpha = max(alpha, pips * 0.9);
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
