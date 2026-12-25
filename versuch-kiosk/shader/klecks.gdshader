shader_type canvas_item;
render_mode unshaded, blend_add;
void fragment(){ float r=length(UV-.5)*2.0; float v=COLOR.a>.5 ? smoothstep(1.0,.62,r)*.55+.45*exp(-r*r*3.0)*smoothstep(1.0,.8,r) : exp(-r*r*4.0)*smoothstep(1.0,.7,r); COLOR=vec4(COLOR.rgb*v,1.0); }
