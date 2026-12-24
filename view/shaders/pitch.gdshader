shader_type spatial;
render_mode diffuse_burley;
/* The playing surface. quality runs from a worn park pitch to a perfect one. shell > 0 draws one layer of standing grass. */
uniform float quality : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float shell = 0.0;
varying vec2 at;

float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15; }
float edge(float d) { float w = fwidth(d) + 0.001; return 1.0 - smoothstep(0.06 - w * 0.5, 0.06 + w, abs(d)); }
float rect(vec2 p, vec2 c, vec2 h) { vec2 d = abs(p - c) - h; return max(d.x, d.y); }

void vertex() {
	VERTEX.y += shell * 0.034;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (shell > 0.0) VERTEX.x += shell * shell * 0.012 * (1.0 + sin(TIME * 1.4 + at.x * 0.35 + at.y * 0.2));
}

void fragment() {
	float n = fbm(at * 0.35);
	float patchy = fbm(at * 1.7 + 40.0);
	float foot = length(fwidth(at));
	float near = 1.0 - clamp(foot * 6.0, 0.0, 1.0);
	float fine = mix(0.5, noise(at * 15.0) * 0.6 + noise(at * 41.0) * 0.4, near);
	float blade = mix(0.5, noise(at * vec2(170.0, 120.0)), 1.0 - clamp(foot * 60.0, 0.0, 1.0));
	float inside = step(rect(at, vec2(0.0), vec2(52.5, 34.0)), 0.0);
	float band = smoothstep(-0.05, 0.05, sin(at.x * 3.14159 / 5.25));
	float cross_band = smoothstep(-0.05, 0.05, sin(at.y * 3.14159 / 5.667));
	float mow = mix(band, abs(band - cross_band * 0.55), smoothstep(0.7, 0.8, quality));
	/* Mown stripes are the same grass leaning towards or away from the eye. */
	vec3 good = mix(vec3(0.050, 0.118, 0.026), vec3(0.082, 0.175, 0.038), mow * inside);
	vec3 rough = mix(vec3(0.085, 0.120, 0.036), vec3(0.125, 0.150, 0.050), n);
	rough *= mix(1.0, 1.14, band * inside);
	vec3 col = mix(rough, good, 0.3 + quality * 0.7);
	col *= 0.88 + 0.26 * patchy;
	float worn = exp(-pow(length((abs(at) - vec2(48.0, 0.0)) / vec2(6.5, 7.0)), 2.0)) + 0.7 * exp(-pow(length(at / vec2(14.0, 9.0)), 2.0)) + 0.35 * exp(-pow((abs(at.y) - 31.0) / 2.5, 2.0));
	worn = smoothstep(0.42, 0.85, worn * (0.5 + n) + (patchy - 0.5) * 0.35) * (1.0 - quality) * 0.85;
	col = mix(col, mix(vec3(0.150, 0.112, 0.066), vec3(0.095, 0.070, 0.042), patchy), worn);
	col *= 0.70 + 0.40 * fine + 0.22 * blade;

	vec2 m = vec2(abs(at.x), at.y);
	float l = edge(rect(at, vec2(0.0), vec2(52.5, 34.0)));
	l = max(l, edge(at.x) * inside);
	l = max(l, edge(length(at) - 9.15));
	l = max(l, edge(rect(m, vec2(52.5 - 8.25, 0.0), vec2(8.25, 20.16))));
	l = max(l, edge(rect(m, vec2(52.5 - 2.75, 0.0), vec2(2.75, 9.16))));
	l = max(l, edge(length(m - vec2(41.5, 0.0)) - 9.15) * step(m.x, 36.0));
	l = max(l, edge(length(vec2(m.x, abs(at.y)) - vec2(52.5, 34.0)) - 1.0) * inside);
	l = max(l, 1.0 - smoothstep(0.12, 0.16, min(length(at), length(m - vec2(41.5, 0.0)))));
	l *= (0.62 + 0.38 * fine) * (1.0 - worn * 0.55) * (0.85 + 0.25 * blade);
	/* In snow the lines are painted blue, as they are in real winters. */
	col = mix(col, mix(vec3(0.80, 0.82, 0.78), vec3(0.03, 0.09, 0.42), step(0.1, snow)), clamp(l, 0.0, 1.0) * 0.9);
	float white = snow * smoothstep(0.42, 0.95, patchy + n * 0.4) * 1.15 * (1.0 - l);
	col = mix(col, vec3(0.75, 0.80, 0.86), white);
	float pool = smoothstep(0.52, 0.72, n * 0.6 + patchy * 0.5) * wet * (0.35 + 0.65 * (1.0 - quality));
	ALBEDO = col * (1.0 - 0.32 * wet - 0.2 * pool);
	ROUGHNESS = mix(0.93, mix(0.66, 0.15, pool), wet);
	SPECULAR = mix(0.12, 0.3, wet);
	/* Small bumps, so low light rakes across the turf. */
	float h = (fine * 0.018 + blade * 0.008) * near;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * (1.0 - pool));
	if (shell > 0.0) {
		vec2 g = at * 95.0;
		float tall = hash(floor(g)) * (0.55 + 0.45 * n);
		float r = length(fract(g) - 0.5);
		if (tall < shell || r > 0.62 * (1.0 - shell) + 0.12 || worn > 0.55) discard;
		ALBEDO *= 0.62 + 0.75 * shell;
	}
}
