shader_type spatial;
render_mode diffuse_burley;
uniform float quality : hint_range(0.0, 1.0) = 0.0;
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15; }
float edge(float d) { float w = fwidth(d) + 0.001; return 1.0 - smoothstep(0.06 - w * 0.5, 0.06 + w, abs(d)); }
float rect(vec2 p, vec2 c, vec2 h) { vec2 d = abs(p - c) - h; return max(d.x, d.y); }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	float n = fbm(at * 0.35);
	float fine = noise(at * 14.0) * 0.6 + noise(at * 37.0) * 0.4;
	float far = clamp(length(fwidth(at)) * 6.0, 0.0, 1.0);
	fine = mix(fine, 0.5, far);
	float inside = step(rect(at, vec2(0.0), vec2(52.5, 34.0)), 0.0);
	float band = smoothstep(-0.04, 0.04, sin(at.x * 3.14159 / 5.25));
	vec3 good = mix(vec3(0.040, 0.165, 0.035), vec3(0.062, 0.225, 0.045), band * inside);
	vec3 rough = mix(vec3(0.075, 0.150, 0.035), vec3(0.110, 0.170, 0.045), n);
	rough = mix(rough, rough * 1.12, band * inside);
	vec3 col = mix(rough, good, 0.25 + quality * 0.75);
	/* Mud where feet wear a poor pitch: the goalmouths and the middle. */
	float worn = exp(-pow(length((abs(at) - vec2(48.0, 0.0)) / vec2(6.5, 7.0)), 2.0)) + 0.7 * exp(-pow(length(at / vec2(14.0, 9.0)), 2.0));
	worn = smoothstep(0.42, 0.8, worn * (0.55 + n)) * (1.0 - quality) * 0.8;
	col = mix(col, vec3(0.115, 0.095, 0.05), worn);
	col *= 0.78 + 0.44 * fine;

	vec2 m = vec2(abs(at.x), at.y);
	float l = edge(rect(at, vec2(0.0), vec2(52.5, 34.0)));
	l = max(l, edge(at.x) * inside);
	l = max(l, edge(length(at) - 9.15));
	l = max(l, edge(rect(m, vec2(52.5 - 8.25, 0.0), vec2(8.25, 20.16))));
	l = max(l, edge(rect(m, vec2(52.5 - 2.75, 0.0), vec2(2.75, 9.16))));
	l = max(l, edge(length(m - vec2(41.5, 0.0)) - 9.15) * step(m.x, 36.0));
	l = max(l, edge(length(vec2(m.x, abs(at.y)) - vec2(52.5, 34.0)) - 1.0) * inside);
	l = max(l, 1.0 - smoothstep(0.12, 0.16, min(length(at), length(m - vec2(41.5, 0.0)))));
	l *= (0.72 + 0.28 * fine) * (1.0 - worn * 0.6);
	ALBEDO = mix(col, vec3(0.86, 0.88, 0.84), l * 0.92);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
