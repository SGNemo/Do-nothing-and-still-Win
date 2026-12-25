shader_type canvas_item;
render_mode unshaded;
uniform float zeit; varying flat vec4 d; varying flat vec3 f; varying flat float a;
void vertex(){
	// Farbe = Farbton rgb, Startzeit. Extra = Richtung x, y, Art, Zufall
	d=INSTANCE_CUSTOM; f=COLOR.rgb; a=mod(zeit-COLOR.a+8.0,8.0)/.85;
	if(a>1.0||a<0.0){ VERTEX=vec2(0.0); }
	else{
		float e=1.0-pow(1.0-a,2.4); float w=(d.w-.5)*1.5+d.x*1.6; w*=e*1.6;
		VERTEX.y+=.45; VERTEX*=1.0-.25*a; VERTEX=mat2(vec2(cos(w),sin(w)),vec2(-sin(w),cos(w)))*VERTEX; VERTEX.y-=.45;
		VERTEX+=d.xy*e*(.7+.7*d.w); VERTEX.y-=sin(min(a*1.35,1.0)*3.14)*(.35+.4*d.w);
	}
	vec2 u=UV; if(d.x>0.0) u.x=1.0-u.x;
	UV=(vec2(floor(d.w*7.9),d.z)+u)/vec2(8.0,5.0);
}
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
void fragment(){
	vec4 t=texture(TEXTURE,UV); vec2 nn=(t.rg-.5)*2.0; float r=length(nn);
	float k=h21(floor(UV*vec2(8.0,5.0)*42.0)); float weg=step(a*1.25-.25,k);
	float glut=smoothstep(.25,0.0,k-(a*1.25-.25));
	vec3 c=mix(vec3(.05,.05,.11),f*1.25,clamp(r*r*(1.0-a*.6)+exp(-a*7.0)+glut*.9,0.0,1.0));
	COLOR=vec4(c,t.a*weg);
}
