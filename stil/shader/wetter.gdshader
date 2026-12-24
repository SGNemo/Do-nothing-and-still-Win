shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Regen, Sandsturm und Funken: lauter kleine Striche, die ganz auf der Grafikkarte fliegen. Das Feld wandert mit der Kamera.
uniform int art = 0; // 0 Regen, 1 Sand, 2 Funken
uniform vec3 mitte;
uniform float zeit = 0.0;
uniform float wind = 1.0;
uniform float zoom = 1.0; // herausgezoomt fliegt dasselbe Wetter ueber ein groesseres Feld
varying float da;
const vec2 FELD = vec2(58.0, 42.0);

vec4 h4(float n) { return fract(sin(vec4(n * 12.99, n * 78.23, n * 37.72, n * 93.99) + 1.7) * 43758.5); }

void vertex() {
	vec4 z = h4(float(INSTANCE_ID) + 1.0);
	vec3 rechts = INV_VIEW_MATRIX[0].xyz;
	vec3 oben = INV_VIEW_MATRIX[1].xyz;
	vec2 p = z.xy * FELD;
	vec3 o;
	vec3 lang;
	vec2 mass;
	da = 1.0;
	if (art == 0) {
		float k = fract(zeit * (1.7 + 0.5 * z.z) + z.w);
		float hoch = 13.0 * (1.0 - k);
		p.x += hoch * 0.22;
		lang = normalize(vec3(0.22, 1.0, 0.0));
		mass = vec2(0.055, 1.5 + 0.8 * z.z);
		o = vec3(0.0, hoch, 0.0);
		da = smoothstep(0.0, 0.12, k) * (0.5 + 0.5 * z.x);
	} else if (art == 1) {
		p.x += zeit * (15.0 + 12.0 * z.z);
		p.y += sin(zeit * 0.7 + z.w * 20.0) * 1.2;
		lang = normalize(vec3(1.0, 0.05 * sin(zeit + z.w * 9.0), 0.04));
		mass = vec2(0.05 + 0.07 * z.w, 1.6 + 3.2 * z.z);
		o = vec3(0.0, 0.3 + 3.2 * z.w * z.w, 0.0);
		da = 0.35 + 0.65 * z.x;
	} else {
		p += vec2(sin(zeit * 0.43 + z.z * 30.0), cos(zeit * 0.31 + z.w * 30.0)) * 2.2;
		lang = oben;
		mass = vec2(0.26);
		o = vec3(0.0, 0.8 + 1.6 * z.z + 0.5 * sin(zeit * 0.9 + z.x * 20.0), 0.0);
		da = smoothstep(0.1, 0.8, sin(zeit * (0.9 + z.z) + z.w * 20.0));
	}
	vec2 q = mod(p - mitte.xz, FELD);
	o += vec3((q.x - FELD.x * 0.5) * zoom + mitte.x, 0.0, (q.y - FELD.y * 0.58) * zoom + mitte.z);
	vec3 quer = normalize(cross(lang, INV_VIEW_MATRIX[2].xyz));
	VERTEX = o + quer * VERTEX.x * mass.x * zoom + lang * VERTEX.y * mass.y * zoom;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	vec3 c = art == 0 ? vec3(0.80, 0.88, 0.94) : art == 1 ? vec3(0.93, 0.78, 0.60) : vec3(1.0, 0.90, 0.52);
	float a = art == 2 ? smoothstep(0.5, 0.30, length(UV - 0.5)) * 0.75 : smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.65, UV.y) * smoothstep(0.5, 0.2, abs(UV.x - 0.5)) * (art == 0 ? 0.42 : 0.34);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = a * da;
}
