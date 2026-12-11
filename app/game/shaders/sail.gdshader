shader_type spatial;
render_mode cull_disabled;
uniform vec4 color_a : source_color = vec4(0.72, 0.16, 0.12, 1.0);
uniform vec4 color_b : source_color = vec4(0.92, 0.86, 0.74, 1.0);
uniform float wind = 1.0;
void vertex() {
	float t = TIME * 1.6;
	VERTEX.x += sin(UV.x * 3.14159) * (0.06 * sin(t + UV.y * 3.0) + 0.04) * wind;
}
void fragment() {
	float band = step(0.5, fract(UV.x * 3.0));
	vec3 c = mix(color_a.rgb, color_b.rgb, band);
	float weave = 0.92 + 0.08 * sin(UV.y * 300.0) * sin(UV.x * 300.0);
	ALBEDO = c * weave;
	ROUGHNESS = 0.95;
	BACKLIGHT = c * 0.5;
}
