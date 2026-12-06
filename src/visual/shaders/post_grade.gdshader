shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float contrast : hint_range(0.5, 1.5) = 1.07;
uniform float saturation : hint_range(0.0, 2.0) = 1.1;
uniform vec3 shadow_tint : source_color = vec3(0.55, 0.62, 1.0);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.9, 0.78);
uniform float split_amount : hint_range(0.0, 1.0) = 0.22;
uniform float vignette : hint_range(0.0, 1.0) = 0.5;
uniform float vignette_softness : hint_range(0.1, 1.5) = 0.75;
uniform vec3 vignette_color : source_color = vec3(0.02, 0.025, 0.08);

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	float darks = 1.0 - smoothstep(0.05, 0.55, luma);
	float lights = smoothstep(0.45, 1.0, luma);
	c = mix(c, c * shadow_tint * 1.25, split_amount * darks);
	c = mix(c, c * highlight_tint * 1.08, split_amount * lights);
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.82);
	float edge = smoothstep(0.75 - vignette_softness * 0.5, 0.75, length(d) * 1.2);
	c = mix(c, vignette_color, edge * vignette);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

