// Gemeinsame Farben und Handgriffe der gemalten Boeden, siehe tools/werkstatt/boden.py.
uniform vec3 kessel; // Position des Kessels in der Welt
uniform float glow = 0.8; // Helligkeit des Scheins, 0.35 bis 1.5
uniform vec3 gc = vec3(0.6, 0.9, 0.4); // Farbe des Gebraeus
uniform vec3 mitte; // Bildmitte am Boden
uniform float zeit = 0.0;
uniform sampler2D papier : repeat_enable, filter_linear_mipmap; // Koernung, Wasserraender, weiche Wolken
uniform sampler2D boden : repeat_enable, filter_linear_mipmap; // dunkle Striche, helle Striche, Stein
varying vec3 wp;
// Stimmung des Akts, siehe scripts/stimmung.gd
uniform vec3 ton = vec3(1.0);
uniform vec3 dunst = vec3(0.5, 0.565, 0.6);
uniform float dunst_viel = 0.34;
uniform vec3 land_a;
uniform vec3 land_b;
uniform float land = 0.0;
uniform float nass = 0.0;
uniform float regen = 0.0;
uniform float hell_blitz = 0.0;

float lum(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }
vec3 raus(vec3 c, bool srgb) { return srgb ? c : pow(max(c, vec3(0.0)), vec3(2.2)); }

// Kantenrauschen: bricht Raender auf wie ein trockener Pinsel und versteckt die Stufen der Bilddaten
float rau(vec3 p) { return 0.55 * (p.r - 0.5); }

// Lasur: Papierkorn und Wasserraender
vec3 lasur(vec3 c, vec3 p, vec3 q) { return c * (0.955 + 0.10 * p.r) * (1.03 - 0.10 * p.g - 0.07 * q.g); }

// Wolkenschatten ziehen langsam ueber das Land
vec3 himmel(vec3 c, vec2 x, vec3 dunkel, vec3 hell) {
	float w = texture(papier, x / 74.0 + vec2(0.011, 0.004) * zeit).b;
	return c * mix(dunkel, hell, smoothstep(0.34, 0.60, w));
}

// Tiefe: nach hinten blasser und duenner, vorn satter
vec3 ferne(vec3 c, vec3 blass, float viel) {
	float z = wp.z - mitte.z;
	c = mix(c, blass, viel * smoothstep(-2.0, -30.0, z));
	return c * (1.0 - 0.16 * smoothstep(5.0, 17.0, z));
}

// Andere Bodenfarbe je Akt, die Pinselstriche kommen erst danach darauf
vec3 gegend(vec3 c, float t) { return mix(c, mix(land_a, land_b, t), land); }

// Pfuetzen mit Wasserrand, darin Ringe vom Regen
vec3 pfuetzen(vec3 c, vec3 p, float frei) {
	if (nass < 0.02) { return c; }
	float w = (texture(papier, wp.xz * vec2(0.8, 1.4) / 63.0 + 0.13).b - mix(0.86, 0.60, nass)) * 9.0 + 0.5 * (p.b - 0.5) + rau(p) * 0.5;
	float da = smoothstep(-0.10, 0.12, w) * frei;
	float glanz = smoothstep(0.45, 0.62, texture(papier, wp.xz * vec2(1.0, 3.2) / 17.0 + vec2(0.004, 0.012) * zeit).b);
	vec3 o = mix(c * 0.72, mix(dunst * 0.72, dunst * 1.12, glanz), da * 0.62) ;
	o = mix(c, o, da);
	o *= 1.0 - 0.25 * smoothstep(0.16, 0.0, abs(w)) * frei;
	if (regen > 0.02) {
		vec2 g = wp.xz * vec2(0.75, 0.95);
		vec2 f = floor(g);
		vec3 z = fract(sin(vec3(dot(f, vec2(127.1, 311.7)), dot(f, vec2(269.5, 183.3)), dot(f, vec2(41.3, 289.1)))) * 43758.5);
		float k = fract(zeit * 1.1 + z.z);
		float r = length(fract(g) - 0.3 - 0.4 * z.xy) - k * 0.28;
		o += 0.22 * smoothstep(0.035, 0.0, abs(r)) * (1.0 - k) * step(z.x, regen) * mix(0.35, 1.0, da);
	}
	return o;
}

// Licht der Tageszeit und Blitz, ganz zum Schluss
vec3 tag(vec3 c) { return c * ton * (1.0 + 0.55 * hell_blitz) + vec3(0.05, 0.06, 0.09) * hell_blitz; }

vec3 schein(vec3 c, float unruhe) {
	float d = smoothstep(9.9 + 7.3 * glow, 1.7, length(wp.xz - kessel.xz) + 2.6 * (unruhe - 0.5));
	return c + gc * (floor(d * 3.0 + 0.5) / 3.0 * 0.6 + d * 0.4) * 0.07 * glow;
}
