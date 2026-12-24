shader_type canvas_item;
render_mode unshaded;
// Nimmt den Anzeigen am Anfang des Runs die Farbe, siehe grau.gdshaderinc.
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_nearest;
#include "res://scripts/grau.gdshaderinc"

uniform float akzent = 0.0; // bei der Kartenwahl behalten kräftige Farben ihre Farbe: Zeichen, Schilder, Sterne, Figuren

void fragment() {
	vec3 c = texture(schirm, SCREEN_UV).rgb;
	vec3 g = entfaerben(c, SCREEN_UV);
	float kraft = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	COLOR = vec4(mix(g, c, akzent * smoothstep(0.24, 0.42, kraft)), 1.0);
}
