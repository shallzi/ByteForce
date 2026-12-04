// Skid trails: one quad per segment in a MultiMesh ring buffer (SkidMarks).
// Instance colour = mark colour, INSTANCE_CUSTOM.x = birth time; the mark
// fades out by itself, so the CPU never touches it again after placing it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float now = 0.0;
uniform float lifetime = 4.0;
uniform sampler2D paint_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying float v_age;
varying vec4 v_color;
varying vec2 v_world_xz;

void vertex() {
	v_age = clamp((now - INSTANCE_CUSTOM.x) / lifetime, 0.0, 1.0);
	v_color = COLOR;
	v_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ragged = texture(paint_noise, v_world_xz * 0.6).r - 0.5;
	float across = abs(UV.x - 0.5) * 2.0 + ragged * 0.5;
	float body = 1.0 - smoothstep(0.55, 0.95, across);
	float fade = 1.0 - smoothstep(0.45, 1.0, v_age);
	ALBEDO = v_color.rgb;
	ALPHA = body * fade * v_color.a;
}
