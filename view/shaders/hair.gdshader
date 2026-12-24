shader_type spatial;
render_mode cull_disabled, diffuse_burley, depth_draw_opaque, alpha_to_coverage;
uniform sampler2D map : filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.1, 0.07, 0.05);
uniform float cut = 0.35;
void fragment() {
	vec4 t = texture(map, UV);
	ALBEDO = tint * (0.25 + t.r * 1.9);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = cut * 0.7;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(map, 0));
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	ANISOTROPY = 0.6;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
