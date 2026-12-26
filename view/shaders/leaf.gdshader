shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform float snow = 0.0;
varying vec3 at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * (hash(floor(VERTEX * 5.0)) - 0.4) * 0.22;
	VERTEX.x += sin(TIME * 1.2 + MODEL_MATRIX[3].x) * 0.02 * VERTEX.y;
}
void fragment() {
	float n = hash(floor(at * 9.0));
	vec3 col = COLOR.rgb * (0.65 + 0.75 * n) * (0.6 + 0.25 * at.y);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = mix(col, vec3(0.78, 0.82, 0.88), snow * smoothstep(0.1, 0.6, up.y));
	ROUGHNESS = 1.0;
}
