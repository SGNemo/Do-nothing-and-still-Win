shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gemalte Dinge aus dem Sammelbild, alle in einem Rutsch (MultiMesh). INSTANCE_CUSTOM: Ausschnitt im Sammelbild.
// COLOR: r wie stark es sich im Takt wiegt, g Versatz, b 1 leuchtende Fenster, 1.5 Leuchtreklame, 2 Spiegelung der Reklame auf nasser Strasse, a wird durchsichtig, wenn der Kessel dahinter steht.
uniform sampler2D bild : filter_linear_mipmap;
uniform vec3 kessel;
uniform vec3 mitte;
uniform float zeit = 0.0;
uniform float takt = 0.0; // Schlaege der Musik
uniform vec3 dunst = vec3(0.50, 0.565, 0.60);
uniform float dunst_viel = 0.42;
uniform vec3 ton = vec3(1.0); // Licht der Tageszeit, siehe scripts/stimmung.gd
uniform float lampen = 0.0; // so stark leuchtet, was gelb gemalt ist
uniform float hell_blitz = 0.0;
uniform float vorn = 0.0; // 1: unscharfe dunkle Umrisse ganz vorn am Bildrand
uniform float zoom = 1.0; // Abstand der Kamera, nur fuer die Umrisse vorn
uniform float nacht = 0.0; // 1: hell nur im Licht
uniform vec4 stoesse[6]; // Erschuetterungen: x, z, Reichweite, Alter in Sekunden, siehe Umgebung.stoss
uniform vec4 licht[12];
uniform float dunkel = 0.34;
varying float hell;
varying float weit;
varying float da;
varying float fenster;
varying float zuck; // Kerzen und Feuer flackern leicht
varying float wank; // so sehr wackelt hier gerade alles

void vertex() {
	vec3 hoch = normalize(MODEL_MATRIX[1].xyz);
	float h = length(MODEL_MATRIX[1].xyz);
	vec3 o = MODEL_MATRIX[3].xyz - hoch * h * 0.40;
	weit = dunst_viel * smoothstep(-2.0, -30.0, o.z - mitte.z);
	fenster = COLOR.b;
	hell = 0.0;
	if (nacht > 0.5) {
		for (int i = 0; i < 12; i++) {
			if (licht[i].z > 0.0) {
				hell = max(hell, smoothstep(licht[i].z + 1.0 + 4.0 * min(fenster, 1.0), licht[i].z - 0.5, length(o.xz - licht[i].xy)));
			}
		}
		hell *= 1.0 - 0.35 * min(fenster, 1.0);
	}
	vec2 v = o.xz - kessel.xz;
	da = 1.0 - 0.72 * COLOR.a * smoothstep(1.0, 0.6, length(vec2(v.x / 5.0, (v.y - 3.0) / 6.0)));
	// wiegt sich mit der Musik, unten fest
	float y = UV.y;
	float s = sin((takt * 0.5 + COLOR.g) * PI) * 0.055 + sin(zeit * 1.1 + COLOR.g * 9.0) * 0.02;
	float hub = 1.0 + 0.045 * COLOR.r * cos((takt + COLOR.g * 0.3) * TAU);
	VERTEX.y = (VERTEX.y + 0.4) * hub - 0.4;
	VERTEX.x += s * COLOR.r * (1.0 - y) * (1.0 - y);
	// Halme biegen sich weg, wenn der Kessel hindurchwatet
	float nah = smoothstep(4.6, 1.4, length(v * vec2(1.0, 1.3))) * smoothstep(1.5, 2.0, COLOR.r);
	VERTEX.x += (v.x < 0.0 ? -0.75 : 0.75) * nah * (1.0 - y) * (1.0 - y);
	VERTEX.y -= 0.35 * nah * (1.0 - y);
	// Ein Knall laeuft als Welle durch: Dinge huepfen und wackeln nach, Haeuser zucken nur mit dem Licht
	zuck = 0.90 + 0.10 * sin(zeit * 6.3 + COLOR.g * 40.0) * sin(zeit * 2.7 + COLOR.g * 17.0);
	wank = 0.0;
	float neig = 0.0;
	float hub2 = 0.0;
	for (int i = 0; i < 6; i++) {
		float d = length(o.xz - stoesse[i].xy);
		float a = stoesse[i].w - d / 24.0;
		if (d < stoesse[i].z && a > 0.0) {
			float k = (1.0 - d / stoesse[i].z) * exp(-3.4 * a);
			wank += k;
			neig += k * sin(a * 12.0) * (o.x < stoesse[i].x ? -1.0 : 1.0);
			hub2 += k * abs(sin(a * 8.0));
		}
	}
	if (fenster < 0.5) {
		VERTEX.x += 0.60 * neig * (1.0 - y) * min(1.0, 2.2 / h);
		VERTEX.y += min(1.2, 1.7 * hub2) / h;
	}
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	if (vorn > 0.5) {
		da = smoothstep(8.0, 13.0, abs(MODEL_MATRIX[3].x - mitte.x) / zoom);
	}
}

void fragment() {
	vec4 c = vorn > 0.5 ? textureLod(bild, UV, 2.2) : texture(bild, UV);
	vec3 s = c.rgb;
	float l = dot(s, vec3(0.3, 0.55, 0.15));
	vec3 o;
	float blass = 1.0;
	if (nacht > 0.5) {
		float gelb = min(fenster, 1.0) * smoothstep(0.70, 0.86, s.r) * smoothstep(0.22, 0.40, s.r - s.b);
		vec3 an = mix(vec3(l), s, 1.15) * ton;
		vec3 aus = l * ton * vec3(0.78, 0.86, 1.3) * dunkel;
		if (fenster > 0.5) { // Haeuser und Schiffe im Mondlicht, etwas heller und mit einem Rest Farbe
			aus = mix(aus, s * ton * vec3(0.80, 0.88, 1.15) * dunkel, 0.6) * 1.55;
		}
		float reklame = step(1.2, fenster);
		float lauf = 0.5 + 0.5 * sin((UV.x + UV.y) * 260.0 - zeit * 5.0); // die Birnen laufen
		gelb *= mix(0.62, 0.66 + 0.34 * lauf, reklame) * (1.0 - 0.85 * min(1.0, wank * 1.6));
		o = mix(aus, an, max(hell, gelb));
		if (fenster > 1.8) { // Spiegelung: eigene Farbe, im echten Licht verblasst sie
			o = s * (0.62 + 0.12 * lauf) * (1.0 - 0.6 * min(1.0, wank));
			blass = 1.0 - 0.75 * hell;
		}
	} else {
		float gelb = lampen * zuck * (1.0 - 0.7 * min(1.0, wank * 1.5)) * smoothstep(0.86, 0.95, s.r) * smoothstep(0.30, 0.45, s.r - s.b) * smoothstep(0.60, 0.66, s.g);
		o = mix(mix(s, dunst, weit) * ton * (1.0 + 0.55 * hell_blitz), s, gelb);
	}
	if (vorn > 0.5) {
		o = mix(vec3(0.085, 0.075, 0.115), o * 0.30, 0.45);
	}
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2));
	ALPHA = c.a * da * blass * (vorn > 0.5 ? 0.86 : 1.0);
}
