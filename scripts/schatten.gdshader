shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Alle Schatten auf einmal, flach auf dem Boden.
uniform sampler2D bild : source_color, filter_linear_mipmap;
void fragment() {
	vec4 c = texture(bild, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a * 0.32;
}
