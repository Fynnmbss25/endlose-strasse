// Ferne Berge: Fels- und Sandtextur, vom Sonnenlicht beleuchtet, mit Dunst nach hinten
shader_type spatial;
render_mode fog_disabled, shadows_disabled;

uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 haze_color : source_color = vec3(0.89, 0.79, 0.65);
uniform float haze_light = 1.0; // Helligkeit des Dunstes (Tag 1, Nacht klein)
uniform vec3 rock_tint : source_color = vec3(0.72, 0.5, 0.38);

varying vec3 lpos;
varying float dist01;

void vertex() {
	lpos = VERTEX;
	dist01 = clamp((length(VERTEX.xz) - 950.0) / 1300.0, 0.0, 1.0);
}

vec3 tri(sampler2D t, vec3 p, vec3 n, float s) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.yz * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 rock = tri(rock_alb, lpos, n, 1.0 / 60.0);
	vec3 sand = texture(sand_alb, lpos.xz / 45.0).rgb;
	// flache Stellen sandig, steile felsig
	float flat_k = smoothstep(0.55, 0.85, n.y);
	vec3 col = mix(rock * rock_tint * 1.15, sand * vec3(1.05, 0.92, 0.8), flat_k);
	// Luftperspektive: nach hinten heller und blasser
	float haze = mix(0.08, 0.4, dist01);
	ALBEDO = mix(col, haze_color * 0.8, haze * 0.6);
	EMISSION = haze_color * haze * 0.22 * haze_light;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
