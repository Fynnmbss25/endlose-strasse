// Lack des Coupés: die grüne Vorlage wird zu verblichenem Orange, Chrom, Glas und Reifen bleiben.
shader_type spatial;

uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color = vec3(0.75, 0.34, 0.12);

void fragment() {
	vec3 c = texture(alb, UV).rgb;
	vec3 s = sqrt(c);
	float L = dot(s, vec3(0.299, 0.587, 0.114));
	float m = smoothstep(0.015, 0.06, s.g - max(s.r, s.b * 0.95)) * smoothstep(0.06, 0.13, L);
	vec3 painted = paint * clamp(pow(L / 0.3, 1.4), 0.35, 1.4);
	ALBEDO = mix(c, painted, m);
	vec3 o = texture(orm, UV).rgb;
	ROUGHNESS = mix(o.g, 0.45, m);
	METALLIC = mix(o.b, 0.2, m);
	NORMAL_MAP = texture(nor, UV).rgb;
	CLEARCOAT = m * 0.5;
	CLEARCOAT_ROUGHNESS = 0.3;
}
