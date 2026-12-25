shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lichtkarte : filter_linear, repeat_disable; uniform float zeit; varying flat vec3 c0;
void vertex(){ c0=COLOR.rgb; VERTEX.x+=max(0.0,-VERTEX.y-.2)*.03*sin(zeit*.9+INSTANCE_CUSTOM.y*6.0); UV.x=(UV.x+INSTANCE_CUSTOM.x)/4.0; }
void fragment(){ vec4 t=texture(TEXTURE,UV); vec2 n=(t.rg-.5)*2.0; vec3 l=texture(lichtkarte,SCREEN_UV+vec2(0,.02)).rgb*2.0;
	float m=clamp(dot(n,normalize(vec2(-.5,-1.0)))*.9+.35,0.0,1.0); float u=clamp(dot(n,vec2(0.0,.8))+.35,0.0,1.0);
	COLOR=vec4(c0*(.35+.75*m)+c0*l*u*2.4,t.a); }
