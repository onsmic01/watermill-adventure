shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic;
void fragment(){
 ALBEDO=texture(atlas,UV).rgb;
}
