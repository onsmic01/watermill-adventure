shader_type spatial;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled,fog_disabled;
#include "res://building_light.gdshaderinc"
#include "res://guild_finish.gdshaderinc"
uniform sampler2D art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D depth_map:filter_nearest,repeat_disable;
uniform vec3 visitor;
uniform float reveal;
uniform float unit;
uniform float room_span=10.;
uniform bool bedroom=false;
void fragment(){
 vec4 tile=texture(art,UV);
 if(tile.a<.48) discard;
 ALPHA=reveal;
 vec2 packed_z=texture(depth_map,UV).rg;
 float z=(.5-dot(packed_z,vec2(256.,1.))/257.)*44.*unit;
 vec2 gap=VERTEX.xy-(VIEW_MATRIX*vec4(visitor,1.)).xy;
 float contact=exp(-dot(gap*vec2(1.38,2.8),gap*vec2(1.38,2.8)));
 vec3 receiver=VERTEX+vec3(0.,0.,z);
 vec4 clip=PROJECTION_MATRIX*vec4(receiver,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 LIGHT_VERTEX=receiver;
 NORMAL=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
 vec3 paint=interior_finish(tile.rgb,UV*room_span*unit);
 // The ivory pillows and sheet share the plaster's hue, but have a cloth finish.
 if(bedroom && UV.x>.174 && UV.x<.402 && UV.y>.388 && UV.y<.672){
  float linen=smoothstep(.62,.81,tile.g)*(1.-smoothstep(.28,.39,tile.r-tile.b));
  paint=mix(paint,tile.rgb*vec3(.96,.97,.985),linen);
 }
 paint*=recess_tone(depth_map,UV,z/unit,room_span);
 vec3 color=building_light(paint,(INV_VIEW_MATRIX*vec4(receiver,1.)).xyz,1.)*(1.-.38*contact);
 ALBEDO=color*.18*(1.-guild_night())*.57;
 EMISSION=color*building_fill(1.);
}
