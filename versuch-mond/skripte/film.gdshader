shader_type canvas_item;
// Alter Film: je weiter der Kessel kommt, desto mehr Farbe.
uniform sampler2D bild : hint_screen_texture, filter_linear;
uniform float farbe = 1.0;
uniform float blitz = 0.0;
float r(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float takt = floor(TIME * 12.0);
	vec2 u = SCREEN_UV + vec2(r(vec2(takt, 1.0)) - 0.5, r(vec2(takt, 2.0)) - 0.5) * 0.0012;
	vec3 c = texture(bild, u).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(g) * vec3(1.06, 1.0, 0.9), c, farbe);
	c += (r(floor(SCREEN_UV * vec2(640.0, 360.0)) + takt) - 0.5) * 0.045;
	float s = smoothstep(0.0012, 0.0, abs(SCREEN_UV.x - r(vec2(floor(TIME * 3.0), 5.0)))) * step(0.55, r(vec2(takt, 9.0)));
	c += s * 0.09;
	vec2 v = SCREEN_UV - 0.5;
	c *= 1.0 - smoothstep(0.28, 0.85, length(v * vec2(1.0, 0.92))) * 0.62;
	c *= 0.985 + 0.015 * r(vec2(takt, 3.0));
	COLOR = vec4(mix(c, vec3(1.0, 0.97, 0.88), blitz), 1.0);
}
