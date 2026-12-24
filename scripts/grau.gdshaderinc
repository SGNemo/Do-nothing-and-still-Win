// Schwarz-Weiß-Film: nimmt überall die Farbe weg, wo der Kessel noch nicht hingekleckert hat. Steckt im Kinofilter
// (stil/shader/film.gdshader, Spielfeld) und schwächer in grau.gdshader (Anzeigen). Der Fleck liegt am Boden, deshalb wird
// jeder Bildpunkt auf den Boden zurückgerechnet. Werte setzt World.farbfleck.
uniform sampler2D papier : repeat_enable, filter_linear;
uniform float satt = 0.0; // so viel Farbe bleibt außerhalb des Flecks
uniform float truppen = 0.0; // 1: hebt kräftige Farben noch heller hervor, nur im Spielfeld
uniform float rot_bleibt = 0.0; // 1: Leuchtendes Rot behält auch im Schwarz-Weiß seine Farbe, für die Augen im Krimi
uniform float radius = 0.0; // Fleck in Metern
uniform vec2 kessel;
uniform float hoch = 4.0; // so viele Meter hinter dem Kessel gehören noch zu ihm, weil er hoch ist
uniform vec3 kam;
uniform vec3 kam_x;
uniform vec3 kam_y;
uniform vec3 kam_z;
uniform float weite = 0.369; // Tangens des halben Bildwinkels
uniform float seite = 1.7777;
uniform vec3 tropfen = vec3(0.0); // der fallende erste Farbtropfen: Ort im Bild, Radius in Bildhöhen

vec3 entfaerben(vec3 c, vec2 uv) {
	// Kräftige Farben werden heller als stumpfe: eigene Truppen bleiben hell, Gegner sind ohnehin schwarz
	float l = mix(dot(c, vec3(0.32, 0.5, 0.18)), max(c.r, max(c.g, c.b)), 0.45);
	l = clamp((l - 0.07) * 1.12, 0.0, 1.0);
	float hoechst = max(c.r, max(c.g, c.b));
	float f = (hoechst - min(c.r, min(c.g, c.b))) * smoothstep(0.3, 0.6, hoechst);
	l = mix(l, 1.0, truppen * 0.45 * smoothstep(0.3, 0.6, f));
	vec3 g = mix(vec3(l), c, max(satt, rot_bleibt * smoothstep(0.42, 0.58, c.r - max(c.g, c.b)) * smoothstep(0.7, 0.85, c.r)));
	float bunt = 0.0;
	if (radius > 0.05) {
		vec2 n = (uv * 2.0 - 1.0) * vec2(seite, -1.0) * weite;
		vec3 r = kam_x * n.x + kam_y * n.y - kam_z;
		vec2 b = kam.xz - r.xz * kam.y / min(r.y, -0.01);
		vec2 v = b - kessel;
		v.y += clamp(-v.y, 0.0, hoch);
		vec3 p = texture(papier, b / 21.0).rgb;
		vec3 q = texture(papier, b / 24.0 + 0.37).rgb;
		float e = length(v) - radius + min(1.0, radius / 9.0) * (2.6 * (q.b - 0.5) + 0.7 * (p.b - 0.5));
		bunt = smoothstep(0.05, -0.05, e);
		g = mix(g, c, (1.0 - bunt) * smoothstep(2.4, 0.0, e) * (0.12 + 0.25 * q.g)); // hier zieht schon etwas Farbe ins Papier
		c *= 1.0 - 0.45 * smoothstep(-0.20, -0.14, e) * bunt; // Tuscherand wie bei allem auf der Karte
	}
	vec2 t = (uv - tropfen.xy) * vec2(seite, 1.0);
	bunt = max(bunt, step(length(t), tropfen.z));
	return mix(g, c, bunt);
}
