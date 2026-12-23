shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gegner etwas dunkler als gezeichnet, damit deine Truppen heller sind als sie. Nur die roten Augen leuchten weiter.
uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform float matt = 0.78;
void fragment() {
	vec4 c = texture(bild, UV);
	vec3 s = OUTPUT_IS_SRGB ? c.rgb : pow(max(c.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	vec3 o = s * COLOR.rgb * mix(matt, 1.0, smoothstep(0.18, 0.4, s.r - max(s.g, s.b)));
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2));
	ALPHA = c.a * COLOR.a;
}
