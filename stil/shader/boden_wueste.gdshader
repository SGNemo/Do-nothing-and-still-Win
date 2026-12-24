shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Wueste mit Gleis auf z = 0: flacher Sand mit ein paar Windrippeln, rissiger roter Lehm, Sandschwaden im Wind.
#include "res://stil/shader/trickboden.gdshaderinc"
uniform float sturm = 0.0; // so dicht weht der Sand

vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
float in_box(float v, float h) { return kante(h - abs(v)); }

// Schwellen alle 1,5 m, darueber zwei Schienen, alles mit Tuscherand
vec3 gleis(vec3 c, vec2 p) {
	float s = floor(p.x / 1.5);
	float x = (fract(p.x / 1.5) - 0.5) * 1.5 + 0.07 * (h2(vec2(s, 3.0)).x - 0.5) + p.y * 0.05 * (h2(vec2(s, 7.0)).x - 0.5);
	float l = 1.42 + 0.14 * h2(vec2(s, 9.0)).y;
	float bett = 2.35 - abs(p.y) + 0.5 * clamp(fleck(p, 24.0).b, -0.8, 0.8);
	c = mix(c, c * vec3(0.80, 0.77, 0.80), kante(bett));
	c *= 1.0 - 0.25 * tusche(bett, 0.05);
	c = mix(c, vec3(0.19, 0.14, 0.20), in_box(x + 0.02, 0.32) * in_box(p.y - 0.04, l + 0.07));
	vec3 holz = mix(vec3(0.44, 0.31, 0.27), vec3(0.51, 0.37, 0.29), step(0.5, h2(vec2(s, 1.0)).x)) * mix(0.80, 1.0, kante(0.09 - x));
	c = mix(c, holz, in_box(x, 0.24) * in_box(p.y, l));
	float r = abs(p.y) - 0.85;
	c = mix(c, vec3(0.17, 0.13, 0.19), in_box(r, 0.17));
	c = mix(c, vec3(0.52, 0.52, 0.60), in_box(r, 0.095));
	return mix(c, vec3(0.80, 0.80, 0.80), in_box(r + 0.03, 0.028));
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 x = wp.xz;
	vec3 s = texture(boden, x / 36.0).rgb;
	vec3 f = fleck(x, 96.0);
	float hell = kante(f.r);
	vec3 sand = mix(vec3(0.625, 0.480, 0.330), vec3(0.675, 0.530, 0.365), hell);
	sand = gegend(sand, 0.3 + 0.4 * hell);
	sand = mix(sand, sand * vec3(1.05, 1.05, 1.03), kante(f.b - 0.25));
	float w = fleck(x + 40.0, 110.0).g - 1.0 + 0.5 * clamp(fleck(x, 30.0).b, -0.9, 0.9); // roter Lehm
	float rot = kante(w * 0.5);
	sand *= 1.0 - 0.30 * s.r;
	sand = mix(sand, min(sand * 1.16, vec3(1.0)), s.g);
	vec3 lehm = vec3(0.585, 0.400, 0.290);
	lehm = mix(lehm, land_a * vec3(1.02, 0.93, 0.90), land * 0.85);
	float an = kante(w - 0.45); // am Rand liegt keine halbe Scholle
	lehm = mix(lehm * 0.93, mix(lehm * 0.72, lehm * (0.62 + 0.52 * s.b), smoothstep(0.10, 0.42, s.b)), an);
	vec3 c = mix(sand, lehm, rot);
	c *= 1.0 - 0.32 * tusche(w * 0.5, 0.04);
	c = himmel(c, x, vec3(0.91, 0.90, 0.96));
	c = schein(c);
	c = gleis(c, x);
	// Sand weht in langen flachen Schlieren
	float n = max(fleck(x * vec2(0.20, 1.9) + vec2(-3.4, 0.1) * zeit, 60.0).r, fleck(x * vec2(0.26, 1.5) + vec2(-4.6, 0.0) * zeit + 17.0, 52.0).g) - 2.0 + 1.6 * sturm;
	c = mix(c, mix(vec3(0.86, 0.74, 0.58), dunst, land), (kante(n) + kante(n - 0.8)) * (0.07 + 0.10 * sturm));
	c = tag(ferne(c, dunst, dunst_viel));
	ALBEDO = raus(c, OUTPUT_IS_SRGB);
}
