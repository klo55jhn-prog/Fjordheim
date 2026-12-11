shader_type sky;
uniform float day = 1.0;          // 0 noche, 1 día
uniform float dusk = 0.0;         // brillo del ocaso
uniform float clouds = 0.3;       // cobertura
uniform float aurora = 0.0;
uniform vec4 zenith_day : source_color = vec4(0.20, 0.42, 0.78, 1.0);
uniform vec4 horizon_day : source_color = vec4(0.66, 0.78, 0.90, 1.0);
uniform vec4 zenith_night : source_color = vec4(0.01, 0.015, 0.04, 1.0);
uniform vec4 horizon_night : source_color = vec4(0.04, 0.06, 0.11, 1.0);
uniform vec4 dusk_col : source_color = vec4(1.0, 0.45, 0.18, 1.0);
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 45.164))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i), hash(i+vec3(1,0,0)), f.x), mix(hash(i+vec3(0,1,0)), hash(i+vec3(1,1,0)), f.x), f.y),
	           mix(mix(hash(i+vec3(0,0,1)), hash(i+vec3(1,0,1)), f.x), mix(hash(i+vec3(0,1,1)), hash(i+vec3(1,1,1)), f.x), f.y), f.z); }
float fbm(vec3 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * n3(p); p *= 2.03; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, -0.2, 1.0);
	vec3 sun = LIGHT0_DIRECTION;
	float sd = max(dot(d, sun), 0.0);
	vec3 zen = mix(zenith_night.rgb, zenith_day.rgb, day);
	vec3 hor = mix(horizon_night.rgb, horizon_day.rgb, day);
	vec3 c = mix(hor, zen, pow(clamp(up, 0.0, 1.0), 0.55));
	// ocaso hacia el sol
	c = mix(c, dusk_col.rgb, dusk * pow(sd, 3.0) * (1.0 - clamp(up * 2.5, 0.0, 1.0)));
	c += dusk_col.rgb * dusk * 0.25 * (1.0 - clamp(up * 3.0, 0.0, 1.0));
	// sol
	c += vec3(1.0, 0.85, 0.6) * pow(sd, 900.0) * 30.0 * clamp(day + dusk, 0.0, 1.0);
	c += vec3(1.0, 0.7, 0.4) * pow(sd, 12.0) * 0.35 * clamp(day + dusk, 0.0, 1.0);
	// estrellas y luna
	float night = 1.0 - day;
	vec3 sp = d * 220.0;
	float st = step(0.9965, hash(floor(sp))) * smoothstep(0.0, 0.25, up);
	st *= 0.6 + 0.4 * sin(TIME * 2.0 + hash(floor(sp)) * 40.0);
	c += vec3(st) * night * (1.0 - clamp(clouds * 1.3, 0.0, 1.0)) * 1.6;
	vec3 moon = normalize(vec3(-sun.x, abs(sun.y) * 0.6 + 0.3, -sun.z));
	float md = dot(d, moon);
	c += vec3(0.85, 0.9, 1.0) * smoothstep(0.9993, 0.9996, md) * night * 3.0;
	c += vec3(0.25, 0.3, 0.45) * pow(max(md, 0.0), 30.0) * night * 0.4;
	// aurora boreal
	if (aurora > 0.01 && up > 0.05) {
		vec2 p = d.xz / (up + 0.25);
		float a = 0.0;
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float w = sin(p.x * 1.3 + fi * 1.7 + TIME * 0.12) * 0.5 + fbm(vec3(p * 0.7, TIME * 0.05 + fi)) * 1.2;
			a += smoothstep(0.35, 0.0, abs(p.y + 1.6 + fi * 0.35 - w)) * (0.6 - fi * 0.12);
		}
		vec3 ac = mix(vec3(0.1, 1.0, 0.55), vec3(0.5, 0.25, 1.0), smoothstep(0.2, 0.7, up));
		c += ac * a * aurora * night * smoothstep(0.05, 0.3, up) * 0.9;
	}
	// nubes
	if (up > 0.0) {
		vec3 cp = vec3(d.xz / (up + 0.12) * 1.4 + vec2(TIME * 0.006, TIME * 0.002), TIME * 0.01);
		float cl = fbm(cp);
		float cover = smoothstep(1.0 - clouds, 1.25 - clouds * 0.6, cl + 0.25);
		vec3 ccol = mix(vec3(0.08, 0.09, 0.12), vec3(1.0, 0.98, 0.96), clamp(day * 0.9 + 0.1, 0.0, 1.0));
		ccol = mix(ccol, dusk_col.rgb * 1.1, dusk * 0.6);
		ccol *= 0.75 + 0.35 * fbm(cp * 2.0 + 4.0);
		c = mix(c, ccol, cover * smoothstep(0.0, 0.15, up) * 0.95);
	}
	// bajo el horizonte
	c = mix(c, hor * 0.6, smoothstep(0.0, -0.15, d.y));
	COLOR = c;
}
