shader_type spatial;
uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0, 0.4, 0.1);
void fragment() {
	float g = texture(map, UV).r;
	ALBEDO = tint * (0.25 + g * 1.1);
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	CLEARCOAT = 0.4;
	CLEARCOAT_ROUGHNESS = 0.25;
}
