shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gegner bei Nacht: im Dunkeln nur ein Umriss mit leuchtend roten Augen, im Licht ganz normal gezeichnet.
uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform float hell = 1.0;
uniform float augen = 1.0; // 0: hat keine roten Augen, die leuchten sollen
uniform float matt = 1.0; // gewöhnliche Gegner sind matter als deine Truppen, nur die Augen leuchten
void fragment() {
	vec4 c = texture(bild, UV);
	vec3 s = OUTPUT_IS_SRGB ? c.rgb : pow(max(c.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	// Augen etwas groesser lesen, damit sie auch im kleinen Fenster zu sehen sind
	vec3 a = textureLod(bild, UV, 2.0).rgb;
	vec3 t = OUTPUT_IS_SRGB ? a : pow(max(a, vec3(0.0)), vec3(1.0 / 2.2));
	float rot = max(smoothstep(0.18, 0.4, s.r - max(s.g, s.b)), smoothstep(0.05, 0.16, t.r - max(t.g, t.b)));
	float l = dot(s, vec3(0.3, 0.55, 0.15));
	vec3 nacht = mix(vec3(0.03, 0.035, 0.07) + l * l * vec3(0.30, 0.34, 0.54), vec3(1.0, 0.22, 0.14), rot * augen);
	vec3 o = mix(nacht, s * COLOR.rgb * mix(matt, 1.0, rot), hell);
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2));
	ALPHA = c.a * COLOR.a;
}
