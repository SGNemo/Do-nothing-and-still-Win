// Gemeinsame Farben und Handgriffe der gemalten Boeden, siehe tools/werkstatt/boden.py.
uniform vec3 kessel; // Position des Kessels in der Welt
uniform float radius = 8.0; // Radius der bunten Flaeche in Metern
uniform float glow = 0.8; // Helligkeit des Scheins, 0.35 bis 1.5
uniform vec3 gc = vec3(0.6, 0.9, 0.4); // Farbe des Gebraeus
uniform vec3 mitte; // Bildmitte am Boden
uniform float zeit = 0.0;
uniform sampler2D papier : repeat_enable, filter_linear_mipmap; // Koernung, Wasserraender, weiche Wolken
uniform sampler2D boden : repeat_enable, filter_linear_mipmap; // dunkle Striche, helle Striche, Stein
varying vec3 wp;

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
vec3 ferne(vec3 c, vec3 dunst, float viel) {
	float z = wp.z - mitte.z;
	c = mix(c, dunst, viel * smoothstep(-2.0, -30.0, z));
	return c * (1.0 - 0.16 * smoothstep(5.0, 17.0, z));
}

vec3 schein(vec3 c, float unruhe) {
	float d = smoothstep(9.9 + 7.3 * glow, 1.7, length(wp.xz - kessel.xz) + 2.6 * (unruhe - 0.5));
	return c + gc * (floor(d * 3.0 + 0.5) / 3.0 * 0.6 + d * 0.4) * 0.07 * glow;
}

// Aussen grau wie ein alter Film, rund um den Kessel bunt. Die Farbe laeuft am Rand aus wie auf nassem Papier.
vec3 farbrand(vec3 c, vec3 p) {
	vec3 u = texture(papier, wp.xz / 24.0 + 0.37).rgb;
	float e = length(wp.xz - kessel.xz) + 2.2 * (u.b - 0.5) + 0.6 * (p.b - 0.5) + 0.16 * (p.r - 0.5) - radius;
	float in_ = smoothstep(0.16, -0.16, e);
	float an = step(0.3, radius);
	float l = lum(c);
	vec3 grau = vec3(l) * vec3(1.05, 1.02, 0.98) * 1.10 + 0.01;
	float nass = smoothstep(2.6, 0.0, e) * (0.35 + 0.4 * u.g) * an; // hier zieht schon etwas Farbe ins Papier
	vec3 o = mix(mix(grau, c * (grau / max(l, 0.01)), nass * 0.5), c, in_);
	float kante = smoothstep(0.0, -0.10, e) * smoothstep(-0.95, -0.10, e); // Pigment sammelt sich am Rand
	o = mix(o, o * o * 1.15, kante * 0.8 * an);
	return o * (1.0 - 0.30 * smoothstep(0.13, 0.0, abs(e - 0.02)) * an);
}
