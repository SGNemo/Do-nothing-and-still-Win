shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Naechtliche Strasse: hell ist nur, was im Licht liegt, genau so, wie es die Regeln in krimi.gd sehen.
#include "res://stil/shader/aquarell.gdshaderinc"
uniform vec4 licht[12]; // x, z, Radius, warm (0 bis 1)
uniform float dunkel = 0.34;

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
	ALBEDO=raus(c,OUTPUT_IS_SRGB);
}
