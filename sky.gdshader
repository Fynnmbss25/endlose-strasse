// Himmel mit Tageszeit: Farbverlauf, Sonne, Mond, Sterne und ziehende Wolken
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.25, 0.5, 0.83);
uniform vec3 horizon_color : source_color = vec3(0.81, 0.88, 0.92);
uniform vec3 below_color : source_color = vec3(0.85, 0.78, 0.68);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.82);
uniform float sun_vis = 1.0;
uniform float moon_vis = 0.0;
uniform float star_vis = 0.0;
// Wolken
uniform float cloud_on = 1.0;
uniform float cloud_cover = 0.42; // 0 klar, 1 bedeckt
uniform float cloud_light = 1.0; // Tag 1, Nacht klein
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.64, 0.7);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Zufallswert ohne sin(), damit auf der Grafikkarte keine Streifen entstehen
float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += vnoise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 col = mix(horizon_color, top_color, pow(h, 0.55));
	col = mix(col, below_color, smoothstep(0.02, -0.05, d.y));
	float s = dot(d, normalize(sun_dir));
	vec3 sunc = sun_color * (smoothstep(0.9993, 0.9996, s) * 14.0 + pow(max(s, 0.0), 80.0) * 0.6 + pow(max(s, 0.0), 6.0) * 0.12) * sun_vis;
	float m = dot(d, -normalize(sun_dir));
	vec3 moonc = vec3(0.85, 0.88, 0.95) * smoothstep(0.99955, 0.9997, m) * 2.0 * moon_vis;
	moonc += vec3(0.4, 0.45, 0.6) * pow(max(m, 0.0), 120.0) * 0.25 * moon_vis;
	vec3 starc = vec3(0.0);
	if (star_vis > 0.0 && d.y > 0.0) {
		vec3 c = floor(d * 260.0);
		float st = hash(c);
		float tw = step(0.9965, st) * (0.5 + 0.5 * hash(c + 3.1));
		starc = vec3(tw) * star_vis * smoothstep(0.0, 0.15, d.y);
	}
	// Wolkenschicht: Projektion auf eine Ebene über der Welt, langsam vom Wind getrieben
	float cl = 0.0;
	vec3 cloudc = vec3(0.0);
	if (cloud_on > 0.5 && d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.12) * 1.6;
		vec2 wind = vec2(TIME * 0.006, TIME * 0.0025);
		float n = fbm(uv + wind);
		float n2 = fbm(uv * 0.35 - wind * 0.5 + 4.0);
		float dens = n * 0.75 + n2 * 0.45;
		cl = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.28, dens);
		cl *= smoothstep(0.01, 0.12, d.y); // am Horizont ausblenden
		// Licht: oben hell, dicke Stellen dunkler, zur Sonne hin durchleuchtet
		float thick = smoothstep(0.0, 1.0, (dens - (1.0 - cloud_cover)) * 2.2);
		vec3 lit = mix(vec3(1.0), cloud_shade, thick * 0.65);
		vec3 base = mix(horizon_color, vec3(1.0), 0.55);
		cloudc = lit * base * cloud_light;
		cloudc += sun_color * pow(max(s, 0.0), 8.0) * 0.55 * sun_vis * (1.0 - thick * 0.5);
		cloudc = mix(cloudc, horizon_color * 0.9, smoothstep(0.25, 0.02, d.y) * 0.6);
	}
	col += starc * (1.0 - cl);
	col += moonc * (1.0 - cl * 0.85);
	col += sunc * (1.0 - cl * 0.92);
	col = mix(col, cloudc, cl * 0.92);
	COLOR = col;
}
