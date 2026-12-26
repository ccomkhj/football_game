shader_type spatial;
/* Town walls with windows. At night some are lit. */
uniform vec3 wall : source_color = vec3(0.7, 0.5, 0.4);
uniform float night = 0.0;
uniform float brick = 1.0;
varying vec3 at;
varying vec3 face;
varying flat float id;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = (VERTEX + vec3(0.0, 0.5, 0.0)) * size;
	face = NORMAL;
	id = hash(MODEL_MATRIX[3].xz);
}
void fragment() {
	float u = abs(face.x) > 0.5 ? at.z : at.x;
	vec2 cell = vec2(u / 2.4 + 0.5, at.y / 2.8);
	vec2 f = fract(cell);
	float upright = 1.0 - step(0.5, abs(face.y));
	float glass = step(0.28, f.x) * step(f.x, 0.72) * step(0.32, f.y) * step(f.y, 0.80) * upright;
	float frame = step(0.24, f.x) * step(f.x, 0.76) * step(0.27, f.y) * step(f.y, 0.85) * upright;
	float bar = step(abs(f.x - 0.5), 0.02) + step(abs(f.y - 0.56), 0.02);
	float n = hash(floor(cell) + id * 91.0);
	vec2 b = vec2(u * 4.0 + step(0.5, fract(at.y * 6.0)) * 0.5, at.y * 12.0);
	float near = 1.0 - smoothstep(0.2, 0.8, length(fwidth(b)));
	float mortar = step(0.92, fract(b.x)) + step(0.86, fract(b.y));
	vec3 col = wall * (0.86 + 0.22 * hash(floor(b)) * near) * (1.0 - 0.25 * clamp(mortar, 0.0, 1.0) * near * brick);
	col *= 0.75 + 0.25 * smoothstep(0.0, 1.5, at.y);
	col = mix(col, vec3(0.75, 0.73, 0.68), frame);
	col = mix(col, vec3(0.05, 0.07, 0.09), glass * (1.0 - min(bar, 1.0)));
	ALBEDO = col;
	ROUGHNESS = mix(0.9, 0.15, glass);
	EMISSION = vec3(1.0, 0.68, 0.32) * glass * (1.0 - min(bar, 1.0)) * step(0.55, n) * night * 1.6;
}
