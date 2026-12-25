shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D lichtkarte : filter_linear, repeat_disable;
void fragment(){ vec2 p=(UV-.5)*vec2(1.0,.92); float v=smoothstep(.36,.80,length(p)); vec3 l=texture(lichtkarte,UV).rgb; COLOR=vec4(l*.13+vec3(.02,.025,.07)*v*.7,v*.72); }
