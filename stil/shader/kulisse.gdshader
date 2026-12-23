shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gemalte Dinge aus dem Sammelbild, alle in einem Rutsch (MultiMesh). INSTANCE_CUSTOM: Ausschnitt im Sammelbild.
// COLOR: r wie stark es sich im Takt wiegt, g Versatz, b leuchtende Fenster, a wird durchsichtig, wenn der Kessel dahinter steht.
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
uniform float nacht = 0.0; // 1: hell nur im Licht
uniform vec4 licht[12];
uniform float dunkel = 0.34;
varying float hell;
varying float weit;
varying float da;
varying float fenster;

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
				hell = max(hell, smoothstep(licht[i].z + 1.0 + 4.0 * fenster, licht[i].z - 0.5, length(o.xz - licht[i].xy)));
			}
		}
		hell *= 1.0 - 0.35 * fenster;
	}
	vec2 v = o.xz - kessel.xz;
	da = 1.0 - 0.72 * COLOR.a * smoothstep(1.0, 0.6, length(vec2(v.x / 5.0, (v.y - 3.0) / 6.0)));
	// wiegt sich mit der Musik, unten fest
	float y = UV.y;
	float s = sin((takt * 0.5 + COLOR.g) * PI) * 0.055 + sin(zeit * 1.1 + COLOR.g * 9.0) * 0.02;
	float hub = 1.0 + 0.045 * COLOR.r * cos((takt + COLOR.g * 0.3) * TAU);
	VERTEX.y = (VERTEX.y + 0.4) * hub - 0.4;
	VERTEX.x += s * COLOR.r * (1.0 - y) * (1.0 - y);
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	if (vorn > 0.5) {
		da = smoothstep(8.0, 13.0, abs(MODEL_MATRIX[3].x - mitte.x));
	}
}

void fragment() {
	vec4 c = vorn > 0.5 ? textureLod(bild, UV, 2.2) : texture(bild, UV);
	vec3 s = c.rgb;
	float l = dot(s, vec3(0.3, 0.55, 0.15));
	vec3 o;
	if (nacht > 0.5) {
		float gelb = fenster * smoothstep(0.70, 0.86, s.r) * smoothstep(0.22, 0.40, s.r - s.b);
		vec3 an = mix(vec3(l), s, 1.15) * ton;
		vec3 aus = l * ton * vec3(0.78, 0.86, 1.3) * dunkel;
		o = mix(aus, an, max(hell, gelb * 0.62));
	} else {
		float gelb = lampen * smoothstep(0.86, 0.95, s.r) * smoothstep(0.30, 0.45, s.r - s.b) * smoothstep(0.60, 0.66, s.g);
		o = mix(mix(s, dunst, weit) * ton * (1.0 + 0.55 * hell_blitz), s, gelb);
	}
	if (vorn > 0.5) {
		o = mix(vec3(0.085, 0.075, 0.115), o * 0.30, 0.45);
	}
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2));
	ALPHA = c.a * da * (vorn > 0.5 ? 0.86 : 1.0);
}
