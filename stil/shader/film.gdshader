// Der ganze Kinofilter in einem Durchgang: Farbsäume, Lichtschimmer, Farbgebung, Projektor (Rand, Lampe, Korn, Flackern,
// Irisblende) und zum Schluss das Entfärben. Sieben Zugriffe auf den Bildschirm, einmal kopiert. Die Werte setzt film.gd zwölfmal
// je Sekunde, den Farbfleck World.farbfleck in jedem Bild. Liegt unter den Anzeigen, die bleiben scharf.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D korn : repeat_enable, filter_linear;
uniform vec2 bild = vec2(1280.0, 720.0); // Größe in Bildpunkten
uniform vec2 sprung; // Korn sitzt in jedem Filmbild woanders
uniform vec2 ruck; // Bildstand, bewegt nur den Rand
uniform float hell = 0.0; // Flackern, -1 bis 1
uniform float kraft = 1.0; // Rand, Lampe, Flackern
uniform float koernig = 1.0; // Korn und Flecken, schwächer bei vollem Bild
uniform float schimmer = 0.0; // Halation: warmer Schein um helle Lichter
uniform float saeume = 0.0; // Farben sitzen am Rand nicht ganz übereinander wie im frühen Farbfilm, Bildpunkte bei 1080 Zeilen
uniform float knall = 0.0; // Farbgebung: Umgebung matter, Akzente kräftiger
uniform float an = 1.0; // 0: nur entfärben
uniform float iris = 9.0; // Radius der Blende in Bildhöhen
uniform vec2 iris_mitte = vec2(0.5);
uniform vec4 spot = vec4(0.5, 0.5, 1.0, 0.0); // Scheinwerfer: Ort im Bild, Radius in Bildhöhen, Stärke
uniform vec3 spot_topf = vec3(0.5, 0.5, 0.13); // der Kessel behält sein eigenes Licht
#include "res://scripts/grau.gdshaderinc"

float leucht(vec3 c, float ab, float bis) { // was auf Film überstrahlt: Helles, Farbiges mehr als Weißes
	float o = max(c.r, max(c.g, c.b));
	return smoothstep(ab, bis, o) * (0.6 + 0.4 * smoothstep(0.1, 0.4, o - min(c.r, min(c.g, c.b))));
}

void fragment() {
	vec3 c = textureLod(schirm, SCREEN_UV, 0.0).rgb;
	if (an > 0.5) {
		float h = bild.y;
		vec2 px = UV * bild;
		vec2 mitte = UV - 0.5;
		if (saeume > 0.0) { // die Linse bricht Rot und Blau verschieden, zur Mitte hin gar nicht
			vec2 v = mitte * smoothstep(0.32, 0.72, length(mitte)) * saeume * 2.0 / 1080.0;
			c.r = textureLod(schirm, SCREEN_UV + v, 0.0).r;
			c.b = textureLod(schirm, SCREEN_UV - v, 0.0).b;
		}
		if (schimmer > 0.0) { // Licht geht durch den Film, prallt hinten ab und belichtet die rote Schicht noch einmal
			float stufe = log2(h / 1080.0 * 10.0);
			vec2 s = vec2(7.0) / bild * h / 1080.0;
			vec3 eng = (textureLod(schirm, SCREEN_UV + s, stufe).rgb + textureLod(schirm, SCREEN_UV - s, stufe).rgb) * 0.5;
			vec3 breit = textureLod(schirm, SCREEN_UV, stufe + 1.6).rgb;
			vec3 weit = textureLod(schirm, SCREEN_UV, stufe + 3.2).rgb;
			float hof = max(weit.r, max(weit.g, weit.b)); // nur was heller ist als seine Umgebung, sonst glüht der ganze Wüstenboden
			vec3 schein = eng * leucht(eng, 0.36, 0.8) * smoothstep(0.0, 0.2, max(eng.r, max(eng.g, eng.b)) - hof)
				+ breit * leucht(breit, 0.3, 0.7) * smoothstep(-0.02, 0.15, max(breit.r, max(breit.g, breit.b)) - hof);
			schein *= smoothstep(0.85, 0.5, hof);
			c += schein * vec3(1.0, 0.72, 0.5) * schimmer * (1.0 - leucht(c, 0.42, 0.85)) * (1.0 - c) * mix(0.3, 1.0, smoothstep(0.08, 0.3, max(c.r, max(c.g, c.b)))); // Tusche und Gegner bleiben schwarz
		}
		if (knall > 0.0) { // begrenzte Palette: Schatten kühl, Helles warm, Kräftiges knallt
			float l = dot(c, vec3(0.3, 0.55, 0.15));
			float f = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
			float k = smoothstep(0.28, 0.62, f);
			vec3 matt = mix(c, vec3(l), 0.12) * mix(vec3(0.93, 0.98, 1.04), vec3(1.06, 1.02, 0.94), smoothstep(0.15, 0.6, l));
			c = mix(c, mix(matt, mix(vec3(l), c, 1.42), k), knall);
			c = max(c, 0.0);
			c = mix(c, c * c * (3.0 - 2.0 * min(c, 1.0)), knall * 0.75); // tiefere Schwärzen, wie Silber auf Zelluloid
		}
		vec3 g = texture(korn, px / (h / 1080.0 * 1.45) / 256.0 + sprung).rgb;
		float fleck = texture(korn, UV * vec2(0.55, 0.32) + sprung * 0.13).g - 0.5;
		// abgerundetes Filmfenster mit leicht unruhiger Kante
		vec2 q = abs(mitte - ruck) * bild / h;
		vec2 halb = vec2(bild.x / h, 1.0) * 0.5 - 0.004;
		const float rund = 0.075;
		vec2 e = q - halb + rund;
		float rand = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - rund + fleck * 0.006;
		float schwarz = smoothstep(-0.004, 0.003, rand);
		float saum = smoothstep(-0.36, 0.0, rand);
		float korn_ = g.r - 0.5;
		float dunkel = saum * saum * 0.5 * kraft + (max(-korn_, 0.0) * 0.30 + max(-fleck, 0.0) * 0.25) * koernig + max(-hell, 0.0) * 0.10 * kraft;
		vec3 licht = vec3(1.0, 0.88, 0.66) * (0.028 * kraft + (max(korn_, 0.0) * 0.12 + max(fleck, 0.0) * 0.10) * koernig + max(hell, 0.0) * 0.045 * kraft) * (1.0 - saum * 0.7);
		// wie im Atelier beleuchtet: warm von links oben, kühl nach rechts unten
		licht += vec3(0.075, 0.055, 0.02) * smoothstep(1.1, 0.0, length(UV - vec2(0.18, -0.05))) * kraft;
		dunkel += 0.10 * smoothstep(0.7, 1.7, UV.x * 0.6 + UV.y) * kraft;
		float a = clamp(dunkel, 0.0, 1.0);
		c = c * (1.0 - a) + licht + vec3(0.055, 0.035, 0.03) * a;
		float zu = max(schwarz, smoothstep(iris - 0.006, iris + 0.006, length((UV - iris_mitte) * bild / h)));
		c = mix(c, vec3(0.035, 0.024, 0.03), zu);
	}
	vec3 bunt = c;
	if (radius < 500.0) c = entfaerben(c, UV);
	if (spot.w > 0.0) {
		vec2 v = bild / bild.y;
		float im = smoothstep(spot.z * 1.7, spot.z, length((UV - spot.xy) * v * vec2(1.0, 1.35)));
		float topf = smoothstep(spot_topf.z * 1.8, spot_topf.z, length((UV - spot_topf.xy) * v));
		c = mix(c, bunt, im * spot.w * step(0.5, radius)); // im Licht ist auch im Grauen alles bunt
		c = mix(c, mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), 0.4) * 0.58, (1.0 - max(im, topf)) * spot.w);
	}
	COLOR = vec4(c, 1.0);
}
