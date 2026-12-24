shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Warnzeichen der Bosse, flach auf dem Boden und mit der Tusche gemalt. Alle in einem Aufruf, siehe jagdbild.gd.
// INSTANCE_CUSTOM: Form, Fortschritt 0 bis 1, Länge und Breite in Metern. COLOR: Farbe und Deckkraft.
varying vec4 col;
varying vec4 was;
void vertex() {
	col = COLOR;
	was = INSTANCE_CUSTOM;
}
float strich(float d, float dick) { // 1 auf der Linie, d ist der Abstand zu ihr in Metern
	return smoothstep(dick + 0.04, dick - 0.04, abs(d));
}
void fragment() {
	int form = int(was.x + 0.5);
	float q = was.y;
	vec2 m = (UV - 0.5) * was.zw; // Meter von der Mitte, x ist vorn
	float ruckt = floor(TIME * 12.0); // die Linien zittern wie handgezeichnet
	float zitter = 0.05 * sin(m.x * 2.3 + ruckt * 1.9) + 0.04 * sin(m.y * 3.1 - ruckt * 2.7);
	vec3 tusche = vec3(0.1, 0.07, 0.09);
	vec3 creme = vec3(1.0, 0.965, 0.85);
	vec3 c = col.rgb;
	float a = 0.0;
	if (form == 0) { // Bahn: Hier stürmt er gleich lang. Pfeile laufen vom Boss weg, die Farbe füllt sich
		float rand = was.w * 0.5 - 0.3 + zitter;
		float vorn = m.x + was.z * 0.5;
		float ende = was.z - 0.3 - abs(m.y) * 0.75; // läuft spitz zu
		float innen = smoothstep(rand + 0.04, rand - 0.04, abs(m.y)) * smoothstep(ende + 0.04, ende - 0.04, vorn);
		float voll = step(vorn, was.z * q);
		float pfeil = fract((vorn + abs(m.y) * 0.9) / 2.2 - TIME * 1.6);
		float ist = smoothstep(0.03, 0.0, abs(pfeil - 0.5) - 0.2);
		a = innen * (0.22 + 0.3 * voll + 0.3 * ist);
		c = mix(c, creme, ist * 0.85);
		float kante = max(strich(abs(m.y) - rand, 0.13) * step(vorn, ende), strich(vorn - ende, 0.13) * step(abs(m.y), rand)) * step(0.35, fract(vorn / 1.3) + step(0.7, q));
		c = mix(c, tusche, kante);
		a = max(a, kante * 0.95);
	} else if (form == 1) { // Kreis: Hier landet gleich etwas. Der Schatten wächst bis zum Rand
		float r = length(m);
		float rad = was.z * 0.5 - 0.3;
		float w = atan(m.y, m.x);
		float schatten = smoothstep(rad * q + 0.06, rad * q - 0.06, r + zitter);
		a = smoothstep(rad + 0.04, rad - 0.04, r) * 0.24;
		c = mix(c, tusche, schatten);
		a = max(a, schatten * 0.5);
		float ring = strich(r - rad + zitter, 0.2) * step(0.3, fract(w * 12.0 / 6.28319 + TIME * 0.5));
		float saum = strich(r - rad + zitter, 0.3) * step(0.26, fract(w * 12.0 / 6.28319 + TIME * 0.5 + 0.02));
		c = mix(mix(c, tusche, saum), mix(col.rgb, creme, 0.5 + 0.5 * sin(TIME * 16.0)), ring);
		a = max(a, max(saum, ring) * 0.95);
	} else if (form == 2) { // Sog: Bögen laufen auf sein Maul zu, die Spitze liegt links
		float vorn = m.x + was.z * 0.5;
		float r = length(vec2(vorn, m.y));
		float w = atan(m.y, max(vorn, 0.001));
		float weit = 0.6;
		float innen = smoothstep(weit, weit - 0.05, abs(w)) * smoothstep(was.z * 0.5 * 1.98, was.z * 0.5 * 1.3, r) * smoothstep(1.2, 2.2, r);
		float welle = abs(fract(r / 2.6 + TIME * 1.5 + 0.05 * sin(w * 14.0 + ruckt)) - 0.5) * 2.6;
		float luecke = smoothstep(0.25, 0.45, abs(sin(w * 8.0 + floor(r / 2.6 + TIME * 1.5) * 2.1)));
		float bogen = strich(welle, 0.24) * luecke;
		float saum = strich(welle, 0.42) * luecke;
		c = mix(mix(c, tusche, saum), creme, bogen);
		a = innen * max(0.16, max(saum * 0.8, bogen * 0.95)) * q;
	} else { // Fadenkreuz: zieht sich zusammen
		float r = length(m);
		float rad = (was.z * 0.5 - 0.4) * mix(1.0, 0.52, q);
		float ring = strich(r - rad + zitter * 0.5, 0.13);
		float saum = strich(r - rad + zitter * 0.5, 0.25);
		float lang = step(rad * 0.45, r) * step(r, rad * 1.35);
		float kreuz = min(abs(m.x), abs(m.y));
		ring = max(ring, strich(kreuz, 0.1) * lang);
		saum = max(saum, strich(kreuz, 0.22) * lang);
		ring = max(ring, smoothstep(0.24, 0.18, r));
		c = mix(tusche, mix(c, creme, step(0.5, fract(TIME * 5.0)) * q), ring);
		a = max(max(saum, ring) * 0.95, smoothstep(rad, rad - 0.05, r) * 0.0);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = a * col.a;
}
