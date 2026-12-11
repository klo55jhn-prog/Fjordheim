shader_type spatial;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 grass : source_color = vec4(0.22, 0.30, 0.13, 1.0);
uniform vec4 grass2 : source_color = vec4(0.36, 0.38, 0.17, 1.0);
uniform vec4 rock : source_color = vec4(0.36, 0.35, 0.33, 1.0);
uniform vec4 sand : source_color = vec4(0.40, 0.36, 0.28, 1.0);
uniform vec4 path_col : source_color = vec4(0.32, 0.25, 0.18, 1.0);
uniform float snow = 0.0;     // 0..1 cobertura de nieve por el tiempo
uniform float snow_line = 26.0;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float d1 = texture(detail, wpos.xz * 0.05).r;
	float d2 = texture(detail, wpos.xz * 0.37).r;
	float slope = 1.0 - wnrm.y;
	vec3 g = mix(grass.rgb, grass2.rgb, smoothstep(0.35, 0.7, d1));
	g *= 0.8 + 0.4 * d2;
	vec3 c = g;
	c = mix(c, sand.rgb * (0.8 + 0.4 * d2), smoothstep(1.4, 0.4, wpos.y));
	// camino alrededor de la plaza y hacia el muelle
	float r = length(wpos.xz);
	float ring = smoothstep(1.6, 0.6, abs(r - 15.0) + d1 * 1.2);
	float toDock = smoothstep(1.5, 0.5, abs(wpos.x - 2.0 + sin(wpos.z * 0.15) * 2.0) + d1) * step(wpos.z, -6.0) * step(-34.0, wpos.z);
	float plaza = smoothstep(7.0, 5.0, r + d1 * 2.0);
	c = mix(c, path_col.rgb * (0.7 + 0.5 * d2), clamp(ring + toDock + plaza * 0.8, 0.0, 1.0) * step(1.0, wpos.y));
	float rk = smoothstep(0.28, 0.5, slope + (d1 - 0.5) * 0.25);
	c = mix(c, rock.rgb * (0.65 + 0.6 * d2), rk);
	float sn = smoothstep(snow_line - 6.0, snow_line + 6.0, wpos.y + d1 * 8.0) * smoothstep(0.75, 0.45, slope);
	sn = max(sn, snow * smoothstep(0.6, 0.3, slope) * (0.75 + 0.25 * d1));
	c = mix(c, vec3(0.9, 0.93, 0.97) * (0.9 + 0.1 * d2), clamp(sn, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.6, sn);
	NORMAL_MAP = texture(detail_n, wpos.xz * 0.25).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.3, sn);
}
