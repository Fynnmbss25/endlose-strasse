// Tannenzweige mit Schnee: von oben gesehen weiß, von unten bleiben sie grün
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	vec4 c = texture(tex, UV);
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	fn = dot(fn, VIEW) < 0.0 ? -fn : fn; // zeigt immer zum Betrachter
	float up = (INV_VIEW_MATRIX * vec4(fn, 0.0)).y;
	float s = smoothstep(-0.15, 0.35, up + (c.g - 0.25) * 0.8);
	ALBEDO = mix(c.rgb * vec3(0.62, 0.74, 0.68), vec3(0.70, 0.76, 0.86), s * 0.92);
	BACKLIGHT = vec3(0.12, 0.14, 0.12);
	ROUGHNESS = 0.9;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
