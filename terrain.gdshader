// Wüstenboden: grober Sand, steiniger Boden (Bankett, Plätze, Flecken), feiner Sand und Fels an Hängen.
// Gewichte kommen aus den Vertexfarben: r = steinig, g = feiner Sand, b = Fels.
shader_type spatial;

uniform sampler2D base_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wts;
varying vec3 wpos;
varying vec3 zone; // x = Salzpfanne, y = rote Erde, z = Buschsteppe

void vertex() {
	wts = COLOR.rgb;
	wpos = VERTEX;
	zone = vec3(UV2.x, UV2.y, COLOR.a);
}

vec3 two(sampler2D t, vec2 uv, vec2 uv2) {
	return mix(texture(t, uv).rgb, texture(t, uv2).rgb, 0.4);
}

void fragment() {
	vec2 uv = wpos.xz / 3.5;
	vec2 uv2 = wpos.xz / 19.0 + vec2(0.37, 0.71);
	float rk = smoothstep(0.25, 0.75, wts.r);
	float sd = smoothstep(0.25, 0.75, wts.g) * (1.0 - rk);
	float cl = smoothstep(0.3, 0.7, wts.b);
	vec3 col = two(base_alb, uv, uv2);
	col = mix(col, two(rock_alb, uv, uv2), rk);
	col = mix(col, two(sand_alb, uv * 0.8, uv2), sd);
	col = mix(col, texture(cliff_alb, uv * 0.5).rgb, cl);
	// großflächige Farbschwankung, damit die Wüste nicht gleichförmig wirkt
	float big = texture(base_alb, wpos.xz / 160.0).r;
	col *= 0.88 + 0.24 * big;
	col *= vec3(1.06, 1.0, 0.95);
	// Buschsteppe: etwas dunklerer, olivgrauer Boden mit trockenem Gras
	float grass = smoothstep(0.35, 0.75, texture(sand_alb, wpos.xz / 7.0 + 0.5).g) * zone.z;
	col = mix(col, col * vec3(0.9, 0.9, 0.78), zone.z * 0.7);
	col = mix(col, vec3(0.62, 0.56, 0.36), grass * 0.35);
	// rote Erde: eisenhaltiger, rötlicher Boden
	col = mix(col, col * vec3(1.18, 0.72, 0.55), zone.y * 0.9);
	// Salzpfanne: weiße Kruste mit feinen Rissen, an den Rändern fleckig
	float lum = dot(texture(rock_alb, uv * 0.6).rgb, vec3(0.33));
	// Risse: dunkle Linien aus einem Wabenmuster (Salzpolygone, etwa 1,5 m groß)
	vec2 cp = wpos.xz / 1.6;
	vec2 cell = floor(cp);
	float dmin = 9.0;
	float d2 = 9.0;
	for (int yy = -1; yy <= 1; yy++) {
		for (int xx = -1; xx <= 1; xx++) {
			vec2 c = cell + vec2(float(xx), float(yy));
			vec2 o = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float dd = length(cp - c - o);
			if (dd < dmin) { d2 = dmin; dmin = dd; } else if (dd < d2) { d2 = dd; }
		}
	}
	float crack = smoothstep(0.07, 0.0, d2 - dmin) * (1.0 - smoothstep(20.0, 60.0, length(VERTEX)));
	float salt = smoothstep(0.05, 0.6, zone.x + (big - 0.5) * 0.5);
	vec3 crust = vec3(0.56, 0.54, 0.5) * (0.86 + 0.22 * lum) * (0.94 + 0.12 * big);
	crust = mix(crust, crust * vec3(0.62, 0.58, 0.52), crack * 0.8);
	col = mix(col, crust, salt * 0.88);
	ALBEDO = col;
	vec3 n = texture(base_nor, uv).rgb;
	n = mix(n, texture(rock_nor, uv).rgb, rk);
	n = mix(n, texture(sand_nor, uv * 0.8).rgb, sd);
	n = mix(n, texture(cliff_nor, uv * 0.5).rgb, cl);
	n = mix(n, mix(vec3(0.5, 0.5, 1.0), texture(rock_nor, uv * 0.6).rgb, 0.4), salt);
	NORMAL_MAP = n;
	// feine Unebenheiten in der Ferne ausblenden, sonst flimmert der Boden
	float dist = length(VERTEX);
	NORMAL_MAP_DEPTH = 1.1 * (1.0 - smoothstep(25.0, 120.0, dist) * 0.8);
	ROUGHNESS = 0.95;
}
