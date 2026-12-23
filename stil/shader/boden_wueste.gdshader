shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Wueste mit Gleis auf z = 0: gerippter Sand, rissiger roter Lehm, Sandschleier im Wind.
#include "res://stil/shader/aquarell.gdshaderinc"
uniform float sturm = 0.0; // so dicht weht der Sand

vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
float in_box(float v, float h) { return smoothstep(h + 0.035, h - 0.035, abs(v)); }

// Schwellen alle 1,5 m, darueber zwei Schienen, alles mit Tuscherand
vec3 gleis(vec3 c, vec2 p, float korn, float wolke) {
	float s = floor(p.x / 1.5);
	float x = (fract(p.x / 1.5) - 0.5) * 1.5 + 0.07 * (h2(vec2(s, 3.0)).x - 0.5) + p.y * 0.05 * (h2(vec2(s, 7.0)).x - 0.5);
	float l = 1.42 + 0.14 * h2(vec2(s, 9.0)).y;
	float bett = smoothstep(2.7, 2.1, abs(p.y) + 0.9 * (wolke - 0.5));
	c = mix(c, vec3(0.50, 0.40, 0.36), bett * 0.62);
	c *= 1.0 - 0.18 * bett * step(0.62, korn);
	c = mix(c, vec3(0.15, 0.10, 0.12), 0.8 * in_box(x + 0.05, 0.36) * in_box(p.y - 0.10, l + 0.08));
	vec3 holz = mix(vec3(0.33, 0.215, 0.20), vec3(0.50, 0.345, 0.25), h2(vec2(s, 1.0)).x) * (0.82 + 0.36 * korn) * (0.90 + 0.20 * smoothstep(0.2, -0.2, x));
	c = mix(c, holz, in_box(x, 0.25) * in_box(p.y, l));
	float r = abs(p.y) - 0.85;
	c = mix(c, vec3(0.13, 0.09, 0.12), in_box(r, 0.17));
	c = mix(c, vec3(0.50, 0.50, 0.58), in_box(r, 0.09));
	return mix(c, vec3(0.84, 0.82, 0.80), in_box(r + 0.03, 0.025) * (0.5 + 0.5 * step(0.4, wolke)));
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 x = wp.xz;
	vec3 p = texture(papier, x / 21.0).rgb;
	vec3 q = texture(papier, vec2(x.y, -x.x) / 47.0).rgb;
	vec3 s = texture(boden, x / 36.0).rgb;
	float ton_ = texture(papier, x / 120.0 + 0.2).b;
	vec3 sand = mix(vec3(0.640, 0.470, 0.310), vec3(0.770, 0.600, 0.370), smoothstep(0.30, 0.58, q.b));
	sand = mix(sand, vec3(0.640, 0.430, 0.385), 0.55 * smoothstep(0.52, 0.72, p.b));
	sand = gegend(sand, smoothstep(0.30, 0.62, q.b));
	sand = mix(sand, sand * vec3(0.62, 0.58, 0.68), s.r * 0.75);
	sand = mix(sand, min(sand * vec3(1.22, 1.24, 1.22), vec3(1.0)), s.g * 0.7);
	float w = (ton_ - 0.56) * 26.0 + 1.6 * (p.b - 0.5) + 1.2 * (q.b - 0.5) + rau(p);
	float rot = smoothstep(-0.16, 0.20, w);
	vec3 lehm = mix(vec3(0.610, 0.370, 0.265), vec3(0.735, 0.485, 0.295), smoothstep(0.35, 0.65, q.b));
	lehm = mix(lehm, land_a * vec3(1.02, 0.92, 0.88), land * 0.85);
	float stein = s.b - 0.55;
	lehm *= 1.0 + stein * (stein > 0.0 ? 0.55 : 1.15) * smoothstep(0.0, 2.5, w);
	vec3 c = mix(sand, lehm, rot);
	c *= 1.0 - 0.22 * smoothstep(0.34, 0.0, abs(w - 0.1));
	c = lasur(c, p, q);
	c = himmel(c, x, vec3(0.78, 0.76, 0.90), vec3(1.07, 1.04, 0.98));
	c = schein(c, q.b);
	c = gleis(c, x, p.r, p.b);
	// Sand weht in langen Schlieren
	float n = texture(papier, x * vec2(0.28, 2.1) / 40.0 + vec2(-0.085, 0.004) * zeit).b * 0.6 + texture(papier, x * vec2(0.4, 1.6) / 70.0 + vec2(-0.05, 0.0) * zeit).b * 0.6;
	c = mix(c, mix(vec3(0.86, 0.74, 0.58), dunst, land), smoothstep(0.66 - 0.16 * sturm, 1.0, n) * (0.42 + 0.3 * sturm));
	c = tag(ferne(c, dunst, dunst_viel));
	ALBEDO = raus(c, OUTPUT_IS_SRGB);
}
