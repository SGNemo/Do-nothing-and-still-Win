shader_type canvas_item;
render_mode unshaded;
// Nimmt den Anzeigen am Anfang des Runs die Farbe, siehe grau.gdshaderinc.
uniform sampler2D schirm : hint_screen_texture, repeat_disable, filter_nearest;
#include "res://scripts/grau.gdshaderinc"

void fragment() {
	COLOR = vec4(entfaerben(texture(schirm, SCREEN_UV).rgb, SCREEN_UV), 1.0);
}
