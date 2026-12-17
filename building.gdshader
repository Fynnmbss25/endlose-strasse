// Gebäude-Oberflächen im Wüsten-Look: Fototextur als Feinstruktur (in Weltkoordinaten, keine UVs nötig),
// dazu Verwitterung: ausgeblichen, Staub am Fuß der Wände und auf Oberseiten, Schlieren und Flecken.
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_detail = false;
uniform float detail_scale = 2.5;
uniform float strength = 0.7;
uniform float weather = 1.0;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform vec4 emit : source_color = vec4(0.0);
uniform float emit_energy = 0.0;
// Baukasten-Teile (Kenney): eigene Farbtextur, umgefärbt
uniform sampler2D base_tex : source_color, filter_linear_mipmap;
uniform bool has_base = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;

instance uniform float site_base = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 tri(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 a = texture(detail, p.zy / detail_scale).rgb;
	vec3 b = texture(detail, p.xz / detail_scale).rgb;
	vec3 c = texture(detail, p.xy / detail_scale).rgb;
	return a * w.x + b * w.y + c * w.z;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo.rgb;
	if (has_base) {
		vec3 b = texture(base_tex, UV).rgb;
		float L = dot(b, vec3(0.299, 0.587, 0.114));
		col *= mix(b, tint.rgb * (0.15 + L * 2.4), tint_amount);
	}
	if (has_detail) {
		vec3 d = tri(wpos, wnrm);
		vec3 avg = textureLod(detail, vec2(0.5), 12.0).rgb;
		float lum = dot(d, vec3(0.333)) / max(0.04, dot(avg, vec3(0.333)));
		col *= mix(vec3(1.0), clamp(mix(vec3(lum), d / max(avg, vec3(0.04)), 0.35), 0.0, 2.0), strength);
	}
	if (weather > 0.0) {
		float ly = wpos.y - site_base;
		float L = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(L) * vec3(1.06, 0.97, 0.84), 0.28 * weather); // von der Sonne ausgeblichen
		float blot = vnoise(wpos.xz * 0.6 + wpos.y * 0.4) * vnoise(vec2(wpos.x + wpos.z, wpos.y) * 1.7);
		col *= 1.0 - 0.22 * weather * smoothstep(0.25, 0.6, blot); // Flecken
		float streak = vnoise(vec2((wpos.x + wpos.z) * 5.0, wpos.y * 0.25));
		col *= 1.0 - 0.13 * weather * smoothstep(0.55, 0.95, streak) * smoothstep(0.0, 1.5, ly); // Schlieren
		float dust = (1.0 - smoothstep(0.0, 0.9 + 0.5 * vnoise(wpos.xz * 2.0), ly)) * (1.0 - wnrm.y * wnrm.y);
		col = mix(col, vec3(0.42, 0.29, 0.18), dust * 0.75 * weather); // roter Staub am Fuß
		float top = smoothstep(0.6, 0.95, wnrm.y) * smoothstep(0.2, 0.4, ly);
		col = mix(col, vec3(0.62, 0.48, 0.34), top * 0.35 * weather); // Staub auf Oberseiten
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit.rgb * emit_energy;
}
