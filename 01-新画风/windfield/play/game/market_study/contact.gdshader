shader_type spatial;
render_mode unshaded,depth_draw_never;
void fragment(){
 ALBEDO=vec3(.048,.031,.021);
 ALPHA=.49*(1.-smoothstep(.19,.5,length(UV-.5)));
}
