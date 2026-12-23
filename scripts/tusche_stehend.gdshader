shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Schaut immer zur Kamera. form 2: kleine Flamme, form 3: Farbtropfen mit Tuscherand.
uniform int form = 3;
varying vec4 col;
varying float zeit;
varying float lang; // Tropfen: Länge zu Breite, im Flug zieht er sich in Flugrichtung
void vertex() {
	col = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	zeit = TIME * 9.0 + MODEL_MATRIX[3].x * 3.0;
	lang = 1.0;
	if (form == 3) {
		lang = max(1.0, s / max(0.0001, length(MODEL_MATRIX[1].xyz)));
		VERTEX = vec3(MODEL_MATRIX[0].xy * VERTEX.x + MODEL_MATRIX[1].xy * VERTEX.y, 0.0);
		s = 1.0;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
float flame(vec2 p, float w) { // Tropfenform mit wackelnder Spitze
	p.x += 0.12 * sin(zeit + p.y * 4.0) * clamp(p.y, 0.0, 1.0);
	float breit = w * sqrt(clamp(p.y, 0.0, 1.0)) * (1.0 - p.y) * 2.4;
	return breit - abs(p.x);
}
void fragment() {
	vec3 ink = vec3(0.1, 0.07, 0.09);
	vec3 c;
	float alpha;
	if (form == 2) {
		vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
		float o = flame(p, 0.75);
		float i = flame(p * vec2(1.0, 1.25) - vec2(0.0, 0.05), 0.42);
		alpha = smoothstep(0.0, 0.05, o);
		c = mix(ink, vec3(1.0, 0.54, 0.18), smoothstep(0.1, 0.14, o));
		c = mix(c, vec3(1.0, 0.86, 0.25), smoothstep(0.0, 0.05, i));
	} else {
		vec2 p = (UV - 0.5) * 2.0 * vec2(lang, 1.0);
		p.x -= lang - 1.0; // Mitte des runden Kopfes
		float schweif = clamp(1.0 + p.x / max(0.001, 2.0 * lang - 1.0), 0.0, 1.0);
		float d = p.x > 0.0 || lang < 1.02 ? length(p) : 1.0 - (pow(schweif, 0.75) - abs(p.y));
		alpha = smoothstep(1.0, 0.9, d);
		c = mix(ink, col.rgb, smoothstep(0.76, 0.66, d));
		c = mix(c, col.rgb * 0.8, smoothstep(0.35, 0.45, p.y) * step(d, 0.68));
		c = mix(c, vec3(1.0), smoothstep(0.24, 0.17, length(p - vec2(0.05, -0.32))) * 0.85);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = alpha;
}
