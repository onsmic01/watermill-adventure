shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
uniform float trail;
void vertex(){
 float free_edge=UV2.x;
 float back=1.-smoothstep(.01,.14,UV2.y);
 float sweep=trail*free_edge*(.39+.65*back);
 VERTEX.z-=sweep;
 VERTEX.y+=sweep*.37;
}
void fragment(){
 ALBEDO=texture(atlas,UV).rgb;
}
