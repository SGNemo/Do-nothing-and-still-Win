shader_type canvas_item;
render_mode unshaded;
// Nur am Anfang eines Runs: alles wie im Stummfilm, bis die Farbe aus dem Kessel platzt. Danach ist der Knoten aus.
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 mitte = vec2(0.5);
uniform float radius = 0.0; // in Bildhöhen
uniform float seite = 1.7777;
uniform float zeit = 0.0;
void fragment() {
	vec3 c = texture(schirm, SCREEN_UV).rgb;
	vec2 p = (UV - mitte) * vec2(seite, 1.0);
	float w = atan(p.y, p.x);
	float zack = 0.86 + 0.22 * abs(sin(w * 3.5 + 0.6 + 0.4 * sin(w * 2.0))) + 0.09 * abs(sin(w * 8.0 - zeit * 0.8)); // runde Farbkleckse
	float d = length(p) - radius * zack;
	float l = dot(c, vec3(0.32, 0.5, 0.18));
	l = clamp((l - 0.06) * 1.16, 0.0, 1.0); // härter als die Farbe, wie altes Material
	vec3 g = vec3(l);
	float saum = min(0.075, radius * 0.3) * (0.75 + 0.25 * sin(w * 9.0 + 2.0)); // dicker Farbrand aus vier Kleckstönen
	float n = fract(w / 6.2832 * 2.0 + 0.06 * sin(w * 13.0) + 0.02 * sin(d * 60.0)) * 4.0;
	vec3 farbe = n < 1.0 ? vec3(1.0, 0.82, 0.12) : n < 2.0 ? vec3(0.14, 0.88, 0.94) : n < 3.0 ? vec3(1.0, 0.37, 0.68) : vec3(0.45, 0.88, 0.28);
	farbe = mix(farbe, vec3(1.0), 0.55 * step(-saum * 0.38, d) * step(d, -saum * 0.22)); // Glanzstreifen
	float an = step(0.001, radius);
	c = mix(c, farbe, step(-saum, d) * step(d, 0.0) * an);
	c = mix(c, vec3(0.1, 0.07, 0.09), step(abs(d + saum), 0.003) * an);
	c = mix(c, vec3(0.1, 0.07, 0.09), step(0.0, d) * step(d, 0.006) * step(0.001, radius));
	COLOR = vec4(mix(c, g, step(0.006, d)), 1.0);
}
