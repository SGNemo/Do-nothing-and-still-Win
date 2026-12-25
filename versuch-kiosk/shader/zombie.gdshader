shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lichtkarte : filter_linear, repeat_disable;
uniform float zeit; uniform vec2 px_licht = vec2(.004,.007);
varying flat vec4 d; varying flat float hit; varying vec2 lok;
void vertex(){
	// Farbe = Tempo x, Tempo y, Startzeit, Trefferzeit. Extra = Phase, Art, Blickrichtung, Augen
	float alt=mod(zeit-COLOR.b+8.0,8.0); if(alt>4.0) alt=0.0;
	float s=length(MODEL_MATRIX[0].xyz);
	float ph=INSTANCE_CUSTOM.x; float wank=sin(zeit*5.0+ph*6.28);
	d=INSTANCE_CUSTOM; float t=mod(zeit-COLOR.a+8.0,8.0); hit=smoothstep(.22,0.0,t);
	VERTEX.x+=VERTEX.y*-.045*wank; VERTEX.x*=1.0+.25*hit; VERTEX.y*=1.0-.12*hit;
	VERTEX+=COLOR.rg*alt/max(s,.001);
	float bild=floor(mod(zeit*(1.15+.35*ph)*8.0+ph*8.0,8.0));
	vec2 u=UV; if(d.z<0.0) u.x=1.0-u.x; lok=u;
	UV=(vec2(bild,d.y)+u)/vec2(8.0,5.0);
}
void fragment(){
	vec4 t=texture(TEXTURE,UV); vec2 nn=(t.rg-.5)*2.0; if(d.z<0.0) nn.x=-nn.x;
	vec2 su=SCREEN_UV; vec3 l=texture(lichtkarte,su).rgb*2.0;
	// Licht kommt vom Boden ringsum: hellere Seite bekommt den Rand
	float r=dot(texture(lichtkarte,su+vec2(px_licht.x,0)).rgb-texture(lichtkarte,su-vec2(px_licht.x,0)).rgb,vec3(1));
	float u=dot(texture(lichtkarte,su+vec2(0,px_licht.y)).rgb-texture(lichtkarte,su-vec2(0,px_licht.y)).rgb,vec3(1));
	vec2 g=vec2(r,u); float gl=length(g); g=gl>.001?g/gl:vec2(0.0);
	float rand=pow(clamp(length(nn),0.0,1.0),2.0);
	float seite=clamp(dot(nn,g)*.8+.25,0.0,1.0);
	float mond=clamp(dot(nn,normalize(vec2(-.5,-1.0))),0.0,1.0);
	vec3 c=vec3(.034,.042,.105)+l*vec3(.05,.045,.07);
	c+=vec3(.16,.22,.42)*mond*rand*1.15;
	c+=l*rand*seite*1.25;
	c+=(vec3(1.0,.92,.8)*rand*.9+l*.25)*hit;
	vec3 auge=d.w>.5?vec3(1.0,.25,.15):vec3(1.0,.86,.35);
	c=mix(c,auge,t.b);
	COLOR=vec4(c,t.a);
}
