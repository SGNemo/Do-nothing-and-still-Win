// Gemeinsames der gezeichneten Boeden: flache Farben, klare Kanten, wenig Tusche. Bilder siehe tools/werkstatt/boden.py.
// Regel: Der Boden bleibt ruhiger als alles, was darauf kaempft. Zwei nahe Farbtoene je Flaeche, Linien nie schwarz.
uniform vec3 kessel; // Position des Kessels in der Welt
uniform float glow = 0.8; // Helligkeit des Scheins, 0.35 bis 1.5
uniform vec3 gc = vec3(0.6, 0.9, 0.4); // Farbe des Gebraeus
uniform vec3 mitte; // Bildmitte am Boden
uniform float zeit = 0.0;
uniform sampler2D flecken : repeat_enable, filter_linear_mipmap; // grosse, mittlere, kleine Flecken als Abstand zum Rand
uniform sampler2D boden : repeat_enable, filter_linear_mipmap; // Tusche, helle Zeichen, Platten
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

// Klare Kante bei d = 0 (Meter), genau einen Bildpunkt weich. Die Breite kommt vom Ort, nicht von d: d liegt in 8 Bit und stuft
float kante(float d) { return clamp(d / max(0.55 * (fwidth(wp.x) + fwidth(wp.z)), 0.03) + 0.5, 0.0, 1.0); }
// Tuschelinie entlang d = 0, b halbe Breite in Metern
float tusche(float d, float b) { return kante(b - abs(d)); }
// Meter bis zum Rand des Flecks, innen positiv. gross: Meter je Bild
vec3 fleck(vec2 x, float gross) { return ((texture(flecken, x / gross).rgb - 0.5) * 0.125 + vec3(0.016, 0.014, 0.0)) * gross; }

// Schatten einzelner Trickfilmwolken ziehen langsam ueber das Land
vec3 himmel(vec3 c, vec2 x, vec3 dunkel) { return c * mix(vec3(1.0), dunkel, kante(fleck(x + vec2(0.8, 0.3) * zeit, 150.0).r)); }

// Tiefe: nach hinten blasser
vec3 ferne(vec3 c, vec3 blass, float viel) {
	float z = wp.z - mitte.z;
	c = mix(c, blass, viel * smoothstep(-2.0, -34.0, z));
	return c * (1.0 - 0.14 * smoothstep(5.0, 17.0, z));
}

// Andere Bodenfarbe je Akt
vec3 gegend(vec3 c, float t) { return mix(c, mix(land_a, land_b, t), land); }

// Pfuetzen: flaches Wasser mit Rand und Glanzstrichen, darin Ringe vom Regen
vec3 pfuetzen(vec3 c, float frei) {
	if (nass < 0.02) { return c; }
	float w = fleck(wp.xz * vec2(0.8, 1.25) + 7.0, 58.0).g - mix(1.5, -1.1, nass) - 3.0 * (1.0 - frei);
	float da = kante(w);
	float glanz = kante(fleck(wp.xz * vec2(0.45, 2.6) + vec2(0.10, 0.0) * zeit, 40.0).b - 0.15) * kante(w - 0.35);
	vec3 o = mix(c, dunst * mix(0.62, 0.92, glanz), da * 0.72);
	o *= 1.0 - 0.24 * tusche(w, 0.06);
	if (regen > 0.02) {
		vec2 g = wp.xz * vec2(0.75, 0.95);
		vec2 f = floor(g);
		vec3 z = fract(sin(vec3(dot(f, vec2(127.1, 311.7)), dot(f, vec2(269.5, 183.3)), dot(f, vec2(41.3, 289.1)))) * 43758.5);
		float k = fract(zeit * 1.1 + z.z);
		o += 0.17 * tusche(length(fract(g) - 0.3 - 0.4 * z.xy) - k * 0.28, 0.022) * (1.0 - k) * step(z.x, regen) * mix(0.35, 1.0, da);
	}
	return o;
}

// Nebel: flache Schwaden in zwei Stufen statt weicher Schleier
vec3 schwaden(vec3 c, vec3 farbe, float viel) {
	float n = fleck(wp.xz * vec2(0.42, 1.5) + vec2(1.0, 0.1) * zeit, 74.0).r;
	float m = fleck(wp.xz * vec2(0.55, 1.6) + vec2(-0.7, 0.2) * zeit + 31.0, 60.0).g;
	float d = max(n, m) - 1.2 + 0.9 * viel;
	return mix(c, farbe, (0.09 * kante(d) + 0.08 * kante(d - 0.9)) * min(viel, 1.6) * (0.6 + 0.9 * smoothstep(6.0, -26.0, wp.z - mitte.z)));
}

// Licht der Tageszeit und Blitz, ganz zum Schluss
vec3 tag(vec3 c) { return c * ton * (1.0 + 0.55 * hell_blitz) + vec3(0.05, 0.06, 0.09) * hell_blitz; }

// Schein des Gebraeus: drei flache Ringe
vec3 schein(vec3 c) {
	float d = 1.0 - (length(wp.xz - kessel.xz) - 1.7) / (8.2 + 7.3 * glow);
	return c + gc * (kante((d - 0.17) * 14.0) + kante((d - 0.45) * 14.0) + kante((d - 0.75) * 14.0)) * 0.024 * glow;
}
