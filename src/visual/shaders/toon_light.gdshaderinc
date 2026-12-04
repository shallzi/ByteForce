// Shared cel-shaded light for every lit shader in the game.
// Two hard bands (lit / shade) plus a thin painted highlight; the band edge
// wobbles with `v_brush`, which the including shader writes in fragment()
// from the paint-noise texture, so terminators look brushed, not computed.
// Shadows are thresholded too, so cast shadows read as flat painted shapes.

varying float v_brush;

uniform float band_softness : hint_range(0.0, 0.2) = 0.04;
// Toon specular: a crisp highlight blob for metal and polished things.
uniform float gloss : hint_range(0.0, 1.0) = 0.0;

void light() {
	float wobble = (v_brush - 0.5) * 0.35;
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(wobble - band_softness, wobble + band_softness, ndl);
	float highlight = smoothstep(0.62 + wobble, 0.68 + wobble, ndl) * 0.15;
	float shadow = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.65, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * shadow * (lit + highlight) / PI;
	if (gloss > 0.0) {
		float ndh = dot(NORMAL, normalize(VIEW + LIGHT));
		float spot = smoothstep(0.955, 0.965, ndh);
		SPECULAR_LIGHT += LIGHT_COLOR * shadow * spot * gloss / PI;
	}
}
