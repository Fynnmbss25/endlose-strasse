// Asphalt mit weißen Randlinien und gelber, gestrichelter Mittellinie.
// UV.x geht quer über die Straße (0 bis 1), UV.y ist die Länge in Metern.
shader_type spatial;

uniform sampler2D asp_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asp_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asp_rgh : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec2 tuv = vec2(UV.x * 2.0, UV.y / 4.0);
	vec3 a = texture(asp_alb, tuv).rgb;
	float edge = (step(0.03, UV.x) - step(0.055, UV.x)) + (step(0.945, UV.x) - step(0.97, UV.x));
	float dash = (step(0.49, UV.x) - step(0.51, UV.x)) * step(0.55, fract(UV.y / 12.0));
	float wear = 0.75 + 0.25 * texture(asp_alb, tuv * 3.1).r;
	vec3 col = mix(a, vec3(0.78, 0.77, 0.72), edge * wear);
	col = mix(col, vec3(0.78, 0.58, 0.16), dash * wear);
	ALBEDO = col;
	NORMAL_MAP = texture(asp_nor, tuv).rgb;
	ROUGHNESS = mix(texture(asp_rgh, tuv).g, 0.6, max(edge, dash));
}
