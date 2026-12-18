shader_type canvas_item;
render_mode unshaded;
#include "res://atlas_land.gdshaderinc"
uniform vec2 center;
uniform float radius;
void fragment(){
 vec2 local=2.*UV-1.;
 float r=length(local);
 if(r>1.) discard;
 COLOR=vec4(atlas_land(center+local*radius),1.-smoothstep(.988,1.,r));
}
