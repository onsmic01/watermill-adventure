shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec3 m=texture(meadow,pos/96.+.5).rgb;
 ALBEDO=lit(m,pos,light_at(pos));
}

void light(){
 DIFFUSE_LIGHT += ALBEDO * 1.11 * mix(vec3(.59,.7,.78),vec3(1.),ATTENUATION);
}

