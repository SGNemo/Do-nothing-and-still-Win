shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Der Kessel in einem Zug: Bildteile und glatte Tuschelinien (UV2.y = 1, UV2.x läuft quer von -1 bis 1).
uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform float blitz = 0.0; // Treffer: der ganze Topf leuchtet auf
#include "res://stil/zitter.gdshaderinc"
void vertex() {
	if (UV2.y > 0.5) VERTEX.xy += zitter(VERTEX.xy * 0.11, 0.0) * 0.8 * film_zittern; // Beine und Arme zittern an den Ecken
}
void fragment() {
	vec4 c;
	if (UV2.y > 0.5) {
		float d = 1.0 - abs(UV2.x), w = max(fwidth(UV2.x), 0.0001); // Abstand vom Rand
		c.rgb = mix(vec3(0.95, 0.92, 0.82), vec3(0.10, 0.07, 0.094), clamp((d - COLOR.a) / w + 0.5, 0.0, 1.0));
		if (!OUTPUT_IS_SRGB) c.rgb = pow(c.rgb, vec3(2.2));
		c.a = clamp(d / w, 0.0, 1.0);
	} else {
		c = texture(bild, zitter_uv(UV, 1.0 / vec2(textureSize(bild, 0)), 0.0, 2.6, 34.0)) * COLOR;
	}
	vec3 grell = vec3(1.0, 0.93, 0.78);
	ALBEDO = mix(c.rgb, OUTPUT_IS_SRGB ? grell : pow(grell, vec3(2.2)), blitz * (0.35 + 0.65 * smoothstep(0.02, 0.35, max(c.r, max(c.g, c.b)))));
	ALPHA = c.a;
}
