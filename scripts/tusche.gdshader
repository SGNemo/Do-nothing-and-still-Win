shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Flach auf dem Boden. form 0: Ring unter Anführern, form 1: Giftfeld mit wabbeligem Rand.
uniform int form = 0;
varying vec4 col;
varying float gross;
void vertex() {
	col = COLOR;
	gross = length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) * gross * 0.5; // Meter
	float rad = gross * 0.5;
	float a = atan(p.y, p.x);
	vec3 c = col.rgb;
	float alpha;
	if (form == 0) {
		float d = abs(r - rad + 0.2);
		alpha = smoothstep(0.17, 0.13, d);
		c = mix(vec3(0.1, 0.07, 0.09), c, smoothstep(0.12, 0.08, d));
	} else {
		float rim = rad - 0.25 + 0.16 * sin(a * 9.0 + TIME * 1.5) + 0.09 * sin(a * 5.0 - TIME * 2.3);
		float in_ = smoothstep(rim + 0.04, rim - 0.04, r);
		float line = smoothstep(0.13, 0.07, abs(r - rim));
		vec2 q = p * rad;
		vec2 id = floor(q * 0.8);
		vec2 h = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5);
		float bub = length(fract(q * 0.8) - 0.3 - 0.4 * h) - 0.14 * abs(sin(TIME * (0.8 + h.x) + h.y * 6.0));
		float dots = smoothstep(0.03, 0.0, bub) * step(r, rim - 0.5);
		alpha = max(in_ * (0.3 + 0.35 * dots), line * 0.85);
		c = mix(c, c * 0.35, line);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = alpha;
}
