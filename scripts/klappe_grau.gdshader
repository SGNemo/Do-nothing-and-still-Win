shader_type canvas_item;
// Kulisse des Versuchs "Klappe!": schwarz-weiß, bis der Saal lacht
uniform float satt = 0.0;
uniform float hell = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.32, 0.5, 0.18));
	COLOR = vec4(mix(vec3(l), c.rgb, satt) * hell, c.a);
}
