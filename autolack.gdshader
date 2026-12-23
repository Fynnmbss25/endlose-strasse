// Autolack der Blender-Autos: Farbe wählbar, dazu Staub, Ausbleichen und etwas Rost.
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.7, 0.3, 0.12);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float wear = 1.0;
varying vec3 obj;
varying vec3 on;

void vertex() {
	obj = VERTEX;
	on = NORMAL;
}

float tri(vec3 p, vec3 w) {
	return texture(noise, p.zy).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z;
}

void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(4.0));
	w /= w.x + w.y + w.z;
	float big = tri(obj * 0.45, w);
	float fine = tri(obj * 2.3 + 0.37, w);
	float tiny = tri(obj * 9.0, w);
	float low = 1.0 - smoothstep(0.25, 0.85, obj.y);
	vec3 c = paint * mix(0.88, 1.08, big);
	float dust = clamp((low * 0.42 + 0.03 + max(on.y, 0.0) * 0.10) * smoothstep(0.25, 0.75, fine * 0.6 + big * 0.4) * wear, 0.0, 0.7);
	float rust = smoothstep(0.70, 0.76, big * 0.55 + fine * 0.35 + tiny * 0.12 + low * 0.10) * wear;
	c = mix(c, mix(vec3(0.16, 0.055, 0.02), vec3(0.28, 0.12, 0.05), tiny), rust * 0.9);
	c = mix(c, vec3(0.42, 0.31, 0.20), dust);
	ALBEDO = c;
	ROUGHNESS = clamp(0.32 + fine * 0.12 + dust * 0.8 + rust * 0.5, 0.0, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	CLEARCOAT = 0.5 * (1.0 - rust) * (1.0 - dust);
	CLEARCOAT_ROUGHNESS = 0.12 + fine * 0.1;
}
