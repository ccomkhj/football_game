shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float excite = 0.0;
void vertex() {
	float seed = INSTANCE_CUSTOM.x * 40.0;
	float jump = abs(sin(TIME * (5.0 + INSTANCE_CUSTOM.y * 2.5) + seed));
	float sway = sin(TIME * 1.3 + seed) * 0.03;
	VERTEX.y += jump * excite * 0.35 * step(INSTANCE_CUSTOM.z, 0.35 + excite);
	VERTEX.x += sway * VERTEX.y;
}
void fragment() { ALBEDO = COLOR.rgb; }
