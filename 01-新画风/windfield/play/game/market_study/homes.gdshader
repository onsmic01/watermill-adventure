shader_type spatial;
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled,fog_disabled;
#include "res://building_light.gdshaderinc"
uniform sampler2D painting:source_color,filter_linear_mipmap,repeat_disable;
#include "res://guild_finish.gdshaderinc"
uniform float width_m;
uniform float height_m;
uniform float seam_bias;
uniform float object_fade;
uniform bool reverse_art;
uniform bool laundry;
uniform vec3 room_origin;
uniform vec3 visitor;
uniform float room_reveal=0.;
void fragment(){
 vec2 uv=vec2(reverse_art?1.-UV.x:UV.x,UV.y);
 vec4 tile=texture(painting,uv);
 if(tile.a<.48) discard;
 ALPHA=1.-object_fade;
 if(room_reveal>0.){
  // One window through all overlapping facades, aligned to the active painted floor.
  vec2 p=VERTEX.xy-(VIEW_MATRIX*vec4(room_origin,1.)).xy;
  vec2 edge=abs(p-vec2(0.,1.04))-vec2(3.77,3.86);
  float frame=1.-smoothstep(.01,.45,max(edge.x,edge.y));
  vec2 gap=VERTEX.xy-(VIEW_MATRIX*vec4(visitor,1.)).xy;
  float head=1.-smoothstep(1.18,1.68,length((gap-vec2(0.,1.15))*vec2(1.28,.92)));
  ALPHA*=1.-room_reveal*max(frame,head);
  if(ALPHA<.005) discard;
 }
 float h=(1.-UV.y)*height_m;
 float z=min(h*.69,4.2);
 vec4 clip=PROJECTION_MATRIX*vec4(VERTEX.xy,VERTEX.z+z+.08+seam_bias,1.);
 DEPTH=clip.z/clip.w*.5+.5;
 vec3 receiver=VERTEX+vec3(0.,0.,z);
 LIGHT_VERTEX=receiver;
 vec3 world=(INV_VIEW_MATRIX*vec4(receiver,1.)).xyz;
 float roof=1.-smoothstep(.18,.27,UV.y);
 vec3 wall_n=normalize(vec3(.20,.13,.97));
 vec3 roof_n=normalize(vec3(.1,.82,.58));
 NORMAL=mat3(VIEW_MATRIX)*normalize(mix(wall_n,roof_n,roof));
 // Neutralise the warm wash in the limestone before the guild's daylight pass.
 vec2 span=vec2(width_m,height_m);
 vec3 base=guild_surface_at(tile.rgb,uv*span,0.,0.,roof);
 base*=relief_shade(painting,uv,vec2(.021,.05)/span);
 base*=vec3(.94,.965,.992);
 if(!laundry) base*=.84+.16*smoothstep(.0,.085,1.-UV.y);
 vec3 color=building_light(base,world,0.);
 float night=guild_night();
 float window_mask=smoothstep(.025,.092,base.b-base.r)*(1.-smoothstep(.29,.51,base.b))*(1.-roof);
 if(laundry) window_mask=0.;
 ALBEDO=color*.57*(1.-night);
 EMISSION=color*building_fill(0.)+window_mask*night*vec3(.77,.403,.139);
}
