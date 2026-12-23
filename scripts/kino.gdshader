shader_type canvas_item;
render_mode unshaded;
// Das Kino: rund um den Kessel bunt, außen grau wie ein alter Film. Ausgefranster Rand wie auslaufende Farbe.
uniform vec2 mitte = vec2(0.5); // Kessel in Bildpunkten dieses Bilds
uniform vec2 groesse = vec2(1707.0, 800.0);
uniform vec2 versatz = vec2(0.0);
uniform float radius = 150.0;
uniform float zeit = 0.0; // der Vorhang atmet
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * groesse + versatz;
	float s = abs(p.x - 640.0); // beide Vorhanghälften sind gespiegelt
	float seite = smoothstep(222.0, 246.0, s) * smoothstep(352.0, 334.0, s) * smoothstep(150.0, 260.0, p.y) * smoothstep(456.0, 440.0, p.y);
	float oben = smoothstep(94.0, 112.0, p.y) * smoothstep(152.0, 144.0, p.y) * smoothstep(350.0, 338.0, s);
	vec2 weg = vec2(sin(p.y * 0.021 - zeit * 1.7) * 3.2 * seite * sign(p.x - 640.0), sin(p.x * 0.03 + zeit * 1.5) * 1.6 * oben);
	vec4 c = texture(TEXTURE, UV + weg / groesse);
	float d = length((p - mitte) * vec2(1.0, 1.15)) + (ns(p * 0.02) - 0.5) * 70.0 + (ns(p * 0.07) - 0.5) * 24.0;
	float nah = smoothstep(radius + 3.0, radius - 3.0, d);
	float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 grau = vec3(l) * vec3(0.92, 0.89, 0.86) + 0.03;
	vec3 bunt = mix(vec3(l), c.rgb, 1.12);
	vec3 o = mix(grau, bunt, nah) * (1.0 - 0.3 * smoothstep(7.0, 0.0, abs(d - radius - 3.0)));
	COLOR = vec4(o, c.a);
}
