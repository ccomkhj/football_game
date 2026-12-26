shader_type spatial;
render_mode diffuse_burley, cull_disabled;
/* Shorts and socks: plain cloth with soft folds and a trim. */
uniform vec3 base : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(0.8, 0.05, 0.1);
uniform int kind = 0; /* 0 shorts, 1 socks */
uniform float wet = 0.0;
varying vec3 rest;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 col = base;
	float fold = 0.0;
	if (kind == 0) {
		fold = noise(UV * vec2(26.0, 9.0)) * 0.7 + noise(UV * vec2(60.0, 21.0)) * 0.3;
		col *= 0.80 + 0.28 * fold;
	} else {
		float up = UV2.y;
		float ring = step(0.865, up) * step(up, 0.885) + step(0.825, up) * step(up, 0.845);
		col = mix(col, trim, clamp(ring, 0.0, 1.0));
		float knit = 0.5 + 0.5 * sin(UV2.x * 900.0);
		col *= mix(1.0, 0.88 + 0.16 * knit, 1.0 - smoothstep(0.3, 1.2, fwidth(UV2.x * 900.0)));
	}
	ALBEDO = col * (1.0 - wet * 0.25);
	float h = fold * 0.006;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - g);
	ROUGHNESS = mix(0.8, 0.45, wet);
	SPECULAR = 0.3;
	RIM = 0.2;
	RIM_TINT = 0.7;
}
