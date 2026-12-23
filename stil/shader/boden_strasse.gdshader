shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Naechtliche Strasse: hell ist nur, was im Licht liegt, genau so, wie es die Regeln in krimi.gd sehen.
#include "res://stil/shader/aquarell.gdshaderinc"
uniform vec4 licht[12]; // x, z, Radius, warm (0 bis 1)
uniform float dunkel = 0.34;
uniform vec3 gebiet = vec3(1e9, 0.0, 0.0); // links von x die eine Gegend, rechts die andere: 0 Altstadt, 1 Kinoviertel, 2 Hafen

float linie(float d, float b) { return smoothstep(b + .05, b - .03, abs(d)); }

// Kinoviertel: Asphalt mit Strassenbahngleis im Pflaster, Mittelstreifen, Zebrastreifen, Gehweg als Schachbrett
vec3 kino(vec3 pflaster, vec2 x, vec3 p, vec3 q, vec3 s, float weg) {
	vec3 c = mix(vec3(.300, .270, .400), vec3(.385, .340, .460), smoothstep(.32, .62, q.b));
	c *= 1. - .30 * s.r * step(.62, q.b + .3 * p.b);
	float farbe = smoothstep(.30, .52, p.b + .25 * q.g); // abgefahrene Farbe
	float mitte_ = linie(x.y + 4.6, .13) * step(fract(x.x / 4.), .55);
	float zx = mod(x.x + 9., 36.) - 18.;
	float zebra = step(abs(zx), 2.1) * smoothstep(.27, .22, abs(fract(x.y / 1.9) - .5));
	c = mix(c, vec3(.60, .56, .62), farbe * .60 * max(mitte_ * step(2.6, abs(zx)), zebra));
	float gl = x.y - 2.4;
	c = mix(c, pflaster, smoothstep(1.75, 1.65, abs(gl) + .1 * (p.b - .5)));
	c *= 1. - .55 * linie(abs(gl) - 1.0, .22);
	c = mix(c, vec3(.66, .70, .82), linie(abs(gl) - 1.0, .08));
	vec2 e = vec2(x.x + x.y * 1.25, x.x - x.y * 1.25) / 1.7;
	float schach = mod(floor(e.x) + floor(e.y), 2.);
	vec2 f = abs(fract(e) - .5);
	vec3 g = mix(vec3(.265, .225, .345), vec3(.560, .500, .560), schach) * (.90 + .24 * q.b);
	g *= 1. - .35 * smoothstep(.455, .485, max(f.x, f.y));
	return mix(c, g, weg);
}

// Hafen: grosse Betonplatten, Kranschienen, verblasste gelbe Linie, hinten Quadersteine, vorn Bohlen
vec3 hafen(vec2 x, vec3 p, vec3 q, vec3 s, float weg) {
	vec2 e = x / vec2(6.2, 4.7) + vec2(.5 * mod(floor(x.y / 4.7), 2.), 0.);
	vec2 f = abs(fract(e) - .5);
	float ton_ = fract(sin(dot(floor(e), vec2(12.9, 78.2))) * 43758.5);
	vec3 c = mix(vec3(.290, .355, .390), vec3(.400, .450, .465), smoothstep(.32, .62, q.b)) * (.90 + .20 * ton_);
	c = mix(c, vec3(.42, .36, .34), .5 * smoothstep(.55, .75, p.b)); // Rost
	c *= 1. - .34 * smoothstep(.470, .492, max(f.x + .010, f.y));
	float kr = x.y + 6.3;
	c *= 1. - .5 * linie(abs(kr) - .8, .20);
	c = mix(c, vec3(.62, .60, .62), linie(abs(kr) - .8, .07));
	c = mix(c, vec3(.78, .62, .28), .7 * smoothstep(.28, .5, p.b + .2 * q.g) * linie(x.y + 8.6, .16));
	vec2 b = x.y < 0. ? vec2(x.x / 2.1, .5) : vec2(x.x / .72, .5);
	vec3 g = x.y < 0. ? vec3(.440, .450, .500) : mix(vec3(.400, .310, .300), vec3(.480, .385, .345), fract(sin(floor(b.x) * 91.7) * 437.5));
	g *= (.92 + .2 * q.b) * (1. - .55 * smoothstep(.43, .48, abs(fract(b.x) - .5)));
	return mix(c, g, weg);
}

void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 x=wp.xz;
	vec3 p=texture(papier,x/21.).rgb,q=texture(papier,vec2(x.y,-x.x)/47.).rgb;
	vec3 s=texture(boden,x/30.).rgb;
	// Kopfsteinpflaster, am Rand Gehwegplatten
	float weg=max(smoothstep(-9.55,-9.65,x.y),smoothstep(13.35,13.45,x.y));
	vec3 c=mix(vec3(.265,.290,.405),vec3(.350,.350,.445),smoothstep(.32,.62,q.b));
	c=mix(c,vec3(.345,.300,.385),.6*smoothstep(.5,.72,p.b));
	c=mix(c,c*vec3(.50,.52,.62),s.r*.85);
	c=mix(c,vec3(.52,.55,.66),s.g*.55);
	vec3 g=mix(vec3(.37,.37,.45),vec3(.45,.43,.47),smoothstep(.35,.65,q.b))*(1.+(s.b-.66)*1.3);
	c=mix(c,g,weg);
	float art=x.x+.5*(p.b-.5)<gebiet.x?gebiet.y:gebiet.z;
	if(art>1.5)c=hafen(x,p,q,s,weg);
	else if(art>.5)c=kino(c,x,p,q,s,weg);
	float pf=(texture(papier,x*vec2(.8,1.5)/58.+.13).b-mix(.74,.63,nass))*9.+.5*(p.b-.5)+rau(p)*.5; // Pfuetzen
	float pa=smoothstep(-.10,.12,pf)*(1.-weg);
	vec3 wasser=mix(vec3(.300,.400,.530),vec3(.500,.600,.690),smoothstep(.45,.6,texture(papier,x*vec2(1.,3.2)/17.+vec2(.004,.012)*zeit).b));
	c=mix(c,wasser,pa*.45);
	c*=1.-.32*smoothstep(.16,.0,abs(pf))*(1.-weg);
	if(regen>.02){ // Regenringe
		vec2 e=x*vec2(.75,.95),f=floor(e);vec3 z=fract(sin(vec3(dot(f,vec2(127.1,311.7)),dot(f,vec2(269.5,183.3)),dot(f,vec2(41.3,289.1))))*43758.5);
		float k=fract(zeit*1.1+z.z);c+=.26*smoothstep(.035,0.,abs(length(fract(e)-.3-.4*z.xy)-k*.28))*(1.-k)*step(z.x,regen);
	}
	c=lasur(c,p,q)*ton;
	c*=1.-.6*max(smoothstep(.24,.1,abs(x.y+9.5+.12*(p.b-.5))),smoothstep(.24,.1,abs(x.y-13.3+.12*(p.b-.5)))); // Bordstein
	c*=1.+.35*max(smoothstep(.13,.05,abs(x.y+9.85)),smoothstep(.13,.05,abs(x.y-13.65)));
	c=schein(c,q.b);
	float un=(texture(papier,x/24.+.37).b-.5)*.8+(p.b-.5)*.16;
	float hell=0.,warm=0.,rand_=0.;
	for(int i=0;i<12;i++){
		if(licht[i].z<=0.)continue;
		float e=length(wp.xz-licht[i].xy)+un-licht[i].z;
		float an=smoothstep(.16,-.16,e);
		hell=max(hell,an);
		warm=max(warm,licht[i].w*an*(1.-.4*smoothstep(-licht[i].z,0.,e)));
		rand_=max(rand_,smoothstep(.95,.0,abs(e-.0))*step(e,0.)*.5+smoothstep(1.6,0.,e)*step(0.,e)*.22*(1.-an));
	}
	float lu=lum(c);
	vec3 bunt=(mix(vec3(lu),c,1.25)+vec3(.0,.02,.0))*1.18;
	bunt=mix(bunt,lu*vec3(2.35,1.78,.86),warm*.85);
	vec3 im=bunt;
	vec3 aus=lu*vec3(.78,.86,1.3)*dunkel;
	aus+=im*rand_*(1.-hell)*.55; // Schimmer hinter der Kante
	c=mix(aus,im*(1.+.18*rand_),hell);
	// Hinter den Haeusern: Nachthimmel. Im Hafen Wasser, zwischen den Lagerhaeusern reicht es bis an die Kaimauer (siehe Umgebung._krimi)
	float bucht=art>1.5&&abs(mod(x.x,36.)-13.5)<9.?-11.0:-14.4;
	if(x.y<bucht+.6){
		float w=smoothstep(.10,-.05,x.y-bucht+.18*(p.b-.5));
		vec3 fern=mix(vec3(.095,.105,.190),vec3(.170,.165,.290),smoothstep(-14.,-26.,x.y)+.25*(q.b-.5));
		if(art>1.5){
			float gl=texture(papier,x*vec2(.55,2.4)/15.+vec2(.010,.016)*zeit).b+.35*texture(papier,x*vec2(1.,4.)/9.-vec2(.014,.006)*zeit).b;
			float mond=exp(-pow((x.x-mitte.x-15.)/5.5,2.));
			fern=mix(vec3(.060,.115,.175),vec3(.130,.230,.300),smoothstep(.55,.78,gl))+vec3(.42,.46,.42)*mond*smoothstep(.66,.80,gl)*.55;
			fern+=vec3(.10,.13,.15)*smoothstep(.10,.0,abs(x.y-bucht+.55+.12*sin(x.x*1.7+zeit)))*w; // Saum an der Mauer
			fern*=1.-.45*smoothstep(1.6,.2,bucht-x.y);
		}
		c=mix(c,fern,w);
	}
	ALBEDO=raus(c,OUTPUT_IS_SRGB);
}
