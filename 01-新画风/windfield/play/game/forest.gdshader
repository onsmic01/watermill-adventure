shader_type spatial;
#include "res://guild_finish.gdshaderinc"
uniform bool built_prop=false;
uniform bool waystone=false;
#define PAINTED_PROP
#include "res://sunlight.gdshaderinc"
#include "res://tree_clearance.gdshaderinc"
render_mode depth_prepass_alpha,ambient_light_disabled,specular_disabled,cull_disabled;
uniform sampler2D art:filter_linear_mipmap,repeat_disable;
uniform sampler2D windmap:filter_linear,repeat_enable;
uniform bool terrace=false;
uniform float breeze;
uniform float clock;
uniform vec3 player;
varying float object_fade;
uniform vec4 sprite_rect;
varying float crown_height;
varying vec3 tint;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 // The bottom of the waystone image represents rubble lying on the ground.
 if(waystone && VERTEX.y<0.){
  VERTEX.z=-VERTEX.y/tan(radians(42.));
  VERTEX.y=0.;
 }
 // Lay the stair sprite back along the view ray to expose the landing.
 if(terrace && VERTEX.y>0.){
  float recess=min(VERTEX.y*.8,1.55);
  VERTEX.z-=recess;
  VERTEX.y-=recess*tan(radians(42.));
 }
 float h=max(VERTEX.y,0.);
 crown_height=smoothstep(5.,11.,h);
 float phase=clock*1.65+dot(root.xz,vec2(.47,.82));
 float sway=breeze*(1.+.67*climate.z)*h*(.016*sin(phase)+.004*sin(phase*2.39+VERTEX.x*.63));
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 offset=vec3(art_wind.x,0.,art_wind.y)*sway*length(MODEL_MATRIX[1].xyz);
 VERTEX+=inverse(mat3(MODEL_MATRIX))*offset;
 world+=offset;

 vec2 span=sprite_rect.zw;
 vec3 center=(VIEW_MATRIX*vec4(root-player,0.)).xyz+mat3(MODELVIEW_MATRIX)*vec3(sprite_rect.xy,0.);
 mat2 axes=mat2(MODELVIEW_MATRIX[0].xy*span.x,-MODELVIEW_MATRIX[1].xy*span.y);
 object_fade=whole_fade(center,.5*(abs(axes[0])+abs(axes[1])),root.z-player.z);
 if(terrace && abs(root.x-player.x)<1.32 && root.z-player.z<1.85) object_fade=0.;
 if(object_fade>0. && abs(determinant(axes))>.001){
  mat2 inv=inverse(axes);
  vec2 uv=vec2(.5)-inv*center.xy;
  float filled=textureLod(art,clamp(uv,vec2(.0),vec2(1.)),2.).a;
  for(int i=0;i<12;i++){
   float angle=float(i)*.52359878;
   vec2 step_uv=inv*(vec2(cos(angle),sin(angle))*guard_radius);
   for(int j=1;j<=2;j++){
    vec2 probe=uv+step_uv*(.5*float(j));
    if(all(greaterThanEqual(probe,vec2(.0))) && all(lessThanEqual(probe,vec2(1.))))
      filled=max(filled,textureLod(art,probe,3.).a);
   }
  }
  object_fade*=smoothstep(.03,.42,filled);
 }
 float sun=textureLod(windmap,world.xz*.017+vec2(.01,.025)-cloud_drift()*.006,0.).r;
 tint=mix(vec3(.69,.78,.84),vec3(.98,1.,.98),mix(.48,smoothstep(.23,.82,sun),1.-climate.x));
}
void fragment(){
 vec4 leaf=texture(art,UV);
 if(leaf.a<.42) discard;
 // The oak atlas uses green crowns and warm brown bark.
 ALPHA=1.-object_fade;
 if(built_prop) leaf.rgb=guild_finish(leaf.rgb,UV*sprite_rect.zw);
 ALBEDO=time_light(leaf.rgb*tint);
 EMISSION=ALBEDO*indirect();
}
