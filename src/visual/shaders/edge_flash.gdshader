shader_type canvas_item;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float strength = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.55, 1.15, max(abs(p.x) * 0.92, abs(p.y)) + length(p) * 0.25);
	COLOR = vec4(color.rgb, edge * strength * color.a);
}

