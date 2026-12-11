shader_type spatial;
// Tejado procedural: paja (kind 0) o tablillas de madera (kind 1). UV.x a lo largo, UV.y por la pendiente.
uniform int kind = 0;
uniform vec4 base_col : source_color = vec4(0.58, 0.46, 0.27, 1.0);
uniform float snow = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	vec3 c;
	float hgt;
	if (kind == 0) {
		float course = fract(uv.y * 5.0);
		float strands = n(vec2(uv.x * 260.0, uv.y * 14.0 + floor(uv.y * 5.0) * 7.0));
		float fine = n(vec2(uv.x * 900.0, uv.y * 40.0));
		hgt = course * 0.6 + strands * 0.3 + fine * 0.1;
		c = base_col.rgb * (0.65 + 0.45 * strands + 0.15 * fine);
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.25, course));
		c = mix(c, vec3(0.30, 0.33, 0.16), smoothstep(0.62, 0.85, n(uv * vec2(18.0, 6.0))) * 0.45);
	} else {
		vec2 g = uv * vec2(40.0, 9.0);
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(g);
		float tone = 0.75 + 0.5 * h(floor(g));
		hgt = f.y;
		c = vec3(0.30, 0.20, 0.13) * tone * (0.55 + 0.45 * f.y);
		c *= 1.0 - 0.5 * smoothstep(0.06, 0.0, f.x) - 0.3 * smoothstep(0.94, 1.0, f.x);
		c *= 0.85 + 0.15 * n(uv * vec2(400.0, 30.0));
	}
	float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	c = mix(c, vec3(0.9, 0.93, 0.97), snow * smoothstep(0.3, 0.6, up) * smoothstep(0.35, 0.55, n(uv * 12.0) + 0.3));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	NORMAL_MAP = normalize(vec3(dFdx(hgt) * -40.0 + 0.5, dFdy(hgt) * -40.0 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.6;
}
