varying float v_brush;
#ifdef TOON_VERTEX_GLOSS
varying float v_gloss;
#endif

uniform float band_softness : hint_range(0.0, 0.2) = 0.04;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
uniform float lacquer : hint_range(0.0, 1.0) = 0.0;
#ifdef TOON_FORM
uniform float form_depth : hint_range(0.0, 1.0) = 1.0;
uniform float sheen : hint_range(0.0, 1.0) = 0.1;
#endif

void light() {
	float wobble = (v_brush - 0.5) * 0.35;
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(wobble - band_softness, wobble + band_softness, ndl);
	float highlight = smoothstep(0.62 + wobble, 0.68 + wobble, ndl) * 0.15;
	float shadow = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.65, ATTENUATION) : ATTENUATION;
#ifdef TOON_FORM
	float form = mix(1.0, 0.47 + 0.8 * clamp(ndl, 0.0, 1.0), form_depth);
	float terminator = smoothstep(-0.45, wobble, ndl) * (1.0 - lit) * 0.16 * form_depth;
	DIFFUSE_LIGHT += LIGHT_COLOR * (shadow * (lit * form + highlight) + terminator * mix(0.4, 1.0, shadow)) / PI;
	if (sheen > 0.0) {
		float bloom = pow(clamp(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0, 1.0), 30.0);
		SPECULAR_LIGHT += LIGHT_COLOR * shadow * lit * bloom * sheen / PI;
	}
#else
	DIFFUSE_LIGHT += LIGHT_COLOR * shadow * (lit + highlight) / PI;
#endif
	float shine = gloss;
#ifdef TOON_VERTEX_GLOSS
	shine = max(shine, v_gloss);
#endif
	if (lacquer > 0.0) {
		float varnish = smoothstep(0.84 + wobble * 0.1, 0.92 + wobble * 0.1, dot(NORMAL, normalize(VIEW + LIGHT)));
		SPECULAR_LIGHT += LIGHT_COLOR * shadow * varnish * lacquer * 0.4 / PI;
	}
	if (shine > 0.0) {
		float ndh = dot(NORMAL, normalize(VIEW + LIGHT));
		float spot = smoothstep(0.955, 0.965, ndh);
		SPECULAR_LIGHT += LIGHT_COLOR * shadow * spot * shine / PI;
	}
}

