shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lichtkarte : filter_linear, repeat_disable;
uniform vec2 mitte; uniform float hoehe; uniform vec2 format;
uniform float kreis = 200.0; uniform vec2 typ;
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float rausch(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float band(float d,float w,float a){ return smoothstep(w+a,w-a,abs(d)); }
void fragment(){
	vec2 w=mitte+(UV-.5)*format*hoehe; float a=hoehe/1080.0*1.2;
	vec2 pw=vec2(mod(w.x+1300.0,2600.0)-1300.0+1000.0, mod(w.y+800.0,1600.0)-800.0);
	pw.x=mod(w.x-1500.0+1300.0,2600.0)-1300.0;
	float sy=abs(pw.y), sx=abs(pw.x);
	float strasse=max(smoothstep(132.0+a,132.0-a,sy),smoothstep(120.0+a,120.0-a,sx));
	float gehweg=max(smoothstep(196.0+a,196.0-a,sy),smoothstep(180.0+a,180.0-a,sx));
	float kreuz=step(sy,132.0)*step(sx,120.0);
	float n=rausch(w*.011), n2=rausch(w*.05+7.0);
	vec3 gras=mix(vec3(.10,.25,.30),vec3(.13,.32,.33),smoothstep(.35,.65,n));
	gras=mix(gras,vec3(.09,.20,.28),smoothstep(.60,.72,n2)*.6);
	vec2 hz=floor(w/22.0); float hh=h21(hz); vec2 hp=(fract(w/22.0)-.5-(vec2(hh,fract(hh*17.0))-.5)*.6);
	gras+=vec3(.05,.12,.08)*step(.72,hh)*smoothstep(.10,.03,abs(hp.x+hp.y*.35*sign(hh-.86)))*smoothstep(.22,.12,abs(hp.y));
	vec3 weg=vec3(.27,.30,.47); vec2 pl=abs(fract(w/48.0)-.5); weg*=1.0-.22*smoothstep(.5-a/48.0*1.4,.5,max(pl.x,pl.y)); weg*=.94+.1*h21(floor(w/48.0));
	vec3 asph=vec3(.155,.18,.33)*(.94+.12*rausch(w*.02+3.0));
	float str=band(pw.y,4.0,a)*step(mod(w.x,130.0),70.0)*step(132.0,sx+0.0);
	str=max(str,band(pw.x,4.0,a)*step(mod(w.y,130.0),70.0)*step(196.0,sy));
	float zeb=step(196.0-60.0,sx+0.0)*step(sx,196.0)*step(sy,120.0)*step(mod(w.y+12.0,40.0),22.0);
	zeb=step(140.0,sx)*step(sx,195.0)*step(sy,118.0)*step(mod(w.y+10.0,40.0),21.0);
	str=max(str,band(sy-122.0,2.0,a)*.55*step(132.0,sx)); 
	asph=mix(asph,vec3(.55,.58,.72),max(str*.75,zeb*.6)*(.75+.25*n2));
	vec3 c=mix(gras,weg,gehweg); c=mix(c,asph,strasse);
	c*=1.0-.35*(max(band(sy-134.0,3.5,a)*step(120.0,sx),band(sx-122.0,3.5,a)*step(132.0,sy)));
	vec3 l=texture(lichtkarte,SCREEN_UV).rgb*2.0;
	float pf=smoothstep(.72,.80,rausch(w*vec2(.009,.016)+20.0))*strasse;
	vec2 su=SCREEN_UV; vec3 sp=vec3(0.0); for(int i=1;i<=4;i++) sp+=texture(lichtkarte,su-vec2(0.0,float(i)*.018)*(700.0/hoehe)).rgb;
	vec3 mond=vec3(.50,.56,.80);
	vec3 o=c*(mond+l*2.1)+pf*sp*.10;
	COLOR=vec4(o,1.0);
}
