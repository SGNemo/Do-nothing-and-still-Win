shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fertig gemalte Zeichen der Geschmäcker, alle einer Lage in einem Aufruf. Siehe wuerze.gd.
// Bildtafel aus tools/werkstatt/geschmack.py: je Form eine Zeile mit acht Bildern in Farbe.
// INSTANCE_CUSTOM: Form, Bild 0 bis 7, gespiegelt (1), Drehung.
uniform sampler2D tafel : filter_linear_mipmap, repeat_disable;
uniform float formen = 39.0;
varying float deckt;
void vertex() {
	deckt = COLOR.a;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float c = cos(INSTANCE_CUSTOM.w);
	float s = sin(INSTANCE_CUSTOM.w);
	vec2 v = VERTEX.xy * vec2(sx, sy);
	VERTEX = vec3(c * v.x - s * v.y, s * v.x + c * v.y, 0.0);
	float x = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	UV = vec2((floor(INSTANCE_CUSTOM.y + 0.5) + x) / 8.0, (floor(INSTANCE_CUSTOM.x + 0.5) + UV.y) / formen);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec4 b = texture(tafel, UV);
	ALBEDO = OUTPUT_IS_SRGB ? b.rgb : pow(b.rgb, vec3(2.2));
	ALPHA = b.a * deckt;
}
