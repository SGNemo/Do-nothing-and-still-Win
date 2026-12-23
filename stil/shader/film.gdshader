// Filmrand und Korn: ColorRect ueber dem ganzen Bild, tt = Zeit in Sekunden
shader_type canvas_item;render_mode unshaded;uniform float tt=0.;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void fragment(){float f=floor(tt*12.);vec2 u=UV-.5;float v=smoothstep(.42,.86,length(u*vec2(1.,.9)));float g=h(floor(UV*vec2(960.,540.))+f)-.5;float k=v*.62+max(-g,0.)*.05;vec3 c=vec3(.10,.05,.07);
float s=step(.9965,h(vec2(floor(UV.x*420.),floor(f/5.))))*.10*step(.5,h(vec2(f,3.)));COLOR=vec4(mix(c,vec3(1.,.95,.8),step(k,s)),max(k,s));}
