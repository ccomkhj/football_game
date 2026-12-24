shader_type spatial;
render_mode diffuse_burley;
/* Heads use their own photo map. Limbs use one grey map times the head's skin tone. */
uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic;
uniform bool limbs = false;
uniform vec3 tone : source_color = vec3(0.7, 0.5, 0.4);
uniform bool gloves = false;
uniform vec3 sleeve : source_color = vec3(0.8, 0.9, 0.2);
uniform vec3 glove : source_color = vec3(0.95);
uniform float wet = 0.15;
void vertex() {
	if (limbs && gloves) VERTEX += NORMAL * (0.004 * COLOR.g + 0.007 * COLOR.r);
}
void fragment() {
	vec3 t = texture(map, UV).rgb;
	float cloth = 0.0;
	vec3 col = t;
	if (limbs) {
		col = t / 0.214 * tone;
		if (gloves) {
			float hand = step(0.5, COLOR.g);
			cloth = max(hand, step(0.5, COLOR.r));
			col = mix(col, mix(sleeve, glove, hand), cloth);
		}
	}
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.56, 0.34, wet), 0.75, cloth);
	SPECULAR = mix(0.45, 0.3, cloth);
	SSS_STRENGTH = 0.18 * (1.0 - cloth);
	RIM = 0.12;
	RIM_TINT = 0.6;
}
