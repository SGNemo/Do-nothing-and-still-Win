shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Naechtliche Strasse: hell ist nur, was im Licht liegt, genau so, wie es die Regeln in krimi.gd sehen.
#include "res://stil/shader/trickboden.gdshaderinc"
uniform vec4 licht[12]; // x, z, Radius, warm (0 bis 1)
uniform float dunkel = 0.34;
uniform vec3 gebiet = vec3(1e9, 0.0, 0.0); // links von x die eine Gegend, rechts die andere: 0 Altstadt, 1 Kinoviertel, 2 Hafen
const vec3 TUSCHE = vec3(0.60, 0.60, 0.68); // so dunkel wird eine Linie, malgenommen

float linie(float d, float b) { return tusche(d, b); }

// Kinoviertel: Asphalt mit Strassenbahngleis im Pflaster, Mittelstreifen, Zebrastreifen, Gehweg als Schachbrett
vec3 kino(vec3 pflaster, vec2 x, float hell, float klein, float weg) {
	vec3 c = mix(vec3(.330, .298, .425), vec3(.360, .325, .450), hell);
	float mitte_ = linie(x.y + 4.6, .13) * kante(.55 * 4. * .5 - abs(mod(x.x, 4.) - 1.1));
	float zx = mod(x.x + 9., 36.) - 18.;
	float zebra = kante(2.1 - abs(zx)) * kante((.25 - abs(fract(x.y / 1.9) - .5)) * 1.9);
	c = mix(c, vec3(.56, .53, .60), .62 * (1. - .5 * kante(klein - .3)) * max(mitte_ * step(2.6, abs(zx)), zebra));
	float gl = x.y - 2.4;
	c = mix(c, pflaster, kante(1.7 - abs(gl)));
	c *= 1. - .35 * linie(abs(gl) - 1.7, .06);
	c *= 1. - .5 * linie(abs(gl) - 1.0, .20);
	c = mix(c, vec3(.62, .66, .78), linie(abs(gl) - 1.0, .09));
	vec2 e = vec2(x.x + x.y * 1.25, x.x - x.y * 1.25) / 1.7;
	float schach = mod(floor(e.x) + floor(e.y), 2.);
	vec2 f = abs(fract(e) - .5);
	vec3 g = mix(vec3(.320, .275, .395), vec3(.500, .450, .515), schach);
	g *= 1. - .30 * smoothstep(.455, .485, max(f.x, f.y));
	return mix(c, g, weg);
}

// Hafen: grosse Betonplatten, Kranschienen, gelbe Linie, hinten Quadersteine, vorn Bohlen
vec3 hafen(vec2 x, float hell, float klein, float weg) {
	vec2 e = x / vec2(6.2, 4.7) + vec2(.5 * mod(floor(x.y / 4.7), 2.), 0.);
	vec2 f = (.5 - abs(fract(e) - .5)) * vec2(6.2, 4.7);
	float ton_ = fract(sin(dot(floor(e), vec2(12.9, 78.2))) * 43758.5);
	vec3 c = vec3(.345, .400, .428) * (.93 + .07 * floor(ton_ * 3.));
	c = mix(c, c * vec3(1.06, .98, .95), kante(klein - .2)); // Rost
	c *= mix(vec3(1.), TUSCHE, kante(.055 - min(f.x, f.y)));
	float kr = x.y + 6.3;
	c *= 1. - .42 * linie(abs(kr) - .8, .19);
	c = mix(c, vec3(.60, .59, .62), linie(abs(kr) - .8, .08));
	c = mix(c, vec3(.74, .61, .32), .8 * (1. - kante(klein - .5)) * linie(x.y + 8.6, .16));
	vec2 b = x.y < 0. ? vec2(x.x / 2.1, 2.1) : vec2(x.x / .72, .72);
	vec3 g = x.y < 0. ? vec3(.445, .455, .505) : mix(vec3(.415, .325, .312), vec3(.462, .368, .338), step(.5, fract(sin(floor(b.x) * 91.7) * 437.5)));
	g *= mix(vec3(1.), TUSCHE, kante(.05 - (.5 - abs(fract(b.x) - .5)) * b.y));
	return mix(c, g, weg);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }

void fragment() {
	vec2 x = wp.xz;
	vec3 s = texture(boden, x / 30.).rgb;
	vec3 fl = fleck(x, 80.);
	float hell_ = kante(fl.r);
	// Kopfsteinpflaster, am Rand Gehwegplatten
	float weg = max(kante(-9.6 - x.y), kante(x.y - 13.4));
	vec3 c = mix(vec3(.300, .312, .418), vec3(.330, .338, .442), hell_);
	c *= mix(vec3(1.), vec3(.60, .62, .72), s.r);
	c = mix(c, vec3(.47, .50, .61), s.g * .7);
	vec3 g = vec3(.425, .415, .468) * (.40 + s.b * .92);
	c = mix(c, g, weg);
	float art = x.x < gebiet.x ? gebiet.y : gebiet.z;
	if (art > 1.5) { c = hafen(x, hell_, fl.b, weg); }
	else if (art > .5) { c = kino(c, x, hell_, fl.b, weg); }
	// Pfuetzen mit Glanzstrichen
	float pf = fleck(x * vec2(.8, 1.35) + 9., 58.).g - mix(1.2, -.6, nass) - 3. * weg;
	float glanz = kante(fleck(x * vec2(.45, 2.6) + vec2(.10, 0.) * zeit, 40.).b - .15) * kante(pf - .35);
	c = mix(c, mix(vec3(.350, .450, .570), vec3(.470, .570, .670), glanz), kante(pf) * .62);
	c *= 1. - .35 * tusche(pf, .07);
	if (regen > .02) { // Regenringe
		vec2 e = x * vec2(.75, .95), f = floor(e);
		vec3 z = fract(sin(vec3(dot(f, vec2(127.1, 311.7)), dot(f, vec2(269.5, 183.3)), dot(f, vec2(41.3, 289.1)))) * 43758.5);
		float k = fract(zeit * 1.1 + z.z);
		c += .20 * tusche(length(fract(e) - .3 - .4 * z.xy) - k * .28, .02) * (1. - k) * step(z.x, regen);
	}
	c *= ton;
	c *= 1. - .55 * max(tusche(x.y + 9.5, .16), tusche(x.y - 13.3, .16)); // Bordstein
	c *= 1. + .30 * max(tusche(x.y + 9.85, .10), tusche(x.y - 13.65, .10));
	c = schein(c);
	float un = .32 * clamp(fleck(x, 26.).b, -1., 1.); // der Rand des Lichts ist von Hand gezogen
	float hell = 0., warm = 0., rand_ = 0.;
	for (int i = 0; i < 12; i++) {
		if (licht[i].z <= 0.) { continue; }
		float e = length(wp.xz - licht[i].xy) + un - licht[i].z;
		float an = clamp(.5 - e / .12, 0., 1.);
		hell = max(hell, an);
		warm = max(warm, licht[i].w * an * (e < -.32 * licht[i].z ? 1. : .72)); // zwei Stufen statt Verlauf
		rand_ = max(rand_, step(-.32, e) * an * .5 + clamp((.75 - e) / .12, 0., 1.) * (1. - an) * .17);
	}
	float lu = lum(c);
	vec3 im = (mix(vec3(lu), c, 1.25) + vec3(.0, .02, .0)) * 1.18;
	im = mix(im, lu * vec3(2.35, 1.78, .86), warm * .85);
	vec3 aus = lu * vec3(.78, .86, 1.3) * dunkel;
	aus += im * rand_ * (1. - hell) * .55; // Schimmer hinter der Kante
	c = mix(aus, im * (1. + .18 * rand_), hell);
	// Hinter den Haeusern: Nachthimmel. Im Hafen Wasser, zwischen den Lagerhaeusern reicht es bis an die Kaimauer (siehe Umgebung._krimi)
	float bucht = art > 1.5 && abs(mod(x.x, 36.) - 13.5) < 9. ? -11.0 : -14.4;
	if (x.y < bucht + .2) {
		vec3 fern = mix(vec3(.105, .115, .205), vec3(.150, .150, .265), kante(-19.5 - x.y + clamp(fl.r, -1.5, 1.5)));
		if (art > 1.5) {
			fern = mix(vec3(.070, .130, .190), vec3(.105, .185, .250), kante(fleck(x * vec2(.35, 1.7) + vec2(.25, .05) * zeit, 40.).b - .1));
			float mond = 1. - abs(x.x - mitte.x - 15.) / 7.;
			fern += vec3(.26, .29, .27) * kante(fleck(x * vec2(.4, 2.6) - vec2(.3, .1) * zeit, 36.).b + .6 * mond - .5) * step(0., mond);
			fern += vec3(.12, .15, .17) * tusche(x.y - bucht + .55 + .12 * sin(x.x * 1.7 + zeit), .06); // Saum an der Mauer
			fern *= 1. - .35 * kante(x.y - bucht + 1.1);
		}
		c = mix(c, fern, kante(bucht - x.y));
	}
	ALBEDO = raus(c, OUTPUT_IS_SRGB);
}
