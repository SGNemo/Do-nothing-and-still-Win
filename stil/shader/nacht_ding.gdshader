shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Dinge und Haeuser am Strassenrand (MultiMesh). Hell nur im Licht, bunt nur, wo schon Farbe ist.
uniform sampler2D bild : source_color, filter_linear_mipmap;
uniform vec3 kessel;
uniform float radius = 8.0;
uniform vec4 licht[12];
uniform float dunkel = 0.34;
uniform float fenster = 0.0; // Haeuser: gelbe Fenster leuchten von selbst
varying float nah;
varying float hell;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	nah = smoothstep(radius + 0.4, radius - 0.4, length(o.xz - kessel.xz));
	hell = 0.0;
	for (int i = 0; i < 12; i++) {
		if (licht[i].z > 0.0) {
			hell = max(hell, smoothstep(licht[i].z + 1.0 + 4.0 * fenster, licht[i].z - 0.5, length(o.xz - licht[i].xy)));
		}
	}
	hell *= 1.0 - 0.35 * fenster;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec4 c = texture(bild, UV);
	vec3 s = OUTPUT_IS_SRGB ? c.rgb : pow(c.rgb, vec3(1.0 / 2.2));
	float l = dot(s, vec3(0.3, 0.55, 0.15));
	float gelb = fenster * smoothstep(0.62, 0.8, s.r) * smoothstep(0.15, 0.3, s.r - s.b);
	vec3 an = mix(vec3(l) * 1.1, mix(vec3(l), s, 1.4), nah);
	vec3 aus = l * mix(vec3(1.0), vec3(0.78, 0.86, 1.3), nah) * dunkel;
	vec3 o = max(mix(aus, an, max(hell, gelb * 0.55)), vec3(0.0));
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(o, vec3(2.2));
	ALPHA = c.a;
}
