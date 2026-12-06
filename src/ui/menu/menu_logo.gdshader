shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(1.0, 0.97, 0.78, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.98, 0.62, 0.2, 1.0);
uniform vec2 box_size = vec2(500.0, 100.0);
uniform float glint_period = 5.5;
uniform float glint_offset = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	float fill = smoothstep(0.35, 0.6, light);
	float t = clamp((local.y - box_size.y * 0.18) / (box_size.y * 0.66), 0.0, 1.0);
	vec3 gradient = mix(top_color.rgb, bottom_color.rgb, t);
	float phase = mod(TIME + glint_offset, glint_period) / 1.1;
	float x = local.x / box_size.x - (local.y / box_size.y) * 0.25;
	float glint = exp(-pow((x - (phase * 1.6 - 0.3)) * 9.0, 2.0)) * step(phase, 1.0);
	COLOR.rgb = mix(COLOR.rgb, gradient + vec3(glint * 0.85), fill);
}

