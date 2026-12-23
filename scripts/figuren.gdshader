shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Alle Figuren im Getümmel auf einmal, siehe schar.gd. Jede Figur nennt nur die Zeile ihres Bilds, Ausschnitt und Platz stehen im Verzeichnis.
// Gewöhnliche Gegner sind etwas dunkler als gezeichnet (matt), damit deine Truppen heller sind als sie. Nur die roten Augen leuchten weiter.
// Im Krimi sind sie im Dunkeln (hell 0) nur ein Umriss mit leuchtend roten Augen.
#include "res://stil/zitter.gdshaderinc"
uniform sampler2DArray boegen : source_color, filter_linear_mipmap;
uniform sampler2D verzeichnis : filter_nearest, repeat_disable;
uniform float seite = 4096.0;
uniform bool nacht = false;
varying flat float ebene;
varying flat vec3 art; // matt, hell, Augen
varying flat float samen; // fester Zufall je Figur, 0 bis 1
varying flat vec4 rahmen; // Ausschnitt des Bilds auf dem Bogen, kleinste und größte Ecke
const float LUFT = 3.0; // so viele Bildpunkte ist die Fläche rundum größer, damit zitternde Umrisse nicht abgeschnitten werden

void vertex() {
	int a = int(INSTANCE_CUSTOM.x + 0.5);
	int b = int(INSTANCE_CUSTOM.y + 0.5);
	int bild = a + ((b >> 1) & 7) * 1024;
	samen = float(b >> 4) / 64.0;
	float dunkel = step(1.5, INSTANCE_CUSTOM.w);
	art = vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w - 2.0 * dunkel, 1.0 - dunkel);
	ivec2 z = ivec2((bild & 511) * 2, bild >> 9);
	vec4 r = texelFetch(verzeichnis, z, 0); // Ausschnitt in Bildpunkten
	vec4 m = texelFetch(verzeichnis, z + ivec2(1, 0), 0); // linke obere Ecke vom Fuß aus, Meter je Bildpunkt, Ebene
	vec2 ecke = UV * (r.zw + 2.0 * LUFT) - LUFT;
	VERTEX = vec3((m.x + ecke.x) * ((b & 1) == 1 ? -1.0 : 1.0), m.y - ecke.y, 0.0) * m.z;
	UV = (r.xy + ecke) / seite;
	rahmen = vec4(r.xy, r.xy + r.zw) / seite;
	ebene = m.w;
}

vec3 hin(vec3 c) {
	return OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}

void fragment() {
	vec2 ort = zitter_uv(UV, vec2(1.0 / seite), samen, 2.6, 34.0);
	vec4 c = texture(boegen, vec3(ort, ebene));
	c.a *= step(rahmen.x, ort.x) * step(rahmen.y, ort.y) * step(ort.x, rahmen.z) * step(ort.y, rahmen.w); // daneben liegt schon das nächste Bild
	vec3 s = hin(c.rgb);
	float rot = smoothstep(0.18, 0.4, s.r - max(s.g, s.b));
	vec3 o;
	if (nacht && art.y < 1.0 || nacht && art.x < 1.0) {
		vec3 t = hin(textureLod(boegen, vec3(ort, ebene), 2.0).rgb); // Augen etwas größer lesen, damit sie auch im kleinen Fenster zu sehen sind
		rot = max(rot, smoothstep(0.05, 0.16, t.r - max(t.g, t.b)));
		float l = dot(s, vec3(0.3, 0.55, 0.15));
		vec3 n = mix(vec3(0.03, 0.035, 0.07) + l * l * vec3(0.30, 0.34, 0.54), vec3(1.0, 0.22, 0.14), rot * art.z);
		o = mix(n, s * COLOR.rgb * mix(art.x, 1.0, rot), art.y);
	} else {
		o = s * COLOR.rgb * mix(art.x, 1.0, rot);
	}
	ALBEDO = OUTPUT_IS_SRGB ? o : pow(max(o, vec3(0.0)), vec3(2.2));
	ALPHA = c.a * COLOR.a;
}
