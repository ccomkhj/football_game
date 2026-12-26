shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
/* One mesh, thousands of people. UV.x picks the part: 0 shirt, 1 skin, 2 legs, 3 hair, 4 scarf. UV.y marks arms.
   Instance colour is the shirt. Custom data: phase, liveliness, skin tone, scarf (0 or 1). */
uniform float excite = 0.0;
uniform vec3 club : source_color = vec3(0.8, 0.05, 0.1);
varying flat vec3 look;

void vertex() {
	float seed = INSTANCE_CUSTOM.x * 40.0;
	float lift = excite * step(INSTANCE_CUSTOM.y, 0.25 + excite * 0.9);
	float beat = abs(sin(TIME * (5.0 + INSTANCE_CUSTOM.x * 2.0) + seed));
	/* Arms swing up around the shoulder. */
	float turn = UV.y * (lift * (2.4 + 0.35 * sin(TIME * 7.0 + seed)) + 0.12 * sin(TIME * 0.9 + seed));
	if (UV.y > 0.5) {
		vec3 v = VERTEX - vec3(sign(VERTEX.x) * 0.2, 1.33, 0.0);
		float c = cos(turn); float k = sin(turn);
		v = vec3(v.x * (1.0 + lift * 0.4), v.y * c + v.z * k, v.z * c - v.y * k);
		VERTEX = v + vec3(sign(VERTEX.x) * 0.2, 1.33, 0.0);
	}
	VERTEX.y += beat * lift * 0.22;
	VERTEX.x += sin(TIME * 1.1 + seed) * 0.03 * VERTEX.y * (1.0 + lift);
	float part = floor(UV.x + 0.5);
	float tone = INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z;
	if (part < 0.5) look = COLOR.rgb;
	else if (part < 1.5) look = mix(vec3(0.60, 0.38, 0.27), vec3(0.15, 0.08, 0.045), tone);
	else if (part < 2.5) look = mix(vec3(0.03, 0.04, 0.07), vec3(0.12, 0.11, 0.10), fract(INSTANCE_CUSTOM.x * 5.0));
	else if (part < 3.5) look = mix(vec3(0.02, 0.014, 0.01), vec3(0.30, 0.20, 0.10), fract(INSTANCE_CUSTOM.x * 7.0) * step(INSTANCE_CUSTOM.z, 0.6));
	else look = mix(club, vec3(0.85), step(0.5, fract(VERTEX.y * 9.0)));
	if (part > 3.5 && INSTANCE_CUSTOM.w < 0.5) VERTEX = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = look;
	ROUGHNESS = 1.0;
}
