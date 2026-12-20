shader_type spatial;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled,fog_disabled;
#include "res://building_light.gdshaderinc"
#include "res://guild_finish.gdshaderinc"
uniform sampler2D art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D depth_map:filter_nearest,repeat_disable;
uniform vec3 visitor;
uniform float reveal;
uniform float unit;
uniform float board_slope=0.;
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
 vec2 metres=UV*room_span*unit;
 vec3 paint=guild_surface_at(tile.rgb,metres,board_slope,1.,0.);
 paint*=relief_shade(art,UV,vec2(.027,.043)/(room_span*unit));
 if(room_span<11.){
  // The household window has two bays and the entry step faces south.
  vec2 local=metres-vec2(5.,4.18);
  float pane=smoothstep(.042,.145,tile.b-tile.r);
  if(abs(local.x)<1.04 && local.y<-.4){
   vec2 lead=fract(vec2(local.x+local.y,local.x-local.y)*3.8);
   float bar=1.-smoothstep(.018,.085,min(abs(lead.x-.5),abs(lead.y-.5)));
   paint=mix(paint,vec3(.68,.72,.7)*(.95-.39*bar),pane);
  }
  float glow=exp(-dot(local*vec2(.66,.43),local*vec2(.66,.43)));
  paint*=vec3(.914,.908,.903)+vec3(.398,.34,.228)*glow*solar_state.x;
  // Contact along walls, the stair stringer, bed and dining bench.
  float d=min(3.48-abs(local.x),abs(local.y-.32));
  float shade=1.-smoothstep(.0,.44,max(d,0.));
  paint*=1.-.26*shade*smoothstep(-.05,.18,local.y);
  if(local.y>.25 && local.y<3.5){
   paint*=1.-.32*exp(-abs(local.x-1.47)*7.);
   vec2 extent=bedroom?vec2(1.14,1.07):vec2(.99,.52);
   vec2 delta=abs(local-(bedroom?vec2(-2.13,1.15):vec2(-2.,2.05)))-extent;
   paint*=1.-.27*exp(-length(max(delta,0.))*6.)*smoothstep(-.13,.0,max(delta.x,delta.y));
  }
 }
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
