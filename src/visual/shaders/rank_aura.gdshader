shader_type canvas_item;
uniform vec4 color : source_color = vec4(1.0, 0.6, 0.15, 1.0);
uniform float intensity = 0.0;
uniform float lightning = 0.0;
uniform sampler2D noise_texture : repeat_enable, filter_linear;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(1.0, 0.9));
	float n1 = texture(noise_texture, vec2(UV.x * 1.6, UV.y * 1.2 + TIME * 0.9)).r;
	float n2 = texture(noise_texture, vec2(UV.x * 2.7 + 0.3, UV.y * 2.0 + TIME * 1.7)).g;
	float height = 0.62 + 0.25 * intensity - p.y * 0.18;
	float flame = smoothstep(height, height - 0.32, r + (n1 * 0.55 + n2 * 0.35) * 0.5 - 0.22);
	flame *= smoothstep(0.18, 0.42, r + n2 * 0.2);
	float core = flame * smoothstep(0.5, 0.9, n1 + n2 * 0.4);
	vec3 col = mix(color.rgb, vec3(1.0, 0.95, 0.7), core);
	float alpha = flame * intensity * 0.9;
	float bolt = lightning * step(0.82, fract(sin(floor(TIME * 14.0) * 12.9898) * 43758.5453));
	float arc = smoothstep(0.03, 0.0, abs(fract(atan(p.y, p.x) * 1.2 + n1 * 1.5 + TIME * 3.0) - 0.5) * r);
	col = mix(col, vec3(0.85, 0.92, 1.0), bolt * arc);
	alpha = max(alpha, bolt * arc * smoothstep(0.95, 0.4, r) * 0.9);
	COLOR = vec4(col, alpha);
}

