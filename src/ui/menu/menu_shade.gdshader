shader_type canvas_item;

uniform float left_amount : hint_range(0.0, 1.0) = 1.0;
uniform float right_amount : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.777;
uniform vec3 tint : source_color = vec3(0.01, 0.015, 0.06);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float left = left_amount * (1.0 - smoothstep(0.0, 0.58, uv.x)) * 0.82;
	float right = right_amount * smoothstep(0.42, 1.0, uv.x) * 0.72;
	vec2 centered = (uv - vec2(0.55, 0.45)) * vec2(aspect / 1.777, 1.0);
	float vignette = smoothstep(0.42, 1.0, length(centered * vec2(1.1, 1.25))) * 0.65;
	float bottom = smoothstep(0.8, 1.0, uv.y) * 0.3;
	float shade = 1.0 - (1.0 - left) * (1.0 - right) * (1.0 - vignette) * (1.0 - bottom);
	float grain = (hash(floor(FRAGCOORD.xy * 0.5) + floor(TIME * 24.0)) - 0.5) * 0.035;
	COLOR = vec4(tint + grain, clamp(shade + grain, 0.0, 1.0));
}

