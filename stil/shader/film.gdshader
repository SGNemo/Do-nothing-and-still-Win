// Alter Projektor ueber dem ganzen Bild: runder Bildrand, warmes Licht, Flackern, Korn, Irisblende.
// Zwei Texturabfragen, kein Lesen des Bildschirms. Die Werte setzt film.gd zwoelfmal je Sekunde.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D korn : repeat_enable, filter_linear;
uniform vec2 bild = vec2(1280.0, 720.0); // Groesse in Bildpunkten
uniform vec2 sprung; // Korn sitzt in jedem Filmbild woanders
uniform vec2 ruck; // Bildstand, bewegt nur den Rand
uniform float hell = 0.0; // Flackern, -1 bis 1
uniform float kraft = 1.0;
uniform float iris = 9.0; // Radius der Blende in Bildhoehen
uniform vec2 iris_mitte = vec2(0.5);
void fragment() {
	float h = bild.y;
	vec2 px = UV * bild;
	vec3 g = texture(korn, px / (h / 1080.0 * 1.45) / 256.0 + sprung).rgb;
	float fleck = texture(korn, UV * vec2(0.55, 0.32) + sprung * 0.13).g - 0.5;
	// abgerundetes Filmfenster mit leicht unruhiger Kante
	vec2 q = abs(UV - 0.5 - ruck) * bild / h;
	vec2 halb = vec2(bild.x / h, 1.0) * 0.5 - 0.004;
	const float rund = 0.075;
	vec2 e = q - halb + rund;
	float rand = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - rund + fleck * 0.006;
	float schwarz = smoothstep(-0.004, 0.003, rand);
	float saum = smoothstep(-0.36, 0.0, rand);
	float korn_ = g.r - 0.5;
	float dunkel = saum * saum * 0.5 + max(-korn_, 0.0) * 0.30 + max(-fleck, 0.0) * 0.25 + max(-hell, 0.0) * 0.10;
	vec3 licht = vec3(1.0, 0.88, 0.66) * (0.028 + max(korn_, 0.0) * 0.12 + max(fleck, 0.0) * 0.10 + max(hell, 0.0) * 0.045) * (1.0 - saum * 0.7);
	// wie im Atelier beleuchtet: warm von links oben, kuehl nach rechts unten
	float lampe = smoothstep(1.1, 0.0, length(UV - vec2(0.18, -0.05)));
	licht += vec3(0.075, 0.055, 0.02) * lampe;
	dunkel += 0.10 * smoothstep(0.7, 1.7, UV.x * 0.6 + UV.y);
	float a = clamp(dunkel * kraft, 0.0, 1.0);
	vec3 c = licht * kraft + vec3(0.055, 0.035, 0.03) * a;
	float zu = max(schwarz, smoothstep(iris - 0.006, iris + 0.006, length((UV - iris_mitte) * bild / h)));
	c = mix(c, vec3(0.035, 0.024, 0.03), zu);
	COLOR = vec4(c, mix(a, 1.0, zu));
}
