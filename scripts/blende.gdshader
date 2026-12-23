shader_type canvas_item;
render_mode unshaded;
// Irisblende wie am Ende alter Trickfilme: alles schwarz bis auf einen Kreis mit leicht zittrigem Rand.
uniform vec2 groesse = vec2(1280.0, 720.0);
uniform vec2 mitte = vec2(640.0, 360.0);
uniform float radius = 900.0;
uniform float bild = 0.0; // zählt mit zwölf Bildern je Sekunde
void fragment() {
	vec2 d = UV * groesse - mitte;
	float a = atan(d.y, d.x);
	float zitter = sin(a * 5.0 + bild * 2.1) * 0.5 + sin(a * 11.0 - bild * 3.7) * 0.3 + sin(a * 23.0 + bild) * 0.2;
	float r = radius + zitter * min(5.0, radius * 0.03);
	float l = length(d);
	float zu = smoothstep(r - 1.0, r + 1.0, l);
	float schatten = smoothstep(r - 46.0, r, l) * 0.45; // der Rand wird vorher schon dunkler
	COLOR = vec4(0.055, 0.035, 0.05, max(zu, schatten));
}
