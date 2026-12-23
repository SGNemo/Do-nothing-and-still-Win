shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gezeichnete Zeichen der Trickfilm-Inszenierung, alle in einem Aufruf. Siehe trick.gd.
// Bildtafel aus tools/werkstatt/effekte.py: je Form eine Zeile mit acht Bildern. Rot: Tusche oder Farbe, Grün: Schatten, Blau: Glanz.
// INSTANCE_CUSTOM: Form, Fortschritt 0 bis 1, Zufall (spiegelt), Drehung.
uniform sampler2D tafel : filter_linear_mipmap, repeat_disable;
uniform vec4 topf = vec4(-9.0, -9.0, 1.0, 1.0); // Bauch des Kessels im Bild: Mitte und Radien
uniform float frei = 0.0; // so durchsichtig wird es davor
const float FORMEN = 12.0;
varying vec4 col;
void vertex() {
	col = COLOR;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float c = cos(INSTANCE_CUSTOM.w);
	float s = sin(INSTANCE_CUSTOM.w);
	vec2 v = vec2(c * VERTEX.x - s * VERTEX.y, s * VERTEX.x + c * VERTEX.y) * vec2(sx, sy);
	VERTEX = vec3(v, 0.0);
	float x = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	float bild = min(7.0, floor(clamp(INSTANCE_CUSTOM.y, 0.0, 1.0) * 8.0));
	UV = vec2((bild + x) / 8.0, (floor(INSTANCE_CUSTOM.x + 0.5) + UV.y) / FORMEN);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec4 b = texture(tafel, UV);
	vec3 c = mix(col.rgb * 0.74, col.rgb, b.g);
	c = mix(c, vec3(1.0, 0.99, 0.94), b.b * 0.75);
	c = mix(vec3(0.102, 0.071, 0.094), c, b.r);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = b.a * col.a * (1.0 - frei * smoothstep(1.15, 0.75, length((SCREEN_UV - topf.xy) / topf.zw)));
}
