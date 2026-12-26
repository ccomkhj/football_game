shader_type spatial;
render_mode diffuse_burley, cull_disabled;
/* Football shirt. UV2 holds a flat map: front on the left half, back on the right. */
uniform vec3 base : source_color = vec3(0.8, 0.05, 0.1);
uniform vec3 second : source_color = vec3(1.0);
uniform vec3 ink : source_color = vec3(1.0);
uniform int pattern = 0; /* 0 plain, 1 stripes, 2 hoops, 3 halves, 4 sash, 5 pinstripes, 6 sleeves, 7 chest band */
uniform sampler2D print_map : source_color, filter_linear_mipmap_anisotropic, hint_default_transparent;
uniform sampler2D folds : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ao_map : filter_linear_mipmap;
uniform float wet = 0.0;

float band(float x, float w) { float f = fwidth(x) + 0.0001; return smoothstep(-f, f, abs(fract(x) - 0.5) - w); }

void fragment() {
	bool back = COLOR.g > 0.5;
	float across = back ? (UV2.x - 0.5) * 2.0 : UV2.x * 2.0;
	float up = 1.0 - UV2.y;
	float sleeve = smoothstep(0.45, 0.55, COLOR.r);
	float on = 0.0;
	if (pattern == 1) on = band(across * 7.0, 0.25) * (1.0 - sleeve);
	else if (pattern == 2) on = band(up * 6.0, 0.25);
	else if (pattern == 3) on = step(0.5, across) * (1.0 - sleeve) + sleeve * step(across, 0.5);
	else if (pattern == 4) on = (1.0 - smoothstep(0.075, 0.08, abs((back ? 1.0 - across : across) - 0.12 - up * 0.72))) * (1.0 - sleeve);
	else if (pattern == 5) on = (1.0 - band(across * 15.0, 0.05)) * (1.0 - sleeve);
	else if (pattern == 6) on = sleeve;
	else if (pattern == 7) on = (1.0 - smoothstep(0.075, 0.08, abs(up - 0.62))) * (1.0 - sleeve);
	vec3 col = mix(base, second, on);
	/* Side panels and cuffs keep a plain shirt from looking like a flat fill. */
	float side = smoothstep(0.80, 0.84, abs(across - 0.5) * 2.0 * 1.25) * (1.0 - sleeve) * step(up, 0.62);
	if (pattern == 0) col = mix(col, base * 0.72, side);
	col = mix(col, ink, texture(print_map, UV2).a * (1.0 - sleeve));
	float ao = texture(ao_map, UV).r;
	/* Woven mesh, only up close. */
	vec2 weave = UV2 * vec2(520.0, 300.0);
	float near = 1.0 - smoothstep(0.25, 0.8, length(fwidth(weave)));
	float knit = 0.5 + 0.5 * sin(weave.x * 6.283) * sin(weave.y * 6.283);
	col *= mix(1.0, 0.86 + 0.2 * knit, near);
	ALBEDO = col * mix(0.6, 1.0, ao) * (1.0 - wet * 0.25);
	NORMAL_MAP = texture(folds, UV).rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = mix(0.72, 0.42, wet);
	SPECULAR = 0.35;
	RIM = 0.25;
	RIM_TINT = 0.7;
	BACKLIGHT = col * 0.05;
}
