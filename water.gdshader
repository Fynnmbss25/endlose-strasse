// Wasser für Sumpf und Küste. Vertexfarbe: r = Tiefe / 6 m, g = Anteil Küste (sonst Sumpf)
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform sampler2D waves : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying float depth;
varying float sea;

void vertex() {
	depth = COLOR.r * 6.0;
	sea = COLOR.g;
	wpos = VERTEX;
	// sanfte Dünung, zum Ufer hin flacher
	float amp = 0.10 * sea * clamp(depth * 0.5, 0.0, 1.0);
	VERTEX.y += amp * (sin(wpos.x * 0.21 + TIME * 1.1) + 0.6 * sin(wpos.z * 0.33 - TIME * 0.8 + wpos.x * 0.1));
}

void fragment() {
	float t = TIME;
	vec3 n1 = texture(waves, wpos.xz / 9.0 + vec2(t * 0.018, t * 0.011)).rgb;
	vec3 n2 = texture(waves, wpos.xz / 23.0 - vec2(t * 0.009, t * 0.013)).rgb;
	vec3 nt = normalize((n1 + n2) - 1.0);
	float dist = length(VERTEX);
	float strength = mix(0.10, 0.34, sea) * (1.0 - smoothstep(60.0, 260.0, dist) * 0.7);
	vec3 wn = normalize(vec3(nt.x * strength, 1.0, nt.y * strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 shallow = mix(vec3(0.085, 0.085, 0.035), vec3(0.09, 0.36, 0.34), sea);
	vec3 deep = mix(vec3(0.022, 0.026, 0.012), vec3(0.010, 0.085, 0.15), sea);
	vec3 col = mix(shallow, deep, clamp(depth / mix(1.0, 4.5, sea), 0.0, 1.0));
	float a = clamp(mix(0.55, 0.30, sea) + depth * mix(0.6, 0.30, sea), 0.0, 0.96);
	// Schaum: Streifen laufen auf das Ufer zu
	float nz = texture(noise_tex, wpos.xz / 14.0 + t * 0.01).r;
	float band = sin(depth * 7.0 + t * 1.1 + nz * 5.0);
	float foam = smoothstep(0.75, 1.0, band) * smoothstep(1.3, 0.15, depth) * smoothstep(0.35, 0.6, nz);
	foam = max(foam, smoothstep(0.16, 0.02, depth) * smoothstep(0.25, 0.5, nz)) * sea;
	// Entengrütze im Sumpf
	float duck = smoothstep(0.62, 0.70, texture(noise_tex, wpos.xz / 31.0).r + 0.10 * texture(noise_tex, wpos.xz / 3.0).r) * (1.0 - sea);
	col = mix(col, vec3(0.85, 0.9, 0.92), foam * 0.85);
	col = mix(col, vec3(0.055, 0.095, 0.020) * (0.6 + 0.9 * texture(noise_tex, wpos.xz / 1.3).r), duck * 0.9);
	ALBEDO = col;
	ALPHA = max(max(a, fres), max(foam, duck * 0.95)) * smoothstep(0.0, 0.05, depth);
	ROUGHNESS = mix(mix(0.10, 0.06, sea), 0.9, max(foam, duck));
	SPECULAR = mix(0.5, 0.1, duck);
}
