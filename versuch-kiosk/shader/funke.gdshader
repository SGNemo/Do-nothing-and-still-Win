shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float zeit; uniform vec2 typ; varying flat float a; varying flat vec3 f;
void vertex(){
	a=(mod(zeit-COLOR.a+8.0,8.0)-.25)/(.75+.5*INSTANCE_CUSTOM.x); f=COLOR.rgb;
	if(a>1.0||a<0.0) VERTEX=vec2(0.0);
	else { float s=length(MODEL_MATRIX[0].xyz); vec2 hin=(typ-MODEL_MATRIX[3].xy); float e=a*a*(3.0-2.0*a)*a;
		vec2 quer=vec2(-hin.y,hin.x)*(INSTANCE_CUSTOM.y-.5)*.7*sin(a*3.14); VERTEX*=1.0-.5*a; VERTEX+=(hin*e+quer)/s; }
}
void fragment(){ float r=length(UV-.5)*2.0; COLOR=vec4((f*exp(-r*r*5.0)+vec3(1.0,.95,.8)*exp(-r*r*28.0))*smoothstep(0.0,.15,a)*.8,1.0); }
