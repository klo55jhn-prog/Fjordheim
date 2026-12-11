shader_type spatial;
uniform vec4 rune_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float seed = 1.0;
uniform float glow = 1.0;
uniform float pulse = 0.0;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.7) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
// trazos de runa: segmentos rectos y diagonales en una cuadrícula
float rune(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv) - 0.5;
	float r = h(cell);
	float d = 1.0;
	d = min(d, abs(f.x + (r - 0.5) * 0.3));                        // tronco vertical
	if (r > 0.3) d = min(d, abs(f.y - f.x * (r > 0.6 ? 1.0 : -1.0)) * 0.8 + step(0.4, abs(f.x - 0.1)) );
	if (r > 0.7) d = min(d, abs(f.y + 0.2) + step(0.25, abs(f.x)));
	return 1.0 - smoothstep(0.03, 0.07, d);
}
void fragment() {
	vec2 uv = UV;
	float stone = n2(uv * 18.0) * 0.5 + n2(uv * 60.0) * 0.25;
	vec3 base = vec3(0.24, 0.24, 0.23) * (0.7 + stone * 0.6);
	float moss = smoothstep(0.55, 0.8, n2(uv * 7.0 + 3.0)) * smoothstep(0.4, 0.0, uv.y - 0.5);
	base = mix(base, vec3(0.22, 0.30, 0.14), moss * 0.6);
	// banda de runas en la cara frontal
	vec2 ru = vec2(lp.x * 5.5 + 0.5, lp.y * 6.0 + 20.0);
	float band = step(abs(lp.x), 0.2) * step(-0.75, lp.y) * step(lp.y, 0.7) * step(0.7, abs(ln.z));
	float r = rune(ru) * band;
	ALBEDO = mix(base, base * 0.35, r);
	ROUGHNESS = 0.92 - r * 0.3;
	float p = 0.75 + 0.25 * sin(TIME * 3.0) * pulse;
	EMISSION = rune_color.rgb * r * 6.0 * glow * p;
}
