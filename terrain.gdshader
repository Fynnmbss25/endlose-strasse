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
// Biome: Nadelwald (Nadeln und Moos), Gebirge (Almboden, Schnee), Vulkanland (Lavagestein)
uniform sampler2D forest_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fground_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alp_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alp_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lava_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lava_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wts;
varying vec3 wpos;
varying vec3 zone; // x = Salzpfanne, y = rote Erde, z = Buschsteppe
varying vec4 bio2; // x = Winterland, y = Sumpf, z = Küste
varying vec4 bio; // x = Wald, y = Gebirge, z = Vulkanland, w = Schnee

void vertex() {
	wts = COLOR.rgb;
	wpos = VERTEX;
	zone = vec3(UV2.x, UV2.y, COLOR.a);
	bio = CUSTOM0;
	bio2 = CUSTOM1;
}

// Wabenmuster: Abstand zur nächsten Zellgrenze (für Risse)
float cells(vec2 cp) {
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
	return d2 - dmin;
}

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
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
	// Teure Schichten werden nur berechnet, wo sie auch vorkommen
	vec3 col = two(base_alb, uv, uv2);
	if (rk > 0.004) { col = mix(col, two(rock_alb, uv, uv2), rk); }
	if (sd > 0.004) { col = mix(col, two(sand_alb, uv * 0.8, uv2), sd); }
	if (cl > 0.004) { col = mix(col, texture(cliff_alb, uv * 0.5).rgb, cl); }
	// großflächige Farbschwankung, damit die Wüste nicht gleichförmig wirkt
	float big = texture(base_alb, wpos.xz / 160.0).r;
	col *= 0.88 + 0.24 * big;
	col *= vec3(1.06, 1.0, 0.95);
	// Buschsteppe: etwas dunklerer, olivgrauer Boden mit trockenem Gras
	if (zone.z > 0.004) {
		float grass = smoothstep(0.35, 0.75, texture(sand_alb, wpos.xz / 7.0 + 0.5).g) * zone.z;
		col = mix(col, col * vec3(0.9, 0.9, 0.78), zone.z * 0.7);
		col = mix(col, vec3(0.62, 0.56, 0.36), grass * 0.35);
	}
	// rote Erde: eisenhaltiger, rötlicher Boden
	col = mix(col, col * vec3(1.18, 0.72, 0.55), zone.y * 0.9);
	// Salzpfanne: weiße Kruste mit feinen Rissen (Wabenmuster, etwa 1,5 m groß), an den Rändern fleckig
	float salt = smoothstep(0.05, 0.6, zone.x + (big - 0.5) * 0.5) * step(0.004, zone.x);
	if (salt > 0.004) {
		float lum = dot(texture(rock_alb, uv * 0.6).rgb, vec3(0.33));
		float crack = smoothstep(0.07, 0.0, cells(wpos.xz / 1.6)) * (1.0 - smoothstep(20.0, 60.0, length(VERTEX)));
		vec3 crust = vec3(0.56, 0.54, 0.5) * (0.86 + 0.22 * lum) * (0.94 + 0.12 * big);
		crust = mix(crust, crust * vec3(0.62, 0.58, 0.52), crack * 0.8);
		col = mix(col, crust, salt * 0.88);
	}
	// Biome (das Bankett an der Straße bleibt Schotter)
	float keep = 1.0 - rk * 0.85;
	float wf = bio.x * keep * (1.0 - cl * 0.7);
	float wm = bio.y * keep;
	float wv = bio.z * keep;
	float sn = bio.w * (1.0 - cl * 0.75);
	float bd = clamp(1.0 - bio.x - bio.y - bio.z - bio2.x - bio2.y - bio2.z, 0.0, 1.0); // Anteil Wüste
	vec3 emit = vec3(0.0);
	float wetness = 0.0;
	vec3 n = texture(base_nor, uv).rgb;
	if (rk > 0.004) { n = mix(n, texture(rock_nor, uv).rgb, rk); }
	if (sd > 0.004) { n = mix(n, texture(sand_nor, uv * 0.8).rgb, sd); }
	if (cl > 0.004) { n = mix(n, texture(cliff_nor, uv * 0.5).rgb, cl); }
	if (salt > 0.004) { n = mix(n, mix(vec3(0.5, 0.5, 1.0), texture(rock_nor, uv * 0.6).rgb, 0.4), salt); }
	if (bd < 0.996) {
		// Bankett außerhalb der Wüste: grauer Schotter statt rötlichem Wüstensand
		vec3 grav = vec3(dot(col, vec3(0.33))) * vec3(0.92, 0.92, 0.95) * mix(1.0, 0.5, bio.z);
		col = mix(col, grav, rk * (1.0 - bd) * 0.85);
		float nb = vnoise(wpos.xz / 38.0) * 0.65 + vnoise(wpos.xz / 9.0) * 0.35;
		float patch = smoothstep(0.4, 0.7, nb);
		if (wf > 0.004) {
			// Waldboden: Nadelstreu, dazwischen moosige Flecken
			vec3 fcol = two(forest_alb, uv * 0.9, uv2) * vec3(0.62, 0.6, 0.5);
			fcol = mix(fcol, two(fground_alb, uv, uv2) * vec3(0.62, 0.78, 0.5), patch * 0.75);
			col = mix(col, fcol, wf);
			n = mix(n, texture(forest_nor, uv * 0.9).rgb, wf);
		}
		if (bio.y > 0.004) {
			// Gebirge: Almboden mit Grasflecken, graue Felswände
			vec3 acol = two(alp_alb, uv, uv2) * mix(vec3(0.62, 0.74, 0.5), vec3(0.85, 0.85, 0.82), patch);
			col = mix(col, acol, wm * (1.0 - cl));
			n = mix(n, texture(alp_nor, uv).rgb, wm * (1.0 - cl));
			if (cl > 0.004) {
				vec3 mrock = mix(texture(cliff_alb, uv * 0.5).rgb, texture(alp_alb, uv * 0.35).rgb, 0.5);
				mrock = vec3(dot(mrock, vec3(0.33))) * vec3(0.78, 0.79, 0.83);
				col = mix(col, mrock, bio.y * cl);
				n = mix(n, mix(texture(cliff_nor, uv * 0.5).rgb, texture(alp_nor, uv * 0.35).rgb, 0.5), bio.y * cl);
			}
			float snow = smoothstep(0.15, 0.6, sn + (big - 0.5) * 0.3);
			if (snow > 0.004) {
				col = mix(col, two(snow_alb, uv * 0.6, uv2) * vec3(0.95, 0.97, 1.02), snow);
				n = mix(n, mix(vec3(0.5, 0.5, 1.0), n, 0.35), snow);
			}
		}
		if (wv > 0.004) {
			// Vulkanland: schwarzes Lavagestein mit rötlichen Ascheflächen und glühenden Rissen
			vec3 lcol = two(lava_alb, uv * 0.7, uv2) * vec3(0.28, 0.26, 0.25);
			lcol = mix(lcol, lcol * vec3(1.55, 1.05, 0.9), smoothstep(0.55, 0.8, nb) * 0.7);
			col = mix(col, lcol, wv);
			n = mix(n, texture(lava_nor, uv * 0.7).rgb, wv);
			float field = smoothstep(0.55, 0.68, vnoise(wpos.xz / 70.0 + 13.0)) * bio.z * (1.0 - rk) * (1.0 - smoothstep(60.0, 140.0, length(VERTEX)));
			if (field > 0.004) {
				float lcrack = smoothstep(0.12, 0.0, cells(wpos.xz / 3.0)) * field;
				float pulse = 0.75 + 0.25 * sin(TIME * 0.8 + wpos.x * 0.05 + wpos.z * 0.04);
				col = mix(col, vec3(0.08, 0.03, 0.02), lcrack * 0.7);
				emit = vec3(1.0, 0.32, 0.06) * lcrack * 2.6 * pulse;
			}
		}
		if (bio2.x > 0.004) {
			// Winterland: geschlossene Schneedecke, am Straßenrand schaut Schotter durch
			float s = smoothstep(0.12, 0.55, bio2.x * (1.0 - rk * 0.55) + (nb - 0.5) * 0.35);
			vec3 scol = two(snow_alb, uv * 0.6, uv2) * mix(vec3(0.66, 0.73, 0.86), vec3(0.78, 0.82, 0.91), patch);
			col = mix(col, scol, s);
			n = mix(n, mix(vec3(0.5, 0.5, 1.0), n, 0.3), s);
		}
		if (bio2.y > 0.004) {
			// Sumpf: dunkler Schlamm mit Moos, zum Wasser hin nass
			float ws = bio2.y * keep;
			vec3 mud = two(fground_alb, uv, uv2) * vec3(0.27, 0.27, 0.19);
			vec3 moss = two(forest_alb, uv * 0.9, uv2) * vec3(0.27, 0.44, 0.17);
			col = mix(col, mix(mud, moss, patch * smoothstep(0.1, 0.7, wpos.y)), ws);
			n = mix(n, texture(forest_nor, uv * 0.9).rgb, ws);
			wetness = bio2.y * smoothstep(0.55, 0.05, wpos.y);
		}
		if (bio2.z > 0.004) {
			// Küste: heller Sand, landeinwärts wächst Gras
			vec3 beach = two(sand_alb, uv * 0.8, uv2);
			beach = mix(vec3(dot(beach, vec3(0.33))), beach, 0.35) * vec3(1.22, 1.13, 0.96);
			float grass = smoothstep(2.6, 4.2, wpos.y + (nb - 0.5) * 2.4);
			beach = mix(beach, two(fground_alb, uv, uv2) * vec3(0.50, 0.82, 0.32), grass * 0.92);
			col = mix(col, beach, bio2.z * keep);
			n = mix(n, texture(sand_nor, uv * 0.8).rgb, bio2.z * keep);
			wetness = max(wetness, bio2.z * smoothstep(0.35, 0.05, wpos.y));
		}
		col *= 1.0 - 0.45 * wetness;
	}
	ALBEDO = col;
	EMISSION = emit;
	NORMAL_MAP = n;
	// feine Unebenheiten in der Ferne ausblenden, sonst flimmert der Boden
	float dist = length(VERTEX);
	NORMAL_MAP_DEPTH = 1.1 * (1.0 - smoothstep(25.0, 120.0, dist) * 0.8);
	ROUGHNESS = mix(0.95, 0.35, wetness);
}
