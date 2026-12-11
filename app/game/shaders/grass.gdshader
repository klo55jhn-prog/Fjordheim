shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_col : source_color = vec4(0.14, 0.22, 0.08, 1.0);
uniform vec4 tip_col : source_color = vec4(0.52, 0.55, 0.25, 1.0);
uniform float wind = 1.0;
uniform float snow = 0.0;
uniform vec3 cam_pos;
varying float fade;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	float h = UV.y;
	float s = sin(TIME * 1.9 + w.x * 0.4 + w.z * 0.3) * 0.25 + sin(TIME * 4.3 + w.z) * 0.05;
	VERTEX.x += s * (1.0 - h) * (1.0 - h) * wind * 0.6;
	fade = 1.0 - smoothstep(38.0, 55.0, length(w - cam_pos));
	VERTEX.y *= fade * (1.0 - snow * 0.8);
}
void fragment() {
	vec3 c = mix(tip_col.rgb, base_col.rgb, UV.y);
	c = mix(c, vec3(0.86, 0.9, 0.95), snow * 0.7);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.85;
	BACKLIGHT = c * 0.5;
}
