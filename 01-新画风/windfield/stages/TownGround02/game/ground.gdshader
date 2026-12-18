shader_type spatial;
render_mode ambient_light_disabled,specular_disabled,cull_disabled;
#include "res://light.gdshaderinc"
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec3 grass=texture(meadow,pos/vec2(160.,144.)+vec2(.5,.739)).rgb;
 vec4 road=texture(paving,town_uv(pos));
 float sun=light_at(pos);
 vec3 col=mix(road.rgb,vec3(dot(road.rgb,vec3(.3,.59,.11))),.11);
 vec3 stone=mix(col*vec3(.81,.87,.94)+vec3(.073,.094,.08),col*1.035+vec3(.025,.027,.022),sun);
 vec2 dp=pos-feet;
 stone*=1.-.35*(1.-smoothstep(.0,.79,length(dp)));
 ALBEDO=mix(lit(grass,pos,sun),stone,road.a);
}
void light(){DIFFUSE_LIGHT+=ALBEDO*mix(vec3(.56,.66,.76),vec3(1.),ATTENUATION);}


