shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Friedhof: Wiese in zwei Toenen, gewundene Wege mit runden Steinplatten, ziehende Nebelschwaden. Wo die Wege liegen, steht in
// weg-friedhof.png. umgebung.gd liest dieselben Wege grob aus karte-friedhof.png.
#include "res://stil/shader/trickboden.gdshaderinc"
uniform float nebel_viel = 1.0;
uniform sampler2D weg_karte : repeat_enable, filter_linear_mipmap;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 x = wp.xz;
	vec3 s = texture(boden, x / 36.0).rgb;
	vec3 f = fleck(x, 96.0);
	float hell = kante(f.r);
	vec3 wiese = mix(vec3(0.320, 0.440, 0.375), vec3(0.385, 0.505, 0.380), hell);
	wiese = gegend(wiese, 0.30 + 0.40 * hell);
	wiese = mix(wiese, wiese * vec3(1.10, 1.09, 1.02), kante(f.b - 0.25));
	wiese *= 1.0 - 0.34 * s.r;
	wiese = mix(wiese, min(wiese * 1.38 + 0.04, vec3(1.0)), s.g * 0.8);
	float w = (texture(weg_karte, x / 144.0).r - 0.5) * 9.0; // Meter bis zum Wegrand, innen positiv
	float weg = kante(w);
	vec3 erde = vec3(0.500, 0.460, 0.435);
	float an = kante(w - 0.32); // am Rand liegt keine halbe Platte
	erde = mix(erde, mix(erde * 0.66, mix(erde, vec3(0.640, 0.635, 0.640) * (0.60 + 0.46 * s.b), smoothstep(0.46, 0.62, s.b)), smoothstep(0.10, 0.42, s.b)), an);
	erde *= 1.0 - 0.15 * kante(0.42 - w); // Boeschung
	vec3 c = mix(wiese, erde, weg);
	c *= 1.0 - 0.46 * tusche(w, 0.085);
	c = pfuetzen(c, 1.0 - weg);
	c = himmel(c, x, vec3(0.90, 0.92, 0.97));
	c = schein(c);
	c = schwaden(c, vec3(0.66, 0.72, 0.74), nebel_viel);
	c = tag(ferne(c, dunst, dunst_viel));
	ALBEDO = raus(c, OUTPUT_IS_SRGB);
}
