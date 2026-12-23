shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Wueste mit Gleis auf z = 0: aussen grau wie ein alter Film, rund um den Kessel bunt.
uniform vec3 kessel; // Position des Kessels in der Welt
uniform float radius = 8.0; // Radius der bunten Flaeche in Metern
uniform float einheit = 37.0; // Zeicheneinheiten je Meter = 56 / Hoehe des Skeletts
uniform float glow = 0.8; // Helligkeit des Scheins, 0.35 bis 1.5
uniform vec3 gc = vec3(0.6, 0.9, 0.4); // Farbe des Gebraeus
varying vec3 wp;
vec2 h2(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
vec4 vor(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.,b=9.,id=0.;vec2 m;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(float(x),float(y));vec2 o=h2(i+g)*.75+.12;float d=length(g+o-f);if(d<a){b=a;a=d;id=h2(i+g+3.).x;m=g+o-f;}else if(d<b)b=d;}return vec4(b-a,id,m);}
float fb(vec2 p){return ns(p)*.55+ns(p*2.1+5.)*.28+ns(p*4.3+9.)*.17;}
float edge(float v,float t){return smoothstep(.035,.0,abs(v-t));}
float in_box(float v,float h){return smoothstep(h+.035,h-.035,abs(v));}
// Schwellen alle 1,5 m, darueber zwei Schienen, alles mit Tuscherand
vec3 gleis(vec3 c,vec2 p){float s=floor(p.x/1.5);float x=(fract(p.x/1.5)-.5)*1.5+.07*(h2(vec2(s,3.)).x-.5)+p.y*.05*(h2(vec2(s,7.)).x-.5);float l=1.42+.14*h2(vec2(s,9.)).y;
c*=1.-.16*smoothstep(2.3,1.5,abs(p.y));
c=mix(c,vec3(.10,.07,.07),in_box(x,.33)*in_box(p.y,l+.08));c=mix(c,vec3(.43,.27,.17)*(.9+.2*h2(vec2(s,1.)).x),in_box(x,.25)*in_box(p.y,l));
float r=abs(p.y)-.85;c=mix(c,vec3(.10,.07,.07),in_box(r,.17));c=mix(c,vec3(.62,.62,.68),in_box(r,.09));c=mix(c,vec3(.86,.86,.9),in_box(r+.03,.025));return c;}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 q=wp.xz*einheit;float r=length(wp.xz-kessel.xz)*einheit;float rad=radius*einheit;
float w=fb(q*.05+3.),b=fb(q*.009+31.),a=fb(q*.0042);vec3 c=mix(vec3(.640,.455,.285),vec3(.705,.520,.330),smoothstep(.36,.64,b));
float pa=smoothstep(.565,.578,a+.012*w);c=mix(c,mix(vec3(.560,.345,.240),vec3(.605,.385,.262),smoothstep(.35,.65,w)),pa);c*=1.-.13*edge(a+.012*w,.571);c*=.95+.10*w;
float wl=sin(q.y*.11+6.*fb(q*.012)+q.x*.012);c*=1.-.09*smoothstep(.93,.99,wl)*(1.-pa);vec4 vz=vor(q/46.);c*=1.-.22*pa*smoothstep(.05,.0,vz.x);
float d=smoothstep(230.+170.*glow,40.,r+30.*(w-.5));d=floor(d*3.+.5)/3.*.6+d*.4;c+=gc*d*.06*glow;
c=gleis(c,wp.xz);
float gr=fract(sin(dot(floor(q*1.6),vec2(12.9,78.2)))*43758.5);c*=.975+.05*gr;float fz=r+30.*(fb(q*.02)-.5)*2.;float in_=smoothstep(rad+7.,rad-7.,fz);float lu=dot(c,vec3(.3,.55,.15));vec3 bunt=(mix(vec3(lu),c,1.5)+vec3(-.02,.045,.0))*1.02;vec3 grau=vec3(lu)*vec3(1.05,1.02,.98)*1.12+.02;c=mix(grau,bunt,in_);c*=1.-.35*smoothstep(5.,0.,abs(fz-rad-3.))*step(1.,rad);ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(0.)),vec3(2.2));}
