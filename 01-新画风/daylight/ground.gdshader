shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
uniform sampler2D gravel:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec4 m=texture(meadow,pos/96.+.5);
 vec3 pebbles=texture(gravel,pos/8.).rgb;
 vec3 surface=mix(m.rgb,pebbles,smoothstep(.2,.95,m.a));
 ALBEDO=lit(surface,pos,light_at(pos))*hillside(terrain(pos).gb);
}
