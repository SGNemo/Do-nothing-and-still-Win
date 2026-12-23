shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Schaut immer zur Kamera. form 2: kleine Flamme, form 3: Farbtropfen mit Tuscherand.
uniform int form = 3;
varying vec4 col;
varying float zeit;
void vertex() {
	col = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	zeit = TIME * 9.0 + MODEL_MATRIX[3].x * 3.0;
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
		float d = length(UV - 0.5) * 2.0;
		alpha = smoothstep(1.0, 0.9, d);
		c = mix(ink, col.rgb, smoothstep(0.78, 0.68, d));
		c = mix(c, vec3(1.0), smoothstep(0.2, 0.14, length(UV - vec2(0.38, 0.36))) * 0.8);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = alpha;
}
