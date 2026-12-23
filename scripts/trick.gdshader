shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gezeichnete Zeichen der Trickfilm-Inszenierung, alle in einem Aufruf. Siehe trick.gd.
// INSTANCE_CUSTOM: Form, Fortschritt 0 bis 1, Zufall, Drehung.
varying vec4 col;
varying flat vec4 was;
void vertex() {
	col = COLOR;
	was = INSTANCE_CUSTOM;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float c = cos(was.w);
	float s = sin(was.w);
	vec2 v = vec2(c * VERTEX.x - s * VERTEX.y, s * VERTEX.x + c * VERTEX.y) * vec2(sx, sy);
	VERTEX = vec3(v, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float h(float x) {
	return fract(sin(x * 127.1 + was.z * 311.7) * 43758.5);
}
void fragment() {
	const vec3 ink = vec3(0.102, 0.071, 0.094);
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	int form = int(was.x + 0.5);
	float t = was.y;
	float d = -1.0; // über 0: innen
	float dick = 0.09; // Tuscherand
	float loch = -1.0;
	if (form == 0) { // Zackenstern, platzt auf und wird hohl
		float n = 7.0 + floor(h(1.0) * 3.0);
		float x = a / TAU * n + 0.5;
		float zack = 1.0 - abs(fract(x) - 0.5) * 2.0;
		float lang = 0.72 + 0.28 * h(mod(floor(x), n) + 3.0);
		float w = smoothstep(0.0, 0.25, t);
		d = mix(0.4, lang, zack * zack) * mix(0.35, 0.95, w) - r;
		loch = smoothstep(0.35, 1.0, t) * 0.9 - r;
	} else if (form == 1) { // Staubwolke, zerfällt in Kringel
		float weg = 0.3 + 0.32 * t;
		float gross = 0.4 * (1.0 - t * t) + 0.02;
		for (int i = 0; i < 5; i++) {
			float w = float(i) * TAU / 5.0 + h(2.0) * 6.0;
			d = max(d, gross * (0.75 + 0.5 * h(float(i) + 5.0)) - length(p - weg * vec2(cos(w), sin(w) * 0.8)));
		}
		d = max(d, 0.42 * (1.0 - t * 1.5) - r);
		dick = 0.075;
	} else if (form == 2) { // Schreckstriche
		float n = 9.0;
		float x = a / TAU * n + h(1.0);
		float in_ = mix(0.35, 0.8, t);
		float aus = mix(0.6, 1.0, sqrt(t)) * (0.8 + 0.2 * h(floor(x)));
		float q = clamp((r - in_) / max(0.01, aus - in_), 0.0, 1.0);
		float breit = 0.1 * sin(q * PI) * (1.0 - t * 0.6);
		d = breit - abs(fract(x) - 0.5) / n * TAU * r;
		d = min(d, min(r - in_, aus - r));
		dick = 1.0; // nur Tusche
	} else if (form == 3) { // Klecks am Boden
		float x = a / TAU * 9.0;
		float f = smoothstep(0.0, 1.0, fract(x));
		float rand = mix(h(mod(floor(x), 9.0)), h(mod(floor(x) + 1.0, 9.0)), f);
		float auf_ = smoothstep(0.0, 0.12, t);
		d = (0.5 + 0.3 * rand) * auf_ - r;
		for (int i = 0; i < 3; i++) {
			float w = h(float(i) + 20.0) * TAU;
			d = max(d, 0.1 * auf_ - length(p - 0.86 * auf_ * vec2(cos(w), sin(w))));
		}
		dick = 0.0;
	} else if (form == 4) { // Aufblitzen, vier lange Spitzen
		float g = sin(t * PI);
		vec2 q = abs(p);
		d = 0.16 * g - q.x * q.y * 6.0 / max(g, 0.05) - 0.16 * r / max(g, 0.05);
		dick = 0.035;
	} else if (form == 5) { // Heiligenschein
		d = 0.17 - abs(length(p * vec2(1.0, 2.6)) - 0.75);
		dick = 0.08;
	} else { // Prügelwolke, wabbelt auf jedem zweiten Filmbild
		float ruck = floor(t * 14.0);
		for (int i = 0; i < 9; i++) {
			float w = float(i) * TAU / 9.0 + ruck * 0.7;
			d = max(d, 0.24 + 0.12 * h(float(i) + ruck * 3.0) - length(p - 0.56 * vec2(cos(w), sin(w) * 0.8)));
		}
		d = max(d, 0.6 - r);
		d *= smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.94, t);
		dick = 0.055;
	}
	float fw = max(fwidth(r), 0.004);
	float alpha = smoothstep(-fw, fw, d);
	vec3 c = mix(ink, col.rgb, smoothstep(dick - fw, dick + fw, d));
	if (form == 6 || form == 1) // ein Schatten unten rechts, wie bei allen Figuren
		c = mix(c, c * 0.82, smoothstep(-fw, fw, dot(p, vec2(0.6, -0.75)) - 0.28) * step(dick, d));
	if (loch > -0.5)
		alpha *= 1.0 - smoothstep(-fw, fw, loch);
	if (form == 3)
		c = col.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = alpha * col.a;
}
