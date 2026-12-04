// Ink outline: an inverted hull drawn as the toon material's next pass.
// The shell is pushed out by `width` metres in world space, so the line is
// the same thickness on every object at any scale (the camera is orthographic).
shader_type spatial;
render_mode unshaded, cull_front, skip_vertex_transform, fog_disabled;

uniform vec4 outline_color : source_color = vec4(0.06, 0.07, 0.16, 1.0);
uniform float width = 0.04;
// Boxes have split normals: push corners out along the box axes instead,
// or the faces of the shell would come apart at the edges.
uniform bool box_mode = false;

void vertex() {
	vec3 push;
	if (box_mode) {
		vec3 s = sign(VERTEX);
		push = normalize(MODEL_MATRIX[0].xyz) * s.x
			+ normalize(MODEL_MATRIX[1].xyz) * s.y
			+ normalize(MODEL_MATRIX[2].xyz) * s.z;
	} else {
		push = normalize(mat3(MODEL_MATRIX) * NORMAL);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + push * width;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * push);
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
