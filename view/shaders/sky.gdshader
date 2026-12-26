shader_type sky;
/* Sky with drifting clouds, a sun or moon, and stars at night. */
uniform vec3 top : source_color = vec3(0.12, 0.30, 0.62);
uniform vec3 low : source_color = vec3(0.75, 0.82, 0.88);
uniform vec3 land : source_color = vec3(0.25, 0.30, 0.22);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.55, 0.60, 0.68);
uniform float cover = 0.45;
uniform float stars = 0.0;
uniform float glow = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(17.0, 9.0); a *= 0.5; }
	return v;
}
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 col = mix(low, top, pow(h, 0.42));
	float sun = LIGHT0_ENABLED ? max(dot(d, LIGHT0_DIRECTION), 0.0) : 0.0;
	col += LIGHT0_COLOR * glow * (pow(sun, 8.0) * 0.18 + pow(sun, 64.0) * 0.30);
	if (stars > 0.0) {
		vec2 s = d.xz / (d.y + 0.35) * 90.0;
		float n = hash(floor(s));
		float spot = smoothstep(0.35, 0.0, length(fract(s) - 0.5));
		col += vec3(step(0.985, n) * spot * stars * smoothstep(0.05, 0.4, h) * (0.4 + 60.0 * (n - 0.985)));
	}
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.12) * 1.15 + vec2(TIME * 0.004, 0.0);
		float c = fbm(p);
		float edge = 1.0 - cover;
		float a = smoothstep(edge, edge + 0.28, c) * smoothstep(0.01, 0.16, d.y);
		float thick = smoothstep(edge, edge + 0.5, fbm(p + vec2(0.05, 0.03)));
		vec3 body = mix(cloud_lit, cloud_dark, thick);
		body += LIGHT0_COLOR * glow * pow(sun, 6.0) * 0.35 * (1.0 - thick);
		col = mix(col, body, a * 0.92);
	}
	if (LIGHT0_ENABLED && glow > 0.5) col += LIGHT0_COLOR * smoothstep(0.9994, 0.9998, sun) * 6.0;
	if (d.y < 0.0) col = mix(low, land, smoothstep(0.0, -0.08, d.y));
	COLOR = col;
}
