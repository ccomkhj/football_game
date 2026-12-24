shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
/* A knotted net that gives way around the ball. */
uniform vec3 ball = vec3(0.0, -50.0, 0.0);
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(w, ball);
	float held = smoothstep(0.0, 0.5, abs(w.x) - 52.6) ;
	VERTEX.x += sign(w.x) * 0.55 * exp(-d * d * 0.9) * held;
	VERTEX.x += sin(TIME * 1.3 + w.z * 0.8) * 0.02 * held;
}
void fragment() {
	vec2 g = UV * 8.0;
	vec2 f = abs(fract(g) - 0.5);
	vec2 w = fwidth(g);
	vec2 line = smoothstep(vec2(0.5) - vec2(0.07) - w, vec2(0.5) - vec2(0.02), f);
	float a = max(line.x, line.y);
	ALBEDO = vec3(0.9);
	ALPHA = clamp(a * 0.75, 0.0, 1.0) + 0.03;
	ROUGHNESS = 0.8;
}
