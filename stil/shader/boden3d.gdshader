shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Friedhof: nasse Wiese, gewundene Wege mit Steinplatten, ziehender Bodennebel. Wo die Wege liegen, steht in karte-friedhof.png,
// dort liest es auch umgebung.gd.
#include "res://stil/shader/aquarell.gdshaderinc"
uniform float nebel_viel = 1.0;
uniform sampler2D karte : repeat_enable, filter_linear;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 x = wp.xz;
	vec3 p = texture(papier, x / 21.0).rgb;
	vec3 q = texture(papier, vec2(x.y, -x.x) / 47.0).rgb;
	vec3 s = texture(boden, x / 36.0).rgb;
	vec3 k = texture(karte, x / 144.0).rgb;
	float ton_ = k.g + 0.35 * (q.b - 0.5);
	vec3 wiese = mix(vec3(0.255, 0.385, 0.405), vec3(0.345, 0.455, 0.375), smoothstep(0.30, 0.52, ton_));
	wiese = mix(wiese, vec3(0.455, 0.480, 0.345), 0.85 * smoothstep(0.62, 0.80, ton_));
	wiese = mix(wiese, vec3(0.315, 0.350, 0.440), 0.55 * smoothstep(0.55, 0.75, p.b)); // Lila laeuft hinein
	wiese = gegend(wiese, smoothstep(0.34, 0.70, ton_));
	wiese = mix(wiese, wiese * vec3(0.52, 0.60, 0.72), s.r * 0.75);
	wiese = mix(wiese, min(wiese * vec3(1.42, 1.38, 1.18), vec3(1.0)), s.g * 0.7);
	float w = (k.r - 0.5) * 16.0 + 1.1 * (q.b - 0.5) + 1.0 * (p.b - 0.5) + 0.6 * rau(p); // Meter bis zum Wegrand, innen positiv
	float weg = smoothstep(-0.06, 0.10, w);
	vec3 erde = mix(vec3(0.430, 0.390, 0.400), vec3(0.545, 0.490, 0.435), smoothstep(0.35, 0.65, q.b));
	float stein = (s.b - 0.42) * smoothstep(-0.1, 1.2, w);
	erde = stein > 0.0 ? mix(erde, vec3(0.600, 0.600, 0.610), min(stein * 2.4, 0.85)) : erde * (1.0 + stein * 1.35);
	vec3 c = mix(wiese, erde, weg);
	c *= 1.0 - 0.26 * smoothstep(0.34, 0.0, abs(w - 0.10)); // Pigmentrand
	c *= 1.0 - 0.12 * smoothstep(-1.5, 0.0, w) * (1.0 - weg);
	c = lasur(c, p, q);
	c = pfuetzen(c, p, 1.0 - 0.75 * weg);
	c = himmel(c, x, vec3(0.74, 0.79, 0.92), vec3(1.10, 1.07, 1.0));
	c = schein(c, q.b);
	float n1 = texture(papier, x * vec2(0.6, 1.5) / 52.0 + vec2(0.020, 0.003) * zeit).b;
	float n2 = texture(papier, x * vec2(0.5, 1.3) / 33.0 + vec2(-0.013, 0.005) * zeit + 0.4).b;
	float nebel = smoothstep(0.52, 0.95, n1 * 0.6 + n2 * 0.6) * (0.16 + 0.30 * smoothstep(6.0, -26.0, x.y - mitte.z));
	c = mix(c, vec3(0.66, 0.72, 0.74), min(nebel * nebel_viel, 0.6));
	c = tag(ferne(c, dunst, dunst_viel));
	ALBEDO = raus(c, OUTPUT_IS_SRGB);
}
