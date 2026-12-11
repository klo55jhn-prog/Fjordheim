shader_type spatial;
render_mode cull_disabled;
uniform float wind = 1.0;
uniform float snow = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	float sway = sin(TIME * 1.3 + w.x * 0.21 + w.z * 0.17) * 0.5 + sin(TIME * 2.9 + w.x) * 0.15;
	VERTEX.x += sway * VERTEX.y * VERTEX.y * 0.035 * wind;
	VERTEX.z += cos(TIME * 1.1 + w.z * 0.2) * VERTEX.y * VERTEX.y * 0.02 * wind;
}
void fragment() {
	vec3 c = COLOR.rgb * tint.rgb;
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	c = mix(c, vec3(0.88, 0.92, 0.96), smoothstep(0.35, 0.8, up) * snow);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	BACKLIGHT = c * 0.35;
}
