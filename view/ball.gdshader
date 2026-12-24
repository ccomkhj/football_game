shader_type spatial;
varying vec3 n;
void vertex() { n = normalize(VERTEX); }
void fragment() {
	float best = 0.0;
	float p = 1.618;
	vec3 q = abs(n);
	float s = inversesqrt(1.0 + p * p);
	best = max(best, dot(q, vec3(0.0, 1.0, p) * s));
	best = max(best, dot(q, vec3(1.0, p, 0.0) * s));
	best = max(best, dot(q, vec3(p, 0.0, 1.0) * s));
	float w = fwidth(best) + 0.004;
	ALBEDO = mix(vec3(0.95), vec3(0.08, 0.09, 0.11), smoothstep(0.945 - w, 0.945 + w, best));
	ROUGHNESS = 0.35;
}
