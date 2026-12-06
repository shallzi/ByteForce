shader_type canvas_item;

uniform vec2 size = vec2(300.0, 56.0);
uniform float margin = 26.0;
uniform float radius = 16.0;
uniform float lip = 6.0;
uniform float hover : hint_range(0.0, 1.0) = 0.0;
uniform float press : hint_range(0.0, 1.0) = 0.0;
uniform float appear : hint_range(0.0, 1.0) = 1.0;
uniform vec4 top_color : source_color = vec4(0.17, 0.23, 0.45, 0.94);
uniform vec4 bottom_color : source_color = vec4(0.08, 0.11, 0.26, 0.94);
uniform vec4 lip_color : source_color = vec4(0.03, 0.04, 0.12, 1.0);
uniform vec4 edge_color : source_color = vec4(0.62, 0.76, 1.0, 0.45);
uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.4, 1.0);

float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec4 over(vec4 top, vec4 bottom) {
	float a = top.a + bottom.a * (1.0 - top.a);
	vec3 c = (top.rgb * top.a + bottom.rgb * bottom.a * (1.0 - top.a)) / max(a, 0.0001);
	return vec4(c, a);
}

void fragment() {
	vec2 full = size + 2.0 * margin;
	vec2 p = UV * full - margin;
	float sink = press * lip * 0.85;
	vec2 half_size = vec2(size.x, size.y - lip) * 0.5;
	vec2 face_center = vec2(size.x * 0.5, half_size.y + sink);
	vec2 lip_center = vec2(size.x * 0.5, half_size.y + lip);
	float face = box(p - face_center, half_size, radius);
	float under = box(p - lip_center, half_size, radius);

	vec4 color = vec4(0.0);
	float shadow_d = box(p - lip_center - vec2(0.0, 7.0 - press * 5.0), half_size - 2.0, radius);
	color = over(vec4(0.0, 0.0, 0.04, (1.0 - smoothstep(-6.0, 20.0, shadow_d)) * 0.55), color);
	float glow = (1.0 - smoothstep(0.0, margin * 0.95, face)) * hover * 0.55;
	color = over(vec4(glow_color.rgb, glow * glow_color.a), color);
	color = over(vec4(lip_color.rgb, lip_color.a * (1.0 - smoothstep(-0.5, 0.75, under))), color);
	float t = clamp((p.y - (face_center.y - half_size.y)) / (half_size.y * 2.0), 0.0, 1.0);
	vec4 face_color = mix(top_color, bottom_color, t);
	face_color.rgb *= 1.0 + hover * 0.22 - press * 0.12;
	float inside = 1.0 - smoothstep(-0.5, 0.75, face);
	color = over(vec4(face_color.rgb, face_color.a * inside), color);
	float bevel = (1.0 - smoothstep(0.0, 6.0, p.y - (face_center.y - half_size.y))) * (1.0 - smoothstep(-6.0, -1.0, face));
	float x = p.x / size.x + (p.y / size.y) * 0.35;
	float sweep = mod(TIME * 0.55, 1.8) - 0.4;
	float sheen = exp(-pow((x - sweep) * 7.0, 2.0)) * (0.12 + hover * 0.3);
	color = over(vec4(1.0, 1.0, 1.0, (bevel * 0.22 + sheen) * inside), color);
	float rim = 1.0 - smoothstep(0.0, 1.6, abs(face + 1.2));
	vec4 rim_color = mix(edge_color, vec4(glow_color.rgb, 1.0), hover);
	color = over(vec4(rim_color.rgb, rim * rim_color.a), color);
	color.a *= appear;
	COLOR = color;
}

