shader_type canvas_item;
render_mode unshaded;
// Schwarz-Weiß-Film: nimmt überall die Farbe weg, wo der Kessel noch nicht hingekleckert hat. Läuft zweimal, einmal
// über dem Spielfeld und schwächer über den Anzeigen. Der Fleck liegt am Boden, deshalb wird jeder Bildpunkt auf den Boden zurückgerechnet.
// Werte setzt World.farbfleck.
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D papier : repeat_enable, filter_linear;
uniform float satt = 0.0; // so viel Farbe bleibt außerhalb des Flecks
uniform float truppen = 0.0; // 1: hebt kräftige Farben noch heller hervor, nur im Spielfeld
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

void fragment() {
	vec3 c = texture(schirm, SCREEN_UV).rgb;
	// Kräftige Farben werden heller als stumpfe: eigene Truppen bleiben hell, Gegner sind ohnehin schwarz
	float l = mix(dot(c, vec3(0.32, 0.5, 0.18)), max(c.r, max(c.g, c.b)), 0.45);
	l = clamp((l - 0.07) * 1.12, 0.0, 1.0);
	float hoechst = max(c.r, max(c.g, c.b));
	float kraft = (hoechst - min(c.r, min(c.g, c.b))) * smoothstep(0.3, 0.6, hoechst);
	l = mix(l, 1.0, truppen * 0.45 * smoothstep(0.3, 0.6, kraft));
	vec3 g = mix(vec3(l), c, satt);
	float bunt = 0.0;
	if (radius > 0.05) {
		vec2 n = (SCREEN_UV * 2.0 - 1.0) * vec2(seite, -1.0) * weite;
		vec3 r = kam_x * n.x + kam_y * n.y - kam_z;
		vec2 b = kam.xz - r.xz * kam.y / min(r.y, -0.01);
		vec2 v = b - kessel;
		v.y += clamp(-v.y, 0.0, hoch);
		vec3 p = texture(papier, b / 21.0).rgb;
		vec3 q = texture(papier, b / 24.0 + 0.37).rgb;
		float e = length(v) - radius + min(1.0, radius / 9.0) * (2.6 * (q.b - 0.5) + 0.7 * (p.b - 0.5)) + 0.2 * (p.r - 0.5);
		bunt = smoothstep(0.14, -0.14, e);
		g = mix(g, c, (1.0 - bunt) * smoothstep(2.4, 0.0, e) * (0.12 + 0.25 * q.g)); // hier zieht schon etwas Farbe ins Papier
		c *= 1.0 - 0.38 * smoothstep(-0.85, -0.05, e) * smoothstep(0.05, -0.05, e); // Pigment sammelt sich am Rand
	}
	vec2 t = (UV - tropfen.xy) * vec2(seite, 1.0);
	bunt = max(bunt, step(length(t), tropfen.z));
	COLOR = vec4(mix(g, c, bunt), 1.0);
}
