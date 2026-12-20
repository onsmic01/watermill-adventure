shader_type canvas_item;
render_mode unshaded;
#include "res://atlas_land.gdshaderinc"
uniform sampler2D overlay : filter_linear, repeat_disable;
uniform vec2 page_size;
uniform vec2 page_center;
uniform vec2 center;
uniform float radius;
uniform float pixel_radius;
void fragment(){
 vec2 local=2.*UV-1.;
 float r=length(local);
 if(r>1.) discard;
 vec3 land=atlas_land(center+local*radius);
 vec2 page=page_center+local*pixel_radius;
 // The transparent viewport stores premultiplied colors.
 vec4 ink=texture(overlay,page/page_size);
 COLOR=vec4(ink.rgb+land*(1.-ink.a),1.-smoothstep(.988,1.,r));
}
