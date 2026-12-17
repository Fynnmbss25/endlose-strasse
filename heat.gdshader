// Hitzeflimmern: verzerrt das Bild leicht, wo man flach über heißen Boden in die Ferne schaut
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture;
uniform float strength = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	v.xyz /= v.w;
	float dist = length(v.xyz);
	vec3 wdir = (INV_VIEW_MATRIX * vec4(normalize(v.xyz), 0.0)).xyz;
	// nur fast waagerecht und ab etwa 40 m Entfernung
	float w = smoothstep(35.0, 160.0, dist) * smoothstep(0.075, 0.004, abs(wdir.y + 0.012)) * strength;
	if (depth <= 0.0000001) {
		w *= 0.35; // Himmel direkt über dem Horizont nur ein wenig
	}
	vec2 uv = SCREEN_UV;
	float t = TIME;
	vec2 off = vec2(
		sin(uv.y * 820.0 + t * 7.3) * 0.55 + sin(uv.y * 310.0 - t * 4.1 + uv.x * 40.0) * 0.45,
		sin(uv.x * 260.0 + t * 5.2 + uv.y * 600.0) * 0.5
	) * 0.0011 * w;
	ALBEDO = texture(screen_tex, uv + off).rgb;
	ALPHA = clamp(w * 6.0, 0.0, 1.0);
}
