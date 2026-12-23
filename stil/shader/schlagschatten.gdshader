shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Schatten der Kulissen: dasselbe Bild noch einmal, flach auf den Boden gelegt. INSTANCE_CUSTOM: Ausschnitt im Sammelbild.
// Lage: x Breite, y Hoehe in Metern, Ursprung am Fusspunkt. COLOR: r Fusspunkt von links, g von unten (Anteile), b wiegt sich, a Versatz.
uniform sampler2D bild : filter_linear_mipmap;
uniform vec2 sonne = vec2(0.5, -0.2);
uniform float schatten = 0.3;
uniform float zeit = 0.0;
uniform float takt = 0.0;
varying float oben;

void vertex() {
	float b = MODEL_MATRIX[0].x;
	float h = MODEL_MATRIX[1].y;
	float y = UV.y;
	oben = max(0.0, 1.0 - y - COLOR.g);
	float s = (sin((takt * 0.5 + COLOR.a) * PI) * 0.055 + sin(zeit * 1.1 + COLOR.a * 9.0) * 0.02) * COLOR.b * oben * oben;
	vec3 o = MODEL_MATRIX[3].xyz + vec3((UV.x - COLOR.r + s) * b, 0.0, 0.0) + vec3(sonne.x, 0.0, sonne.y) * (1.0 - y - COLOR.g) * h;
	VERTEX = o;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

void fragment() {
	float a = textureLod(bild, UV, 0.6 + oben * 2.4).a;
	vec3 c = vec3(0.13, 0.11, 0.24);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = a * schatten * step(0.0, oben) * (1.0 - 0.55 * oben);
}
