shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D wave_a : hint_normal;
uniform sampler2D wave_b : hint_normal;
uniform vec4 shallow : source_color = vec4(0.16, 0.34, 0.36, 1.0);
uniform vec4 deep : source_color = vec4(0.02, 0.07, 0.10, 1.0);
uniform float wave_h = 0.18;
uniform float foam_amt = 1.0;
uniform float ice = 0.0;
varying vec3 wpos;
vec3 gerstner(vec2 p, vec2 dir, float k, float a, float s) {
	float f = k * (dot(dir, p) - s * TIME);
	return vec3(dir.x * a * cos(f), a * sin(f), dir.y * a * cos(f));
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 g = gerstner(w.xz, normalize(vec2(1.0, 0.3)), 0.35, wave_h, 1.4)
	       + gerstner(w.xz, normalize(vec2(-0.4, 1.0)), 0.6, wave_h * 0.5, 1.9)
	       + gerstner(w.xz, normalize(vec2(0.7, -0.8)), 1.3, wave_h * 0.18, 2.6);
	VERTEX += g;
	wpos = w + g;
}
void fragment() {
	vec2 uva = wpos.xz * 0.045 + TIME * vec2(0.012, 0.007);
	vec2 uvb = wpos.xz * 0.11 - TIME * vec2(0.009, 0.015);
	vec3 n = normalize(mix(texture(wave_a, uva).rgb, texture(wave_b, uvb).rgb, 0.5) * 2.0 - 1.0);
	NORMAL_MAP = mix(texture(wave_a, uva).rgb, texture(wave_b, uvb).rgb, 0.5);
	NORMAL_MAP_DEPTH = 0.7;
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	float thick = clamp(VERTEX.z - view.z, 0.0, 40.0);
	float k = 1.0 - exp(-thick * 0.18);
	vec2 refr = SCREEN_UV + n.xy * 0.02 * clamp(thick, 0.0, 1.0);
	vec3 under = texture(screen_tex, refr).rgb;
	vec3 col = mix(under * shallow.rgb * 1.6, deep.rgb, k);
	float foam = smoothstep(0.35, 0.0, thick) * foam_amt * 0.8;
	foam *= 0.6 + 0.4 * sin(wpos.x * 3.0 + TIME * 2.0) * sin(wpos.z * 2.7 - TIME * 1.3);
	col = mix(col, vec3(0.92), clamp(foam, 0.0, 1.0));
	col = mix(col, vec3(0.80, 0.88, 0.92), ice);
	ALBEDO = col;
	ROUGHNESS = mix(0.04, 0.5, ice);
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
