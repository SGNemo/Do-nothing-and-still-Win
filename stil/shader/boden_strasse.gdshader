shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Naechtliche Strasse: hell ist nur, was im Licht liegt, genau so, wie es die Regeln in krimi.gd sehen. Bunt wird es erst mit der ersten Karte.
uniform vec3 kessel; // Position des Kessels in der Welt
uniform float radius = 8.0; // so weit reicht die Farbe, nicht das Licht
uniform float einheit = 37.0; // Zeicheneinheiten je Meter = 56 / Hoehe des Skeletts
uniform float glow = 0.8; // Helligkeit des Scheins, 0.35 bis 1.5
uniform vec3 gc = vec3(0.6, 0.9, 0.4); // Farbe des Gebraeus
uniform vec4 licht[12]; // x, z, Radius, warm (0 bis 1)
uniform float dunkel = 0.34;
varying vec3 wp;
vec2 h2(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
float fb(vec2 p){return ns(p)*.55+ns(p*2.1+5.)*.28+ns(p*4.3+9.)*.17;}
float edge(float v,float t){return smoothstep(.035,.0,abs(v-t));}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 q=wp.xz*einheit;
	float w=fb(q*.05+3.),b=fb(q*.009+31.),a=fb(q*.0042);
	// Kopfsteinpflaster, am Rand Gehwegplatten
	vec3 c=mix(vec3(.250,.275,.400),vec3(.305,.325,.455),smoothstep(.36,.64,b));
	float weg=max(smoothstep(-9.6,-9.7,wp.z),smoothstep(13.4,13.5,wp.z));
	vec2 st=q/mix(vec2(30.,21.),vec2(74.,60.),step(.5,weg));
	st.x+=.5*mod(floor(st.y),2.);
	vec2 f2=abs(fract(st)-.5);
	float fu=smoothstep(mix(.40,.465,weg),mix(.47,.49,weg),max(f2.x,f2.y));
	c=mix(c,vec3(.40,.40,.47),weg);
	c*=.92+.17*h2(floor(st)).x;
	c=mix(c,c*.66,fu);
	float pa=smoothstep(.60,.612,a+.012*w)*(1.-weg); // Pfuetzen
	c=mix(c,vec3(.36,.47,.60),pa*.45);
	c*=1.+.2*edge(a+.012*w,.606)*(1.-weg);
	c*=.95+.10*w;
	c*=1.-.6*max(smoothstep(.22,.1,abs(wp.z+9.5)),smoothstep(.22,.1,abs(wp.z-13.3))); // Bordstein
	float r=length(wp.xz-kessel.xz)*einheit;
	float d=smoothstep(230.+170.*glow,40.,r+30.*(w-.5));
	d=floor(d*3.+.5)/3.*.6+d*.4;
	c+=gc*d*.07*glow;
	c*=.975+.05*fract(sin(dot(floor(q*1.6),vec2(12.9,78.2)))*43758.5);
	float un=(fb(q*.02)-.5)*.5;
	float hell=0.,warm=0.,rand_=0.;
	for(int i=0;i<12;i++){
		if(licht[i].z<=0.)continue;
		float e=length(wp.xz-licht[i].xy)+un-licht[i].z;
		float an=smoothstep(.16,-.16,e);
		hell=max(hell,an);
		warm=max(warm,licht[i].w*an*(1.-.4*smoothstep(-licht[i].z,0.,e)));
		rand_=max(rand_,smoothstep(.95,.0,abs(e-.0))*step(e,0.)*.5+smoothstep(1.6,0.,e)*step(0.,e)*.22*(1.-an));
	}
	float lu=dot(c,vec3(.3,.55,.15));
	float farbig=smoothstep(radius+.3,radius-.3,length(wp.xz-kessel.xz)+un*2.);
	vec3 bunt=(mix(vec3(lu),c,1.5)+vec3(-.02,.045,.0))*1.18;
	bunt=mix(bunt,lu*vec3(2.35,1.78,.86),warm*.85);
	vec3 grau=vec3(lu)*vec3(1.05,1.02,.98)*(1.25+.35*warm);
	vec3 im=mix(grau,bunt,farbig);
	vec3 aus=lu*mix(vec3(1.),vec3(.78,.86,1.3),farbig)*dunkel;
	aus+=im*rand_*(1.-hell)*.55; // Schimmer hinter der Kante
	c=mix(aus,im*(1.+.18*rand_),hell);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(0.)),vec3(2.2));
}
