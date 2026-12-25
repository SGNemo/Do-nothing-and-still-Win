shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lichtkarte : filter_linear, repeat_disable;
void fragment(){ vec4 t=texture(TEXTURE,UV); vec3 l=texture(lichtkarte,SCREEN_UV).rgb*2.0; l=l/(1.0+l*.9); COLOR=vec4(t.rgb*(vec3(.52,.57,.80)+l*1.3),t.a); }
