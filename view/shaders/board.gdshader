shader_type spatial;
/* An LED advertising board: scrolls a printed strip and glows. */
uniform sampler2D strip : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float speed = 0.02;
uniform float offset = 0.0;
uniform float span = 0.2;
uniform float power = 1.0;
void fragment() {
	vec2 uv = vec2(fract(UV.x * span + offset + TIME * speed), UV.y);
	vec3 c = textureGrad(strip, uv, dFdx(UV) * vec2(span, 1.0), dFdy(UV) * vec2(span, 1.0)).rgb;
	vec2 cell = abs(fract(UV * vec2(9.8, 0.9) * 40.0) - 0.5);
	float near = 1.0 - smoothstep(0.2, 0.7, length(fwidth(UV * vec2(9.8, 0.9) * 40.0)));
	c *= mix(1.0, 1.15 - 0.7 * smoothstep(0.32, 0.5, max(cell.x, cell.y)), near);
	ALBEDO = c * 0.25;
	EMISSION = c * power;
	ROUGHNESS = 0.4;
}
