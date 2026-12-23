shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Stehende Bilder der Landschaft, viele auf einmal (MultiMesh). In der Nähe des Kessels bunt, sonst grau.
uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform vec3 kessel;
uniform float radius = 8.0;
varying float nah;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	nah = smoothstep(radius + 0.4, radius - 0.4, length(o.xz - kessel.xz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec4 c = texture(bild, UV);
	vec3 s = OUTPUT_IS_SRGB ? c.rgb : pow(c.rgb, vec3(1.0 / 2.2));
	float l = dot(s, vec3(0.3, 0.55, 0.15));
	vec3 o = max(mix(vec3(l) * 1.1, mix(vec3(l), s, 2.1), nah), vec3(0.0));
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(o, vec3(2.2));
	ALPHA = c.a;
}
