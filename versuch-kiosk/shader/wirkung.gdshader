shader_type canvas_item;
render_mode unshaded, blend_add;
// Alle Waffenwirkungen in einem Rutsch. Farbe = rgb + Dauer. Extra = Art, Startzeit, Zufall, Länge/Breite
uniform float zeit; uniform bool licht=false; uniform float staerke=1.0;
varying flat vec4 d; varying flat vec4 f; varying flat float a;
void vertex(){ d=INSTANCE_CUSTOM; f=COLOR; a=mod(zeit-d.y+8.0,8.0)/f.a; if(a>1.0||a<0.0) VERTEX=vec2(0.0); if(licht&&(d.x==1.0)) VERTEX*=1.5; if(licht&&d.x==2.0) VERTEX*=1.25; }
float h11(float p){ p=fract(p*.1031); p*=p+33.33; p*=p+p; return fract(p); }
float zack(float x,float s){ float i=floor(x),k=fract(x); return mix(h11(i+s*91.0),h11(i+1.0+s*91.0),k)-.5; }
void fragment(){
	vec2 p=UV*2.0-1.0; float v=0.0; vec3 weiss=vec3(0.0); int art=int(d.x+.5);
	if(licht){
		if(art==1){ float r=length(p); v=exp(-r*r*3.2)*pow(1.0-a,1.3)*.85; v*=smoothstep(1.0,.75,r);}
		else if(art==2){ float r=length(p); float rr=sqrt(a)*.8; v=(exp(-pow((r-rr)*5.0,2.0))*.6+.18*smoothstep(rr,0.0,r))*(1.0-a); v*=smoothstep(1.0,.8,r);}
		else if(art==5){ float k=UV.x-a; v=exp(-k*k*60.0)*exp(-p.y*p.y*4.0)*.3; }
		else { v=exp(-p.y*p.y*3.5)*smoothstep(0.0,.12,UV.x)*smoothstep(1.0,.88,UV.x)*pow(1.0-a,1.4)*(art==4?.55:.55); }
		COLOR=vec4(f.rgb*v*staerke,1.0);
	} else {
		if(art==0){ // Blitz
			float x=UV.x*d.w*2.2; float fl=floor(a*3.0);
			float rand=smoothstep(0.0,.10,UV.x)*smoothstep(1.0,.90,UV.x);
			float y=(zack(x,d.z+fl)*.9+zack(x*2.7,d.z+3.0+fl)*.4)*rand; float q=abs(p.y-y);
			float au=pow(1.0-a,1.2); v=(exp(-q*q*26.0)*.7)*au; weiss=vec3(smoothstep(.11,.03,q))*au;
			q=abs(p.y-y*1.9-zack(x*1.6,d.z+8.0)*.5*rand); v+=smoothstep(.07,.0,q)*.4*au;
		} else if(art==1){ // Rakete: weicher Kern, Funken fliegen nach außen
			float r=length(p); float e=1.0-pow(1.0-a,3.0); float w=atan(p.y,p.x);
			float kern=exp(-r*r*(9.0+26.0*a))*pow(1.0-a,2.5); weiss=vec3(1.0,.88,.6)*kern*.85;
			float zahl=22.0; float seg=(w/6.2832+.5)*zahl; float i=floor(seg); float z=h11(i+d.z*77.0);
			float mw=(i+.5+(z-.5)*.5)/zahl*6.2832-3.14159; float rr=e*(.52+.42*z);
			vec2 fp=vec2(cos(mw),sin(mw)); float lae=dot(p,fp); float quer=dot(p,vec2(-fp.y,fp.x));
			quer/=max(.6,1.0); float schw=smoothstep(rr-.30*(1.0-a)-.04,rr,lae)*smoothstep(rr+.03,rr,lae);
			v=schw*smoothstep(.034,.006,abs(quer))*(1.0-a*a)*1.5; v+=exp(-r*r*3.0)*.22*(1.0-a);
			float ring=smoothstep(.05,0.0,abs(r-e*.86))*pow(1.0-a,2.0)*.35; v+=ring;
		} else if(art==2){ // Bass
			float r=length(p); float rr=sqrt(a)*.95; float au=1.0-a;
			v=smoothstep(.055,.0,abs(r-rr))*au*1.0+smoothstep(.03,.0,abs(r-rr*.80))*au*.45+smoothstep(.02,.0,abs(r-rr*.62))*au*.25;
			v+=.10*smoothstep(rr,rr*.4,r)*au;
		} else if(art==4){ // Strahl
			float au=pow(1.0-a,1.5); float q=abs(p.y)/(.25+.75*UV.x); float en=smoothstep(1.0,.80,UV.x);
			v=(smoothstep(.55,.0,q)*.55)*au*en; weiss=vec3(1.0,.98,.9)*smoothstep(.16*(1.0-a)+.02,.0,abs(p.y))*au*en;
		} else if(art==5){ float k=a-UV.x; float bogen=0.0; v=smoothstep(0.0,.02,k)*exp(-k*9.0)*smoothstep(.10,.02,abs(p.y))*1.2; }
		COLOR=vec4((f.rgb*v+weiss)*staerke,1.0);
	}
}
