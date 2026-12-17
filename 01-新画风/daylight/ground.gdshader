shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://light.gdshaderinc"
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec3 m=texture(meadow,pos/96.+.5).rgb;
 ALBEDO=lit(m,pos,light_at(pos));
}
